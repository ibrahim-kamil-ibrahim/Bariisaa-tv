# Bariisaa TV — Mobile Implementation Plan

**Date:** 2026-11-03
**Baseline:** `flutter analyze` = 66 issues (0 errors) · `flutter test` = 2/2 pass
**Git:** clean except untracked `deploy/` and `mobile/AUDIT_REPORT.md`

---

## Revalidated findings (Phase 1)

| # | Issue (audit ID) | Severity | Verified? | Action |
|---|---|---|---|---|
| 1 | Media URLs broken in release (MOB-001/002/003/005) | Critical | ✅ confirmed | Phase 2 |
| 2 | `resolveUrl` hardcodes `:3000`, no relative/loopback-any-port handling | High | ✅ confirmed | Phase 2 |
| 3 | `_normalizeUrl` debug-only + naive `replaceFirst` | High | ✅ confirmed | Phase 2 |
| 4 | Offline/PDF downloads use raw `fileUrl` | High | ✅ confirmed | Phase 2 |
| 5 | Download progress not byte-accurate (MOB-006) | High | ✅ confirmed | Phase 5 |
| 6 | "For You" not wired to `/recommendations` | High | ✅ confirmed (endpoint exists) | Phase 6 |
| 7 | Bare cast in `getSavedProgress` (MOB-009) | Medium | ✅ confirmed | Phase 4 |
| 8 | `OfflineRepository` pulls getIt in field init (MOB-008) | Medium | ✅ confirmed | Phase 4 |
| 9 | Untyped Map/List for 5 content types (MOB-011) | Medium | ✅ confirmed | Phase 4 |
| 10 | 66 analyzer issues (15 unused imports) (MOB-012) | Low | ✅ confirmed | Phase 9 |
| 11 | Only 2 tests (MOB-013) | High | ✅ confirmed | Phase 9 |
| 12 | Backend `APP_URL` unset → `localhost:3000` URLs | Critical (backend) | ✅ confirmed | Documented (no auto-deploy) |
| 13 | nginx `/uploads/` not proxied to backend | Critical (deploy) | ✅ confirmed | Documented (no auto-deploy) |

---

## Prioritized checklist

**PHASE 2 — Critical media URL fixes** ✅ DONE (commit `9eab7f0`→ media commit)
- [x] Add `AppConstants.resolveMediaUrl()` (canonical resolver).
- [x] Make `resolveUrl()` delegate to `resolveMediaUrl()`.
- [x] Apply resolver to: audio cubit, ebook reader screen, ebook `downloadPdf`, offline `startDownload`/`resumeDownload`, story detail video, audio download, video stream/download.
- [x] Remove `_normalizeUrl` duplicates.
- [x] Add unit tests for the resolver (14 tests).
- [x] Document backend/deploy requirements (APP_URL + nginx `/uploads` route).

**PHASE 3 — API & auth**
- [ ] Error-state mapping (no-internet/timeout/401/403/404/5xx/429).
- [ ] Verify refresh single-flight + rotation + guest access (already sound; add tests).

**PHASE 4 — Models & data layer**
- [ ] Fix `getSavedProgress` cast.
- [ ] Inject `ApiClient` into `OfflineRepository`.
- [ ] Add typed models (Story, MusicTrack, HealthTip, Achievement, Habit) — staged.

**PHASE 5 — Audio / ebook / offline**
- [ ] Real byte-based download progress.
- [ ] Audio/ebook lifecycle + disposal verification.

**PHASE 6 — Remaining features**
- [ ] Wire `/recommendations` into "For You".

**PHASE 7 — UI/UX & localization** — overflow + accessibility passes.

**PHASE 8 — Security & performance** — log hygiene, rebuild audits.

**PHASE 9 — Testing & release** — expand tests, `flutter analyze`/`test`, Android build.

---

## Checkpoint strategy
- Commit each phase separately.
- Run `flutter analyze` + `flutter test` after each phase.
- No production deploy, no VPS edits, no dependency upgrades.
