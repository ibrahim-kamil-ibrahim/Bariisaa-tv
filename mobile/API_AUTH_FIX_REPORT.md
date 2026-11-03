# Bariisaa TV — API & Authentication Fix Report (Phase 3)

**Date:** 2026-11-03

---

## Findings (revalidated)

The networking and auth layers were already sound. Verified by inspection:

- **Single-flight refresh** — `ApiClient` uses an `_isRefreshing` flag plus a
  `_refreshQueue` of `Completer`s so multiple 401s trigger exactly one refresh
  (`lib/core/network/api_client.dart`). Correct.
- **Rotation persistence** — `refreshAccessToken()` writes the rotated refresh
  token *before* the access token, and `AuthRepository._saveAuthData` writes
  sequentially to avoid the Android secure-storage race. Correct.
- **Public-path handling** — `_publicAuthPaths`/`_noRefreshPaths` prevent
  sending tokens to login/signup and prevent refresh loops on auth endpoints.
- **Guest access** — public browsing is open; the GoRouter `redirect` only
  guards genuinely protected actions; `isDevMode()` is `false` in release.
- **Session restore** — `restoreSession()` falls back to a cached profile on
  offline/5xx and only clears auth data on a real 401/403.

## Change made

The one gap: error messages for non-auth feature paths (and the auth fallback
for unhandled 4xx/5xx) were inconsistent — raw `DioException` detail could
surface or fall through to a generic string.

### 1. New general error mapper — `lib/core/network/api_error.dart`
Added `ApiErrorType` + `ApiFailure` + `mapApiError()`:
- maps network / timeout / bad-certificate → friendly connectivity messages;
- maps 401/403/404/429/5xx → safe messages (preferring the server's `message`);
- maps cancel and unknown errors;
- never exposes stack traces or internal detail.

### 2. Wired into the auth error path
`AuthCubit._toMessage` now delegates its unhandled `DioException` cases
(400/404/429/5xx/badCertificate/unknown) to `mapApiError`, so a 500 now reads
"Server error…" and a 404 "Not found." instead of a generic string. The
auth-specific messages (401→invalid credentials, 409→already exists,
423→locked) are preserved.

### 3. Tests — `test/api_error_test.dart`
16 unit tests covering every `DioExceptionType` and the 401/403/404/429/5xx
status branches, server-message passthrough, non-Dio exceptions, and
`ApiFailure` passthrough.

## Verification

| Command | Result |
|---|---|
| `flutter analyze` | 66 issues (0 errors) |
| `flutter test` | 32/32 passed (16 new) |

## Remaining (Phase 9)
A dedicated mock-based test of the refresh single-flight interceptor (requires
mocking `FlutterSecureStorage`/Dio) is deferred to the testing phase.
