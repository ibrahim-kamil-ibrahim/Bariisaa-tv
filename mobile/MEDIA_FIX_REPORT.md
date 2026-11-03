# Bariisaa TV — Media URL Fix Report (Phase 2)

**Date:** 2026-11-03

---

## Root cause

Media assets (audio, PDF, cover images, music, video) are stored by the backend
with a `fileUrl` built from `APP_URL`, which defaults to
`http://localhost:3000` and is **not** overridden in production. The mobile app
resolved these inconsistently:

| Consumer | Before | After |
|---|---|---|
| Cover images / avatars | `AppConstants.resolveUrl()` (only `localhost:3000`/`127.0.0.1:3000`) | delegates to `resolveMediaUrl()` |
| Audio playback | `_normalizeUrl()` — **debug-only** rewrite | `resolveMediaUrl()` |
| PDF streaming | `_normalizeUrl()` — **debug-only** rewrite | `resolveMediaUrl()` |
| PDF download | raw `fileUrl` | `resolveMediaUrl()` |
| Offline audio/PDF download | raw `fileUrl` | `resolveMediaUrl()` |
| Audio download (audio_player repo) | raw `fileUrl` | `resolveMediaUrl()` |
| Video stream/download | `resolveUrl()` / raw | `resolveMediaUrl()` |
| Music PDF | `resolveUrl()` (already) | unchanged (now delegates) |
| Story video | `resolveUrl()` (already) | unchanged (now delegates) |

This meant that in **release builds**, audio/PDF/offline media resolved to
`http://localhost:3000/...` — unreachable from any device — producing the
observed `Connection refused` errors. The `47xxx` values in those logs are
**ephemeral source ports**, not a code defect; the failing destination was
`localhost:3000` / `10.0.2.2:3000`.

---

## Changes made

### 1. Centralized resolver — `lib/core/constants/app_constants.dart`
Added:
- `resolveMediaUrl(String? url, {String? baseUrl})` — the single canonical resolver.
- `_mediaBaseUrl` — API origin with `/api/v1`/`/api` prefix removed.
- `_isLoopbackHost()` — detects `localhost`/`127.0.0.1`/`10.0.2.2`/`0.0.0.0`/`::1`.

Behavior:
- `null`/empty → passthrough.
- external absolute URLs (`https://cdn…`, `https://example.com…`) → passthrough (never rewritten).
- loopback URLs (any port) → rewritten to the platform media origin, preserving path/query/fragment.
- relative paths (`/uploads/…`, `uploads/…`) → prefixed with the media origin.
- `--dart-define=API_URL=…` respected via `apiBaseUrl`.

`resolveUrl()` now delegates to `resolveMediaUrl()` (back-compat for existing image callers).

### 2. Consumers updated
| File | Change |
|---|---|
| `lib/features/audio_player/presentation/audio_player_cubit.dart` | audio source uses `resolveMediaUrl`; removed duplicate `_normalizeUrl` |
| `lib/features/ebook_reader/presentation/ebook_reader_screen.dart` | `_normalizeUrl` now delegates to `resolveMediaUrl` |
| `lib/features/ebook_reader/data/ebook_reader_repository.dart` | `downloadPdf` resolves URL before download |
| `lib/features/offline/data/offline_repository.dart` | `startDownload`/`resumeDownload` resolve URL |
| `lib/features/audio_player/data/audio_player_repository.dart` | `downloadAudioFile` resolves URL |
| `lib/features/media/data/media_repository.dart` | `downloadVideo` resolves URL |
| `lib/features/media/presentation/video_player_screen.dart` | stream URL resolved before `networkUrl` |

### 3. Tests added — `test/url_resolver_test.dart`
14 unit tests covering null/empty, external passthrough, all loopback forms,
query/fragment preservation, relative-path prefixing, and encoded characters.

---

## Verification

| Command | Result |
|---|---|
| `flutter analyze` | 66 issues (0 errors, 0 new warnings) |
| `flutter test` | 16/16 passed (14 new resolver tests) |

---

## Backend / deployment requirements (NOT auto-applied)

The mobile resolver alone is insufficient in production. Two server-side items
are required and are **documented for a separate, manual deployment step**:

1. **Set `APP_URL`** to `https://bariisaa-tv.skoolific.com` in the production
   `docker-compose.yml` for `bariisaa-api` (currently absent → defaults to
   `http://localhost:3000`). If using Cloudflare R2, also set `R2_PUBLIC_URL`.

2. **Proxy `/uploads/` to the backend.** The current nginx config routes only
   `/api/` and `/health` to the backend; `/uploads/...` falls through to the
   admin SPA. Add (after `location /api/`):
   ```nginx
   location /uploads/ {
       proxy_pass http://127.0.0.1:4000;
       proxy_set_header Host $host;
   }
   ```

**These require production access and were intentionally not modified.**
No live VPS files, containers, or services were changed.

---

## Remaining risks / notes
- If S3/R2 storage is later enabled with **bare keys** (not full URLs) as
  `fileUrl`, `resolveMediaUrl` would treat them as relative paths and prefix the
  backend origin incorrectly. The backend's media proxy
  (`bookMediaProxy.controller.ts`) should return full signed URLs in that case.
- `https://example.com/...` seed/test URLs still pass through unchanged (they
  are placeholder data, not a resolvable defect).
