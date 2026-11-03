# Bariisaa TV — Media Features Report (Phase 5)

**Date:** 2026-11-03

---

## Change made: real byte-based download progress (MOB-006)

**Problem:** `OfflineRepository` only wrote `downloadedBytes` to the manifest as
`0` (start) or `fileSizeBytes` (complete), so `DownloadItemModel.progress`
(`downloadedBytes / totalBytes`) was always 0% or 100% — the Download Manager
could not show intermediate progress.

**Fix:** `lib/features/offline/data/offline_repository.dart`
- Added `_persistProgress(bookId, type, received, total)` that surgically
  updates only `downloadedBytes`/`totalBytes` in the manifest (preserving
  `title`/`coverUrl`/`localPath`), throttled to ~500ms and best-effort.
- Wired it into `startDownload` and `resumeDownload` via `onReceiveProgress`,
  so real received bytes (and the true `total` when known) are persisted during
  the download.

The in-memory live progress (via the existing `onProgress` callback) is
unchanged; this fixes the persisted state shown when the list is re-loaded.

## Audio player / PDF reader (verified, no change needed)
- `AudioPlayerCubit` disposes the `just_audio` player, cancels its three
  stream subscriptions, and both timers, guarded by a `_closed` flag — no leak
  or stale-handle issue found.
- `EbookReaderScreen` already has PDF failure → text-preview fallback + retry,
  and desktop platforms fall back to a text preview (pdfium only ships for
  mobile).

## Tests added
`test/download_item_test.dart` — 4 tests for `DownloadItemModel` progress getters,
status getters, and `toJson`/`fromJson` round-trip.

## Verification
| Command | Result |
|---|---|
| `flutter analyze` | 66 issues (0 errors) |
| `flutter test` | 36/36 passed (4 new) |

## Not verifiable in this environment
- Background/lock-screen playback (`audio_service`) and real on-device PDF
  rendering require a physical device; noted for device testing.
