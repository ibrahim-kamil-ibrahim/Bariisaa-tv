# Terminal Errors Fix Report — Bariisaa TV / Naik Mobile

Date: 2026-11-21
Scope: `mobile/` Flutter app, Android debug build, emulator `sdk gphone16k x86_64`.

---

## A. Executive summary

The app builds and runs. The reported **splash-screen FlutterError** was a real
lifecycle defect: `SplashScreen.dispose()` wrote to a global `ValueNotifier<bool>`
that a `LiveBackgroundHost` `AnimatedBuilder` was listening to. Flutter locks the
tree during disposal, so the notification threw `setState()/markNeedsBuild() called
when widget tree was locked`.

The notifier is now a **pause counter** and disposal releases the hold in a
post-frame callback, making the operation race-safe when a new splash starts before
the old one is released. Startup video work was also reduced and the live background
is paused while it plays.

Remaining Choreographer frame skips are dominated by the emulator's **software**
H.264 decoder (`c2.goldfish.h264.decoder`) and debug-mode rendering. They are not
Flutter framework exceptions. Real devices use hardware decoding.

The audit also found two secondary defects that only surfaced on this emulator:

1. The app-bar logo was the only `Image.asset` without an `errorBuilder`, so a
   decoder failure painted the framework's default error widget — including the
   raw text `Exception: Codec failed to produce an image…` — into the header.
2. The launch video only advanced on end-of-stream, not on player errors, so a
   decoder failure left a black video surface until the 15 s fallback. Errors now
   end the intro immediately.

A native raster abort (`bad_alloc was thrown in -fno-exceptions mode`) was traced
to the emulator's GPU/Impeller path during video surface creation. Debug builds
now disable Impeller; release builds keep Flutter's default backend.

---

## B. Issues identified

| Issue | Root cause | Severity | Status |
|---|---|---|---|
| Splash `setState`/locked tree FlutterError | `dispose()` synchronously set `liveIntroVideoActive.value = false`, notifying the background host's `AnimatedBuilder` while the tree was locked | Critical | **Fixed** |
| ValueNotifier lifecycle | Global bool had no ownership/ref-count; dispose raced with listeners | High | **Fixed** |
| Splash navigation duplication | Guarded by `_navigated`; timer and auth listener both call `_maybeNavigate` | High | Verified guarded |
| AnimationController lifecycle | Both controllers disposed in `dispose`; background/logo animations stopped while video plays | High | Verified / optimized |
| Video controller disposal | Controller was disposed in `dispose`, but start/end async paths needed cleanup on failure/unmount | High | **Fixed/hardened** |
| Conference/startup skipped frames | Emulator software MediaCodec + 720p video + live background + logo animation + per-frame progress widget | Medium | **Mitigated**; not fully measurable on emulator |
| Video playback error text | Raw `e.toString()` / ExoPlayer error shown to users | Medium | **Fixed** (friendly message, details only in debug log) |
| Raw `Codec failed…` text in app bar | App-bar logo was the only `Image.asset` with no `errorBuilder`; Flutter rendered the default `ErrorWidget` | Medium | **Fixed** (logo fallback + global sanitized `ErrorWidget.builder`) |
| Intro stuck on black screen after decoder error | Splash finished only when `position >= duration`; `hasError` was ignored | Medium | **Fixed** (`_onVideoTick` finishes the intro on player error) |
| Native `bad_alloc` raster abort | Emulator GPU + Impeller while creating/releasing the video texture | High (debug only) | **Mitigated** (debug manifest disables Impeller; release unchanged) |
| Skia `Could not make x-context image` | Emulator image decoder/GPU cannot create a GPU-backed image | Medium | **Emulator diagnostic**; handled by fallbacks |
| Android SDK XML v4 warning | cmdline-tools / platform tooling version mismatch | Low | **Not a bug**; `flutter doctor` clean, build succeeds |
| 94 newer packages | Normal ecosystem drift; constraints pin working versions | Low | **No action** (no verified need) |
| `media_kit` path override | Intentional vendored fix for hot-restart crash | Info | **Preserved** |
| MediaCodec `BAD_INDEX`, AIBinder, GC, ImageReader | Emulator/software codec/system diagnostics | Info | **Not app bugs** |
| `Width is zero. 0,0` | Flutter renderer during initial metrics; no zero-size layout defect found | Low | **Not a bug** |
| AudioTrack underrun | Emulator audio underrun while video/audio starts | Low | **Emulator diagnostic** |

