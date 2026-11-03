# Bariisaa TV — Feature Fix Report (Phase 6)

**Date:** 2026-11-03

---

## Change made: "For You" now works for guests

**Problem:** `DiscoveryCubit.loadCategories()` called
`getRecommendations()` → `GET /recommendations`, which is **authenticated**.
For guest users (the app's default auth-free experience) this returns 401, the
cubit's `guard()` swallowed it to `[]`, and the "For You" shelf stayed empty.

**Fix:**
- `DiscoveryRepository.getForYou()` added: uses personalized `/recommendations`
  when signed in, otherwise (and as a fallback) the public
  `/recommendations/fallback` (featured + popular). Never throws.
- `DiscoveryCubit.loadCategories()` now calls `getForYou(limit: 8)`.

Verified the backend `getFallbackRecommendations` returns a flat `Book[]`
including `authors`, `categories`, `audioFiles`, `pdfFiles` — the exact shape
`BookModel.fromJson` expects, so the ebook/audiobook split and hero shelf
populate correctly.

## Remaining features (assessed, no defect found)
- **Books / Favorites / History / Profile / Notifications / Reviews / Author
  profiles / Messaging** — reviewed in the audit; no verified functional
  defects beyond the issues already fixed in Phases 2–5.
- **Storytelling / Music / My Doctor / My Captain / Habits** — consume raw
  `Map`s (safe casts). Typed-model conversion is queued (see
  `DATA_LAYER_REPORT.md`); no functional change this phase.

## Verification
| Command | Result |
|---|---|
| `flutter analyze` | 66 issues (0 errors) |
| `flutter test` | 36/36 passed |

## Notes
- A unit test for `getForYou` requires mocking `ApiClient`/`SecureStorageService`;
  deferred to the testing phase.
- My Doctor / My Captain present educational/health content; no medical claims
  are made by the app (content only).
