# Live kids background (Flutter)

One code-drawn, kid-safe animated background behind every screen. No WebView, no image
assets, no network. Implemented with a single `CustomPainter`, one ticker and shared
tokens.

## Variants

| Variant | Screens | Content |
|---|---|---|
| `standard` | Home, Library, Downloads, Profile, search, detail pages | Sky #BFE3FF ? #FFF3C9 ? #DDF1CF, sun top-right, soft twinkling stars, 6 big clouds, 3 resting characters at the edges, 3 green hills + swaying grass, tap reactions |
| `calm` | Parent Zone, Parent PIN, Verify identity, plans, paywall, checkout, payment screens, login/signup | Sky + 3 clouds at ~3.5% opacity. No characters, no tap reactions. |
| `immersive` | Audio player, PDF reader, video | Dark sky, moon + slow stars. Static while reading/playing (no sparkles) |

Route mapping lives in `liveBackgroundVariantForPath()`. The music player keeps its own calm surface and uses the standard variant. Because the app's content surfaces are light in both themes, standard/calm keep the daylight sky in system dark mode as well; only immersive uses the night sky.

## Integration

`BariisaaTvApp` wraps the router's `builder` with `LiveBackgroundHost`:

```dart
MaterialApp.router(
  routerConfig: router,
  builder: (context, child) => LiveBackgroundHost(
    router: router,
    child: child ?? const SizedBox.shrink(),
  ),
)
```

- A `NavigatorObserver` bumps `liveBackgroundRouteRevision`; the host re-reads the
  current path and switches variants.
- The background sits in a `Stack` behind the entire `Navigator`, so it runs
  edge-to-edge behind app bars, content and the bottom navigation.
- `SystemUiMode.edgeToEdge` + transparent status/navigation bars + an
  `AnnotatedRegion<SystemUiOverlayStyle>` keep the system bars legible.
- Screens use transparent scaffolds; the theme's `scaffoldBackgroundColor` is
  transparent in light and dark themes. Cards and forms stay solid.
- No content scrim: the sky is fully visible in the gaps. Ink text keeps WCAG AA
  contrast on all three light sky colours; cards, hero and chips stay solid.
- App bar calm surface is 78% opaque.
- Bottom nav is 85% opaque with a 14px backdrop blur, so the hills read through
  while the bar keeps its exact size, radius and shadow.

## Tap sparkles

The host adds a transparent `Listener` above the Navigator:

```dart
Listener(
  behavior: HitTestBehavior.translucent,
  onPointerDown: (e) => backgroundKey.currentState?.addSparkle(e.localPosition),
  child: const SizedBox.expand(),
)
```

`translucent` adds the listener to the hit-test path without returning `true`, so
buttons, cards and scrollables keep working.

Every tap:
- adds 13 coloured sparkle stars (1.05 s fade, **max 2 bursts** — the oldest is removed on the 3rd tap), and
- gives the clouds a 3 s drift pulse, then eases back to idle.

Only on empty background (detected with a hit test for `button` semantics):
- every 3rd tap: one balloon rises / bird flies / butterfly flutters,
- every 8th tap: a soft 5-colour rainbow fades in behind the hero for 2 s,
- long press: a balloon-pop ring + 18-star burst.

Buttons/cards only sparkle. One big reaction at a time; extra taps are ignored
for big reactions while one is playing. Disabled for calm/immersive and reduced
motion.

## Motion and performance

- One `Ticker` drives everything; `LiveBackgroundPainter` reads a
  `ValueNotifier<double>` clock (36 s cycle).
- Element counts, colours and speeds are tokens in `live_background_tokens.dart`.
- `RepaintBoundary` isolates the animation from list scrolling; `willChange` is set
  only when animating.
- Low-power mode reduces element counts and repaints at 30 fps:
  - Android battery saver is read through the `com.naik.naik_mobile/power` channel.
  - Adaptive fallback: if the average `FrameTiming.totalSpan` over 20 frames is
    above 22 ms, low power turns on for the session.
- Animation stops on `AppLifecycleState.paused/inactive` and resumes on `resumed`.
- `TickerMode` (Navigator/offstage) mutes the ticker for covered routes.
- Immersive routes are static.
- Flutter rasterises vectors at the device DPR; element counts are capped and the
  low-power path is used on slower devices. There is no separate image layer, so
  memory stays flat.

## Accessibility

- `ExcludeSemantics` around the background; it is decorative only.
- Reduced motion (`MediaQuery.disableAnimations` or OS setting) renders one static
  frame with no ticker and no sparkles.
- No flashing; the slowest cycles are 36 s, twinkles are < 0.5 Hz.
- Content always sits on solid/near-solid surfaces.
- Text scaling does not affect the background.

## Parent Zone toggle

