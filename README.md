<div align="center">

# Bariisaa Tv

### Audio Book & E-Book Platform

A full-stack children's audio book and e-book platform with a **Flutter** mobile app, **Node.js/Express** backend API, and **React** admin panel. Designed for kids with a calm, kid-safe UI (neutral surfaces, ink type, one brand accent per screen), parental controls and no dark patterns. Guests can browse without an account; signing in unlocks profile sync, subscriptions and cross-device access. Subscriptions are paid in **ETB** and validated server-side.

![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart)
![Node.js](https://img.shields.io/badge/Node.js-22.x-339933?logo=node.js)
![TypeScript](https://img.shields.io/badge/TypeScript-5.6-3178C6?logo=typescript)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-4169E1?logo=postgresql)
![Prisma](https://img.shields.io/badge/Prisma-5.x-2D3748?logo=prisma)
![React](https://img.shields.io/badge/React-18-61DAFB?logo=react)

</div>

---

## Live deployment

| Surface | URL |
|---------|-----|
| Admin panel + REST API | `https://naik.bariisaatv.com` |
| API health check | `https://naik.bariisaatv.com/api/v1/health` |
| Uploaded media | `https://naik.bariisaatv.com/uploads/…` |
| ChechePay webhook | `https://naik.bariisaatv.com/api/v1/payments/webhooks/chechepay` |

Production runs on a single VPS behind Nginx: the React admin is served by an Nginx container (`127.0.0.1:4001`), the API runs in Docker (`127.0.0.1:4000`), PostgreSQL 16 and uploads are Docker volumes. See [Production deployment](#production-deployment).

---

## Screenshots

<div align="center">

| App Main Screen | Book Discovery | Audio Player |
|:---:|:---:|:---:|
| ![App Main](final.png) | ![Discovery](screen.png) | ![Audio Player](screen2.png) |

| App Running | Splash & Menu | Book Detail |
|:---:|:---:|:---:|
| ![Running](vrun.png) | ![Menu](screen_ok.png) | ![Detail](screen_final.png) |

</div>

---

### Cover Image Size Notice

**Action Required (Admin):** Book and content cover images currently uploaded are **too large** (some exceeding 2-5 MB each). This causes slow load times on hero cards and shelves, high bandwidth usage on mobile networks, and poor user experience on low-end devices.

**Recommended sizes for cover images:**

| Image Type | Recommended Size | Max File Size |
|------------|-----------------|---------------|
| Hero carousel cover | 800 x 600 px | 200 KB |
| Shelf card cover | 300 x 400 px | 150 KB |
| Thumbnail | 200 x 200 px | 50 KB |

**Admin must re-upload all cover images** at the correct sizes through the Admin Panel (`/books/:id/edit`). Use WebP format for best compression. Target **under 200 KB** per cover image.

---

## Table of Contents

- [Live deployment](#live-deployment)
- [Architecture Overview](#architecture-overview)
- [Tech Stack](#tech-stack)
- [Quick Start](#quick-start)
- [Mobile App](#mobile-app)
- [Calm design report](CALM_DESIGN_REPORT.md)
- [UI/UX guide](APP_UI_UX_GUIDE.md)
- [Live animated background](LIVE_BACKGROUND.md)
- [Parent PIN & National ID verification](PARENT_ID_VERIFICATION.md)
- [Backend API](#backend-api)
- [Payment Integration](#payment-integration)
- [Admin Panel](#admin-panel)
- [Avatar Catalog](#avatar-catalog)
- [Iconography](#iconography)
- [Project Structure](#project-structure)
- [Commands Reference](#commands-reference)
- [Environment Variables](#environment-variables)
- [Default Credentials](#default-credentials)
- [Production deployment](#production-deployment)
- [License](#license)

---

## Architecture Overview

```
+-----------------------------------------------------------+
|                    FLUTTER MOBILE APP                      |
|  +-----------+  +------------+  +----------+  +---------+ |
|  |  BLoC /   |  |  GoRouter  |  |   Dio    |  | get_it  | |
|  |  Cubit    |  |  Routing   |  |  HTTP    |  |   DI    | |
|  +-----+-----+  +------------+  +----+-----+  +---------+ |
|        |            |              |                       |
|  +-----+-----+  +--+---+  +------+----+  +---------+     |
|  |  media_   |  |Deep  |  |  secure   |  |  cache  |     |
|  |  kit      |  |Link  |  | storage   |  |  image  |     |
|  +------------+  |(app_ |  | (dev-mode |  +---------+     |
|                  |links)|  |  flag)    |                  |
|                  +------+  +-----------+                  |
+-------------------------+--------------------------------+
                          | HTTPS / REST API (public browsing + bearer auth)
                          | Public content endpoints
+---------------------------+-------------------------------+
|                  NODE.JS / EXPRESS BACKEND                 |
|  +----------+  +----------+  +----------+  +----------+   |
|  |  Helmet  |  |  Rate    |  |  Zod     |  |  multer  |   |
|  | Security |  | Limiter  |  | Validate |  |  Upload  |   |
|  +----------+  +----------+  +----------+  +----------+   |
|  +----------------------------------------------------+   |
|  |     43 backend modules + OAuth PKCE      |   |
|  |  auth|users|books|categories|authors|reviews|...   |   |
|  +------------------------+---------------------------+   |
|                           |                                 |
|  +----------+  +----------+--------+  +----------------+   |
|  | Prisma   |  |   PostgreSQL      |  |   S3 / MinIO   |   |
|  |   ORM    |  |   Database        |  |   File Storage |   |
|  | 50+ tbls |  |                   |  |                |   |
|  +----------+  +-------------------+  +----------------+   |
+---------------------------+--------------------------------+
                            |
+---------------------------+--------------------------------+
|                     REACT ADMIN PANEL                      |
|  +----------+  +----------+  +----------+  +----------+   |
|  | React 18 |  |  MUI 6   |  | Zustand  |  |TanStack |   |
|  | + TS     |  |  UI Kit  |  |  State   |  | Query   |   |
|  +----------+  +----------+  +----------+  +----------+   |
|  +----------------------------------------------------+   |
|  |   28 pages: Dashboard|Books|Users|Payments|Parent/Content|...      |   |
|  +----------------------------------------------------+   |
+------------------------------------------------------------+
                            |
             +--------------+--------------+
             |       External Services     |
             |  +--------+  +-----------+  |
             |  | Stripe |  | Telebirr  |  |
             |  | Chapa  |  | Africa's  |  |
             |  |        |  | Talking   |  |
             |  +--------+  +-----------+  |
             |  +--------+  +-----------+  |
             |  |Firebase|  | Nodemailer|  |
             |  |  FCM   |  |  SMTP     |  |
             |  +--------+  +-----------+  |
             +------------------------------+
```

---

## Tech Stack

| Layer | Technology | Purpose |
|-------|-----------|---------|
| **Mobile App** | Flutter 3.x, Dart 3.11+ | Cross-platform mobile UI (Android + iOS) |
| **State Management** | BLoC / Cubit | Predictable state management |
| **Routing** | GoRouter 14.x | Declarative routing |
| **HTTP Client** | Dio 5.x | REST API communication |
| **DI** | get_it 8.x | Service locator pattern |
| **Audio** | media_kit + media_kit_libs_windows_audio | Cross-platform audio playback |
| **Storage** | flutter_secure_storage | Tokens, cached user, background toggle |
| **Deep Links** | app_links 6.x | URL handling |
| **Auth UI** | Email / phone OTP, username + password, session restore | Guest browsing by default; signing in unlocks sync, subscriptions and parent features |
| **Backend Runtime** | Node.js 22.x + Express 4.x | REST API server |
| **Language** | TypeScript 5.6 | Type-safe backend code |
| **ORM** | Prisma 5.x | Database access & migrations |
| **Database** | PostgreSQL 16 | Relational data storage (Docker volume in production) |
| **Validation** | Zod 3.x | Request validation schemas |
| **Auth** | JWT (access + refresh) | Mobile accounts and admin panel |
| **OAuth** | Authorization Code + PKCE (retained) | OAuth 2.0 endpoints for future SSO / integrations |
| **File Storage** | S3-compatible (MinIO) | Audio, PDF, image storage |
| **Admin Panel** | React 18 + TypeScript + Vite 5 | Admin dashboard |
| **Admin UI** | MUI 6 (Material UI) | Component library |
| **Admin State** | Zustand 5 + TanStack Query 5 | Client + server state |
| **Payments** | ChechePay (production, hosted ETB); Chapa / Telebirr / Stripe / manual adapters retained | Server-validated amounts, signed webhooks, idempotent activation |
| **Checkout UI** | `webview_flutter` | In-app hosted checkout (no system browser required) |
| **SMS** | Africa's Talking | OTP & notifications |
| **Email** | Nodemailer (SMTP) | Verification & reset emails |
| **Push Notifications** | Firebase Cloud Messaging | Mobile push notifications |

---

## Quick Start

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.x, Dart 3.11+)
- [Node.js](https://nodejs.org/) (22.x)
- [PostgreSQL](https://www.postgresql.org/) (16)
- [Android Studio](https://developer.android.com/studio) (with emulator)
- [Git](https://git-scm.com/)

### 1. Backend Setup

```bash
cd backend
npm install
cp .env.example .env
# Edit .env: DATABASE_URL, JWT secrets, APP_URL, S3/R2, and payment keys
npx prisma generate
npx prisma migrate deploy   # NOT migrate dev (known Prisma index drift; see docs/SETUP_GUIDE.md)
npx prisma db seed
npm run dev
```

Backend runs at `http://localhost:3000`. Health check: `GET /health` → `{"status":"ok"}`. API docs (Swagger UI) at `http://localhost:3000/api/v1/docs` (`npm run swagger` prints the spec).

### 2. Mobile App Setup

```bash
cd mobile
flutter pub get
flutter run
# Or build APK
flutter build apk --debug
```

### 3. Admin Panel Setup

```bash
cd admin
npm install
npm run dev
```

Admin panel runs at `http://localhost:5173`.
---

## Mobile App

### Overview

The **Bariisaa Tv** mobile app is a cross-platform Flutter application (Android + iOS) for children's audio books and e-books. It is designed for young kids with a calm, high-contrast UI (neutral surfaces, ink type, one brand-yellow accent per screen), parental controls, and **guest browsing by default**. Signing in unlocks sync, favourites, subscriptions and parent features.

The visual system, motion layer and accessibility rules are documented in [`CALM_DESIGN_REPORT.md`](CALM_DESIGN_REPORT.md). Tokens live in `mobile/lib/core/theme/calm_tokens.dart` and shared primitives in `mobile/lib/shared/widgets/calm_widgets.dart`.

| Property | Value |
|----------|-------|
| Package name | `naik_mobile` |
| Version | `1.0.0+1` |
| Dart SDK | `^3.11.5` |
| Entry point | `lib/main.dart` (`BariisaaTvApp`) |
| State management | BLoC / Cubit |
| Routing | GoRouter (declarative) |
| HTTP | Dio with token-refresh interceptors |
| DI | get_it (service locator) |
| Audio | media_kit (cross-platform) |
| Secure storage | flutter_secure_storage (tokens, cached user, dev-mode + background toggle) |
| PDF reader | pdfrx (Android/iOS), url_launcher (desktop fallback) |

### Launch video

The first screen on a cold launch plays `assets/videos/intro.mp4` (480x854, 5 s,
H.264/AAC, ~0.6 MB). It **plays with sound by default (volume 0.7)**, has a
sound toggle and a **Skip** button, and **remembers the user's mute choice** for
later launches. It falls back to the existing logo splash if the video cannot
initialize. The live background and logo animations pause while it plays.
Reduced-motion skips it, and the app pauses the video when backgrounded. Auth
routing waits for the video and the session check, then continues.

### Dependencies (`pubspec.yaml`)

| Category | Package | Version | Purpose |
|----------|---------|---------|---------|
| State | `flutter_bloc` / `bloc` | ^8.1.6 / ^8.1.4 | BLoC/Cubit state management |
| State | `equatable` | ^2.0.7 | State equality |
| HTTP | `dio` | ^5.7.0 | REST API client |
| DI | `get_it` | ^8.0.3 | Service locator |
| Routing | `go_router` | ^14.6.0 | Declarative routing |
| Audio | `media_kit` | ^1.1.11 | Cross-platform audio playback |
| Audio | `media_kit_libs_windows_audio` | ^1.0.9 | Windows audio native libs |
| Storage | `flutter_secure_storage` | ^9.2.4 | Encrypted tokens, cached user, background toggle |
| Storage | `path_provider` | ^2.1.5 | Local file paths (downloads) |
| Push | `firebase_core` | ^3.12.1 | Firebase (FCM push) |
| Device | `device_info_plus` | ^11.4.0 | Device info |
| Images | `cached_network_image` | ^3.4.1 | Cached image loading |
| Icons | `flutter_svg` | ^2.5.0 | Renders the Bariisaa mono/kids SVG icon sets |
| UI | `shimmer` | ^3.0.0 | Loading placeholders |
| Media | `image_picker` / `image_cropper` | ^1.1.2 / ^8.1.0 | Avatar pick/crop |
| Media | `video_player` | ^2.9.2 | Video playback (media player) |
| i18n | `intl` / `timeago` | ^0.20.2 / ^3.7.0 | Formatting, relative time |
| PDF | `pdfrx` | ^1.0.27 | PDF reader (Android/iOS) |
| PDF | `url_launcher` | ^6.3.1 | Open PDFs externally (desktop fallback) |
| Dev | `flutter_lints`, `bloc_test`, `mocktail` | — | Lint + testing |

### Fonts (`pubspec.yaml`)

| Font | Use |
|------|-----|
| `Baloo2` | Headings / titles (kid-friendly) |
| `Nunito` | Body text |
| `NotoSansEthiopic` | Ethiopic script (Oromo / Amharic) |
| `NotoColorEmoji` | Emoji |
| `Roboto` | Fallback |

---

### Project Structure

```
mobile/lib/
├── main.dart                       # Entry point, Firebase + fonts init
├── firebase_options.dart           # Firebase platform config
├── core/                           # Shared infrastructure
│   ├── constants/app_constants.dart# API URLs, keys, limits, constants
│   ├── di/injection.dart           # get_it registration + providers
│   ├── navigation/app_router.dart  # GoRouter routes
│   ├── network/api_client.dart     # Dio + interceptors
│   ├── security/security_service.dart # Root/jailbreak detection
│   ├── storage/secure_storage.dart # tokens, cached user, dev-mode flag
│   └── theme/app_theme.dart        # 3 themes + design tokens
├── features/                       # Feature modules
│   └── <feature>/
│       ├── data/                   # Repository
│       ├── domain/                 # State classes
│       └── presentation/           # Cubit + Screen(s)
└── shared/
    ├── models/models.dart          # Data models
    ├── styles.dart                 # Shared text styles
    └── widgets/                    # Reusable widgets
        ├── shared_widgets.dart     # Kids widgets + aliases
        └── menu_all_screen.dart    # Central menu hub
```

---

### Core Infrastructure

#### 1. Entry Point (`main.dart`)

- `WidgetsFlutterBinding.ensureInitialized()`
- `setupDependencies()` registers all repos/cubits in get_it
- Firebase initialized (skipped on unsupported platforms, non-fatal)
- `NotoSansEthiopic` font loaded explicitly (with timeout fallback)
- `MultiBlocProvider` wraps `MaterialApp.router` with 17 providers
- `themeMode: ThemeMode.system` (light/dark auto)

#### 2. Dependency Injection (`core/di/injection.dart`)

All repositories and Cubits are registered as lazy singletons in get_it. `createProviders()` returns the `BlocProvider`s used app-wide:

`DiscoveryCubit`, `FavoritesCubit`, `HistoryCubit`, `ProfileCubit`, `NotificationsCubit`, `SubscriptionCubit`, `OfflineCubit`, `ReviewsCubit`, `AudioPlayerCubit`, `AuthorProfileCubit`, `StorytellingCubit`, `MusicCubit`, `MusicPlayerCubit`, `MyDoctorCubit`, `MyCaptainCubit`, `HabitsCubit`, `MessagingCubit`.

#### 3. Navigation (`core/navigation/app_router.dart`)

GoRouter routes. A redirect guard protects account, messaging, payment and parent routes; public browsing stays open.

**Home header:** `/discovery` uses a thin transparent 10 px AppBar that only
reserves the status-bar inset. It has no logo, title, search, notifications,
menu, or avatar; the live sky background and content run edge-to-edge. Other
screens keep `BariisaaAppBar`.

**Bottom navigation:** five tabs - Home, Library, **Leaderboard** (centre,
gold trophy), Downloads, Profile - with the custom 3D illustrations and
per-tab tap animations described in [Iconography](#iconography).

| Route | Path | Notes |
|-------|------|-------|
| Splash | `/` | Launch video (sound on, remembered mute, Skip) with logo fallback; auto-redirect to discovery |
| Login | `/login` | Account sign-in |
| Signup | `/signup` | 5-step onboarding |
| Discovery / Home | `/discovery` | Main browse; minimal transparent header (no logo/search/notifications/actions) |
| Library | `/books` | All-content hub + mixed feed |
| Book Detail | `/book/:id` | Book page |
| Search | `/search` | `?q=` query |
| Category | `/category/:id` | Browse by category |
| Author | `/author/:id` | Author profile |
| Reviews | `/reviews/:bookId` | Reviews list |
| Write Review | `/write-review/:bookId` | 5-star review |
| Audio Player | `/audio-player` | Full-screen player (book via `extra`) |
| E-book Reader | `/ebook-reader` | PDF reader (book via `extra`) |
| Storytelling | `/storytelling` | Stories |
| Story Detail | `/storytelling/:id` | Story detail |
| Music | `/music` | Music tracks list |
| Music Player | `/music-player` | Dedicated music player (track via `extra`) |
| Video Player | `/video/:id` | Story/video player |
| My Doctor | `/my-doctor` | Health tips + doctors |
| My Captain | `/my-captain` | Achievements + leaderboard |
| Habits | `/habits` | Habit tracking |
| Favorites | `/favorites` | Saved books |
| History | `/history` | `?tab=reading\|listening` |
| Profile | `/profile` | User profile |
| Leaderboard | `/leaderboard` | Public top-explorers podium + full ranking |
| Edit Profile | `/edit-profile` | Avatar, plan, email/phone OTP, password |
| Devices | `/devices` | Registered devices |
| Avatar Studio | `/avatar-studio` | Admin/editor avatar catalog: detail, edit, create, hide/show, delete |
| Notifications | `/notifications` | Notifications |
| Plans | `/plans` | Subscription plans |
| Paywall | `/paywall` | Locked content |
| Payment | `/payment` | Methods + coupons |
| Checkout | `/checkout` | Hosted ChechePay WebView |
| Payment Pending / Success / Failure | `/payment-pending`, `/payment-success`, `/payment-failure` | Payment states |
| Payment History | `/payment-history` | Payment list |
| Parent Zone | `/parent-zone` | Gated account/plan/safety |
| Parent PIN | `/parent-pin` | PIN create/change/recovery |
| Verify Identity | `/verify-identity` | Email / SMS / Fayda |
| National ID consent/browser | `/national-id/consent`, `/national-id/browser` | Fayda handoff |
| Downloads | `/downloads` | Download manager |
| Menu | `/menu-all` | Central menu hub |
| Conversations | `/conversations` | Messaging list |
| Chat | `/chat/:conversationId` | Chat room (`otherUser` via `extra`) |

#### 4. Networking (`core/network/api_client.dart`)

Dio instance with two interceptors:

1. **Auth interceptor** (`onRequest`) — reads the access token from secure storage and attaches `Authorization: Bearer <token>`.
2. **Refresh interceptor** (`onError`) — on `401`:
   - If no refresh token → clear all storage, reject.
   - If already refreshing → enqueue a `Completer` in `_refreshQueue` and await it (prevents concurrent refresh).
   - Otherwise → set `_isRefreshing`, call `OAuthClient.refreshTokens()`, retry the original request, then complete/resolve the queue.
   - On refresh failure → clear storage and reject.

#### 5. Secure Storage (`core/storage/secure_storage.dart`)

`SecureStorageService` wraps `flutter_secure_storage`. Stores:

| Key | Purpose |
|-----|---------|
| `access_token` | JWT access token |
| `refresh_token` | JWT refresh token |
| `user_id` | Current user id |
| `device_id` | Device identifier |
| `dev_mode` | Dev-mode flag |
| `pkce_code_verifier` | PKCE code verifier (during login) |
| `pkce_state` | PKCE state (during login, CSRF) |
| `cached_user` | Last successful profile JSON (offline session restore) |
| `live_background_enabled` | Parent Zone background toggle |

#### 6. Security (`core/security/security_service.dart`)

`SecurityService` exposes `isDeviceCompromised()` via a `MethodChannel('com.naik.naik_mobile/security')` — for root/jailbreak detection (returns `false` if the plugin is missing).

#### 7. Constants (`core/constants/app_constants.dart`)

| Constant | Value |
|----------|-------|
| API base (prod) | `https://naik.bariisaatv.com/api/v1` |
| API base (dev android) | `http://10.0.2.2:3000/api/v1` |
| API base (dev desktop) | `http://localhost:3000/api/v1` |
| Web-auth base (legacy, unused) | `https://auth.bariisaa.com` / `http://10.0.2.2:5173` / `http://localhost:5173` |
| OAuth client id (legacy) | `bariisaa-mobile` |
| Redirect URI (legacy) | `com.bariisaa.app://callback` |
| Max devices | `5` |
| Page size | `20` |
| Connect / receive timeout | `30s` |
| Audio skip forward / backward | `30s` / `10s` |
| Playback speeds | `0.5, 0.75, 1.0 … 3.0` (11 steps of 0.25) |
| Sleep timer minutes | `5, 10, 15, 30, 45, 60` |
| E-book font size range | `8.0 – 32.0` (step 2.0) |
| E-book font families | `Nunito, Inter, Georgia, Palatino` |

---

### Authentication - Mobile App

Guest browsing is the default: opening the app goes straight to Home and public content
(books, music, stories, search, doctor/captain/habits) needs no account.

Signing in unlocks profile sync, favourites, history, downloads across devices,
subscriptions and the parent/PIN area.

**Signup**
- Guest profile (name + profile data) or email / phone / username.
- 5-step onboarding: name, age, gender, avatar, account.
- Email and phone OTP verification via the existing auth endpoints.
- Optional password; OTP-only login is supported.

**Login and session**
- Username / email / phone + password, plus OTP login.
- Access token (15 min) + rotating refresh token (30 days) stored in
  `flutter_secure_storage`; Dio refreshes on 401.
- Session restore calls `/users/profile`; on timeout it falls back to the cached user.
- Protected routes (edit profile, devices, messaging, payments, book/story detail,
  players, reviews) redirect to `/login` when the session is missing.

**Parent features**
- Parent Zone and PIN setup live behind the existing math gate.
- PIN create/change/recovery requires email, SMS or National ID (Fayda) verification.
  See [`PARENT_ID_VERIFICATION.md`](PARENT_ID_VERIFICATION.md).

**Backend auth**
- Public content endpoints return data without a JWT.
- JWT access/refresh with rotation and token-family reuse detection.
- OAuth 2.0 PKCE endpoints are retained for SSO / third-party integrations.

### Parent PIN & National ID verification

Parent PIN setup, change and recovery are gated by an identity check with three methods: **email code**, **SMS code**, or **National ID (Fayda / eSignet)**. All three issue the same 10-minute, single-use `verificationToken` consumed by `/parent-pin/set` and `/parent-pin/reset`.

The National ID flow uses Authorization Code + PKCE in an in-app browser; the backend exchanges the code and validates the ID token (signature, issuer, audience, nonce, expiry). Only a peppered HMAC of the `sub` claim is stored — never the ID number or personal data.

See [`PARENT_ID_VERIFICATION.md`](PARENT_ID_VERIFICATION.md) for the flow, endpoints, environment variables, security rules and tests.

---

### Screen Themes

- **Screen themes** (`ScreenTheme`, admin *Screen Appearance*): per-screen background image + avatar managed by the admin and served to the mobile app (`ScreenThemeCubit`). Mobile renders network image → bundled fallback → calm surface — never blank. The shared animated sky is documented in [`LIVE_BACKGROUND.md`](LIVE_BACKGROUND.md).

---

### Live animated background

One native Flutter `CustomPainter` + one ticker behind every screen (no WebView, no
image assets): soft sky gradient, sun, clouds, three green hills, edge characters and
tap reactions (sparkles, cloud nudge, every-3rd-tap character, every-8th-tap rainbow,
long-press pop). Variants: standard, calm (parent/payment), immersive (players).

- Parent Zone toggle: **Animated background** (default on).
- Reduced motion, battery saver, app lifecycle and offstage routes are respected.
- Integration is at `MaterialApp.router` level, so screen layouts are unchanged.

See [`LIVE_BACKGROUND.md`](LIVE_BACKGROUND.md) for tokens, performance notes and previews.

---

### Feature Modules

Each feature follows `data/` (repository), `domain/` (state), `presentation/` (cubit + screens).

| # | Feature | Screens | Description |
|---|---------|---------|-------------|
| 1 | `splash` | SplashScreen | 5s portrait launch video (sound on at 0.7, remembered mute, Skip/mute toggle) then kid-friendly sky/hills logo fallback and discovery |
| 2 | `discovery` | DiscoveryScreen, BookDetailScreen, SearchResultsScreen, CategoryBrowseScreen | Calm Home with a **minimal transparent header** (no logo/search/notifications), static hero, category pills, shelves, Explore; search, category browse, book detail, reviews |
| 3 | `books` | BooksScreen | Library all-content hub + mixed feed (books, music, stories, doctor, captain, habits), type chips, paginated book catalogue |
| 4 | `auth` | LoginScreen, SignupScreen | Guest/email/phone/username onboarding, OTP, password, session restore |
| 5 | `parent` | ParentZoneScreen, ParentPinScreen, ParentIdentityScreen, NationalIdConsent/Browser | Gated parent area, PIN create/change/recovery, email/SMS/Fayda verification |
| 6 | `screen_theme` | - | Admin-managed per-screen image/avatar wrapper |
| 7 | `audio_player` | AudioPlayerScreen, MiniPlayerWidget | Full-screen player + persistent mini player |
| 8 | `ebook_reader` | EbookReaderScreen | PDF reader with themes, font size, bookmarks |
| 9 | `favorites` | FavoritesScreen | Saved books, toggle favorite |
| 10 | `history` | HistoryScreen | Reading + listening history (tabbed) |
| 11 | `profile` | ProfileScreen, EditProfileScreen, DevicesScreen | Profile, edit, device management; admin/editor accounts also get the in-app **Avatar Studio** (`/avatar-studio`) to view details and edit/create/hide/delete catalog avatars |
| 12 | `notifications` | NotificationsScreen | Notifications with unread indicator |
| 13 | `subscription` | PlansScreen, PaywallScreen, PaymentScreen, CheckoutWebviewScreen, Pending/Success/Failure, PaymentHistoryScreen | Plans, ChechePay checkout, coupons, payment states and history |
| 14 | `offline` | DownloadManagerScreen | Downloads with progress, pause/resume |
| 15 | `reviews` | ReviewsScreen, WriteReviewScreen | Reviews list + write review |
| 16 | `author_profile` | AuthorProfileScreen | Author page + books |
| 17 | `storytelling` | StorytellingScreen, StoryDetailScreen | Kids' stories and story detail |
| 18 | `music` | MusicScreen, MusicPlayerScreen | Music tracks + dedicated player (seek, speed, sleep timer, PDF) |
| 19 | `media` | VideoPlayerScreen | Story/video playback, safety and parent-tip cards |
| 20 | `my_doctor` | MyDoctorScreen | Health tips + doctor profiles |
| 21 | `my_captain` | MyCaptainScreen | Achievements + leaderboard |
| 22 | `habits` | HabitsScreen | Habit tracking |
| 23 | `messaging` | ConversationsListScreen, ChatRoomScreen | Conversations + chat |
| 24 | `leaderboard` | LeaderboardScreen | Public top-explorers podium, avatar/rank/score list, pull-to-refresh |

### Audio Player Features

| Feature | Details |
|---------|---------|
| Play/pause | Large yellow toggle button |
| Chapter navigation | Previous / next chapter by index |
| Skip | +30s forward, −10s backward |
| Playback speed | 0.5x – 3.0x in 0.25 steps (11 options) |
| Sleep timer | 5, 10, 15, 30, 45, 60 minutes |
| Bookmarks | Add/delete at current position (auth required) |
| Progress sync | Saves position to server every 30 seconds |
| Resume | Restores last position from history |
| Background audio | OS media controls via `audio_service` |
| Mini player | Persistent bottom bar (`KidsMiniPlayer`) |

### E-Book Reader Features

| Feature | Details |
|---------|---------|
| PDF rendering | `flutter_pdfview` |
| Themes | Light / sepia / dark |
| Font size | 8.0 – 32.0 (step 2.0) |
| Font family | Nunito, Inter, Georgia, Palatino |
| Bookmarks | Add/remove |
| Completion | Celebration on finish |
| Progress sync | Every 15 seconds |

### Offline Downloads

| Feature | Details |
|---------|---------|
| Download | Audio + PDF files to local storage |
| Progress | Per-item progress bars |
| Pause/resume | Cancel-token based |
| Delete | Individual or clear all |
| Storage tracking | MB usage display |
| Manifest | JSON file tracks download states |
| Auto-detect | Skips re-download if file exists |
| Offline playback | Player uses local file paths |

---

### Shared Widgets (`shared/widgets/shared_widgets.dart`)

| Widget | Description |
|--------|-------------|
| `ShimmerLoading` | Animated shimmer placeholder |
| `ShimmerBookCard` / `ShimmerListTile` | Shimmer skeletons |
| `MascotBubble` | Emoji mascot with preset states: `cheering` 🎉, `waving` 👋, `thinking` 🤔, `sleeping` 😴, `listening` 🎧, `reading` 📖, `oops` 😅, `empty` 📭, `loading` ⏳ |
| `BigTapButton` | Large animated button with scale-down press animation |
| `KidsBookCard` | Book card: cover, title, author, star rating, audio badge, progress bar |
| `CategoryBlob` | Circular gradient blob with emoji/icon + label |
| `FunSectionHeader` | Section header with icon + "All" link |
| `FunEmptyState` | Empty state with emoji + message + action |
| `FunErrorState` | Error state with emoji + retry button |
| `LoadingMascot` | Bouncing emoji with loading message |
| `ProgressBadge` | Circular progress indicator with % or ⭐ |
| `ParentGate` | Parental control: math question gate (uses `parentTheme`) |
| `ShelfRow` | Horizontal scrollable shelf |
| `KidsMiniPlayer` | Persistent mini audio player bar |
| `BookCard`, `SectionHeader`, `EmptyStateWidget`, `ErrorStateWidget` | Backward-compatible aliases |

### Auth Guard (`shared/widgets/auth_guard.dart`)

`AuthGuard` — static helpers: `isAuthenticated`, `isGuest`, `requireAuth`. `requireAuth` runs a callback if authenticated, otherwise shows a "Create Your Free Account" sign-in bottom sheet.

### Central Menu (`shared/widgets/menu_all_screen.dart`)

`MenuAllScreen` — central navigation hub with 3 sections (18 items):

- **Content** — Books, Storytelling, Music, My Doctor, My Captain, Habits
- **History** — Reading History, Listening History, Payment History
- **Account** — Profile, Edit Profile, Favorites, Downloads, Notifications, Messages, Plans, Devices, Search

---

### Data Models (`shared/models/models.dart`)

18 models:

| Model | Key fields |
|-------|-----------|
| `UserModel` | id, username, email, phone, name, avatarUrl, emailVerified, phoneVerified, status, preferredLanguage, accountStatus, profileData, **roles** (`canManageAvatars` for super_admin/admin/editor) |
| `BookModel` | id, title, description, coverUrl, thumbnailUrl, language, isFeatured, isPremium, isFree, status, avgRating, ratingCount, viewCount, authors, categories, tags, audioFile, pdfFile |
| `AuthorModel` | id, name, bio, photoUrl |
| `CategoryModel` | id, name, description, slug |
| `AudioFileModel` | id, fileUrl, durationSeconds, fileSizeBytes, format, chapters |
| `AudioChapterModel` | id, title, startSeconds, endSeconds, trackOrder |
| `PdfFileModel` | id, fileUrl, pageCount, fileSizeBytes |
| `SubscriptionPlanModel` | id, name, durationMonths, price, currency, features, isActive |
| `SubscriptionModel` | id, plan, startDate, endDate, status, autoRenew (has `isActive`, `daysRemaining`) |
| `PaymentModel` | id, amount, currency, gateway, status, createdAt |
| `NotificationModel` | id, title, body, type, isRead, readAt, createdAt |
| `DeviceModel` | id, deviceUid, deviceName, platform, osVersion, lastActiveAt |
| `ReviewModel` | id, user, rating, content, createdAt |
| `BookmarkModel` | id, bookId, type, position, label, timestampSeconds, createdAt |
| `DownloadItemModel` | bookId, title, coverUrl, type, totalBytes, downloadedBytes, status, localPath (has `progress`, `isDownloading`, `isCompleted`, `isPaused`, `isFailed`, `isPending`) |
| `GuestProfile` | id, nickname, age, style, avatar, createdAt, isVerified, profileData (JSON — admin-managed sign-up field answers) |
| `ConversationModel` | id, otherUser, lastMessage, unreadCount, updatedAt |
| `LastMessageModel` | content, senderId, createdAt |
| `MessageModel` | id, conversationId, senderId, receiverId, content, isRead, readAt, createdAt, sender |

---

### Theme System (`core/theme/app_theme.dart`)

Three themes:

| Theme | Background | Primary | Text | Use case |
|-------|-----------|---------|------|----------|
| **Light (Kids)** | Sunny Yellow `#FFC53D` | Sky Blue `#2196F3` | Dark Navy `#1F2A4A` | Daytime |
| **Dark (Kids' Night)** | Deep Navy `#0F1A2E` | Sunny Yellow `#FFC53D` | Cream `#F5F3E8` | Nighttime |
| **Parent Zone** | Warm White `#FFF8E1` | Slate `#607D8B` | Dark `#444444` | Parental controls |

**Brand palette (Bariisaa — yellow + blue):**

| Color | Hex | Role |
|-------|-----|------|
| Sunny Yellow | `#FFC53D` | Main background / CTAs |
| Sky Blue | `#2196F3` | Active states / icons / links |
| Sky Blue Light | `#81D4FA` | Decorative |
| Playful Red | `#FF6B6B` | Error / warm accent |
| Mint Green | `#4FD1A5` | Success / growth |
| Soft Purple | `#B79CEC` | Secondary sections |
| Soft Amber | `#FFB74D` | Gentle warning |
| Dark Navy | `#1F2A4A` | Primary text |
| Deep Navy | `#0F1A2E` | Hero / dark-mode background |
| Charcoal | `#3E4A5E` | Secondary text |
| Silver | `#90A4AE` | Muted text / badges |
| Off White | `#FFFDF5` | Card surfaces on yellow |

Design tokens live in `mobile/lib/core/theme/kids_design_tokens.dart` (single source of truth); `app_theme.dart` maps them onto light/dark/parent `ThemeData`.

**Design tokens:**

| Token | Value |
|-------|-------|
| Card radius | `28.0` |
| Button radius | `999.0` (pill) |
| Chip radius | `999.0` (pill) |
| Blob radius | `28.0` |
| Min tap target | `56.0` |
| Display / headline / title / body / caption size | `36 / 30 / 24 / 18 / 14` |

**Text styles:** headings use `Baloo2` (w700), body uses `Nunito` (w600–w800), with `NotoSansEthiopic` + `NotoColorEmoji` fallbacks.

**Font sizes are deliberately large (6-year-old friendly)** and tap targets are a minimum of 56px.

---

### State Management (Cubits)

| Cubit | Purpose |
|-------|---------|
| `DiscoveryCubit` | Home browsing, search, categories, book detail, calm hero, shelves and Explore grid |
| `AudioPlayerCubit` | Audio playback, speed, sleep timer, bookmarks |
| `EbookReaderCubit` | PDF reading, themes, font size, bookmarks |
| `FavoritesCubit` | Favorites management |
| `HistoryCubit` | Reading / listening history |
| `ProfileCubit` | User profile, avatar, devices |
| `NotificationsCubit` | Notifications |
| `SubscriptionCubit` | Plans, payments, coupons |
| `OfflineCubit` | Download management |
| `ReviewsCubit` | Book reviews |
| `AuthorProfileCubit` | Author pages |
| `StorytellingCubit` | Stories feature |
| `MusicCubit` | Music feature (list + categories) |
| `MusicPlayerCubit` | Dedicated music player (play/pause, seek, speed, sleep timer) |
| `MyDoctorCubit` | Health tips |
| `MyCaptainCubit` | Achievements, leaderboard |
| `LeaderboardCubit` | Public top-explorers podium and ranking |
| `HabitsCubit` | Habit tracking |
| `MessagingCubit` | Conversations / chat |

---

## Backend API

### Backend Architecture

- **Runtime:** Node.js 22.x + ts-node
- **Framework:** Express 4.x with modular routing (43 backend modules)
- **Database:** PostgreSQL 16 via Prisma ORM (50+ models, 17 migrations)
- **Validation:** Zod schemas on all inputs
- **Auth:** JWT access tokens (15m) + refresh tokens (30d) with rotation
- **Middleware:** Helmet, CORS, compression, rate limiting, audit logging
- **File Storage:** S3-compatible (MinIO) with local filesystem fallback
- **Logging:** Winston (console + file), uncaught-exception handler logs and exits
- **Process:** graceful shutdown on SIGTERM/SIGINT (server close + Prisma disconnect, 10s force)
- **Health:** `GET /health` and `GET /api/v1/health` → `{"status":"ok"}`
- **Docs:** Swagger UI at `/api/v1/docs` (`npm run swagger` to dump spec JSON)

### Authentication & Security

| Feature | Implementation |
|---------|---------------|
| Password Hashing | bcrypt with 12 rounds |
| JWT Access Token | 15-minute expiry with unique `jti` claim |
| JWT Refresh Token | 30-day expiry with rotation |
| Token Family Tracking | Detects token reuse (revokes family) |
| OAuth 2.0 PKCE | Authorization Code flow with PKCE (retained for SSO / third-party integrations) |
| Rate Limiting | 100 req/min general, stricter for auth endpoints |
| CORS | Configurable origins, wildcard blocked in production |
| Helmet | Full CSP, HSTS, frameguard, noSniff, XSS filter |
| HTTPS | Enforced in production |
| Bot Protection | Blocks scanner user-agents (sqlmap, nikto, nmap) |
| Request Validation | Zod schemas on all inputs |
| File Upload | Multer (memory storage, 10MB limit) |

### RBAC Model

**Role-Based Access Control** with granular permissions:

- **Roles (seeded):** `super_admin`, `admin`, `editor`, `moderator` (legacy `content_manager` / `support_agent` removed by migration `20261009000001_cleanup_legacy_roles`)
- **Permissions:** `resource:action` format (e.g., `books:create`, `users:read`)
- **Resources (20):** users, roles, books, categories, authors, subscriptions, payments, coupons, notifications, reports, audit, settings, media, storytelling, music, my-doctor, my-captain, habits, cms, filters
- **Actions:** create, read, update, delete (88 permissions for `super_admin`; admin 80, editor 44, moderator 15)
- `super_admin` bypasses all permission checks
- **Role assignment:** `PUT /api/v1/users/:id/roles` body `{"roleIds":["..."]}` (guards: no self-demotion, no removing the last super-admin; audited)
- Login responses include `user.roles: string[]`; `GET /api/v1/users` items include resolved roles for the admin panel

### Database Models (50+ Tables)

#### Identity & Access

| Model | Key Fields |
|-------|-----------|
| **User** | id, email, phone, passwordHash, name, avatarUrl, authProvider, status, fcmToken, preferredLanguage; roles via `UserRole` |
| **Role** | id, name, description |
| **Permission** | id, name, resource, action |
| **UserRole** | userId + roleId (many-to-many) |
| **RolePermission** | roleId + permissionId (many-to-many) |
| **RefreshToken** | id, userId, token, familyId, expiresAt, revokedAt |
| **OtpCode** | id, userId, code, purpose, attempts, expiresAt |
| **PasswordReset** | id, userId, token, expiresAt |
| **EmailVerification** | id, userId, token, expiresAt |
| **Device** | id, userId, deviceUid, deviceName, platform, osVersion, fcmToken |
| **OAuthClient** | id, clientId, clientSecret, name, redirectUris, grantTypes, scopes, isActive |
| **AuthorizationCode** | id, code, clientId, userId, redirectUri, codeChallenge, codeChallengeMethod, scopes, expiresAt, usedAt |
| **OAuthToken** | id, userId, clientId, accessToken, refreshToken, accessTokenExpiresAt, refreshTokenExpiresAt, scopes, revokedAt |

#### Content

| Model | Key Fields |
|-------|-----------|
| **Book** | id, title, description, coverUrl, thumbnailUrl, language, isbn, isFeatured, isPremium, isFree, status, viewCount, avgRating, ratingCount |
| **Author** | id, name, bio, photoUrl |
| **Category** | id, name, description, slug, parentId (self-referential) |
| **Tag** | id, name |
| **AudioFile** | id, bookId, fileUrl, durationSeconds, fileSizeBytes, format |
| **AudioChapter** | id, audioFileId, title, startSeconds, endSeconds, trackOrder |
| **PdfFile** | id, bookId, fileUrl, pageCount, fileSizeBytes |

#### User Engagement

| Model | Key Fields |
|-------|-----------|
| **Bookmark** | id, userId, bookId, type (AUDIO/PDF), position, timestampSeconds |
| **Note** | id, userId, bookId, content, position, pageNumber |
| **Highlight** | id, userId, bookId, selectedText, color, position |
| **Favorite** | id, userId, bookId (unique pair) |
| **Review** | id, userId, bookId, rating (1-5), content |
| **ReadingHistory** | id, userId, bookId, lastPosition, progressPercent |
| **ListeningHistory** | id, userId, bookId, lastTimestampSec, progressPercent |

#### Subscriptions & Payments

| Model | Key Fields |
|-------|-----------|
| **SubscriptionPlan** | id, name, durationMonths, price, currency, features (JSON), isActive |
| **Subscription** | id, userId, planId, startDate, endDate, status, autoRenew |
| **Payment** | id, userId, amount, currency, gateway, status, couponId, metadata |
| **Coupon** | id, code, discountType (percentage/fixed), discountValue, maxUses, expiresAt |

#### Other

| Model | Key Fields |
|-------|-----------|
| **Notification** | id, title, body, type, targetType, isRead |
| **Storytelling** | id, title, description, category, audioUrl, coverUrl, status |
| **Music** | id, title, artist, genre, audioUrl, coverUrl, status, duration |
| **HealthTip** | id, title, content, emoji, category, displayOrder |
| **DoctorProfile** | id, name, specialty, bio, photoUrl, isAvailable |
| **Achievement** | id, title, description, emoji, points, isHidden |
| **LeaderboardEntry** | id, playerName, score, rank |
| **Habit** | id, title, description, emoji, category |
| **Setting** | id, key, value, group, type |
| **AuditLog** | id, userId, action, resource, resourceId, ipAddress |

### API Endpoints (current modules)

#### Auth (`/api/v1/auth`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| POST | `/signup/guest` | Rate-limited | Guest signup (name + profileData, no email/phone/password) |
| POST | `/login` | Rate-limited | Email/phone + password |
| POST | `/login/send-otp` | Rate-limited | Send OTP for phone |
| POST | `/login/otp` | Rate-limited | Verify OTP + login |
| POST | `/google` | Rate-limited | Google OAuth login |
| GET | `/verify-email` | Public | Verify email via token |
| POST | `/verify-phone` | Auth | Verify phone via OTP |
| POST | `/profile/email/send-otp` | Auth | Send OTP to verify email (post-signup) |
| POST | `/profile/email/verify` | Auth | Verify email OTP code |
| POST | `/profile/phone/send-otp` | Auth | Send OTP to verify phone (post-signup) |
| POST | `/profile/phone/verify` | Auth | Verify phone OTP code |
| POST | `/forgot-password` | Rate-limited | Request password reset |
| POST | `/reset-password` | Rate-limited | Reset with token |
| POST | `/refresh-token` | Public | Refresh access token |
| POST | `/logout` | Public | Revoke refresh token |
| POST | `/resend-email-verification` | Auth | Resend verification |
| POST | `/resend-phone-otp` | Auth | Resend phone OTP |

#### OAuth 2.0 (`/api/v1/oauth`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/authorize` | Bearer JWT | Get authorization URL with auth code (PKCE) |
| POST | `/token` | Public | Exchange code for tokens / Refresh tokens / Revoke |
| POST | `/revoke` | Public | Revoke access or refresh token |
| GET | `/userinfo` | Bearer OAuth | Get authenticated user info |
| GET | `/.well-known/openid-configuration` | Public | OpenID Connect discovery |

#### Users (`/api/v1/users`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/profile` | Auth | Get own profile |
| PUT | `/profile` | Auth | Update profile |
| PUT | `/avatar` | Auth | Upload avatar |
| GET | `/devices` | Auth | List devices |
| DELETE | `/devices/:id` | Auth | Remove device |
| GET | `/` | Admin | List all users (includes resolved `roles`) |
| GET | `/:id` | Admin | Get user by ID |
| PATCH | `/:id/status` | Admin | Update user status |
| PUT | `/:id/roles` | Admin | Assign roles `{roleIds: string[]}` (RBAC guards + audit) |
| POST | `/:id/reset-password` | Admin | Admin reset password |

#### Books (`/api/v1/books`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/` | Optional | List/search books (paginated, filterable) |
| GET | `/featured` | Public | Featured books |
| GET | `/trending` | Public | Trending (30-day views) |
| GET | `/new-releases` | Public | Newest published |
| GET | `/free` | Public | Free books |
| GET | `/:id` | Optional | Book detail with progress |
| POST | `/` | Admin | Create book (multipart) |
| PUT | `/:id` | Admin | Update book |
| DELETE | `/:id` | Admin | Archive (soft-delete) |
| PUT | `/:id/cover` | Admin | Upload cover |
| PUT | `/:id/thumbnail` | Admin | Upload thumbnail |
| POST | `/:id/audio` | Admin | Upload audio + chapters |
| DELETE | `/:id/audio/:audioId` | Admin | Delete audio file |
| POST | `/:id/pdf` | Admin | Upload PDF |
| DELETE | `/:id/pdf/:pdfId` | Admin | Delete PDF |

#### Parent PIN & National ID (`/api/v1/parent-pin`, `/api/v1/auth/national-id`)

| Method | Endpoint | Auth | Description |
|---|---|---|---|
| GET | `/parent-pin/status` | Bearer | PIN set, linked National ID, available methods |
| POST | `/parent-pin/verification/email/start` | Bearer | Email OTP (verified email required) |
| POST | `/parent-pin/verification/phone/start` | Bearer | SMS OTP (verified phone required) |
| POST | `/parent-pin/verification/code/verify` | Bearer | Code -> 10-minute single-use verificationToken |
| GET | `/auth/national-id/start` | Bearer | Fayda authorization URL + state + nonce (PKCE) |
| POST | `/auth/national-id/callback` | Bearer | Exchange code, validate ID token, link hashed subject |
| POST | `/parent-pin/set` | Bearer | Set PIN with verificationToken |
| POST | `/parent-pin/reset` | Bearer | Reset/change PIN with verificationToken |
| POST | `/parent-pin/verify` | Bearer | Verify a parent PIN |

See [`PARENT_ID_VERIFICATION.md`](PARENT_ID_VERIFICATION.md) for the security model.

#### Categories (`/api/v1/categories`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/` | Public | List categories (tree) |
| GET | `/:id` | Public | Category with parent/children |
| POST | `/` | Admin | Create category |
| PUT | `/:id` | Admin | Update category |
| DELETE | `/:id` | Admin | Delete (only if no books) |

#### Authors (`/api/v1/authors`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/` | Public | List authors (paginated) |
| GET | `/:id` | Public | Author + books |
| POST | `/` | Admin | Create author |
| PUT | `/:id` | Admin | Update author |
| PUT | `/:id/photo` | Admin | Upload photo |
| DELETE | `/:id` | Admin | Delete (only if no books) |

#### Subscriptions (`/api/v1/subscriptions`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/plans` | Public | List active plans |
| GET | `/plans/:id` | Public | Get plan |
| POST | `/plans` | Admin | Create plan |
| PUT | `/plans/:id` | Admin | Update plan |
| POST | `/subscribe` | Auth | Subscribe to plan |
| POST | `/cancel` | Auth | Cancel subscription |
| GET | `/current` | Auth | Current subscription |
| GET | `/history` | Auth | Subscription history |

#### Payments (`/api/v1/payments`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| POST | `/validate-coupon` | Auth | Validate coupon |
| POST | `/webhooks/stripe` | Public | Stripe webhook |
| POST | `/webhooks/chapa` | Public | Chapa webhook |
| POST | `/webhooks/telebirr` | Public | Telebirr callback |
| GET | `/` | Auth | Own payment history |
| GET | `/:id` | Auth | Payment by ID |
| GET | `/admin/all` | Admin | All payments |

#### Favorites (`/api/v1/favorites`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/` | Auth | Paginated favorites |
| POST | `/toggle` | Auth | Toggle favorite |
| GET | `/check/:bookId` | Auth | Check if favorited |

#### Reviews (`/api/v1/reviews`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/book/:bookId` | Public | Paginated reviews |
| GET | `/book/:bookId/rating` | Public | Rating + distribution |
| POST | `/` | Auth | Create review (requires subscription) |
| PUT | `/:id` | Auth | Update own review |
| DELETE | `/:id` | Auth | Delete own review |

#### Bookmarks (`/api/v1/bookmarks`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/` | Auth | Paginated bookmarks |
| GET | `/book/:bookId` | Auth | Bookmarks for a book |
| POST | `/` | Auth | Create bookmark |
| DELETE | `/:id` | Auth | Delete bookmark |

#### History (`/api/v1/history`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| PUT | `/reading/progress` | Auth | Update reading progress |
| PUT | `/listening/progress` | Auth | Update listening progress |
| GET | `/reading/continue` | Auth | Continue reading books |
| GET | `/listening/continue` | Auth | Continue listening books |
| GET | `/reading` | Auth | Reading history |
| GET | `/listening` | Auth | Listening history |
| DELETE | `/reading/all` | Auth | Clear reading history |
| DELETE | `/listening/all` | Auth | Clear listening history |
| DELETE | `/reading/:id` | Auth | Delete reading entry |
| DELETE | `/listening/:id` | Auth | Delete listening entry |

#### Notifications (`/api/v1/notifications`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/` | Auth | Paginated notifications |
| GET | `/unread-count` | Auth | Unread count |
| PUT | `/read-all` | Auth | Mark all read |
| PUT | `/:id/read` | Auth | Mark one read |
| DELETE | `/:id` | Auth | Delete notification |
| POST | `/send` | Admin | Send push + DB notification |

#### Storytelling (`/api/v1/storytelling`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/` | Public | List stories (paginated) |
| GET | `/categories/:category` | Public | By category |
| GET | `/:id` | Public | Story detail |
| POST | `/` | Admin | Create story |
| PUT | `/:id` | Admin | Update story |
| DELETE | `/:id` | Admin | Delete story |

#### Music (`/api/v1/music`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/` | Public | List tracks (paginated) |
| GET | `/categories/:category` | Public | By genre |
| GET | `/:id` | Public | Track detail |
| POST | `/` | Admin | Create track |
| PUT | `/:id` | Admin | Update track |
| DELETE | `/:id` | Admin | Delete track |

#### My Doctor (`/api/v1/my-doctor`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/tips` | Public | Health tips |
| GET | `/tips/:id` | Public | Tip detail |
| GET | `/profiles` | Public | Doctor profiles |
| GET | `/profiles/:id` | Public | Doctor detail |
| POST | `/tips` | Admin | Create tip |
| PUT | `/tips/:id` | Admin | Update tip |
| DELETE | `/tips/:id` | Admin | Delete tip |
| POST | `/profiles` | Admin | Create doctor |
| PUT | `/profiles/:id` | Admin | Update doctor |
| DELETE | `/profiles/:id` | Admin | Delete doctor |

#### My Captain (`/api/v1/my-captain`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/achievements` | Public | List achievements |
| GET | `/achievements/:id` | Public | Achievement detail |
| GET | `/leaderboard` | Public | Leaderboard |
| POST | `/achievements` | Admin | Create achievement |
| PUT | `/achievements/:id` | Admin | Update achievement |
| DELETE | `/achievements/:id` | Admin | Delete achievement |

#### Reports (`/api/v1/reports`)

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| GET | `/dashboard` | Admin | Total users, books, subs, revenue |
| GET | `/revenue` | Admin | Revenue by day/gateway/plan |
| GET | `/users` | Admin | Signups, active, churn |
| GET | `/subscriptions` | Admin | New, renewals, cancellations |
| GET | `/engagement` | Admin | Books read, listening time |
| GET | `/export/revenue` | Admin | Export CSV/PDF/JSON |
| GET | `/export/users` | Admin | Export CSV/PDF/JSON |

#### Other Modules

| Module | Endpoint Prefix | Endpoints |
|--------|----------------|-----------|
| **Roles** | `/api/v1/roles` | List, get, create, update, delete + permissions list |
| **Coupons** | `/api/v1/coupons` | List, get, create, update, delete |
| **Devices** | `/api/v1/devices` | Register, list, delete, update FCM token |
| **Notes** | `/api/v1/notes` | List, get by book, create, update, delete |
| **Highlights** | `/api/v1/highlights` | List, get by book, create, delete |
| **Recommendations** | `/api/v1/recommendations` | Personalized + fallback (public, no auth required) |
| **Audit Logs** | `/api/v1/audit-logs` | Filterable paginated list |
| **Settings** | `/api/v1/settings` | Get all, bulk update, update single |
| **Avatars** | `/api/v1/avatars` | Public active list, admin list, create/update/delete, bulk image upload — see [Avatar Catalog](#avatar-catalog) |

### Payment Integration

The mobile checkout offers **ChechePay** as the production flow, with **Manual** and hosted **Mobile money** sections retained. Chapa/Telebirr/Stripe adapters remain available at the API level.

| Gateway | Type | Create / verify | Webhook | Currency |
|---------|------|-----------------|---------|----------|
| **ChechePay** | Hosted checkout | `POST /transactions/initialize`, `GET /transactions/merchant-verify/:tx_ref` | `POST /api/v1/payments/webhooks/chechepay` | ETB |
| **Chapa** | Hosted checkout | Chapa initialize / verify | `POST /api/v1/payments/webhooks/chapa` | ETB |
| **Telebirr** | Hosted payment | Telebirr precreate / callback | `POST /api/v1/payments/webhooks/telebirr` | ETB |
| **Stripe** | Hosted card checkout | Stripe Checkout Session | `POST /api/v1/payments/webhooks/stripe` | USD/EUR/GBP |
| **Manual** | Bank transfer / mobile money | Reference submitted by the user | — (admin approval) | ETB |

#### Payment lifecycle

```
PENDING ──verified success──▶ COMPLETED  → subscription ACTIVE
   │
   ├── payment.failed / canceled / verify FAILED ──▶ FAILED → subscription CANCELLED
   └── checkout window elapsed ─────────────────────▶ EXPIRED → subscription CANCELLED
```

Rules enforced on the server:

- Prices are read from `subscription_plans` — never trusted from the client.
- **ChechePay:** ETB-only plans, decimal-string amounts, unique `tx_ref`, hosted `checkout_url`.
- A payment is activated only after the **signed webhook** *and* a server-to-server status check (`merchant-verify`) return `SUCCEEDED`.
- Amount and currency must match the values stored at initialization (fee-inclusive total or quoted amount).
- Webhooks are verified with `X-Cheche-Signature` = HMAC-SHA256 of the **raw body** using `CHECHEPAY_WEBHOOK_SECRET`.
- Duplicate/replayed webhooks are stored in `payment_webhook_events` with a unique `eventKey`; duplicates return `200` without re-processing.
- The browser return page (`GET /api/v1/payments/chechepay/return`) never changes state.

#### ChechePay configuration

```dotenv
CHECHEPAY_API_KEY=sk_test_…          # SECRET key from Dashboard → Developers
CHECHEPAY_WEBHOOK_SECRET=whsec_…     # signing secret shown when the webhook is created
CHECHEPAY_BASE_URL=https://merchant.chechepay.com/finance/api/v1
CHECHEPAY_CURRENCY=ETB
CHECHEPAY_TIMEOUT_MS=20000
```

Dashboard → **Developers → API Keys** issues a **public** key (`pk_test_…`, checkout only) and a **secret** key (`sk_test_…`, API calls). The backend must use the secret key. Dashboard → **Webhooks** must point at the webhook URL above.

Detailed integration notes: [`docs/chechepay-integration.md`](docs/chechepay-integration.md).

---

## Admin Panel

### Architecture

- **Framework:** React 18 + TypeScript
- **Build Tool:** Vite 5
- **UI Library:** MUI 6 (Material UI)
- **State:** Zustand 5 (auth, UI, notifications) + TanStack React Query 5 (server state)
- **Routing:** react-router-dom v6 with PrivateRoute guard
- **HTTP:** Axios with Bearer token + 401 refresh interceptor
- **Charts:** Recharts

**Authentication:** login-only. The admin panel exposes a single `/login` route (username + password → dashboard). Sign-up, forgot-password, OTP, Google, and OAuth routes have been removed from `App.tsx`.

**Role gating:** `PrivateRoute` checks the logged-in user's `roles[]` (returned by the API) and renders an "Unauthorized" screen for disallowed routes; `Layout` hides nav items the current role cannot access (`hasRole()`); root paths are mounted at both `/` and `/admin` (SPA fallback via `admin/public/_redirects`).

### Pages (28 routes)

| Page | Route | Description |
|------|-------|-------------|
| **Login** | `/login`, `/admin/login` | Admin authentication |
| **Dashboard V2** | `/dashboard-v2` | Operations overview |
| **Dashboard** | `/` | 4 stat cards, revenue line chart, signups bar chart, recent payments |
| **Books** | `/books` | DataTable with tabs (All/Draft/Published/Archived), CRUD |
| **Book Form** | `/books/new`, `/books/:id/edit` | Full book editor with file uploads (cover, audio, PDF) |
| **Book Detail** | `/books/:id` | Cover, metadata, audio/PDF files |
| **Categories** | `/categories` | CRUD with image upload |
| **Authors** | `/authors` | CRUD with photo upload |
| **Avatars** | `/avatars` | Signup/profile avatar catalog: image/folder upload, manual emoji/image URL, **detail dialog**, edit emoji/image/sort order/visibility, hide/show, delete. Same catalog is editable in the mobile app under **Manage Avatars** for `super_admin`, `admin`, `editor` |
| **Users** | `/users` | Status tabs (server-side filter), search, role chips, bulk status actions, **Assign Roles dialog** |
| **Admins** | `/admins` | Admin user management: create, **assign roles** (super_admin/admin/editor/moderator), status |
| **Media** | `/media` | Media manager (uploaded files browser) |
| **Roles** | `/roles` | Permission matrix (18 resources x 4 actions) |
| **Plans** | `/subscriptions` | Subscription plan management |
| **Coupons** | `/coupons` | Discount coupon CRUD |
| **Payments** | `/payments` | Payment history, refund support |
| **Storytelling** | `/storytelling` | Story CRUD |
| **Music** | `/music` | Track CRUD (cover, audio, PDF upload) |
| **My Doctor** | `/my-doctor` | Health tips + doctor profiles |
| **My Captain** | `/my-captain` | Achievements + leaderboard |
| **Notifications** | `/notifications` | Compose + send push notifications |
| **Reports** | `/reports` | Revenue, users, subscriptions, engagement charts |
| **Habits** | `/habits` | Habit content CRUD |
| **Settings** | `/settings` | App settings |
| **CMS** | `/cms` | CMS pages |
| **Invoices** | `/invoices` | Invoice list |
| **Backups** | `/backups` | Database/upload backups |
| **Audit Logs** | `/audit-logs` | Security and admin audit trail |

### Shared Components

| Component | Description |
|-----------|-------------|
| `Layout` | Collapsible sidebar (260px/76px), top bar, health check |
| `DataTable` | Generic table with search, sort, pagination, skeleton loading |
| `PageHeader` | Title + subtitle + optional action button |
| `StatCard` | Animated counting card with trend indicator |
| `StatusChip` | Color-coded status badge |
| `ConfirmDialog` | Destructive action confirmation |
| `FileUpload` | Drag-and-drop with progress, reorder, preview |
| `EmptyState` | No-data placeholder |
| `FadeIn` | CSS fade-in-up animation wrapper |
| `SlideInCard` | Slide-in animation for list items (used in Signup Fields) |

---

## Avatar Catalog

The avatar catalog is the single source of truth for the profile pictures shown
during **signup step 4** and **Edit Profile**. An entry is either an emoji label,
an uploaded image, or an emoji with an image fallback.

```
Admin web  (/avatars)                    Mobile  (Profile → Manage Avatars)
       │                                             │
       └──────── POST / PUT / DELETE /avatars ────────┘
                              │
                              ▼
                       Prisma `Avatar`
                              │
              GET /api/v1/avatars  (active only, sorted)
                              │
                              ▼
             Signup step 4 + Edit Profile avatar picker
```

### Database model

`backend/prisma/schema.prisma` → `model Avatar` (`avatars` table):

| Field | Type | Notes |
|---|---|---|
| `id` | `String` | cuid |
| `emoji` | `String` | required, 1–20 chars; used as the label/fallback |
| `imageUrl` | `String?` | absolute `http(s)` URL or a relative path such as `avatars/foo.webp` |
| `sortOrder` | `Int` | ascending order in the picker; ties use `createdAt` |
| `isActive` | `Boolean` | hidden avatars are excluded from the public list |
| `createdAt` / `updatedAt` | `DateTime` | timestamps |

Rules:

- An emoji must be unique **when the avatar has no image**; image avatars may
  share a label. Duplicates return `409`.
- A blank/`null` `imageUrl` means emoji-only.
- Deleting or hiding an avatar only changes the catalog and picker; users who
  already selected it keep their current picture.
- The public list never exposes hidden entries.

### Backend API

Module: `backend/src/modules/avatars/`

| Method | Path | Permission | Behaviour |
|---|---|---|---|
| `GET` | `/api/v1/avatars` | Public | Active avatars only, ordered by `sortOrder`, `createdAt` |
| `GET` | `/api/v1/avatars/admin` | `media:read` | Every avatar, including hidden ones (admin/mobile editor) |
| `POST` | `/api/v1/avatars` | `media:create` | Create from `emoji`, optional `imageUrl`, `sortOrder`, `isActive` |
| `PUT` | `/api/v1/avatars/:id` | `media:update` | Partial update; `imageUrl: null` clears the image |
| `DELETE` | `/api/v1/avatars/:id` | `media:delete` | Remove an entry |
| `POST` | `/api/v1/avatars/upload` | `media:create` | Multipart `files` (up to 100) |

Validation (`avatar.validation.ts`):

- `emoji` — trimmed, required on create, max 20 characters.
- `imageUrl` — `http(s)` URL, `/relative` path, or `folder/file.ext`; max 2048.
- `sortOrder` — integer.
- `isActive` — boolean.

Example payloads (admin/editor bearer token required).

Create — `POST /api/v1/avatars`:

```json
{ "emoji": "🦁", "imageUrl": null, "sortOrder": 3, "isActive": true }
```

Edit — `PUT /api/v1/avatars/:id` (partial; `imageUrl: null` clears the image):

```json
{ "emoji": "Lion", "imageUrl": "avatars/lion.webp", "sortOrder": 5 }
```

Hide — the same `PUT` accepts just the visibility flag:

```json
{ "isActive": false }
```

Bulk upload:

- JPG, PNG, WebP or GIF, **max 5 MB per file**, up to 100 files.
- Each image is auto-rotated, cropped to **256 × 256**, converted to **WebP
  (quality 85)** and stored under `avatars/`.
- The label is derived from the filename; `sortOrder` is appended after the
  current maximum.

Responses use the standard envelope `{ success, data, message }`. Missing or
invalid input returns `400`, permission failures `403`, duplicates `409`.

### Admin web

Page: `admin/src/pages/avatars/AvatarsPage.tsx` → `/avatars`
(visible to `super_admin`, `admin`, `editor`). Production:
`https://naik.bariisaatv.com/#/avatars`.

- Upload one or more images, or a whole folder.
- Add a manual avatar with emoji + optional image URL.
- Grid of avatars with image/emoji, active/hidden chip, sort order and actions.
- **Click a card** → **Avatar details**: large preview, ID, emoji/label, resolved
  image URL, sort order, status, created/updated timestamps.
- **Edit** (pencil or the dialog button): emoji/label, image URL, sort order and
  active/hidden; saved with `PUT /avatars/:id`.
- Hide/show and delete with confirmation.
- Sort order is the list editor: lower numbers appear first in the app picker.

### Mobile app

Module: `mobile/lib/features/avatar_admin/`

- Route `/avatar-studio`; entry **Profile → Manage Avatars**.
- Only shown for `super_admin`, `admin` and `editor` roles. The route is
  protected and non-admin accounts see a calm “Admin access required” state.
- Roles come from the login response and are preserved across session restore
  and profile refresh (`UserModel.roles`, `canManageAvatars`).
- List with **All / Active / Hidden** filters and pull-to-refresh.
- Tap an avatar → detail sheet with the same metadata as the web editor.
- Edit emoji/label, image URL, sort order and active/hidden.
- Add a new emoji/image-URL avatar; delete with confirmation.
- Mobile does **not** upload image files; bulk image/folder upload stays in the
  admin web page. Any avatar edited or hidden in either place is reflected in
  the other on the next fetch.

Public picker usage:

- `SignupScreen` step 4 fetches `GET /avatars` and falls back to bundled emojis
  when the catalog is empty/offline.
- `EditProfileScreen` offers the same catalog plus a camera upload for a
  personal photo.
- Existing selections are stored on the user (`avatarUrl`), not by foreign key,
  so catalog edits never break a saved profile.

### Permissions

| Action | Permission | Seeded roles |
|---|---|---|
| View all avatars | `media:read` | `super_admin`, `admin`, `editor` |
| Create / upload | `media:create` | `super_admin`, `admin`, `editor` |
| Edit / reorder / hide | `media:update` | `super_admin`, `admin`, `editor` |
| Delete | `media:delete` | `super_admin`, `admin`, `editor` |
| View active catalog | public | everyone (including guests) |

### Code map

| Layer | Files |
|---|---|
| Backend | `backend/src/modules/avatars/{avatar.routes,avatar.controller,avatar.service,avatar.validation}.ts`, `backend/prisma/schema.prisma` |
| Admin web | `admin/src/pages/avatars/AvatarsPage.tsx` |
| Mobile editor | `mobile/lib/features/avatar_admin/{domain,data,presentation}/` |
| Mobile picker | `mobile/lib/features/auth/presentation/signup_screen.dart`, `mobile/lib/features/profile/presentation/edit_profile_screen.dart` |
| Mobile roles/nav | `mobile/lib/shared/models/models.dart`, `mobile/lib/features/profile/presentation/profile_screen.dart`, `mobile/lib/core/navigation/app_router.dart` |

---

## Iconography

The mobile app ships its **own SVG icon system** in two styles. Names match the
original Material names (`access_time_rounded`, `favorite_rounded`, …) so a
screen can switch with one prefix change:

| | **Mono** | **Kids** |
|---|---|---|
| Look | Tintable chunky line/solid icon | Colourful circular sticker badge |
| Colours | `currentColor` / `IconTheme` | Fixed brand palette (yellow, blue, mint, red, purple, amber) |
| File | `mobile/assets/icons/bariisaa/*.svg` | `mobile/assets/icons/kids/*.svg` |
| Dart | `AppIcon(AppIcons.x)` | `KidIcon(KidIcons.x)` |
| Use on | Parent Zone, auth, subscription/payment, Avatar Studio, utility screens | Bottom nav, Home/discovery, Library, books, storytelling, music, players, favorites |

![Mono icon set](docs/assets/icons-mono.png)

![Kids sticker icon set](docs/assets/icons-kids.png)

The SVGs are generated from Flutter's Material glyph outlines, then given the
Bariisaa style: 24×24 viewBox, rounded shapes, `< 3 KB` each, no external fonts
or images. Solid/outline pairs keep their own names (`favorite_border_rounded`
vs `favorite_rounded`, `visibility_off_rounded`, etc.).

### 3D navigation icons

The bottom bar uses five custom **3D sticker illustrations** instead of flat
glyphs: Home (house), Library (open book), **Leaderboard (gold trophy)** in the
centre, Downloads (download box) and Profile (child face). They are drawn natively with a `CustomPainter` so each part can
move independently.

![3D navigation icons](docs/assets/nav-3d-icons.png)

| Icon | Tap animation |
|---|---|
| Home | Roof bounce, door opens, windows pop, bushes wiggle, smoke puffs |
| Library | Page flip, star spins |
| Downloads | Yellow arrow drops into the box, box squashes, sparkles |
| Leaderboard | Trophy lifts, star spins, confetti pops |
| Profile | Head tilts, eyes blink twice, mouth pops |

- File: `mobile/lib/shared/icons/nav_3d_icons.dart`
- Selected icon grows from 42 ? 58 px with a gold label; unselected icons are
  muted.
- A coloured particle burst plays around the tapped icon.
- The tapped animation is carried across route changes via `nav3dTapNotice`, so
  the new screen's nav still plays it.
- Reduced motion disables the per-part animation and the burst.
- The centre tab opens the public **Leaderboard** screen (`/leaderboard`).
- The Profile tab now shows the 3D face instead of the user's uploaded avatar.

### Leaderboard screen

The centre tab opens `/leaderboard`, a public screen backed by
`GET /api/v1/my-captain/leaderboard` (optional auth). It shows:

- a gold trophy header,
- a top-3 podium (gold / silver / bronze rank badges),
- the remaining ranks with avatar, name and score,
- pull-to-refresh, a friendly empty state and an error/retry state.

Entries are managed by admins in **My Captain** (`playerName`, `score`, `rank`,
optional `avatarUrl`). No mobile auth is required to view the board.

### Dart API

```dart
import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:naik_mobile/shared/icons/kid_icons.dart';
import 'package:naik_mobile/shared/icons/animated_icon_button.dart';

AppIcon(AppIcons.search_rounded, size: 24, color: CalmTokens.ink)
KidIcon(KidIcons.home_rounded, size: 28)
TapAnimatedIcon(
  icon: isFavorite ? AppIcons.favorite_rounded : AppIcons.favorite_border_rounded,
  asset: AppIcons.assets[AppIcons.favorite_rounded.codePoint],
  selected: isFavorite,
  selectedIcon: AppIcons.favorite_rounded,
  selectedAsset: AppIcons.assets[AppIcons.favorite_rounded.codePoint],
  onTap: toggleFavorite,
)
```

- `AppIcon` reads `IconTheme.size/color` and tints the SVG with `srcIn`.
- `KidIcon` keeps the badge colours and ignores tint.
- `AppIcons.assets` / `KidIcons.assets` map a codepoint to `IconAsset(asset, name)`.
- `TapAnimatedIcon` is the animation primitive; `AppIcon`/`KidIcon` use it
  automatically.

### Tap animations

Every icon plays a short preset when pressed (or when its parent button is
pressed — `TapAnimatedIcon` listens without stealing the gesture). The callback
runs **immediately**; animation never delays navigation or playback.

| Family | Preset examples |
|---|---|
| Default | `squish` (1 → 0.85 → 1.12 → 1 elastic settle) |
| Hearts / stars / gifts | `hearts`, `starTwinkle`, `giftHop` particle bursts |
| Bookmark | `bookmarkDrop` |
| Bell / phone | `bellRing`, `phoneRing` |
| Lock / delete | `lockShake`, `wiggle` |
| Shield / verified / badge | `shine` sweep |
| Checks / downloads | `drawCheck` stroke draw-on |
| Play / pause / skip | `playPulse`, `pauseSquash`, directional nudges |
| Refresh / history / replay | `rotateCw`, `rotateCcw` |
| Arrows / chevrons | directional 5 px nudges |
| Add / close | 90° rotate + pop |
| Settings / tune / grid | `settingsSpin`, `tuneSlide`, `gridPop` |
| Eye / visibility | `eyeBlink` |
| Book / folder / home | `bounce` / cover squash |
| Camera | `flash` (single soft flash) |

`lib/shared/icons/icon_presets.dart` maps each icon name to a preset; override
anywhere with `preset: IconAnimationPreset.bellRing`. Reduced-motion replaces
the preset with a 100 ms scale/fade and disables haptics. Minimum tap target is
48×48 dp for standalone animated icons.

### Adding a new icon

1. Add the SVG to both folders (already registered in `pubspec.yaml`):
   - `mobile/assets/icons/bariisaa/my_icon.svg`
   - `mobile/assets/icons/kids/my_icon.svg` (badge version, or use the generator)
2. Add one entry to each class in
   `lib/shared/icons/app_icons.dart` and `kid_icons.dart`:
   ```dart
   static const IconData my_icon =
       IconData(0xf0000, fontFamily: 'MaterialIcons');
   ```
   and add the asset to `assets`:
   ```dart
  0xf0000: const IconAsset('assets/icons/bariisaa/my_icon.svg', 'my_icon'),
   ```
3. Use `AppIcon(AppIcons.my_icon)` or `KidIcon(KidIcons.my_icon)`.

To regenerate the whole set from the Material font instead, add the name to
`tools/icon_names.txt` (the stable source after migration) and run:

```bash
python tools/generate_bariisaa_icons.py   # needs fontTools + Flutter SDK
python tools/gen_dart_icons.py
node tools/render_icon_previews.js        # uses backend/node_modules/sharp
```

### Migration tool

```bash
python tools/migrate_icons.py              # dry run
python tools/migrate_icons.py --write      # apply
python tools/migrate_icons.py --write --style kids   # force kids style
```

It preserves CRLF/LF, adds the import, converts `Icon(Icons.x)` to
`AppIcon(AppIcons.x)` or `KidIcon(KidIcons.x)`, and lists remaining `IconData`
or variable-icon spots for manual review. The repo is already migrated; the
tool stays for future screens.

### Gallery and contrast

- Dev-only gallery: `/icon-gallery` (renders only when dev mode is enabled).
  It shows every icon in both styles on yellow, white and navy, with a reduced
  motion toggle.
- Contrast: white on the original mint `#4FD1A5` was only 1.91:1, so the badge
  mint was darkened to **`#2FA67D` (3.06:1 with white)**. Purple uses
  **`#8A6BD0` (4.12:1)**. Blue `#2196F3` reaches 3.12:1. Yellow and amber badges
  use navy glyphs (8.9:1 / 8.2:1).

### Name mapping (original Material names)

The 139 source names are kept identical to Material for migration. This sheet
shows the original Material glyphs used to generate the SVGs:

![Original Material name mapping](docs/assets/material-icons-used.png)

> Runtime uses the SVG set above. The table below is the name/usage map for
> future migrations. `AnimatedIcons.play_pause` is still used by the video
> player for the play/pause morph.

### Brand and fallback assets

| Asset | Used for |
|---|---|
| `assets/images/logo.png` | Non-Home app bars, splash and the `B` fallback when the logo cannot decode |
| `assets/images/mascot_avatar.png` | `ClayAvatar` fallback for profile avatars without a photo |
| `assets/images/theme_avatar_fallback.png` | Per-screen theme avatar fallback |
| `assets/images/theme_bg_fallback.png` | Per-screen theme background fallback |
| `assets/images/app_bg.jpg` | Legacy decorative background asset |
| Admin-managed avatar images | Signup step 4 / Edit Profile catalog (emoji or 256×256 WebP) |

### Admin web icon set

The React admin uses **Lucide React** (`lucide-react`) for its sidebar, tables
and dialogs. 111 unique icons are imported:

```text
Activity, AlertCircle, AlertTriangle, ArrowLeft, ArrowUpRight, BarChart3, Bell,
Blocks, BookMarked, BookOpen, Bookmark, Calendar, Check, CheckCircle,
CheckCircle2, CheckSquare, ChevronDown, ChevronLeft, ChevronRight, ChevronUp,
Clapperboard, Clock, Cloud, Cpu, CreditCard, Database, Delete, Download,
Droplets, Edit, Edit3, ExternalLink, Eye, EyeOff, File, FileAudio, FileDown,
FileImage, FileText, FileVideo, Folder, FolderOpen, FolderPlus, Globe, Grid3X3,
GripVertical, HardDrive, Headphones, Heart, Image, ImageIcon, ImagePlus, Inbox,
Key, LayoutDashboard, LayoutGrid, Library, Lightbulb, List, ListOrdered, Loader2,
Lock, LockOpen, LogOut, Mail, MapPin, Maximize2, Medal, Megaphone, Monitor, Music,
PenTool, Pencil, Phone, Play, Plus, RefreshCw, Repeat, RotateCcw, Save, ScrollText,
Search, Send, Server, Settings, ShieldAlert, ShieldCheck, SlidersHorizontal,
Smartphone, Smile, Sparkles, Square, Star, Stethoscope, Tag, Timer, Trash2,
TrendingDown, TrendingUp, Trophy, Upload, User, UserCog, UserRound, Users, Video,
Wifi, WifiOff, X, XCircle, Zap
```

### Full mobile inventory

<details>
<summary><strong>139 Material icons, with usage count and source files</strong></summary>

| Icon | Uses | Where used |
|---|---:|---|
| `Icons.access_time_rounded` | 2 | features/storytelling/presentation/story_detail_screen.dart, features/subscription/presentation/plans_screen.dart |
| `Icons.account_balance_wallet_rounded` | 3 | features/subscription/presentation/payment_screen.dart |
| `Icons.add_rounded` | 3 | features/avatar_admin/presentation/avatar_admin_screen.dart, features/parent/presentation/parent_pin_screen.dart |
| `Icons.alternate_email_rounded` | 2 | features/auth/presentation/signup_screen.dart, features/profile/presentation/edit_profile_screen.dart |
| `Icons.arrow_back` | 1 | features/ebook_reader/presentation/ebook_reader_screen.dart |
| `Icons.arrow_back_ios_new` | 1 | features/auth/presentation/signup_screen.dart |
| `Icons.arrow_back_rounded` | 12 | features/author_profile/presentation/author_profile_screen.dart, features/discovery/presentation/book_detail_screen.dart +10 |
| `Icons.arrow_downward_rounded` | 1 | shared/animations/animated_widgets.dart |
| `Icons.arrow_forward_ios` | 1 | shared/widgets/shared_widgets.dart |
| `Icons.arrow_forward_ios_rounded` | 3 | features/books/presentation/books_screen.dart, features/parent/presentation/parent_identity_screen.dart |
| `Icons.arrow_forward_rounded` | 3 | features/parent/presentation/parent_identity_screen.dart, features/parent/presentation/parent_pin_screen.dart +1 |
| `Icons.auto_awesome_rounded` | 2 | features/books/presentation/books_screen.dart, features/parent/presentation/parent_zone_screen.dart |
| `Icons.auto_stories` | 5 | features/audio_player/presentation/audio_player_screen.dart, features/discovery/presentation/book_detail_screen.dart +1 |
| `Icons.auto_stories_rounded` | 6 | features/books/presentation/books_screen.dart, features/books/presentation/books_widgets.dart +4 |
| `Icons.badge_rounded` | 3 | features/parent/presentation/national_id_consent_screen.dart, features/parent/presentation/parent_identity_screen.dart +1 |
| `Icons.bedtime_rounded` | 4 | features/audio_player/presentation/audio_player_screen.dart, features/music/presentation/music_player_screen.dart |
| `Icons.book` | 1 | features/history/presentation/history_screen.dart |
| `Icons.bookmark_add_rounded` | 1 | features/ebook_reader/presentation/ebook_reader_screen.dart |
| `Icons.bookmark_border_rounded` | 2 | features/audio_player/presentation/audio_player_screen.dart, features/storytelling/presentation/story_detail_screen.dart |
| `Icons.bookmark_outline_rounded` | 2 | features/media/presentation/video_player_screen.dart, features/storytelling/presentation/story_detail_screen.dart |
| `Icons.bookmark_rounded` | 3 | features/media/presentation/video_player_screen.dart, features/storytelling/presentation/story_detail_screen.dart |
| `Icons.camera_alt` | 1 | features/profile/presentation/edit_profile_screen.dart |
| `Icons.camera_alt_rounded` | 1 | features/profile/presentation/profile_screen.dart |
| `Icons.chat_bubble_outline` | 1 | features/discovery/presentation/book_detail_screen.dart |
| `Icons.check` | 2 | features/habits/presentation/habits_screen.dart, features/music/presentation/music_player_screen.dart |
| `Icons.check_circle_rounded` | 11 | features/discovery/presentation/book_detail_screen.dart, features/subscription/presentation/payment_screen.dart +4 |
| `Icons.check_rounded` | 6 | features/auth/presentation/signup_screen.dart, features/books/presentation/books_widgets.dart +4 |
| `Icons.chevron_right` | 1 | features/history/presentation/history_screen.dart |
| `Icons.chevron_right_rounded` | 9 | features/audio_player/presentation/audio_player_screen.dart, features/ebook_reader/presentation/ebook_reader_screen.dart +5 |
| `Icons.circle` | 1 | features/parent/presentation/parent_zone_screen.dart |
| `Icons.close` | 1 | features/ebook_reader/presentation/ebook_reader_screen.dart |
| `Icons.close_rounded` | 6 | features/avatar_admin/presentation/avatar_admin_screen.dart, features/parent/presentation/national_id_browser_screen.dart +4 |
| `Icons.cloud_off_rounded` | 1 | features/avatar_admin/presentation/avatar_admin_screen.dart |
| `Icons.delete` | 1 | features/history/presentation/history_screen.dart |
| `Icons.delete_outline` | 1 | features/ebook_reader/presentation/ebook_reader_screen.dart |
| `Icons.delete_outline_rounded` | 1 | features/avatar_admin/presentation/avatar_admin_screen.dart |
| `Icons.delete_sweep` | 1 | features/history/presentation/history_screen.dart |
| `Icons.devices_rounded` | 1 | features/profile/presentation/profile_screen.dart |
| `Icons.diamond_rounded` | 1 | features/subscription/presentation/plans_screen.dart |
| `Icons.done_all` | 2 | features/messaging/presentation/chat_room_screen.dart, features/notifications/presentation/notifications_screen.dart |
| `Icons.download_done_rounded` | 7 | features/media/presentation/video_player_screen.dart, features/media/presentation/youtube_style_player.dart +3 |
| `Icons.download_outlined` | 1 | features/offline/presentation/download_manager_screen.dart |
| `Icons.download_rounded` | 10 | features/discovery/presentation/book_detail_screen.dart, features/media/presentation/video_player_screen.dart +6 |
| `Icons.edit_rounded` | 2 | features/avatar_admin/presentation/avatar_admin_screen.dart, features/profile/presentation/profile_screen.dart |
| `Icons.email_rounded` | 2 | features/profile/presentation/edit_profile_screen.dart, features/profile/presentation/profile_screen.dart |
| `Icons.error_outline` | 1 | features/music/presentation/music_player_screen.dart |
| `Icons.error_outline_rounded` | 9 | features/avatar_admin/presentation/avatar_admin_screen.dart, features/media/presentation/video_player_screen.dart +6 |
| `Icons.expand_more_rounded` | 1 | features/discovery/presentation/book_detail_screen.dart |
| `Icons.explore_rounded` | 2 | features/favorites/presentation/favorites_screen.dart, features/offline/presentation/download_manager_screen.dart |
| `Icons.face_outlined` | 1 | features/auth/presentation/signup_screen.dart |
| `Icons.face_retouching_natural` | 1 | features/avatar_admin/presentation/avatar_admin_screen.dart |
| `Icons.face_retouching_natural_rounded` | 2 | features/profile/presentation/edit_profile_screen.dart, features/profile/presentation/profile_screen.dart |
| `Icons.favorite_border_rounded` | 4 | features/favorites/presentation/favorites_screen.dart, features/media/presentation/video_player_screen.dart +2 |
| `Icons.favorite_rounded` | 4 | features/media/presentation/video_player_screen.dart, features/profile/presentation/profile_screen.dart +2 |
| `Icons.folder_open_rounded` | 1 | features/discovery/presentation/book_detail_screen.dart |
| `Icons.forward_10_rounded` | 1 | features/media/presentation/youtube_style_player.dart |
| `Icons.forward_30_rounded` | 2 | features/audio_player/presentation/audio_player_screen.dart, features/music/presentation/music_player_screen.dart |
| `Icons.fullscreen_exit_rounded` | 2 | features/media/presentation/video_player_screen.dart, features/media/presentation/youtube_style_player.dart |
| `Icons.fullscreen_rounded` | 2 | features/media/presentation/video_player_screen.dart, features/media/presentation/youtube_style_player.dart |
| `Icons.graphic_eq_rounded` | 2 | features/audio_player/presentation/audio_player_screen.dart, features/music/presentation/music_player_screen.dart |
| `Icons.grid_view_rounded` | 1 | shared/widgets/shared_widgets.dart |
| `Icons.headphones` | 2 | shared/widgets/shared_widgets.dart |
| `Icons.headphones_rounded` | 6 | features/discovery/presentation/book_detail_screen.dart, features/discovery/presentation/discovery_screen.dart +2 |
| `Icons.help_outline_rounded` | 1 | features/parent/presentation/parent_pin_screen.dart |
| `Icons.history` | 1 | features/history/presentation/history_screen.dart |
| `Icons.history_rounded` | 1 | features/profile/presentation/profile_screen.dart |
| `Icons.home_rounded` | 1 | shared/widgets/shared_widgets.dart |
| `Icons.info_outline_rounded` | 2 | features/parent/presentation/parent_pin_screen.dart, features/subscription/presentation/payment_screen.dart |
| `Icons.keyboard_arrow_down` | 2 | features/audio_player/presentation/audio_player_screen.dart, features/music/presentation/music_player_screen.dart |
| `Icons.keyboard_arrow_down_rounded` | 1 | features/books/presentation/books_widgets.dart |
| `Icons.language_rounded` | 2 | features/profile/presentation/edit_profile_screen.dart, features/profile/presentation/profile_screen.dart |
| `Icons.local_offer_rounded` | 1 | features/subscription/presentation/payment_screen.dart |
| `Icons.lock_open_rounded` | 1 | features/subscription/presentation/paywall_screen.dart |
| `Icons.lock_outline_rounded` | 5 | features/auth/presentation/login_screen.dart, features/auth/presentation/signup_screen.dart +3 |
| `Icons.lock_person_rounded` | 1 | features/parent/presentation/national_id_consent_screen.dart |
| `Icons.lock_rounded` | 14 | features/avatar_admin/presentation/avatar_admin_screen.dart, features/books/presentation/books_screen.dart +9 |
| `Icons.login_rounded` | 3 | features/auth/presentation/login_screen.dart, features/parent/presentation/parent_identity_screen.dart +1 |
| `Icons.logout_rounded` | 2 | features/parent/presentation/parent_zone_screen.dart, features/profile/presentation/profile_screen.dart |
| `Icons.mail_outline_rounded` | 4 | features/parent/presentation/national_id_browser_screen.dart, features/parent/presentation/national_id_consent_screen.dart +1 |
| `Icons.medical_services_rounded` | 2 | features/books/presentation/books_screen.dart, features/books/presentation/books_widgets.dart |
| `Icons.menu_book_rounded` | 14 | features/books/presentation/books_screen.dart, features/books/presentation/books_widgets.dart +4 |
| `Icons.more_horiz_rounded` | 1 | features/audio_player/presentation/audio_player_screen.dart |
| `Icons.music_note` | 6 | features/music/presentation/music_player_screen.dart, features/music/presentation/music_screen.dart |
| `Icons.music_note_rounded` | 4 | features/books/presentation/books_screen.dart, features/books/presentation/books_widgets.dart +2 |
| `Icons.notifications_rounded` | 2 | features/books/presentation/books_screen.dart, features/discovery/presentation/discovery_screen.dart |
| `Icons.open_in_new` | 2 | features/music/presentation/music_player_screen.dart |
| `Icons.open_in_new_rounded` | 1 | features/parent/presentation/national_id_consent_screen.dart |
| `Icons.password_rounded` | 2 | features/parent/presentation/parent_pin_screen.dart, features/parent/presentation/parent_zone_screen.dart |
| `Icons.pause_circle_filled_rounded` | 1 | features/media/presentation/video_player_screen.dart |
| `Icons.pause_rounded` | 3 | shared/animations/animated_widgets.dart, shared/widgets/shared_widgets.dart |
| `Icons.person_add_rounded` | 1 | features/messaging/presentation/conversations_list_screen.dart |
| `Icons.person_outline_rounded` | 1 | features/auth/presentation/login_screen.dart |
| `Icons.person_rounded` | 5 | features/auth/presentation/signup_screen.dart, features/parent/presentation/parent_zone_screen.dart +3 |
| `Icons.phone_android_rounded` | 2 | features/subscription/presentation/payment_screen.dart |
| `Icons.phone_rounded` | 2 | features/profile/presentation/edit_profile_screen.dart, features/profile/presentation/profile_screen.dart |
| `Icons.photo_camera_rounded` | 1 | features/profile/presentation/edit_profile_screen.dart |
| `Icons.photo_library_rounded` | 1 | features/profile/presentation/edit_profile_screen.dart |
| `Icons.picture_as_pdf_rounded` | 3 | features/music/presentation/music_player_screen.dart |
| `Icons.pin_rounded` | 3 | features/parent/presentation/parent_identity_screen.dart, features/parent/presentation/parent_pin_screen.dart |
| `Icons.play_arrow_rounded` | 13 | features/discovery/presentation/discovery_screen.dart, features/music/presentation/music_screen.dart +5 |
| `Icons.play_circle_fill_rounded` | 2 | features/media/presentation/video_player_screen.dart, features/storytelling/presentation/story_detail_screen.dart |
| `Icons.play_circle_outline_rounded` | 1 | features/music/presentation/music_screen.dart |
| `Icons.receipt_long_rounded` | 5 | features/parent/presentation/parent_zone_screen.dart, features/profile/presentation/profile_screen.dart +1 |
| `Icons.redeem_rounded` | 1 | features/discovery/presentation/book_detail_screen.dart |
| `Icons.refresh` | 1 | shared/widgets/shared_widgets.dart |
| `Icons.refresh_rounded` | 7 | features/avatar_admin/presentation/avatar_admin_screen.dart, features/media/presentation/video_player_screen.dart +5 |
| `Icons.remove_red_eye_rounded` | 2 | features/discovery/presentation/book_detail_screen.dart, features/storytelling/presentation/story_detail_screen.dart |
| `Icons.replay_10_rounded` | 3 | features/audio_player/presentation/audio_player_screen.dart, features/media/presentation/youtube_style_player.dart +1 |
| `Icons.replay_rounded` | 1 | features/media/presentation/youtube_style_player.dart |
| `Icons.restore_rounded` | 2 | features/profile/presentation/profile_screen.dart |
| `Icons.schedule_rounded` | 2 | features/music/presentation/music_screen.dart, features/storytelling/presentation/storytelling_screen.dart |
| `Icons.search` | 1 | features/messaging/presentation/conversations_list_screen.dart |
| `Icons.search_rounded` | 4 | features/books/presentation/books_screen.dart, features/discovery/presentation/discovery_screen.dart +1 |
| `Icons.send_rounded` | 1 | features/messaging/presentation/chat_room_screen.dart |
| `Icons.settings_rounded` | 1 | features/profile/presentation/profile_screen.dart |
| `Icons.share_rounded` | 2 | features/media/presentation/video_player_screen.dart, features/storytelling/presentation/story_detail_screen.dart |
| `Icons.shield_outlined` | 1 | features/parent/presentation/national_id_consent_screen.dart |
| `Icons.shield_rounded` | 6 | features/books/presentation/books_screen.dart, features/books/presentation/books_widgets.dart +4 |
| `Icons.skip_next_rounded` | 3 | features/audio_player/presentation/audio_player_screen.dart, features/music/presentation/music_player_screen.dart +1 |
| `Icons.skip_previous_rounded` | 2 | features/audio_player/presentation/audio_player_screen.dart, features/music/presentation/music_player_screen.dart |
| `Icons.sms_outlined` | 1 | features/parent/presentation/parent_identity_screen.dart |
| `Icons.speed_rounded` | 3 | features/audio_player/presentation/audio_player_screen.dart, features/media/presentation/youtube_style_player.dart +1 |
| `Icons.star` | 1 | features/reviews/presentation/write_review_screen.dart |
| `Icons.star_border` | 1 | features/reviews/presentation/write_review_screen.dart |
| `Icons.star_border_rounded` | 2 | features/discovery/presentation/book_detail_screen.dart |
| `Icons.star_outline` | 1 | shared/widgets/shared_widgets.dart |
| `Icons.star_rounded` | 8 | features/books/presentation/books_screen.dart, features/discovery/presentation/book_detail_screen.dart +3 |
| `Icons.task_alt_rounded` | 2 | features/books/presentation/books_screen.dart, features/books/presentation/books_widgets.dart |
| `Icons.text_fields` | 1 | features/ebook_reader/presentation/ebook_reader_screen.dart |
| `Icons.tune_rounded` | 3 | features/books/presentation/books_widgets.dart, features/ebook_reader/presentation/ebook_reader_screen.dart +1 |
| `Icons.verified_rounded` | 6 | features/parent/presentation/parent_identity_screen.dart, features/parent/presentation/parent_zone_screen.dart +3 |
| `Icons.verified_user_rounded` | 2 | features/parent/presentation/national_id_consent_screen.dart, features/parent/presentation/parent_identity_screen.dart |
| `Icons.video_library_rounded` | 1 | features/storytelling/presentation/storytelling_screen.dart |
| `Icons.visibility_off_rounded` | 4 | features/auth/presentation/login_screen.dart, features/auth/presentation/signup_screen.dart +1 |
| `Icons.visibility_rounded` | 3 | features/auth/presentation/login_screen.dart, features/auth/presentation/signup_screen.dart +1 |
| `Icons.volume_off_rounded` | 1 | features/splash/presentation/splash_screen.dart |
| `Icons.volume_up_rounded` | 1 | features/splash/presentation/splash_screen.dart |
| `Icons.wifi_off_rounded` | 4 | features/books/presentation/books_screen.dart, features/parent/presentation/national_id_browser_screen.dart +2 |
| `Icons.workspace_premium_rounded` | 16 | features/discovery/presentation/book_detail_screen.dart, features/music/presentation/music_screen.dart +8 |

</details>

---

## Project Structure

```
naik/
├── .github/workflows/          # CI/CD pipelines
│   ├── ci.yml                  # Lint, type-check, test
│   ├── deploy-android.yml      # Build AAB + deploy to Play Store
│   └── deploy-backend.yml      # Deploy backend via SSH + PM2
│
├── docs/                       # Documentation
│   ├── API_DOCS.md
│   ├── ARCHITECTURE.md
│   ├── DEPLOYMENT_GUIDE.md
│   ├── ERD.md
│   ├── MOBILE.md               # Mobile app documentation
│   ├── SECURITY_CHECKLIST.md
│   ├── SETUP_GUIDE.md
│   ├── SRS.md
│   ├── STORE_SUBMISSION.md
│   └── TESTING_GUIDE.md
│
├── backend/                    # Node.js/Express API
│   ├── src/
│   │   ├── config/             # Database, env, Firebase, payment, storage
│   │   ├── middleware/         # Auth, authorize, validate, rateLimiter, upload, auditLog
│   │   ├── modules/           # 23 route modules
│   │   │   ├── auth/          # Email/phone login, OTP, password reset (admin only)
│   │   │   ├── oauth/         # OAuth 2.0 Authorization Code + PKCE (retained)
│   │   │   │   ├── pkce.ts           # PKCE utilities
│   │   │   │   ├── oauth.routes.ts   # /oauth/authorize, /token, /revoke, /userinfo
│   │   │   │   ├── oauth.controller.ts
│   │   │   │   ├── oauth.service.ts
│   │   │   │   └── oauth.validation.ts
│   │   │   └── <module>/
│   │   │       ├── <module>.routes.ts
│   │   │       ├── <module>.controller.ts
│   │   │       ├── <module>.service.ts
│   │   │       └── <module>.validation.ts
│   │   ├── types/             # TypeScript types
│   │   ├── utils/             # crypto, email, otp, push, sms, signedUrl
│   │   ├── app.ts             # Express app setup (44 route groups)
│   │   └── server.ts          # Entry point
│   ├── prisma/
│   │   ├── schema.prisma      # 50+ models (incl. OAuthClient, AuthorizationCode, OAuthToken)
│   │   ├── seed.ts            # Default data + bariisaa-mobile OAuth client
│   │   └── migrations/
│   ├── .well-known/           # App Links / Universal Links verification
│   │   ├── assetlinks.json
│   │   └── apple-app-site-association
│   ├── test/
│   └── package.json
│
├── mobile/                     # Flutter mobile app
│   ├── lib/
│   │   ├── core/
│   │   │   ├── constants/     # App constants
│   │   │   ├── di/            # Dependency injection (get_it)
│   │   │   ├── navigation/    # GoRouter setup
│   │   │   ├── network/       # Dio API client
│   │   │   ├── security/      # Security service
│   │   │   ├── storage/       # Secure storage (dev-mode flag)
│   │   │   └── theme/         # Light/Dark/Parent themes
│   │   ├── features/          # Feature modules
│   │   │   └── <feature>/
│   │   │       ├── data/      # Repository
│   │   │       ├── domain/    # State classes
│   │   │       └── presentation/  # Cubit + Screen
│   │   ├── shared/
│   │   │   ├── models/        # All data models
│   │   │   ├── styles.dart       # Shared text styles (AppStyles)
│   │   │   └── widgets/       # shared_widgets, menu_all_screen
│   │   ├── firebase_options.dart
│   │   └── main.dart
│   ├── assets/
│   │   ├── icons/
│   │   │   ├── bariisaa/      # Mono SVG icons (tintable)
│   │   │   └── kids/          # Kids sticker-badge SVG icons
│   │   ├── images/            # Logo, screenshots
│   │   ├── videos/            # Launch video (declared in pubspec.yaml)
│   │   ├── fonts/             # NotoSansEthiopic, Roboto, NotoColorEmoji, Baloo2, Nunito
│   │   └── icons/
│   ├── android/
│   ├── ios/
│   ├── web/
│   └── pubspec.yaml
│
├── admin/                      # React admin panel (login-only)
│   ├── src/
│   │   ├── auth/              # Login page
│   │   ├── pages/             # 16+ admin page components
│   │   ├── components/        # Layout, DataTable, FileUpload, etc.
│   │   ├── services/          # Axios API client
│   │   ├── store/             # Zustand (auth, UI, notifications)
│   │   ├── types/             # TypeScript interfaces
│   │   └── theme/             # MUI theme
│   ├── public/
│   └── package.json
│
├── final.png                   # Screenshots
├── screen.png
├── screen2.png
├── screen_ok.png
├── screen_final.png
├── vrun.png
├── last.png
├── final2.png
├── s.png
└── README.md
```

---

## Commands Reference

### Mobile

```bash
cd mobile
flutter pub get              # Install dependencies
flutter run                  # Run on emulator (interactive)
flutter run -d <device-id>   # Run on specific device
flutter build apk --debug    # Build debug APK
flutter build apk --release  # Build release APK
flutter build appbundle      # Build AAB for Play Store
flutter analyze              # Run Dart analyzer
flutter test                 # Run unit tests
flutter clean                # Clear build cache
flutter pub outdated         # Check outdated packages
```

### Backend

```bash
cd backend
npm install                  # Install dependencies
npm run dev                  # Start dev server (ts-node-dev)
npm run build                # Compile TypeScript
npm start                    # Production server
npm test                     # Jest with coverage
npm run lint                 # ESLint
npm run prisma:studio        # Prisma GUI
npm run swagger              # Print/dump OpenAPI spec
npx prisma migrate deploy    # Apply migrations (use this, not migrate dev)
npx prisma db seed           # Seed default data
```

### Admin Panel

```bash
cd admin
npm install                  # Install dependencies
npm run dev                  # Vite dev server (port 5173)
npm run build                # Production build
npm run preview              # Preview production build
```

---

## Environment Variables

### Backend (`backend/.env`)

| Variable | Required | Description |
|----------|----------|-------------|
| `NODE_ENV` | No | `development` / `production` / `test` |
| `PORT` | No | API port (default `3000`) |
| `API_PREFIX` | No | API prefix (default `/api/v1`) |
| `DATABASE_URL` | Yes | PostgreSQL connection string |
| `JWT_ACCESS_SECRET` | Yes | Access-token signing secret (min 32 chars) |
| `JWT_REFRESH_SECRET` | Yes | Refresh-token signing secret (min 32 chars) |
| `JWT_ACCESS_EXPIRES_IN` | No | Access-token lifetime (default `15m`) |
| `JWT_REFRESH_EXPIRES_IN` | No | Refresh-token lifetime (default `30d`) |
| `CORS_ORIGIN` | No | Comma-separated allowed origins |
| `APP_URL` | Yes | Public origin used for callbacks/return URLs (e.g. `https://naik.bariisaatv.com`) |
| `ENCRYPTION_KEY` | Yes | 32+ char key for encrypted fields |
| `ENCRYPTION_IV_LENGTH` | No | AES IV length (default `16`) |
| `STRIPE_SECRET_KEY` | No | Stripe secret key |
| `STRIPE_WEBHOOK_SECRET` | No | Stripe webhook signing secret |
| `CHAPA_SECRET_KEY` | No | Chapa secret key |
| `CHAPA_WEBHOOK_SECRET` | No | Chapa webhook secret |
| `CHAPA_BASE_URL` | No | Default `https://api.chapa.co/v1` |
| `TELEBIRR_APP_KEY` | No | Telebirr app key |
| `TELEBIRR_APP_SECRET` | No | Telebirr app secret |
| `TELEBIRR_MERCHANT_ID` | No | Telebirr merchant ID |
| `TELEBIRR_BASE_URL` | No | Telebirr API base URL |
| `CHECHEPAY_API_KEY` | No | ChechePay **secret** key (`sk_test_?` / `sk_live_?`) |
| `CHECHEPAY_WEBHOOK_SECRET` | No | ChechePay webhook signing secret (`whsec_?`) |
| `CHECHEPAY_BASE_URL` | No | Default `https://merchant.chechepay.com/finance/api/v1` |
| `CHECHEPAY_CURRENCY` | No | Default `ETB` |
| `CHECHEPAY_TIMEOUT_MS` | No | Provider HTTP timeout (default `20000`) |
| `FAYDA_ISSUER` / `FAYDA_AUTHORIZATION_ENDPOINT` / `FAYDA_TOKEN_ENDPOINT` / `FAYDA_JWKS_URI` | No | Fayda/eSignet OIDC endpoints (National ID) |
| `FAYDA_CLIENT_ID` / `FAYDA_CLIENT_SECRET` | No | Fayda client credentials (server only) |
| `FAYDA_PRIVATE_KEY` / `FAYDA_PRIVATE_KEY_ALG` / `FAYDA_KEY_ID` | No | Optional `private_key_jwt` instead of a client secret |
| `FAYDA_REDIRECT_URI` / `FAYDA_SCOPE` / `FAYDA_TIMEOUT_MS` | No | Defaults `bariisaatv://fayda-callback`, `openid profile`, `15000` |
| `PARENT_ID_SUBJECT_PEPPER` | Prod | Long random pepper for the hashed Fayda subject |
| `S3_ENDPOINT` / `S3_REGION` / `S3_BUCKET` / `S3_ACCESS_KEY_ID` / `S3_SECRET_ACCESS_KEY` | Yes | S3-compatible object storage |
| `R2_ACCOUNT_ID` / `R2_ACCESS_KEY_ID` / `R2_SECRET_ACCESS_KEY` / `R2_BUCKET_NAME` / `R2_ENDPOINT` / `R2_PUBLIC_URL` | No | Cloudflare R2 for video (presigned direct uploads) |
| `FIREBASE_PROJECT_ID` / `FIREBASE_CLIENT_EMAIL` / `FIREBASE_PRIVATE_KEY` | No | Push notifications (FCM) |
| `SMTP_HOST` / `SMTP_PORT` / `SMTP_USER` / `SMTP_PASS` / `SMTP_FROM` | No | Email delivery |
| `AT_API_KEY` / `AT_USERNAME` / `AT_FROM` | No | Africa's Talking SMS |
| `TWILIO_ACCOUNT_SID` / `TWILIO_AUTH_TOKEN` / `TWILIO_PHONE_NUMBER` | No | Twilio SMS/OTP alternative |
| `GOOGLE_CLIENT_IDS` | No | Comma-separated Google OAuth client IDs |
| `RATE_LIMIT_WINDOW_MS` / `RATE_LIMIT_MAX_REQUESTS` / `AUTH_RATE_LIMIT_MAX` | No | Rate limiting |
| `MAX_LOGIN_ATTEMPTS` / `LOGIN_LOCKOUT_MINUTES` | No | Login lockout policy |
| `SEED_ADMIN_PASSWORD` | Prod | Required when seeding in production |

---

## Default Credentials

After running `npx prisma db seed`:

| Field | Value |
|-------|-------|
| **Admin Login** | `naik` |
| **Admin Password** | `naik123` (dev default) — **production requires `SEED_ADMIN_PASSWORD` env, seed aborts without it** |
| **Admin Role** | `super_admin` |

**Testing the admin login:** credentials `naik` / `naik123` work in the admin panel at `http://localhost:5173`.

**Seed also creates:**
- `super_admin`, `admin`, `editor`, `moderator` roles (legacy roles removed)
- Permission catalog: 20 resources x up to 4 actions (88 for super_admin)
- Default plans: Monthly ($4.99), Annual ($39.99)
- Default app settings
- `bariisaa-mobile` OAuth client (for PKCE authentication)

---

## Production deployment

Production is a single VPS (`76.13.48.245`) running Docker Compose behind Nginx and Let's Encrypt.

| Service | Container | Bind | Notes |
|---------|-----------|------|-------|
| API | `bariisaa-api` | `127.0.0.1:4000` | Node 22, runs `prisma migrate deploy` on start |
| Admin | `bariisaa-admin` | `127.0.0.1:4001` | Static React build served by Nginx |
| Database | `bariisaa-db` | internal `5432` | PostgreSQL 16, `bariisaa_pgdata` volume |
| Uploads | — | — | `bariisaa_uploads` volume mounted at `/app/uploads` |

Nginx terminates HTTPS and proxies:

- `/` to `127.0.0.1:4001` (admin SPA)
- `/api/` to `127.0.0.1:4000` (API)
- `/uploads/` to `127.0.0.1:4000`
- HTTP to HTTPS redirect, HSTS, gzip

### Deploy checklist

```bash
cd /opt/bariisaa-tv

# 1. Backup the database first
docker exec bariisaa-db pg_dump -U bariisaa -d naik_db | gzip > backups/naik_db_$(date +%s).sql.gz

# 2. Update code / configuration (secrets live in /opt/bariisaa-tv/.env, chmod 600)

# 3. Apply additive migrations + rebuild (migrations run automatically on start)
docker compose build bariisaa-api
docker compose up -d bariisaa-api

# 4. Verify
curl -fsS https://naik.bariisaatv.com/api/v1/health
docker logs --tail 30 bariisaa-api
```

Only restart the service that changed. The admin container, the database volume and unrelated projects on the host must not be touched.

### Mobile release build

```bash
cd mobile
flutter build apk --release
# artifact: build/app/outputs/flutter-apk/app-release.apk
```

The production API base URL is compiled from `AppConstants.prodBaseUrl` (`https://naik.bariisaatv.com/api/v1`). Override it for staging builds:

```bash
flutter build apk --release --dart-define=API_URL=https://staging.example.com/api/v1
```

Release signing uses `android/key.properties` when present; otherwise the debug key is used so the APK is still installable for smoke tests.

### Backups

- Database: nightly `pg_dump` stored under `/opt/bariisaa-tv/backups/`.
- Uploads: back up the `bariisaa_uploads` volume with
  `docker run --rm -v bariisaa_uploads:/data -v "$PWD":/backup alpine tar czf "/backup/uploads_$(date +%s).tar.gz" /data`.
- Certificates renew automatically via Certbot (`systemctl status certbot.timer`).

---

## License

Proprietary and confidential.

---

### Build Environment Notes

The Android toolchain has been upgraded (verified — debug + release APKs build and run):

| Component | Version | Notes |
|-----------|---------|-------|
| Gradle | 9.1.0 | `gradle-wrapper.properties` |
| Android Gradle Plugin (AGP) | 9.0.1 | `settings.gradle` (`android.builtInKotlin=false`, `android.newDsl=false`) |
| Kotlin | 2.3.20 | Built-in Kotlin plugin mode |
| JDK | 21 | Required by AGP 9; CI uses `java-version: 21` |

Release signing reads `mobile/android/key.properties` (git-ignored; falls back to debug signing when absent — see `mobile/android/app/build.gradle.kts`). ProGuard/R8 rules in `mobile/android/app/proguard-rules.pro` (incl. Play Core `-dontwarn` fix).

---

### Codebase Audit: Bugs, Anti-Patterns & Crashes

> Generated from a thorough static + structural analysis of `mobile/lib/`. Prioritizes **CRASHES** and **DATA LOSS** first.

### Summary Table

| # | Severity | Category | File | Issue |
|---|----------|----------|------|-------|
| 1 | **CRITICAL** | Audio | `audio_player/data/audio_handler.dart` | `BariisaaTvAudioHandler` has its own `AudioPlayer` instance, completely disconnected from `AudioPlayerCubit`'s `_player`. Background audio controls (OS media keys, lock screen) control a silent player while the UI player plays on a separate instance. |
| 2 | **CRITICAL** | Audio | `audio_player/presentation/audio_player_cubit.dart` | `play()`, `pause()`, `togglePlayPause()`, `seek()`, `skipForward()`, `skipBackward()`, `seekToChapter()`, `setPlaybackSpeed()` — all call `_player` methods without checking `_closed`. After `close()`, these throw `StateError`. |
| 3 | **CRITICAL** | Audio | `audio_player/presentation/audio_player_cubit.dart` | `loadBook()` emits `AudioPlayerLoading()` → `AudioPlayerLoaded()` without `if (isClosed)` guard. If the widget is disposed during async `setAudioSource()`, the second `emit()` throws `StateError`. |
| 4 | **CRITICAL** | Audio | `audio_player/presentation/audio_player_cubit.dart` | `setSleepTimer()`, `cancelSleepTimer()` call `emit()` without `isClosed` check. Called after `close()`, they throw. |
| 5 | **CRITICAL** | Audio | `audio_player/presentation/audio_player_cubit.dart` | `_startProgressSync()` creates `Timer.periodic(30s)` that captures `bookId`. If `loadBook()` is called with a different book, the old timer still fires `saveProgress` for the stale bookId until `_startProgressSync` cancels it (which it does, but only when `loadBook` is called again). |
| 6 | **CRITICAL** | Auth | `auth/presentation/auth_cubit.dart` | `_deepLinkHandler` is instantiated as `final DeepLinkHandler _deepLinkHandler = DeepLinkHandler()` (field initializer). This runs **before** `setupDependencies()` registers `getIt`, so `DeepLinkHandler._oauthClient._secureStorage` getter (which calls `getIt<SecureStorageService>()`) will throw if `_exchangeCode` is called before `setupDependencies`. |
| 7 | **CRITICAL** | Auth | `auth/presentation/auth_cubit.dart` | `_onAuthCallback()` is an async void function that calls `emit()` without `isClosed` guard. If `AuthCubit.close()` is called while the callback is mid-flight, `emit(AuthAuthenticated(...))` throws. |
| 8 | **CRITICAL** | Auth | `auth/presentation/auth_cubit.dart` | `login()`, `loginWithGoogle()`, `completeGuestSignup()` are `async void` (not `Future<void>`). Any uncaught exception is silently swallowed by Flutter's zone — no error is visible to the user. |
| 9 | **CRITICAL** | Auth | `auth/presentation/auth_cubit.dart` | `startLogin()` (PKCE OAuth) does **not** clear `code_verifier` on failure. If the user cancels or the flow fails, the `pkce_code_verifier` remains in secure storage indefinitely. `handleCallback` checks for it but never cleans up on error. |
| 10 | **CRITICAL** | Auth | `auth/presentation/auth_cubit.dart` | `handleCallback()` and `DeepLinkHandler._handleLink()` both independently exchange the OAuth code. Race condition: if both paths trigger, two `POST /oauth/token` requests fire simultaneously, potentially double-issuing tokens or causing a 409 conflict. |
| 11 | **CRITICAL** | Network | `core/network/api_client.dart` | `_refreshTokenInterceptor` checks `error.response?.statusCode == 401`. If `error.response` is null (network error, timeout), the condition fails and `handler.reject(error)` is called — **correct**. But if `refreshAccessToken()` itself throws a non-401 error (e.g., `Exception('No refresh token')`), it's caught in the outer catch, `_secureStorage.deleteAll()` is called, `onSessionExpired?.call()` fires — **this logs the user out even though the original request was not a 401**. |
| 12 | **CRITICAL** | Network | `core/network/api_client.dart` | `_authInterceptor` calls `await _secureStorage.read(key: AppConstants.accessTokenKey)` on **every single HTTP request**. Secure storage reads are expensive (platform channel IPC). This adds ~10-50ms latency to every API call. Should cache the token in memory and refresh from storage on token change. |
| 13 | **CRITICAL** | Navigation | `core/navigation/app_router.dart` | `AudioPlayerScreen` route builder does `state.extra as BookModel?` — if `extra` is not a `BookModel`, it throws a `CastError`. `MiniPlayerWidget` pushes with `extra: book`, but if any other code pushes to `/audio-player` without `extra`, it crashes with "No book provided". |
| 14 | **CRITICAL** | Navigation | `core/navigation/app_router.dart` | Same cast issue for `EbookReaderScreen`: `final book = state.extra as BookModel?` — any route to `/ebook-reader` without `extra: book` crashes. |
| 15 | **CRITICAL** | Widget | `features/ebook_reader/presentation/ebook_reader_screen.dart` | `BlocProvider(create: (_) => EbookReaderCubit(...))` is inside the `build` method of a `StatelessWidget`. Every parent rebuild creates a **new cubit**, leaking the previous one (and its `StreamSubscription`s from pdfrx). Should be at the route level or use `BlocProvider.value`. |
| 16 | **CRITICAL** | Widget | `features/ebook_reader/presentation/ebook_reader_screen.dart` | `PdfViewer.file()` / `PdfViewer.uri()` creates a new `PdfController` on every `build()`. The old controller is never disposed. `dispose()` only cancels `_scrollController` and `_fadeController` — **not the PDF controller**. |
| 17 | **CRITICAL** | Audio | `audio_player/presentation/audio_player_cubit.dart` | `_positionSub`, `_durationSub`, `_playerStateSub` are `StreamSubscription`s on `AudioPlayer` instance fields. In `close()`, `_player.dispose()` is called **before** `_positionSub?.cancel()`. `AudioPlayer.dispose()` may close the streams synchronously, making the cancellation a no-op. |
| 18 | **HIGH** | Audio | `audio_player/presentation/audio_player_cubit.dart` | `AudioPlayerCubit._closed` boolean is set to `true` in `close()`, but `AudioPlayer` methods (`play()`, `pause()`, etc.) are called without checking `_closed`. The `_closed` flag is checked in stream listeners but **not** in public methods. |
| 19 | **HIGH** | Audio | `audio_player/data/audio_handler.dart` | `BariisaaTvAudioHandler` is defined but **never registered** in `injection.dart` and **never initialized** in `main.dart`. `audio_service` package is a dependency but completely unused. Background audio, lock screen controls, and Bluetooth headset controls are non-functional. |
| 20 | **HIGH** | Audio | `audio_player/presentation/audio_player_cubit.dart` | `skipForward()` uses `current.inSeconds + AppConstants.audioSkipForward.toInt()`. If `AppConstants.audioSkipForward` is a `Duration` with non-zero milliseconds, `toInt()` truncates. Also, `seek()` with a `Duration` beyond the audio duration is not clamped. |
| 21 | **HIGH** | Auth | `auth/presentation/auth_cubit.dart` | `checkAuthStatus()` calls `await _repository.tryRefreshAccessToken()` without checking `isClosed`. If the cubit is closed during the refresh, `emit(AuthAuthenticated(...))` throws. |
| 22 | **HIGH** | Auth | `auth/presentation/auth_cubit.dart` | `continueAsGuest()` and `logout()` are `async void`. If `_repository.logout()` throws, the error is swallowed and `emit(AuthLoggedOut())` is never reached. |
| 23 | **HIGH** | Offline | `offline/data/offline_repository.dart` | `startDownload()` uses `final fileName = '${book.id}_${type}_$rawName'` — if two different books share the same ID (possible with soft-deleted books), files collide. The `pauseDownload` method uses `_cancelTokens['${bookId}_$type']` which may not match the key stored during `startDownload`. |
| 24 | **HIGH** | Offline | `offline/data/offline_repository.dart` | `clearAllDownloads()` calls `downloadDir.delete(recursive: true)` but `_cancelTokens` may have stale entries from completed downloads that were already removed from the manifest. `pauseDownload` is called for all tokens but some may have been removed by the `finally` block in `startDownload`. |
| 25 | **HIGH** | Offline | `offline/data/offline_repository.dart` | `resumeDownload()` re-fetches the book from the API (`GET /books/${item.bookId}`) instead of using the `DownloadItemModel` data already available. This wastes a network call and fails if the book was deleted. |
| 26 | **HIGH** | Offline | `offline/presentation/offline_cubit.dart` | `startDownload()` emits optimistic state update but `_repository.startDownload()` runs in the background. If `isClosed` is checked after the emit but before the download completes, the state update references stale data. |
| 27 | **HIGH** | Network | `core/network/api_client.dart` | If `refreshAccessToken()` succeeds but `_secureStorage.read(key: AppConstants.accessTokenKey)` returns null (storage race condition), the code falls into `throw Exception('Access token null after refresh')`. The catch block calls `_secureStorage.deleteAll()` and `onSessionExpired?.call()` — **logging out the user on a race condition**. |
| 28 | **HIGH** | Widget | `features/splash/presentation/splash_screen.dart` | `_timeoutTimer` calls `context.read<AuthCubit>()` after 5 seconds. If the `AuthCubit` was closed (e.g., app backgrounded), this throws `Bad state: Cannot read from a closed provider`. No `mounted` check before `context.read`. |
| 29 | **HIGH** | Widget | `features/splash/presentation/splash_screen.dart` | `_checkStatus()` is called without `await`. If the splash screen is disposed before `_checkStatus` completes, `context.read<OnboardingCubit>().enterGuestMode()` and `context.read<AuthCubit>().continueAsGuest()` execute on potentially stale contexts. |
| 30 | **HIGH** | Widget | `features/splash/presentation/splash_screen.dart` | `_timeoutTimer` fires and checks `state is AuthInitial || state is AuthLoading` — but `_checkStatus()` might still be running and emitting `AuthLoading`. Race condition between the timer and the async check. |
| 31 | **HIGH** | E-Book | `features/ebook_reader/presentation/ebook_reader_screen.dart` | `saveProgress()` is called every 15 seconds via `Timer.periodic` in `AudioPlayerCubit._startProgressSync`. No debounce. If the user is actively reading, this makes an API call every 15 seconds indefinitely. |
| 32 | **MEDIUM** | Audio | `audio_player/presentation/audio_player_screen.dart` | `AudioPlayerScreen.build` creates `BlocProvider.value(value: context.read<AudioPlayerCubit>()..loadBook(book))`. `loadBook(book)` is called every time the widget rebuilds (e.g., on rotation), restarting audio playback. |
| 33 | **MEDIUM** | Audio | `audio_player/presentation/audio_player_screen.dart` | `context.read<AudioPlayerCubit>().seek(...)` in `Slider.onChanged` — called on every finger drag. Creates excessive state emissions. Should debounce. |
| 34 | **MEDIUM** | Audio | `audio_player/presentation/mini_player_widget.dart` | `MiniPlayerWidget` pushes `AppRoutes.audioPlayer` with `extra: book` AND `AudioPlayerScreen` receives it and calls `loadBook(book)` again. The audio player resets on every tap. |
| 35 | **MEDIUM** | Widget | `features/ebook_reader/presentation/ebook_reader_screen.dart` | `_onScroll` listener in `initState` captures `widget.book`. If the book changes (e.g., deep link to a different book), the scroll listener still references the old `BookModel`. |
| 36 | **MEDIUM** | Widget | `shared/widgets/shared_widgets.dart` | `AnimatedLogo` widget extends `StatefulWidget` with `SingleTickerProviderStateMixin`. Its `_controller` is created with `duration: 1600ms` but never set to repeat by default (`loop` defaults to `false`). The animation plays once and stops. |
| 37 | **MEDIUM** | Widget | `features/auth/presentation/signup_screen.dart` | `BariiSignupScreen` uses `_answers` map (`Map<String, dynamic>`) without type safety. `_answers['age']` could be `null`, `int`, or `String`. `int.tryParse(_answers['age']?.toString() ?? '')` is fragile. |
| 38 | **MEDIUM** | Widget | `features/auth/presentation/signup_screen.dart` | `_nameController.addListener(() { setState(() {}); })` causes a rebuild on every keystroke just to check `_showNameError`. Should use `debounce` or only `setState` when `_showNameError` actually changes. |
| 39 | **MEDIUM** | Widget | `features/discovery/presentation/discovery_screen.dart` | `PageView.builder` with `onPageChanged: (i) => setState(() => _forYouPageIndex = i)` — if `books` list changes, `_forYouPageIndex` could go out of bounds. |
| 40 | **MEDIUM** | Network | `core/network/api_client.dart` | `refreshAccessToken()` does not check if the refresh token is expired before sending. If the refresh token is also expired, the server returns 401, which triggers the refresh interceptor again — **infinite loop** (the `_isRefreshing` flag prevents concurrent calls, but if the refresh itself fails, `handler.reject(error)` is called after `onSessionExpired`). |
| 41 | **LOW** | Security | `core/storage/secure_storage.dart` | `clearAll()` saves `has_used_guest` after `deleteAll()`. If the app crashes between `deleteAll()` and `setHasUsedGuest()`, the guest flag is lost. Should use atomic write. |
| 42 | **LOW** | Security | `core/storage/secure_storage.dart` | `isDevMode()` has a race condition: `_devModeChecked` is set to `true` after the first call, but the value is cached in `_devModeCache`. If `setDevMode()` is called later, `isDevMode()` returns stale data. |
| 43 | **LOW** | Network | `core/auth/oauth_client.dart` | `exchangeCode()` and `refreshTokens()` both create a new `Dio` instance each time. No connection pooling. Should reuse a single `Dio` instance. |
| 44 | **LOW** | Widget | `features/music/presentation/music_screen.dart` | `_openPlayer()` calls `context.read<MusicCubit>().resolvePlayUrl(id)` which calls `emit(state.copyWithResolvedUrl(...))`. If `state` is not `MusicLoaded`, the emit is skipped (guarded by `if (state is MusicLoaded)`), but `resolvePlayUrl` still returns the URL from the repository. The `BookModel` is constructed with `fileUrl: resolvedUrl ?? _s(track['audioUrl']) ?? ''` — if both are null, empty string, which causes `AudioPlayer.setAudioSource(AudioSource.uri(Uri.parse('')))` to fail. |
| 45 | **LOW** | Dependency | `mobile/pubspec.yaml` | `video_player: ^2.9.2` declared but `assets/videos/` was missing from `flutter.assets`. Fixed by adding `- assets/videos/` to `pubspec.yaml`. |
| 46 | **LOW** | Dependency | `mobile/pubspec.yaml` | `audio_service: ^0.18.17` declared but `audio_handler.dart` is never registered or used. Dead dependency. |
| 47 | **LOW** | UI | `features/ebook_reader/presentation/ebook_reader_screen.dart` | No `WillPopScope`/`PopScope` on the reader. Back button returns to the previous route, but `_fadeController` and `_scrollController` are disposed in `dispose()` — if the user pops and then navigates back, the controller is disposed and accessing it throws. |
| 48 | **LOW** | UI | `features/discovery/presentation/discovery_screen.dart` | `CachedNetworkImage` used without `cacheManager` configuration. Default cache has no size limit — could fill device storage over time. |

---

### Detailed Findings

#### Issue 1 — Audio Handler Disconnected (CRITICAL — Audio Broken)

**File:** `audio_player/data/audio_handler.dart`

The `BariisaaTvAudioHandler` extends `BaseAudioHandler` and creates its own `AudioPlayer()`. Meanwhile, `AudioPlayerCubit` creates a **separate** `AudioPlayer()`. These two players are never connected. So when the user taps play in the UI, `AudioPlayerCubit._player.play()` fires, but `BariisaaTvAudioHandler._player` remains silent. OS media controls, Bluetooth headset buttons, and lock screen controls all operate on the handler's silent player.

**Fix:** Register `BariisaaTvAudioHandler` as the audio handler for `audio_service`, and have `AudioPlayerCubit` use the handler's player instead of creating its own. Remove the separate `_player` from `AudioPlayerCubit`.

#### Issue 2–4 — Missing `isClosed` Guards (CRITICAL — Crashes on Navigate-Away)

**File:** `audio_player/presentation/audio_player_cubit.dart`

Every public method (`play`, `pause`, `seek`, `skipForward`, `skipBackward`, `setPlaybackSpeed`, `setSleepTimer`, `cancelSleepTimer`) calls `_player` methods and/or `emit()` without checking `if (isClosed)`. When the user navigates away from the audio player screen, `close()` runs and sets `_closed = true`. Any subsequent call (e.g., from a timer callback, from the mini-player, or from a `setState`-triggered rebuild) throws `StateError`.

**Fix:** Add `if (isClosed) return;` at the start of every public method. Use `if (!isClosed && state is AudioPlayerLoaded)` before every `emit()` call.

#### Issue 6 — DeepLinkHandler Instantiation Order (CRITICAL — Crash on Fresh Launch)

**File:** `auth/presentation/auth_cubit.dart` line 21

```dart
final DeepLinkHandler _deepLinkHandler = DeepLinkHandler();
```

`DeepLinkHandler` internally creates `OAuthClient`, which lazily calls `getIt<SecureStorageService>()`. If `DeepLinkHandler._exchangeCode()` is called before `setupDependencies()` registers `getIt`, this throws `GetItError: Unable to find instance`.

**Fix:** Move `_deepLinkHandler` initialization to `setupDependencies()` or use a nullable late initialization in `AuthCubit`:
```dart
late final DeepLinkHandler _deepLinkHandler;
// In constructor:
_deepLinkHandler = DeepLinkHandler();
```

#### Issue 15 — EbookReaderScreen Cubit Leaked on Rebuild (CRITICAL — Memory Leak)

**File:** `features/ebook_reader/presentation/ebook_reader_screen.dart`

`BlocProvider(create: (_) => EbookReaderCubit(...))` inside a `StatelessWidget.build()` creates a new cubit on every parent rebuild (e.g., theme change, rotation). Each cubit subscribes to pdfrx stream controllers that are never cancelled.

**Fix:** Move `BlocProvider` to the route level in `app_router.dart`, or use `BlocProvider.value` with a cached cubit from `get_it`.

#### Issue 16 — PDF Controller Never Disposed (CRITICAL — Memory Leak)

**File:** `features/ebook_reader/presentation/ebook_reader_screen.dart`

`PdfViewer.file()` / `PdfViewer.uri()` creates a `PdfController` internally. `_EbookReaderContentState.dispose()` cancels `_scrollController` and `_fadeController` but **never disposes the PDF controller**. On navigation away, the PDF controller's resources (rendered pages, native pdfium) leak.

**Fix:** Store the `PdfController` as a field and dispose it in `dispose()`.

#### Issue 30 — Refresh Token Infinite Loop (HIGH — Logout Storm)

**File:** `core/network/api_client.dart`

When `refreshAccessToken()` fails (e.g., refresh token expired), the catch block calls `_secureStorage.deleteAll()` and `onSessionExpired?.call()`. But `handler.reject(error)` is **not** called in the catch block — it falls through to the `finally` and then `handler.reject(error)` is NOT called. Wait, actually looking again: the `catch` block does NOT call `handler.reject(error)`. This means the original failing request is **never retried** and the `Completer`s in `_refreshQueue` are completed with error. The requests in the queue will fail with the error but the original request that triggered the 401 is left hanging.

**Fix:** Add `handler.reject(error)` at the end of the catch block, or restructure so the original request is properly rejected.

---

### pubspec.yaml Dependency Notes

| Package | Status | Notes |
|---------|--------|-------|
| `video_player: ^2.9.2` | ✅ Fixed | Added `assets/videos/` to `flutter.assets` |
| `audio_service: ^0.18.17` | ⚠️ Dead | `audio_handler.dart` exists but is never registered |
| `just_audio: ^0.9.42` | ✅ Active | Used by `AudioPlayerCubit` |
| `just_audio_media_kit: ^2.1.0` | ✅ Active | `JustAudioMediaKit.ensureInitialized()` in `main.dart` |
| `go_router: ^14.6.0` | ✅ Active | Auth guards work correctly |
| `dio: ^5.7.0` | ✅ Active | Token refresh interceptor has edge cases |
| `flutter_secure_storage: ^9.2.4` | ✅ Active | Used throughout, but read-on-every-request is slow |

### Commands to Verify

```bash
cd mobile
flutter analyze --no-pub          # Should show only pre-existing issues
flutter pub get
flutter clean
flutter run --debug
```

### Recommended Fixes Priority

1. **Fix `AudioPlayerCubit`** — Add `isClosed` guards to all public methods and all `emit()` calls. This prevents the majority of crashes on navigate-away.
2. **Register `audio_service`** — Wire `BariisaaTvAudioHandler` properly so background audio works. This is a user-facing feature that's currently completely broken.
3. **Fix `EbookReaderScreen`** — Move `BlocProvider` to route level and dispose `PdfController`. Prevents memory leaks on navigation.
4. **Fix `DeepLinkHandler`** — Move instantiation to `setupDependencies()`. Prevents crash on fresh launch if OAuth callback arrives early.
5. **Fix `ApiClient` refresh logic** — Add `handler.reject(error)` in catch block. Prevents hanging requests.
6. **Fix `SplashScreen`** — Add `mounted` checks and `await` for `_checkStatus()`. Prevents stale context access.

