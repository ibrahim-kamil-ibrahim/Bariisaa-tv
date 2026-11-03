# Bariisaa TV — Mobile App Codebase Audit

**Scope:** `mobile/` (Flutter client for Bariisaa TV — children's audio-book/e-book platform)
**Date:** 2026-11-03
**Mode:** Read-only. No source files were modified.

---

## A. Executive Summary

The mobile app **compiles cleanly** (`flutter analyze`: 66 issues, all `info`/`warning`, **zero errors**; `flutter test`: 2/2 pass) and its architecture is reasonable (feature-first, Cubit + get_it + GoRouter + Dio). However, there is a **production-breaking defect in media URL resolution**: audio, PDF, and offline downloads resolve their URLs differently from cover images, and the backend serves media at `http://localhost:3000/...`, which no real device can reach.

**Most important findings:**
1. **CRITICAL** — Media URLs (audio/PDF) are only rewritten in **debug** mode; in release builds they stay `http://localhost:3000/...` and fail on devices ("Connection refused").
2. **CRITICAL** — Offline downloads and PDF downloads use the **raw** `fileUrl` with **no** resolution at all.
3. **CRITICAL (backend root cause)** — `APP_URL` is not set in production, so the backend stores/returns `http://localhost:3000/uploads/...`.
4. **HIGH** — Three different, inconsistent URL-resolution strategies coexist (`resolveUrl`, `_normalizeUrl`, and raw).
5. **MEDIUM** — Download progress getters do not reflect real byte progress.
6. **MEDIUM** — Testing is minimal (2 tests) with no unit/widget coverage of critical flows.

---

## B. Project Inventory

| Item | Value |
|---|---|
| `lib/` Dart files | 129 |
| `test/` Dart files | 2 |
| Platform folders | `android/`, `ios/`, `web/`, `windows/` |
| Package | `naik_mobile` v1.0.0+1 |
| Dart SDK constraint | `^3.11.5` |
| Vendored dependency | `third_party/media_kit` (custom hot-restart crash fix) |

**Files inspected in depth:** `main.dart`, `pubspec.yaml`, `analysis_options.yaml`, `lib/core/**` (constants, di, navigation, network, storage, security, theme), `lib/shared/**` (models, widgets, styles, animations), and feature data/cubit/screen files for auth, discovery, books, audio_player, ebook_reader, storytelling, music, offline, subscription, media.

**Excluded from exhaustive review:** `.dart_tool/`, `build/`, `.git/`, generated plugin registrants, `third_party/media_kit` (except to confirm the vendored override).

**Limitations:** A fully exhaustive line-by-line review of all 129 files was not completed; findings below are verified against the actual code read. Items I could not fully verify are marked `UNCONFIRMED`.

---

## C. Critical Issues

### MOB-001 — Audio/PDF media URLs broken in release builds
- **Severity:** Critical
- **Category:** API / Audio / Data
- **File:** `lib/features/audio_player/presentation/audio_player_cubit.dart:81-89`, `lib/features/ebook_reader/presentation/ebook_reader_screen.dart:219-227`
- **Evidence:**
  ```dart
  String _normalizeUrl(String url) {
    if (!kIsWeb && !kReleaseMode && (defaultTargetPlatform == TargetPlatform.android || ...)) {
      return url.replaceFirst('://localhost:', '://10.0.2.2:');
    }
    return url;   // release: returns URL UNCHANGED
  }
  ```
- **Problem:** The only place audio/PDF URLs get rewritten from `localhost` to a reachable host is gated behind `!kReleaseMode`. In a release build the URL is returned unchanged.
- **Impact:** In production, `audioFile.fileUrl` and `pdfFile.fileUrl` are `http://localhost:3000/uploads/...` (see MOB-002), so audio playback and PDF loading fail on every real device with `Connection refused` (device tries to reach its own `localhost`).
- **Root Cause:** URL resolution was built for the emulator dev loop, not for release. Release never had a working media URL path.
- **Recommended Fix:** Resolve media URLs with the same `AppConstants.resolveUrl()` used for cover images (rewrites `localhost:3000` → production base), or better, make the backend return absolute public URLs. Apply to audio, PDF, video, and downloads consistently.
- **Verification:** In a release build on a device, open any book with audio/PDF and confirm it plays; log the final resolved URL.

### MOB-002 — Backend serves media URLs at `http://localhost:3000` (root cause)
- **Severity:** Critical
- **Category:** API (backend)
- **File:** `backend/src/utils/localUpload.ts:26`, `backend/src/config/environment.ts:36`
- **Evidence:** `return \`${env.APP_URL}/${relativePath}\`;` where `APP_URL` defaults to `http://localhost:3000` and is **not** overridden in `docker-compose.yml`.
- **Impact:** Every uploaded file (audio, PDF, covers, music, story media) is persisted with a `localhost:3000` URL that no device can reach.
- **Recommended Fix:** Set `APP_URL=https://bariisaa-tv.skoolific.com` (and `R2_PUBLIC_URL` if using R2) in the production compose environment.

### MOB-003 — `_normalizeUrl` string replace is fragile
- **Severity:** High
- **Category:** API / Audio
- **File:** `lib/features/audio_player/presentation/audio_player_cubit.dart:86`, `lib/features/ebook_reader/presentation/ebook_reader_screen.dart:224`
- **Evidence:** `url.replaceFirst('://localhost:', '://10.0.2.2:')`
- **Problem:**
  1. `10.0.2.2` only works on the **emulator**; a physical device cannot reach it.
  2. Only matches `localhost:` **with** a port — a URL like `http://localhost/uploads/x` (no port) is not rewritten.
  3. Does not handle `127.0.0.1`.
- **Impact:** Even in debug on a physical device, media fails; port-less localhost URLs slip through.
- **Recommended Fix:** Centralize URL resolution in one function that uses `AppConstants.apiBaseUrl` (or `resolveUrl`) and accounts for physical devices.

---

## D. High-Priority Issues

### MOB-004 — Three inconsistent URL-resolution strategies
- **Severity:** High
- **Category:** Architecture / API
- **Files:** `app_constants.dart:30` (`resolveUrl`), `audio_player_cubit.dart:81` + `ebook_reader_screen.dart:219` (`_normalizeUrl`), `offline_repository.dart:119/195` + `ebook_reader_repository.dart:25` (raw `fileUrl`)
- **Evidence:** Cover images use `resolveUrl`; audio/PDF streaming use `_normalizeUrl`; PDF download + offline downloads use the raw URL with no resolution.
- **Impact:** The same media URL is treated three different ways, so different features break at different times and in different environments.
- **Recommended Fix:** Single `resolveMediaUrl(String)` helper applied uniformly.

### MOB-005 — Offline downloads & PDF download use raw URLs
- **Severity:** High
- **Category:** Offline / API
- **File:** `lib/features/offline/data/offline_repository.dart:119,195` (`_apiClient.dio.download(fileUrl, ...)`), `lib/features/ebook_reader/data/ebook_reader_repository.dart:25`
- **Evidence:** `fileUrl` is passed straight to `dio.download` with no normalization.
- **Impact:** Offline audio/PDF downloads and the ebook reader's local PDF download fail in production (`localhost:3000`).
- **Recommended Fix:** Resolve `fileUrl` before download.

### MOB-006 — Download progress is not real progress
- **Severity:** High
- **Category:** Offline / Data
- **File:** `lib/features/offline/data/offline_repository.dart:119-140`, `lib/shared/models/models.dart:694`
- **Evidence:** `onReceiveProgress` updates the callback, but the persisted `DownloadItemModel.downloadedBytes` is only ever `0` (start) or `fileSizeBytes` (complete). `progress => downloadedBytes / totalBytes` is therefore always 0 or 1.
- **Impact:** The Download Manager UI cannot show accurate progress; paused/resumed items show no granular progress.
- **Recommended Fix:** Persist `downloadedBytes` from `onReceiveProgress` (throttled) to the manifest.

### MOB-007 — "For You" is not the recommendations engine
- **Severity:** High (functional gap)
- **Category:** Feature
- **File:** `lib/features/discovery/data/discovery_repository.dart:102-130` (`getRecommendations`/`getFallbackBooks` exist but are unused), `discovery_cubit.dart`
- **Evidence:** The repository defines `/recommendations` and `/recommendations/fallback`, but the discovery cubit's hero/"For You" shelf is built from `/books` (latest), not the engine.
- **Impact:** Personalized "For You" is not actually personalized.
- **Recommended Fix:** Wire `getRecommendations`/`getFallbackBooks` into the discovery load (with guest fallback).

---

## E. Medium-Priority Issues

### MOB-008 — `OfflineRepository` pulls ApiClient from get_it in field initializer
- **File:** `lib/features/offline/data/offline_repository.dart:11`
- **Evidence:** `final ApiClient _apiClient = getIt<ApiClient>();` while DI registers `OfflineRepository()` with no args.
- **Problem:** Hidden dependency on DI registration order; harder to test; inconsistent with every other repository that receives `ApiClient` via constructor.
- **Impact:** Maintainability/testing risk; no runtime failure while DI order holds.
- **Recommended Fix:** Inject `ApiClient` via constructor like the other repositories.

### MOB-009 — Bare cast in `getSavedProgress`
- **File:** `lib/features/ebook_reader/data/ebook_reader_repository.dart:70`
- **Evidence:** `return match as Map<String, dynamic>?;`
- **Problem:** If a list element is not a `Map`, this throws a `TypeError`, which is **not** caught by the surrounding `on DioException`.
- **Impact:** Unhandled error in an edge case could crash the reader flow.
- **Recommended Fix:** `return match is Map<String, dynamic> ? match : null;`

### MOB-010 — Non-atomic manifest write on Windows
- **File:** `lib/features/offline/data/offline_repository.dart:37-43`
- **Evidence:** `tempFile.rename(jsonFile.path)` — `File.rename` to an existing path fails on Windows (falls back to a plain write).
- **Impact:** On Windows desktop the "atomic" guarantee is lost; corruption risk if interrupted.
- **Recommended Fix:** Use `rename` only when target is absent, else delete-then-rename, or use a package that handles atomic replace.

### MOB-011 — Untyped `Map`/`List` for Story/Music/HealthTip/Achievement/Habit
- **Files:** `music`, `storytelling`, `my_doctor`, `my_captain`, `habits` repositories/cubits
- **Evidence:** e.g. `discovery_repository.dart:166-205` returns `List<Map<String, dynamic>>`; screens index with `['name']`, `['coverUrl']`, etc.
- **Problem:** No compile-time safety; a missing/null field surfaces as a runtime cast error.
- **Impact:** Fragile parsing, inconsistent with typed `BookModel`/`CategoryModel`.
- **Recommended Fix:** Add typed models (Story, MusicTrack, HealthTip, Achievement, Habit) over time.

### MOB-012 — Static-analysis debt (66 issues)
- **Category:** Code quality
- **Evidence:** `flutter analyze` → 66 issues. ~15 `unused_import` warnings (`go_router`, `app_router`, `app_background` across many screens); the rest are `curly_braces_in_flow_control_structures`, `use_null_aware_elements`, `no_leading_underscores_for_local_identifiers`, `use_key_in_widget_constructors`, `use_super_parameters`, `unnecessary_underscores`.
- **Impact:** None functional; signals drift from lints.
- **Recommended Fix:** Remove unused imports; enable `curly_braces_in_flow_control_structures` enforcement.

### MOB-013 — Minimal test coverage
- **Category:** Testing
- **Evidence:** `test/` contains 2 files; `flutter test` runs 2 tests (both design/preview smoke tests). No unit tests for `ApiClient`, cubits, models, or repositories.
- **Impact:** Critical flows (auth, refresh, media URLs, downloads) are untested.
- **Recommended Fix:** Add unit tests for `ApiClient` interceptors, `BookModel.fromJson`, cubits; widget tests for key screens.

---

## F. Low-Priority Issues

### MOB-014 — Firebase API keys present in source
- **File:** `lib/firebase_options.dart:29,39,47`
- **Note:** Firebase Web API keys are **public by design** (not secrets); they are constrained by Firebase security rules. No action strictly required, but enable Firebase App Check / restrict the API key if not already.

### MOB-015 — Cleartext traffic limited to loopback
- **File:** `android/app/src/main/res/xml/network_security_config.xml:8-12`
- **Note:** Cleartext is allowed only for `10.0.2.2`, `localhost`, `127.0.0.1`. This is correct for dev, but means any `http://` media URL from another host is blocked on Android 9+. Reinforces MOB-001/002.

### MOB-016 — 94 packages have newer versions
- **Evidence:** `flutter pub deps` output; `media_kit` is a vendored override (1.2.6). Major-update drift (e.g. `go_router` 14→18, `bloc` 8→9, `pdfrx` 2.4→2.11).
- **Impact:** Informational; no action required for this audit.

---

## G. Feature-by-Feature Results

| # | Feature | Status | Key findings |
|---|---|---|---|
| 1 | Splash | OK | Lightweight first-frame splash; heavy startup deferred; Firebase init best-effort |
| 2 | Authentication | Mostly OK | Guest + email/phone/username login; refresh rotation handled; `restoreSession` falls back to cache on offline |
| 3 | Discovery | Partial | Hero/"For You" not wired to recommendations (MOB-007); dev-mode gating returns `[]` when flag set |
| 4 | Books | Partial | Category filter sends `category=<id>` (backend matches id now); trending/new-releases work |
| 5 | Audio Player | **Broken in release** | `_normalizeUrl` debug-only (MOB-001/003) |
| 6 | E-book Reader | **Broken in release** | PDF stream (`_normalizeUrl`) and download (`downloadPdf`) both use raw/debug-only URLs (MOB-001/005); desktop falls back to text preview |
| 7 | Favorites | OK | Auth-gated toggle |
| 8 | History | OK | Reading/listening tabs |
| 9 | Profile | OK | Edit, devices |
| 10 | Notifications | OK | Unread count |
| 11 | Subscription | Partial | Plans/paywall/payment/history; client-side `isLocked`/`isActive` must not be trusted for entitlement (backend enforcement required) |
| 12 | Offline | **Broken in release** | Raw URL downloads (MOB-005); progress not granular (MOB-006) |
| 13 | Reviews | OK | List + write (auth/subscription-gated) |
| 14 | Author Profile | OK | Books by author |
| 15 | Storytelling | Partial | Raw maps; video via `resolveUrl`; category chips rely on missing `/storytelling/categories` endpoint |
| 16 | Music | Partial | Raw maps; music player; genre chips rely on missing `/music/genres` endpoint |
| 17 | My Doctor | Partial | Raw maps; backend filters `available:true` |
| 18 | My Captain | Partial | Raw maps; `/my-captain/profile` endpoint added in `9eab7f0` |
| 19 | Habits | Partial | Raw maps; guest vs authed stats paths |
| 20 | Messaging | OK | Conversations + chat |
| 21 | Media/Video | Partial | Video via `resolveUrl` (works); story video has an insecure-URL guard |
| 22 | Screen Theme | OK | Per-screen admin theme with fallback |

---

## H. API and Backend Compatibility

- **Base URL selection** (`app_constants.dart:20-26`) is correct: prod `https://bariisaa-tv.skoolific.com/api/v1`, dev `10.0.2.2:3000`/`localhost:3000`, plus `--dart-define=API_URL` override.
- **Auth header logic** (`api_client.dart`) is well-structured: public auth paths skip the token; `_noRefreshPaths` prevents refresh loops; single-flight refresh via a queue.
- **Endpoint mismatches (mobile→backend)** previously reported are largely resolved in `9eab7f0`: `/my-captain/profile`, `/music/genres`, `/storytelling/categories` were added backend-side.
- **Media URL contract is the outstanding break** (MOB-001/002): the backend returns `localhost:3000` URLs and the client only fixes them for images in release.
- **"Connection refused → 10.0.2.2:47xxx"** — `UNCONFIRMED` as a distinct code defect. No hardcoded `47xxx` port exists anywhere (searched; only SHA-256 hashes in `pubspec.lock` and `INT_MAX` constants matched). These are almost certainly **ephemeral source ports** in the OS connection log, with the real destination being `10.0.2.2:3000`/`localhost:3000` (which is refused because nothing listens on the device). The root cause to fix is MOB-001/002/003.

---

## I. Platform Compatibility

- **Android:** configured (min/target SDK present); cleartext restricted to loopback (`network_security_config.xml`). Debug networking to `10.0.2.2` works on emulator only.
- **iOS:** project present; `pdfrx` uses `pdfium` (mobile only).
- **Web:** `firebase_options.dart` web config present; PDF/desktop audio have fallbacks (`_isPdfSupported` excludes web).
- **Windows:** folder + `media_kit_libs_windows_audio` present; PDF engine explicitly unsupported (text preview fallback); atomic rename caveat (MOB-010).
- **No `macos/`/`linux/`** folders, yet `pubspec` depends on `file_selector_*` and `flutter_secure_storage_*` for those platforms — support is incidental, not validated.

---

## J. Testing Results

| Command | Result |
|---|---|
| `flutter analyze` | **66 issues** (0 errors, 15 warnings, 51 info) in 212.8s |
| `flutter test` | **2/2 passed** |
| `flutter pub deps` | 94 packages with newer (incompatible) versions; `media_kit` vendored override active |
| `flutter doctor -v` | Not run (Flutter not on PATH in the audit shell) |

---

## K. Recommended Fix Roadmap

1. **Immediate critical fixes**
   - Set `APP_URL` (and `R2_PUBLIC_URL`) in production `docker-compose.yml` (backend).
   - Replace `_normalizeUrl` with a single `resolveMediaUrl()` that always maps `localhost:3000`/`127.0.0.1:3000` to the platform base, applied to audio, PDF, video, and downloads.
2. **API and authentication fixes**
   - Wire `/recommendations` into "For You" (with guest fallback).
   - Ensure entitlement checks for premium content are enforced server-side (not client `isLocked`).
3. **Feature functionality fixes**
   - Persist real download progress bytes.
   - Fix `getSavedProgress` cast.
4. **Performance / maintenance**
   - Inject `ApiClient` into `OfflineRepository`; remove unused imports; enable stricter lints.
5. **UI/UX**
   - Verify text scaling/overflow for Oromo/Amharic at large font sizes; add accessibility labels.
6. **Testing / release prep**
   - Add unit/widget tests for `ApiClient`, models, and cubits; add an integration smoke test for login + media playback.

---

## L. Final Verdict

**Not ready for production.**

The app builds and its architecture is sound, but **audio, PDF, and offline media are broken in release builds** because media URLs are `http://localhost:3000/...` and are only corrected for cover images. This must be fixed (MOB-001/002/003/005) before any release. After those fixes, the app would be **ready for internal testing** (recommendation: add test coverage and confirm subscription entitlements server-side before full production).

---

## Top 10 Most Important Problems

1. MOB-002 — Backend `APP_URL` unset → `localhost:3000` media URLs.
2. MOB-001 — Audio/PDF URLs only rewritten in debug.
3. MOB-005 — Offline/PDF downloads use raw URLs (no resolution).
4. MOB-003 — `_normalizeUrl` breaks on physical devices / port-less URLs.
5. MOB-004 — Three inconsistent URL-resolution strategies.
6. MOB-006 — Download progress getters are not real progress.
7. MOB-007 — "For You" not using the recommendations engine.
8. MOB-013 — Only 2 tests; critical flows untested.
9. MOB-011 — Untyped `Map` parsing for 5 content types.
10. MOB-012 — 66 static-analysis issues (15 unused imports).

---

*This is a read-only audit. No files were modified. Ask before applying any fix.*
