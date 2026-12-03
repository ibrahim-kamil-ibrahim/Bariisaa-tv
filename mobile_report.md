# Bariisaa TV — Mobile App Size & Project Analysis

**Folder analyzed:** `C:\Users\Administrator\Desktop\naik\mobile`
**Generated:** (read-only analysis — no files were modified)

---

## 1. Total Size & Largest Folders/Files

### Total size

| Metric | Value |
|---|---|
| **Total folder size** | **4,343.98 MB (4.24 GB)** |
| Real source + assets | ~58 MB |
| Generated / re-creatable | ~4,286 MB (**98.7%**) |

### Top-level folders & files (largest first)

| Name | Size | Type | Verdict |
|---|---|---|---|
| `build/` | 3,656.70 MB (3.57 GB) | generated | ❌ deletable |
| `.dart_tool/` | 604.78 MB | generated | ❌ deletable |
| `android/` | 32.17 MB | source + cache | mixed |
| `assets/` | 26.74 MB | source assets | keep (some dead) |
| `ios/` | 21.81 MB | source | keep |
| `lib/` | 1.03 MB | source | ✅ keep |
| `third_party/` | 0.45 MB | source (media_kit) | keep |
| `windows/` | 0.07 MB | source | keep |
| `web/` | 0.05 MB | source | keep |
| `test/` | 0.01 MB | source | keep |
| `pubspec.yaml` / `.lock` / config files | ~0.15 MB | source | keep |

### `build/` breakdown (the 3.57 GB monster)

| Subfolder | Size | What it is |
|---|---|---|
| `build/app/intermediates/` | 2,642.13 MB | Android build intermediates (merged native libs, stripped libs, symbol tables, assets) |
| `build/app/outputs/` | 720.78 MB | The actual APKs + native-debug-symbols.zip + mapping.txt |
| `build/app/generated/` | 69.51 MB | Generated code |
| `build/*.cache.dill` | 81.68 MB | Dart kernel cache |
| `build/test_cache/` | 63.47 MB | Test build cache |
| `build/jni/` | 24.19 MB | JNI intermediates |
| other plugin folders | ~50 MB | per-plugin build intermediates |

### 30 largest individual files (top offenders)

| Size | Path |
|---|---|
| 377.00 MB | `build/app/intermediates/merged_native_libs/debug/.../arm64-v8a/libflutter.so` |
| 371.93 MB | `build/app/intermediates/merged_native_libs/debug/.../x86_64/libflutter.so` |
| 332.72 MB | `build/app/intermediates/merged_native_libs/debug/.../armeabi-v7a/libflutter.so` |
| 237.13 MB | `build/.../debug/.../arm64-v8a/libVkLayer_khronos_validation.so` (Vulkan validation layer) |
| 232.98 MB | `build/app/outputs/apk/debug/app-debug.apk` |
| 232.98 MB | `build/app/outputs/flutter-apk/app-debug.apk` (duplicate) |
| 158.31 MB | `build/.../merged_native_libs/release/.../x86_64/libflutter.so` |
| 157.51 MB | `build/.../merged_native_libs/release/.../arm64-v8a/libflutter.so` |
| 144.57 MB | `build/.../merged_native_libs/release/.../armeabi-v7a/libflutter.so` |
| 86.83 MB | `build/app/outputs/apk/release/app-release.apk` |
| 86.83 MB | `build/app/outputs/flutter-apk/app-release.apk` (duplicate) |
| 81.69 MB | `build/app/intermediates/flutter/debug/flutter_assets/kernel_blob.bin` |
| 81.69 MB | `build/app/intermediates/assets/debug/.../kernel_blob.bin` |
| 81.69 MB | `.dart_tool/flutter_build/.../app.dill` (× several) |
| 38.23 MB | `build/.../stripped_native_libs/debug/.../x86_64/libflutter.so` |
| 35.72 MB | `build/app/outputs/mapping/release/mapping.txt` |
| 29.93 MB | `build/app/outputs/native-debug-symbols/release/native-debug-symbols.zip` |
| 22.78 MB | `android/.gradle/9.1.0/executionHistory/executionHistory.bin` |

---

## 2. Top Causes of the Large Size (ranked)