---

## C. Files modified

| File | Change |
|---|---|
| `lib/features/splash/presentation/splash_screen.dart` | Replaced bool notifier write in `dispose` with a post-frame release; added pause counter ownership, mounted guards, auth listener retained during video, video-only startup screen, paused logo animations, safe async cleanup, 480p asset, removed per-frame progress indicator, RepaintBoundary, **ends the intro immediately when the player reports an error** |
| `lib/shared/background/live_background.dart` | `liveIntroPauseCount` counter replaces the bool; `IntroPauseLease` provides an idempotent, clamped hold; host pauses the animated background from the first frame while any intro is active; keeps a compatibility getter |
| `test/intro_pause_lease_test.dart` | New tests for idempotent hold/release, overlapping leases, and the non-negative clamp |
| `lib/features/media/presentation/video_player_screen.dart` | Dispose controller on load failure, remove listener, friendly user error, debug-only technical logging |
| `lib/shared/widgets/shared_widgets.dart` | App-bar logo now has an `errorBuilder` fallback so decoder failures cannot paint exception text into the UI |
| `lib/main.dart` | Global `ErrorWidget.builder` renders a calm icon instead of the framework's stack-trace widget; release error logging records the exception type instead of swallowing it silently |
| `android/app/src/debug/AndroidManifest.xml` | Debug-only `EnableImpeller=false` to avoid the emulator raster `bad_alloc`; release builds unchanged |
| `assets/videos/intro.mp4` | Re-encoded from 720×1280 / 5.4 MB to a 480×854 / 5 s / ~0.6 MB H.264/AAC clip with fast-start |
| `README.md` | Launch-video notes updated |

This audit made no backend, database, API or auth changes, and no layout
changes. The only UI-visible additions are the logo fallback and the sanitized
global error widget.

---

## D. Code fixes

### D.1 Splash locked-tree exception

Before:

```dart
void dispose() {
  WidgetsBinding.instance.removeObserver(this);
  liveIntroVideoActive.value = false; // notified AnimatedBuilder while locked
  ...
}
```

After:

```dart
final ValueNotifier<int> liveIntroPauseCount = ValueNotifier<int>(0);

class IntroPauseLease {
  bool _held = false;
  bool get isHeld => _held;

  void hold() {
    if (_held) return;
    _held = true;
    liveIntroPauseCount.value++;
  }

  void release() {
    if (!_held) return;
    _held = false;
    final next = liveIntroPauseCount.value - 1;
    liveIntroPauseCount.value = next < 0 ? 0 : next;
  }
}

// In _SplashScreenState:
final IntroPauseLease _pauseLease = IntroPauseLease();

@override
void dispose() {
  WidgetsBinding.instance.removeObserver(this);
  if (_pauseLease.isHeld) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pauseLease.release();
    });
  }
  _navTimer?.cancel();
  _video?.removeListener(_onVideoTick);
  _video?.dispose();
  _ctrl.dispose();
  _floatCtrl.dispose();
  super.dispose();
}
```

Why this is correct:

- No notifier is written while the tree is locked.
- The counter supports overlapping splash instances; a late release from an old
  splash cannot unpause a new video.
- The lease is idempotent and clamps at zero, covered by
  `test/intro_pause_lease_test.dart` (double hold, overlap, late release).
- `mounted` is used only to guard async work, not as the sole fix.
- Timers, video listeners, video controller and both animation controllers are
  disposed exactly once.

### D.2 Startup video work reduction

- Video 480×854, 5 s (~0.6 MB) instead of 720×1280 (5.4 MB).
- While video is active the screen returns a video-only `Scaffold`; the logo tree
  is not built.
- `_ctrl` and `_floatCtrl` are stopped before playback and only restarted if auth
  is still loading after the video.
- Background animation is paused from the first frame via `liveIntroPauseCount`.
- Removed `VideoProgressIndicator` (rebuilt every video tick).
- Wrapped video texture in `RepaintBoundary`.
- Video controller pauses on app background and resumes on foreground.
- If reduced motion is enabled while the intro is already playing, the player is
  stopped, removed from listeners and disposed instead of running behind the logo.
- Skip/mute controls preserved.

### D.3 Video player stability

- On load failure the controller is removed from listeners and disposed before
  showing the error state.
- Playback errors no longer expose `e.toString()` or decoder details; users see
  “We could not play this video…” while debug logs keep diagnostics.
