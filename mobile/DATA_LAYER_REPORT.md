# Bariisaa TV — Data Layer Report (Phase 4)

**Date:** 2026-11-03

---

## Changes made (safe, targeted)

### 1. Fixed unsafe cast in `getSavedProgress` (MOB-009)
- **File:** `lib/features/ebook_reader/data/ebook_reader_repository.dart`
- **Before:** `return match as Map<String, dynamic>?;` — a `TypeError` here is
  not a `DioException`, so it would escape the `on DioException` handler.
- **After:** `if (match is! Map<String, dynamic>) return null; return match;`

### 2. Injected `ApiClient` into `OfflineRepository` (MOB-008)
- **File:** `lib/features/offline/data/offline_repository.dart`, `lib/core/di/injection.dart`
- **Before:** `final ApiClient _apiClient = getIt<ApiClient>();` (hidden DI-order
  dependency, untestable).
- **After:** constructor injection `OfflineRepository(this._apiClient)`, with the
  registration updated to `OfflineRepository(getIt<ApiClient>())` and the now-unused
  `get_it` import removed.

---

## Verified backend response shapes (for the pending typed-model refactor)

Confirmed against `backend/src/modules/music/music.service.ts` and
`backend/src/modules/storytelling/storytelling.service.ts`:

**Music track** (list/featured): Prisma `MusicTrack` fields (`id`, `title`,
`artist`, `artistId`, `album`, `coverUrl`, `audioUrl`, `genre`,
`durationSeconds`, `status`, `isFeatured`, `playCount`, `trackOrder`, `pdfUrl`,
`price`, `accessTier`, `requiredPlanId`, timestamps) plus `artistAuthor:
{id, name, photoUrl}` and `isLocked: bool`. Locked tracks have
`audioUrl == null` and `pdfUrl == null`.

**Story** (list/detail): Prisma `Story` fields (`id`, `title`, `description`,
`coverUrl`, `audioUrl`, `category`, `status`, `isFeatured`, `viewCount`,
`tags`, `authorId`, `accessTier`, `requiredPlanId`, timestamps) plus
`author: {id, name, photoUrl}` and `isLocked: bool`. Locked stories have
`audioUrl == null`.

**Genres/categories** endpoints return `[{ "name": "..." }]`.

---

## Deferred (documented follow-up)

Typed models for `MusicTrack`, `Story`, `HealthTip`, `Achievement`, `Habit`
were **not** wired this phase. The existing raw-`Map` consumers already use
safe casts (`as String? ?? ''`, `as num?`), so the current code does not crash;
converting ~15 files (repositories, cubits, states, and screens — including the
inline shelves in `discovery_screen.dart`) is a mechanical but broad refactor
that risks destabilizing working screens. It is queued for a focused,
separate change using the verified field shapes above.

---

## Verification

- `flutter analyze`: 66 issues (0 errors, 0 new)
- `flutter test`: 32/32 passed