| # | Cause | Size | Explanation |
|---|---|---|---|
| 1 | **`build/` Android intermediates** | ~3,650 MB | Every `flutter build apk` leaves merged/stripped native libs, symbol tables, and the full `libflutter.so` for **every ABI** (arm64-v8a, x86_64, armeabi-v7a) in both debug and release. |
| 2 | **`.dart_tool/` build cache** | ~605 MB | `flutter_build` (330 MB) + `hooks_runner` (274 MB) hold multiple `app.dill` kernel snapshots (81 MB each). |
| 3 | **Un-stripped debug `libflutter.so`** | ~1,080 MB | Debug native libs are huge (377 MB arm64 + 371 MB x86_64 + 332 MB armeabi). |
| 4 | **Duplicate APKs** | ~640 MB | `app-debug.apk` (233 MB) and `app-release.apk` (86.8 MB) each exist **twice** (`outputs/apk/` and `outputs/flutter-apk/`). |
| 5 | **`android/.gradle/` cache** | ~25 MB | Gradle execution history + caches. |
| 6 | **Dead/undeclared assets** | ~25 MB | Emoji fonts + legacy category images + splash video that are **not declared** in `pubspec.yaml` (see §4). |

---

## 3. Safe to Delete vs Must Keep

### (a) Generated / re-creatable — safe to delete (rebuilt automatically)

| Path | Size | Re-created by |
|---|---|---|
| `mobile/build/` | 3,656.70 MB | `flutter build apk` |
| `mobile/.dart_tool/` | 604.78 MB | `flutter pub get` / any `flutter` command |
| `mobile/android/.gradle/` | 24.72 MB | Gradle |
| `mobile/android/build/` | 0.13 MB | Gradle |
| `mobile/ios/Pods/` | — (not present) | `pod install` |
| `mobile/ios/build/` | — (not present) | Xcode |

**Total recoverable: ~4,286 MB (4.19 GB).**

### (b) Real source + assets — MUST keep

| Path | Size | Notes |
|---|---|---|
| `mobile/lib/` | 1.03 MB | 123 Dart files — the entire app logic |
| `mobile/assets/` | 26.74 MB | Fonts, images, video (trim the dead ones, §4) |
| `mobile/android/` (source) | ~7.3 MB | `app/src/`, `build.gradle.kts`, `google-services.json` |
| `mobile/ios/Runner/` | 21.77 MB | iOS app shell |
| `mobile/third_party/media_kit/` | 0.45 MB | vendored media_kit |
| `mobile/windows/`, `web/`, `test/` | ~0.15 MB | platform shells + tests |
| `mobile/pubspec.yaml` + config | ~0.15 MB | project config |

**Total must-keep: ~58 MB.**

---

## 4. Heavy Assets (videos, fonts, images)

### Fonts (`assets/fonts/` — 15.62 MB)

| File | Size | Declared in pubspec? | Verdict |
|---|---|---|---|
| `NotoColorEmoji.ttf` | 9.21 MB | ❌ **No** | **Dead — remove** (full color-emoji font; `NotoColorEmoji` is referenced as a `fontFamilyFallback` in `styles.dart` but never declared in `pubspec.yaml`, so it is never bundled) |
| `NotoColorEmoji.woff2` | 5.17 MB | ❌ **No** | **Dead — remove** |
| `NotoSansEthiopic.ttf` | 1.09 MB | ✅ Yes | Keep (Amharic/Oromo script) |
| `Roboto.woff2` | 0.04 MB | ❌ **No** | Dead — remove |
| `Roboto-Bold.woff2` | 0.04 MB | ❌ **No** | Dead — remove |
| `Nunito.woff2` | 0.04 MB | ✅ Yes | Keep |
| `Baloo2.woff2` | 0.03 MB | ✅ Yes | Keep |

**Dead font bytes: ~14.46 MB.**

### Images (`assets/images/` — 9.13 MB)

| File | Size | Declared in pubspec? | Verdict |
|---|---|---|---|
| `storytelling.png` | 1.69 MB | ❌ **No** | Dead/legacy — remove |
| `my_doctor.png` | 1.58 MB | ❌ **No** | Dead/legacy — remove |
| `books.png` | 1.54 MB | ❌ **No** | Dead/legacy — remove |
| `music.png` | 1.53 MB | ❌ **No** | Dead/legacy — remove |
| `my_captain.png` | 1.48 MB | ❌ **No** | Dead/legacy — remove |
| `discover.png` | 0.78 MB | ❌ **No** | Dead/legacy — remove |
| `theme_bg_fallback.png` | 0.26 MB | ✅ Yes | Keep (fallback) |
| `logo.png` | 0.16 MB | ✅ Yes | Keep |
| `app_bg.jpg` | 0.10 MB | ✅ Yes | Keep |
| `mascot_avatar.png` | 0.01 MB | ✅ Yes | Keep |
| `theme_avatar_fallback.png` | 0.01 MB | ✅ Yes | Keep |