- `_onControllerUpdate` already checks `mounted`; listener removed in `dispose`.
- Fullscreen orientation/system-UI restoration remains in `dispose`.

### D.4 Audio/PDF audit

- `AudioPlayerCubit.close()` cancels position/duration/player-state subscriptions,
  sleep timer and progress timer; the `AudioPlayer` itself is owned by
  `BariisaaTvAudioHandler` and intentionally not disposed (background playback).
- `MusicPlayerCubit.close()` cancels the same subscriptions/timer; player ownership
  is with the audio handler.
- Sleep timers guard `isClosed` in the audio cubit.
- `EbookReaderScreen` disposes its `ScrollController` and fade controller.
- `pdfrx` 2.4.8 `PdfViewer` compares `documentRef.key` in `didUpdateWidget`; a
  rebuilt viewer with the same file/URI does not reload the document. No
  per-build controller leak was found in the installed version. The README audit
  entry referring to pdfrx 1.x is outdated.

### D.5 Intro playback error handling

```dart
void _onVideoTick() {
  final video = _video;
  if (_videoDone || video == null) return;
  final value = video.value;
  // Check the error first: VideoPlayerValue.erroneous clears `isInitialized`.
  if (value.hasError) {
    if (kDebugMode) debugPrint('Intro video failed: ${value.errorDescription}');
    _finishVideo();
    return;
  }
  if (!value.isInitialized) return;
  if (value.duration > Duration.zero &&
      value.position >= value.duration - const Duration(milliseconds: 120)) {
    _finishVideo();
  }
}
```

This closes the only path where the splash could stay on a black surface: a
decoder that fails after `initialize()` succeeded never advances the position.
The ordering matters — `video_player` 2.14.0 replaces the value with
`VideoPlayerValue.erroneous(...)`, which sets `isInitialized: false`.

### D.6 No raw exception text in the UI

- The app-bar logo was the sole `Image.asset` without an `errorBuilder`. On the
  affected emulator run image decoding failed (`Could not make x-context image`),
  so the framework painted its default `ErrorWidget` and the text
  `Exception: Codec failed to produce an image…` appeared above the title.
- It now falls back to a gold “B” glyph, matching the splash fallback.
- `ErrorWidget.builder` in `main.dart` additionally renders a calm icon instead
  of a stack trace for any future build error. Details are still written to the
  debug log via `FlutterError.onError`.
- `PlatformDispatcher.onError` no longer swallows uncaught async errors silently
  in release: it logs the exception type (no stack/user data), while debug keeps
  the full stack trace.

### D.7 Emulator raster abort

- Under Impeller the raster thread aborted with
  `bad_alloc was thrown in -fno-exceptions mode` while creating/releasing the
  video texture.
- `android/app/src/debug/AndroidManifest.xml` sets
  `io.flutter.embedding.android.EnableImpeller=false`. Debug builds now use Skia
  and survive the emulator; **release builds are untouched and keep Impeller**.
- This is an emulator workaround, not a product change.

---

## E. Performance improvements

Measured / verified:

- Intro asset size: **5,447,842 B → 629,457 B** (~88% smaller) and **5 s** long.
- Video resolution: **720×1280 → 480×854** (55% fewer pixels per frame).
- Background animation and logo animations do not run during the video.
- No per-frame progress widget during video.
- Splash and video controllers are single-instance and disposed.

Observed on the emulator (debug, software GPU):

- `Choreographer: Skipped 531 frames` and `Skipped 86 frames` **before**
  `ExoPlayerImpl: Init`, i.e. during engine/first-frame/JIT startup.
- `Skipped 51`, `Skipped 31`, `Skipped 50` during intro playback.
- Simultaneous system stalls while the same run was active:
  a binder transaction took **1621 ms**, another **1669 ms**, and a GC pause was
  **1.7 s** (`CollectorTransition … total 3.165s`).

These are debug/JIT + emulator/software-render stalls, not Flutter exceptions.
No claim is made that startup frame time is fixed on physical hardware; a
profile/release run on a device is still required to measure it properly.

---

## F. Testing results