**Profile → Parent Zone → Animated background** (switch, default on). The value is
persisted with `flutter_secure_storage` under `live_background_enabled`; the host
listens to the notifier and swaps to a plain calm surface immediately when off.

## Previews

Generated from the painter with golden tests:

- `docs/background_previews/standard_light.png` (Home / Library)
- `docs/background_previews/standard_dark.png`
- `docs/background_previews/calm_light.png` (Parent Zone / plans)
- `docs/background_previews/immersive_dark.png` (Audio / reader player)

Regenerate:

```bash
cd mobile
flutter test test/live_background_test.dart --update-goldens
```

`home_before`/`home_after` use the same mock layout with and without the
background; `home_tap_1/3/8` show the first, third and eighth tap reactions.
Device screenshots on the emulator are black because Flutter renders into a
`SurfaceView`; the golden previews are the reliable visual reference.

## Tests

`mobile/test/live_background_test.dart` (14 tests):

- reduced motion renders a static frame
- animation pauses on app background / resumes
- ticker is muted when the route is offstage
- taps pass through to a button and spawn sparkles
- button/card taps never trigger big reactions; empty taps do
- long-press on empty background pops a balloon
- only 2 sparkle bursts stay on screen (3rd click removes the 1st, 4th removes the 2nd)
- layout rects are identical with and without the background host
- route variants (standard/calm/immersive) are mapped correctly
- scrolling a list above the background works without exceptions
- parent toggle removes the animated layer
- eight preview renders (`standard`, `dark`, `calm`, `immersive`, home before/after/tap)

Latest run: **60/60 Flutter tests pass**, `flutter analyze lib` 0 errors.

## Files added

```
mobile/lib/shared/background/live_background.dart
mobile/lib/shared/background/live_background_painter.dart
mobile/lib/shared/background/live_background_tokens.dart
mobile/lib/shared/background/live_background_settings.dart
mobile/lib/shared/background/power_save.dart
mobile/test/live_background_test.dart
docs/background_previews/standard_light.png
docs/background_previews/standard_dark.png
docs/background_previews/calm_light.png
docs/background_previews/immersive_dark.png
docs/background_previews/home_before.png
docs/background_previews/home_after.png
docs/background_previews/home_tap_1.png
docs/background_previews/home_tap_3.png
docs/background_previews/home_tap_8.png
docs/background_previews/README.md
LIVE_BACKGROUND.md
```

## Files changed

Core:

```
mobile/lib/main.dart                         edge-to-edge, router builder + host
mobile/lib/core/navigation/app_router.dart   LiveBackgroundRouteObserver
mobile/lib/core/theme/app_theme.dart         transparent scaffold background
mobile/lib/shared/widgets/shared_widgets.dart translucent calm app bar + 85% blurred bottom nav
mobile/android/app/src/main/kotlin/com/naik/naik_mobile/MainActivity.kt
                                             battery saver MethodChannel
mobile/lib/features/parent/presentation/parent_zone_screen.dart
                                             Animated background switch
```

Transparent scaffold/app-bar sweep (41 screens/widgets):

```
features/auth/presentation/{auth_guard,login_screen,signup_screen}.dart
features/author_profile/presentation/author_profile_screen.dart
features/books/presentation/books_screen.dart
features/discovery/presentation/{book_detail_screen,category_browse_screen,discovery_screen,search_results_screen}.dart
features/favorites/presentation/favorites_screen.dart
features/habits/presentation/habits_screen.dart
features/history/presentation/history_screen.dart
features/media/presentation/video_player_screen.dart
features/messaging/presentation/{chat_room_screen,conversations_list_screen}.dart
features/music/presentation/{music_screen,music_player_screen}.dart
features/my_captain/presentation/my_captain_screen.dart
features/my_doctor/presentation/my_doctor_screen.dart
features/notifications/presentation/notifications_screen.dart
features/offline/presentation/download_manager_screen.dart
features/parent/presentation/{national_id_browser_screen,national_id_consent_screen,parent_identity_screen,parent_pin_screen,parent_zone_screen}.dart
features/profile/presentation/{devices_screen,edit_profile_screen,profile_screen}.dart
features/reviews/presentation/{reviews_screen,write_review_screen}.dart
features/storytelling/presentation/storytelling_screen.dart
features/subscription/presentation/{checkout_webview_screen,payment_failure_screen,payment_history_screen,payment_pending_screen,payment_screen,payment_success_screen,paywall_screen,plans_screen}.dart
shared/widgets/menu_all_screen.dart
```

Unused `calm_tokens.dart` imports were removed from files that only used the surface
colour for their scaffold.

## Notes / limits

- Audio player and PDF reader keep their intentional dark/solid reading surfaces; the
  immersive background is visible around them where the surface is transparent and is
  static, as allowed by the brief.
- The emulator cannot provide real screenshots of the Flutter surface, so golden
  previews are included instead.