**Dead image bytes: ~8.60 MB.** These 6 category screenshots are legacy — the app now loads per-screen backgrounds from the admin (Screen Theme feature) with a bundled `theme_bg_fallback.png`; the per-category PNGs are no longer referenced in `pubspec.yaml`.

### Video (`assets/videos/` — 1.99 MB)

| File | Size | Declared in pubspec? | Verdict |
|---|---|---|---|
| `logo_animation.mp4` | 1.99 MB | ❌ **No** | **Dead — remove** (not in `assets:` section) |

### Summary of dead assets

| Group | Recoverable |
|---|---|
| Emoji fonts (NotoColorEmoji ttf+woff2) | 14.38 MB |
| Roboto fonts | 0.08 MB |
| Legacy category images (6 PNGs) | 8.60 MB |
| Splash video | 1.99 MB |
| **Total dead assets** | **~25 MB** |

---

## 5. Dependencies (`pubspec.yaml`) — used vs dead

### Used & active

| Package | Purpose |
|---|---|
| `flutter_bloc` / `bloc` / `equatable` | State management |
| `dio` | HTTP client |
| `get_it` | DI (service locator) |
| `go_router` | Routing |
| `just_audio` / `just_audio_media_kit` / `media_kit_libs_windows_audio` | Audio playback |
| `audio_session` | Audio focus |
| `video_player` | Video playback |
| `flutter_secure_storage` | Secure storage |
| `path_provider` | File paths (downloads) |
| `firebase_core` | Firebase (FCM push) |
| `cached_network_image` | Image caching |
| `image_picker` / `image_cropper` | Avatar pick/crop |
| `intl` / `timeago` | Formatting |
| `pdfrx` | PDF reader |
| `url_launcher` | Open URLs |
| `media_kit` (override → `third_party/media_kit`) | vendored audio backend |

### Dead / unused

| Package | Why |
|---|---|
| `audio_service: ^0.18.17` | Declared, but `audio_handler.dart` (`BariisaaTvAudioHandler`) is **never registered** in `injection.dart` or `main.dart`. Background audio / lock-screen controls are non-functional. **Remove** or actually wire it up. |
| `cupertino_icons` | Minor — used only for a couple of icons; low value. |

> Note: `media_kit` is pinned to a local `third_party/` copy via `dependency_overrides` (hot-restart crash fix). Keep.

---

## 6. Project Overview

### What it is
**Bariisaa TV** — a children's audio-book & e-book platform. A Flutter mobile app (this folder) + Node/Express backend (`../backend`) + React admin panel (`../admin`).

### Architecture (mobile)

```
main.dart  →  MultiBlocProvider  →  MaterialApp.router (GoRouter)
   │
   ├── core/        constants, di (get_it), navigation, network (Dio),
   │                storage (secure storage), theme (design tokens + 3 themes)
   ├── features/    22 feature modules, each: data/ domain/ presentation/
   │                (repository → state → cubit + screen)
   └── shared/      models.dart, styles.dart, widgets/ (shared UI kit)
```

- **State management:** BLoC / Cubit (23 cubits).
- **Routing:** GoRouter (declarative), ~28 routes, auth-gated redirect for a few.
- **HTTP:** Dio with auth + refresh-token interceptors.
- **DI:** get_it.
- **API base URL:** `https://bariisaa-tv.skoolific.com/api/v1`.

### Feature modules (22)

| Module | Files | Purpose |
|---|---|---|
| discovery | 9 | Home hub, book detail, search, category browse |
| subscription | 9 | Plans, paywall, payments |
| music | 7 | Music list + dedicated player |
| storytelling | 7 | Stories + story detail |
| auth | 6 | Signup (5-step wizard), login, cubit/repo |
| profile | 6 | Profile, edit, devices |
| books | 5 | Browse + genre filter |
| messaging | 5 | Conversations + chat |
| reviews | 5 | Reviews list + write |
| audio_player | 4 | Full-screen audio player |
| author_profile | 4 | Author page |
| ebook_reader | 4 | PDF reader |
| favorites / history / habits / my_captain / my_doctor / notifications / offline | 4 each | Standard CRUD/list screens |
| media | 3 | Video player |
| screen_theme | 3 | Per-screen theming (admin-driven) |
| splash | 1 | Splash |

### Brand
Yellow + blue kids-first palette (sunny yellow `#FFC53D` bg, sky blue `#2196F3` accents, navy text). Fonts: Baloo2 (headings) + Nunito (body) + NotoSansEthiopic (Amharic/Oromo).

---

## 7. Bugs, Risks & Code Problems