```text
cd C:\Users\Administrator\Desktop\naik\mobile

flutter pub get
  → success (94 newer versions reported, no conflict)

flutter analyze
  → 0 errors, 11 pre-existing warnings/infos

flutter test
  → 63/63 passed (adds 3 IntroPauseLease tests)

flutter build apk --debug --no-pub
  → Built build\app\outputs\flutter-apk\app-debug.apk

flutter run -d emulator-5554 --debug --no-pub
  → Built + installed, connected to the Dart VM Service (127.0.0.1:52206)
  → no FlutterError / EXCEPTION CAUGHT / “Widget build error”

install + launch on emulator-5554 (restarted AVD, software GPU)
  → app PID live (7826)
  → intro video initialised and played:
      ExoPlayerImpl: Init 2fc6ad8 [AndroidXMedia3/1.9.2]
      ExoPlayerImpl: Release 2fc6ad8 … [media3.common, …]
  → splash rendered, then Home with the 4 bottom tabs
  → no `setState() or markNeedsBuild() called when widget tree was locked`
  → no FlutterError / ValueNotifier lifecycle exception
  → no FATAL EXCEPTION, no `bad_alloc`, no MediaCodec error
  → no raw `Exception: Codec failed…` text in the accessibility tree
```

Accessibility tree after launch (no exception text):

```text
Bariisaa TV | Search | Notifications
Home | Library | Downloads | Profile
```

An earlier run on this AVD (before the emulator lost data networking) showed the
handled Home error state: `Oops! Unable to load the home screen. Check your
internet connection and try again.` — while `https://naik.bariisaatv.com/health`
returned 200 from the host and `ping 8.8.8.8` from the emulator had 100% loss.
That is the app's offline/error UI, not a crash.

`flutter doctor -v`:

```text
Flutter 3.47.3 / Dart 3.13.3
Android SDK 37.0.0, build-tools 37.0.0
JDK 21.0.12, Java target 17
Gradle 9.1.0, AGP 9.0.1, Kotlin 2.3.20
No issues found.
```

Manual checks performed:

- Fresh startup, splash animation and splash → Home navigation.
- Repeated tab navigation: Home → Library → Downloads → Profile → Home; each
  screen rendered its content/error state.
- Background/foreground: `KEYCODE_HOME`, then re-entering the activity kept the
  same PID, restored Home, and produced no exception.
- App termination and reopening: `am force-stop` → cold start created a new PID,
  played the intro and reached Home again.
- Splash/ticker/notifier disposal with no locked-tree error.
- One `ExoPlayer` instance per cold launch for the intro, released cleanly
  (`Init … Release`), with no duplicate/leaked player.
- Audio track playback could not be exercised because the guest build shows the
  “Sign in to continue” gate for music; no credentials were used.
- A **real** decoder failure was observed on one emulator run:
  `MediaCodecVideoRenderer error … c2.goldfish.h264.decoder` with
  `MediaCodec$CodecException: Error 0x80000000`, preceded by
  `ImageReader … ConsumerBase is abandoned`. The new error path ends the intro
  instead of leaving a black screen.
- On the final, restarted emulator the intro **played and released normally**
  (ExoPlayer `Init` → `Release`), confirming the happy path still works.
- Native raster abort observed: `Abort message: 'bad_alloc was thrown in
  -fno-exceptions mode'` on thread `1.raster` (pid was the app). No recurrence in
  the debug build with Impeller disabled.
- Image decoding failed on the initial emulator graphics configuration:
  `E/flutter … image_decoder_skia.cc(213) Could not make x-context image`, and
  semantics showed `Exception: Codec failed to produce an image…` where the
  app-bar logo should be. Restarting with `-gpu swiftshader_indirect` fixed
  decoding; the logo now has a fallback regardless.

Limitations:

- The emulator became unstable during repeated media tests (UWB/NFC crash loops,
  SystemUI ANR, `uiautomator` “null root node”, slow software decode). Final
  frame-time measurement on hardware was not possible.
- Flutter screenshots are black because content is drawn in a `SurfaceView`
  (`screencap` returns a mostly empty image); verification used logcat and the
  accessibility tree.
- One AVD run failed H.264 decode on `c2.goldfish.h264.decoder`; after restarting
  the emulator with `-gpu swiftshader_indirect` the intro played and released
  cleanly. Hardware playback is still not validated here.
- Emulator data networking is unreliable (`ping 8.8.8.8` → 100% loss in some
  runs) while the production API answers 200 from the host. Content screens then
  show their handled offline/error states.

---

## G. Remaining warnings

| Warning | Classification |
|---|---|
| `Skipped N frames` during launch video | Emulator software decoder + debug build; mitigated, not a framework defect |
| `c2.goldfish.h264.decoder`, `c2.android.aac.decoder`, `BAD_INDEX` | Emulator software codec diagnostics |
| `AIBinder_linkToDeath ...` | Android system/native lifecycle warning |
| `ImageReader ... ConsumerBase is abandoned` | Video surface teardown after player release; expected on emulator |
| `GC freed ...`, `Suspending all threads` | Normal ART GC |
| `Width is zero. 0,0` | Flutter renderer initial metrics; no zero-size layout found |
| `Unknown dataspace`, `vendor.mesa.virtgpu.kumquat` | Emulator GPU diagnostics |
| SDK XML version 4 warning | cmdline-tools/platform tooling mismatch; `flutter doctor` clean, build succeeds |
| 94 newer packages | Normal version drift; no compatibility-driven upgrade required |
| `media_kit` path override | Intentional vendored hot-restart fix; preserved |
| AudioTrack underrun | Emulator audio underrun at startup; no app error |
| `InputChannel-JNI: Channel already disposed` | Android system UI input teardown |
| `bad_alloc was thrown in -fno-exceptions mode` (raster thread) | Emulator GPU/Impeller texture path; debug Impeller disabled, release unchanged |
| `image_decoder_skia.cc(213) Could not make x-context image` | Emulator cannot create GPU-backed images; app now falls back instead of showing exception text |
| `MediaCodecVideoRenderer error … c2.goldfish.h264.decoder` | Emulator software H.264 decoder failure; intro now exits cleanly on error |
| `UWB … panicked`, `NFC has died`, serial-device aborts | Emulator system services crash loop, unrelated to the app |
| `Impeller opt-out deprecated` (Flutter 3.47) | Debug-only workaround for this emulator's `bad_alloc`; release keeps Impeller. Track Flutter's removal timeline; do not ship an opt-out in release |
| `setOutputSurface -- failed to set consumer usage (BAD_INDEX)`, then reconnect | Emulator codec surface teardown/reconnect during video stop; playback continued and the player released normally |

---

## H. Final application status

**Fixed**

- Splash `ValueNotifier` / locked-tree FlutterError.
- Splash pause ownership and safe disposal timing.
- Video controller cleanup on failure and user-safe errors.
- Intro ends immediately on a player/decoder error (no black-screen stall).
- Raw `Codec failed…` exception text no longer appears in the app bar.
- Global `ErrorWidget.builder` no longer shows stack traces to users.
- Intro video decode load reduced (480p, 5 s, ~0.6 MB).
- Background/logo animation contention during the intro.
- Per-frame video progress rebuild.
- Video lifecycle pause/resume.
- Debug builds survive the emulator raster `bad_alloc` (Impeller off in debug
  only).

**Not fixed / environmental**

- One emulator configuration failed software H.264 decode; another played the
  intro successfully. Frame skipping was still observed during cold start and
  media work. These need a release/profile run on a physical device to validate.
- Some emulator graphics configurations cannot create GPU-backed images
  (`x-context image`). Not an app defect; the UI now falls back gracefully.
- Android SDK XML warning (tooling mismatch, no build impact).
- 94 outdated packages (no verified need; not upgraded).
- Flutter 3.47 deprecates the manifest Impeller opt-out. It remains debug-only
  here; a future Flutter upgrade will require either dropping it (and accepting
  the emulator abort) or an engine-level fix.

**Tested**

- `flutter pub get`, `flutter analyze`, `flutter test`, debug APK build.
- Install/cold launch on `emulator-5554`, intro video playback and release,
  splash → Home navigation, bottom-tab navigation across all four tabs,
  background/foreground resume, force-stop → reopen, handled Home/network error
  state.
- No locked-tree FlutterError, no ValueNotifier exception, no `FATAL EXCEPTION`,
  no MediaCodec error, no raster `bad_alloc` in the final debug run.
- A real decoder failure and broken image decoding were observed on an earlier
  run; both are now handled without raw error text.

**Build status**

- Debug APK builds successfully.
- App installs, launches, and reaches Home on the emulator.
- Release build configuration is unchanged (Impeller stays enabled).

**Not verified here**

- Real hardware video playback, audio underrun behaviour and sustained frame
  times. Emulator results varied between graphics configurations and its network
  dropped, so these need a physical-device profile run.
- In-app music/audio track playback, pause/resume and seeking: the guest build
  correctly shows the “Sign in to continue” gate, and no test credentials were
  used. The intro video (asset playback) was exercised end to end.
- Parent PIN production API: backend changes are staged, but the production image
  still needs `docker compose build bariisaa-api && docker compose up -d
  bariisaa-api` on the VPS.