Found while reading (in addition to the 48-item audit already in the project's `README.md`):

1. **Unregistered `audio_service`** — background audio is silently broken (dead dependency).
2. **Dead assets not in `pubspec.yaml`** — ~25 MB of fonts/images/video that are never bundled (§4).
3. **Raw error messages** — previously 18 cubits emitted `DioException` raw text; now mapped via `mapApiError()` (fixed this session).
4. **Pre-existing lints** — `flutter analyze` reports ~61 issues (unused `go_router`/`app_router` imports in ~9 screens, `curly_braces_in_flow_control_structures`, `use_null_aware_elements`, etc.).
5. **Debug APK bloated** — 233 MB because it bundles all 3 ABIs + Vulkan validation layer (`libVkLayer_khronos_validation.so` 237 MB) + unstripped symbols.
6. **Backend domain down** — the app points at `bariisaa-tv.skoolific.com`, which was unreachable at analysis time (separate from size, but affects testing).
7. **Unused `dev/design_preview_main.dart`** — a second `main()` entry point (dev-only, referenced by a test).
8. **`google-services.json`** — contains a real Firebase project id; ensure it's meant to be committed.

---

## 8. Recommendations to Reduce Folder & APK Size

### A. Reclaim ~4.19 GB immediately (generated files)

> ⚠️ These are **not executed** by this analysis — run them yourself.

```powershell
# 1. Remove Flutter build output (3.57 GB)
Remove-Item -Recurse -Force "C:\Users\Administrator\Desktop\naik\mobile\build"

# 2. Remove Dart tool cache (605 MB)
Remove-Item -Recurse -Force "C:\Users\Administrator\Desktop\naik\mobile\.dart_tool"

# 3. Remove Gradle cache (25 MB)
Remove-Item -Recurse -Force "C:\Users\Administrator\Desktop\naik\mobile\android\.gradle"

# 4. (optional) Rebuild dependencies cleanly afterward
#    cd C:\Users\Administrator\Desktop\naik\mobile
#    flutter pub get
```

*(`flutter clean` does steps 1–2 + plugin caches in one command — but you asked me not to run it.)*

### B. Remove dead assets (~25 MB of source)

```powershell
$assets = "C:\Users\Administrator\Desktop\naik\mobile\assets"
Remove-Item -Force "$assets\fonts\NotoColorEmoji.ttf", "$assets\fonts\NotoColorEmoji.woff2", "$assets\fonts\Roboto.woff2", "$assets\fonts\Roboto-Bold.woff2"
Remove-Item -Force "$assets\images\storytelling.png", "$assets\images\my_doctor.png", "$assets\images\books.png", "$assets\images\music.png", "$assets\images\my_captain.png", "$assets\images\discover.png"
Remove-Item -Force "$assets\videos\logo_animation.mp4"
```

### C. Reduce APK size (build flags)

The release APK is 86.8 MB because it bundles **all 3 ABIs**. Split it:

```powershell
cd C:\Users\Administrator\Desktop\naik\mobile

# Per-ABI APKs (each ~30 MB instead of one 87 MB APK)
flutter build apk --release --split-per-abi

# OR target a single ABI (smallest)
flutter build apk --release --target-platform android-arm64

# OR build an AAB (Play Store auto-splits per device)
flutter build appbundle --release
```

### D. Reduce debug-build bloat

```powershell
# Debug APK pulls in Vulkan validation layers (~237 MB). For emulator testing only,
# target one ABI:
flutter build apk --debug --target-platform android-arm64
```

### E. Fix `.gitignore` (mobile)

The `mobile/.gitignore` is missing a few generated paths (the root `.gitignore` covers them, but the mobile one is incomplete):

```powershell
Add-Content "C:\Users\Administrator\Desktop\naik\mobile\.gitignore" @"
android/.gradle/
android/app/build/
ios/Pods/
ios/build/
windows/flutter/ephemeral/
"@
```

---

## Conclusion

- **The mobile folder is 4.24 GB, but 98.7% of it (≈4.19 GB) is regenerated build output** (`build/` + `.dart_tool/` + Gradle caches).
- **The real, must-keep source is only ~58 MB** (and can drop to ~33 MB after removing ~25 MB of dead assets).
- **The APK is large** mainly because release bundles all 3 ABIs and debug bundles unstripped native libs + Vulkan validation layers — fix with `--split-per-abi` / `--target-platform`.
- **Fastest win:** run `flutter clean` (or delete `build/`, `.dart_tool/`, `android/.gradle/`) — recovers 4.19 GB with zero risk.
