# Bariisaa TV — Calm Design Redesign Report

Date: 2026-11-15
Scope: `mobile/` Flutter app. Backend, admin panel, database, payment credentials and deployment were not changed. No new dependencies.

## 1. Why the redesign

The app was visually loud: brand-yellow scaffolds, multiple gradients, clay shadows, emoji in navigation/chrome, coloured glows on every card, an auto-rotating hero and sales pressure inside the kids flow. For children this is over-stimulating and makes hierarchy harder to read.

The calm system keeps the brand but follows one rule: **neutral surfaces, ink text, one accent per screen, fun inside the content**.

## 2. Tokens

`mobile/lib/core/theme/calm_tokens.dart`

| Token | Value | Use |
|---|---|---|
| `surface` | `#FFFDF7` | App background |
| `surfaceCard` | `#FFFFFF` | Cards, sheets, bars |
| `surfaceMuted` | `#F5F7FA` | Placeholders, unselected chips |
| `ink` | `#12233F` | Primary text |
| `inkMuted` | `#5B6B82` | Secondary text / icons |
| `inkFaint` | `#90A0B5` | Hints, disabled |
| `sunshine` | `#FFC53D` | Primary action only |
| `sky` | `#2D7FF9` | Links, focus |
| `mint` | `#2FBF93` | Success |
| `coral` | `#E85D5D` | Errors / destructive |
| `lavender` | `#E9E4FF` | Category tint |
| `line` | `#E8EDF3` | Borders / dividers |
| radius / padding | 20 / 20 | Cards and screens |

Shared primitives (`mobile/lib/shared/widgets/calm_widgets.dart`):
`CalmCard`, `CalmSectionHeader`, `CalmBadge`, `CalmPageHeader`, `CalmPrimaryButton` — all built on the existing animated widgets and reduced-motion support.

The shared app bar gained `BariisaaAppBar(calm: true)` → off-white header with ink title.

## 3. Screen-by-screen

| Screen | Before | After |
|---|---|---|
| Home / Discover | Yellow scaffold, auto-rotating gradient hero, glow shadows, emoji “Swipe” | Off-white surface, static hero, `CalmSectionHeader` sections on surface, neutral pills/tiles |
| Library (Books) | Yellow scaffold, chip strip, clay tiles, gradient cover fallbacks | Off-white, all-content hub grid (Books, Music, Storytelling, My Doctor, My Captain, Habits), search/notifications actions, aligned headers, white tiles with hairline |
| Storytelling | Blue gradient hero with emoji, purple shadows | White header card with yellow icon tile, neutral card shell, lighter scrim |
| Search | Yellow header, emoji icons, yellow/purple filter fields, raw Category ID | Off-white, search field with hairline, tooltip icons, filter sheet with real category/language dropdowns |
| Book detail | Yellow app bar, dark gradient action bar, gold category chips, gradient cover fallback | Off-white app bar, white action bar with Listen/Read motion buttons, neutral chips, muted fallback |
| Audio player | Navy→blue gradient | Calm ink→deep-navy stage; cover and yellow play button are the only bright elements |
| Music player | Yellow→orange gradient | Off-white surface, quiet header icon |
| PDF reader | Yellow page background, yellow/purple settings rows | Off-white reader page, white settings rows, neutral unselected font chips |
| Paywall | Yellow scaffold, large lock emoji, plain plan cards | Calm header, explanation card, white plan cards with calm primary action, parent gate preserved |
| Payment pending / success / failure | Yellow scaffold | Off-white, animated loading dots / success check / error shake |
| Plans | Yellow scaffold + gradient hero + trial banner | Off-white, neutral hero, no fake trial banner |
| Profile | Yellow scaffold, gold gradient subscription card, clay menu | Off-white, white plan card with ACTIVE badge, calm menu container |
| Edit Profile | — | Live plan card, calm fields, avatar catalog/gallery/camera, OTP email/phone, password |
| Parent Zone | — | New, gated (math challenge), real account/plan/payments/safety, sign out |
| Navigation | 5 tabs with Music/Storytelling | 4 tabs: Home · Library · Downloads · Profile |
| My Doctor / My Captain / Habits | Yellow scaffold, emoji section headers | Off-white, calm headers |
| Login / Signup | Yellow scaffold, heavy card shadow, silver hints | Off-white, calm card shadow, white fields with hairline, animated primary buttons |
| Menu, Author profile, History, Notifications | Yellow scaffold, navy app bar text | Off-white scaffold, calm app bar, hairline cards |
| Favorites, Devices, Reviews, Write review, Payment history | Yellow scaffold | Off-white scaffold, calm app bar |
| Music player, Category browse, Conversations, Chat room, Checkout webview | Yellow scaffold (player had gradients) | Off-white scaffold, calm chrome |
| Splash | Yellow→blue gradient, white title with drop shadow | Off-white, ink title, same logo/float animation |
| Shared cards / mini-player | Clay shadows + gold glow, gradient background | One soft neutral shadow, flat calm background |

## 4. Motion and accessibility

- Central `BariisaaMotion` (press 140 ms, icon 220 ms, card 200 ms, dialog 240 ms) + global page transitions.
- Reduced-motion support in the new widgets.
- 48dp+ targets, labels/tooltips on icon buttons, semantic labels on favorite/pressable widgets.
- Shared sheets/dialogs now wrap content in `Material(type: transparency)`, fixing Material widgets inside `showGeneralDialog`.

## 5. Files touched (main)

- `core/theme/calm_tokens.dart` (new)
- `shared/widgets/calm_widgets.dart` (new)
- `shared/animations/kids_motion.dart`, `animated_widgets.dart`
- `shared/widgets/shared_widgets.dart`, `content_cards.dart`
- `features/discovery/…` (discovery, search, book detail, category mapping)
- `features/books/…` (screen, widgets)
- `features/storytelling/…`
- `features/audio_player/…`, `features/music/…`
- `features/offline/presentation/download_manager_screen.dart`
- `features/subscription/…` (plans, paywall, pending, success, failure)
- `features/profile/…` (screen, cubit, repository, edit profile)
- `features/parent/presentation/parent_zone_screen.dart` (new)
- `features/my_doctor`, `my_captain`, `habits`
- `features/auth/presentation/login_screen.dart`, `signup_screen.dart`
- `core/navigation/app_router.dart`

## 6. Verification

```text
flutter analyze lib   → 0 errors (only pre-existing style warnings/infos)
flutter test          → 44/44 passed (8 motion tests)
flutter build apk     → debug APK built
emulator              → installed and launched; Home, Library, Search, Storytelling,
                        Music player, Book detail, Parent Zone, Edit Profile, Favorites,
                        Reading History, Downloads verified live; Home/Library share the
                        same app bar actions, section headers and 16dp content grid;
                        Library hub navigates to Music and Habits live; catalogue renders
                        before the optional rails; no RenderFlex overflow in logcat
logcat                → no FATAL / E.flutter
```

## 7. Remaining legacy elements (exact)

1. **Yellow scaffolds** — none left. All 15 remaining screens now use `CalmTokens.surface`
   and a `calm: true` app bar:
   `menu_all_screen`, `author_profile_screen`, `history_screen`, `music_player_screen`,
   `category_browse_screen`, `notifications_screen`, `edit_profile_screen`, `devices_screen`,
   `favorites_screen`, `conversations_list_screen`, `checkout_webview_screen`,
   `write_review_screen`, `payment_history_screen`, `reviews_screen`, `chat_room_screen`.
2. **Clay shadows** — none left outside `app_theme.dart` (the helper and its theme presets remain
   for backward compatibility). Cards now use a single soft neutral shadow.
3. **Gradients** — `heroGradient()` / `backgroundGradient()` are no longer used by any widget.
   The splash is off-white with ink type, and every cover fallback is `CalmTokens.surfaceMuted`
   with a faint icon.
4. **Legacy helpers removed** — `BadgedSectionHeader`, `ClayBackground`, `ClayHeroHeader`,
   `ClayCard`, `PillSearchBar`, `RankBadge`, `FunErrorState.showLoginButton`, plus Home’s
   `_sectionCard` wrapper and `_modernShelfHeader` (both replaced by `CalmSectionHeader`).
5. **Empty/error states** — shared `FunEmptyState` / `FunErrorState` now use a circular muted tile
   (icon or content emoji), ink/muted type and a real `AnimatedPrimaryButton`. The dead
   “Tell a grown-up to add more” button is gone.
6. **Emoji in chrome** remains only where a screen passes a content emoji explicitly
   (menus, signup avatar/gender grids). Shared empty states take a real icon.
7. **Login/signup decorative blobs** remain (tinted circles on the off-white surface).
8. Audio/reader dark stages and theme options are intentional, not legacy.

## 8. Content polish (this pass)

- **Covers** decode with `BoxFit.cover` aligned `topCenter`, so book titles/faces are not cropped
  mid-art; null/broken covers render the same muted placeholder (no invalid network request).
- **Ratings** — book detail shows `No ratings yet` instead of five empty stars and `0.0`;
  `KidsBookCard` shows one star + value instead of five stars.
- **Empty states** — Favorites and Downloads use calm primary actions and sentence-case copy
  (“Nothing downloaded yet” instead of the double-spaced “No  downloads”).
- **Accessibility** — primary/secondary buttons no longer announce their label twice
  (`Semantics(label:)` duplicated the visible text); they keep the button role and pressed state.

## 9. Home ↔ Library consistency

Home and Library previously used two different visual languages. They now share one:

| Element | Before | After (both screens) |
|---|---|---|
| App bar | Home: avatar + search + notifications; Library: title only | Title/avatar + search + notifications, calm bar |
| Section headers | Home: custom dot + navy 18px + grey “See all” pill; Library: `CalmSectionHeader` | `CalmSectionHeader` (sunshine dot, ink 19px, sky text action) |
| Section framing | Home: each shelf inside a rounded white card with margins | Sections sit directly on the off-white surface |
| Horizontal padding | Home: 20/36 depending on nesting; Library: 36 for headers, 16 for cards | 16 for headers, cards and grids; `CalmSectionHeader` takes a `padding` override |
| Category pills | Home: six gradient pills with per-category colours | White pill, hairline border, ink text — same as Library filter pill |
| Explore tiles | Home: coloured gradients | White card, hairline, muted icon tile, muted description |
| Card radius | Home 18, Library 20 | 20 (`CalmTokens.radiusCard`) |
| Screen title | Library was called “Books” | “Library” (matches the tab) |

The hero carousel, shelves and library list remain content-specific, but every shared element now uses the same tokens, spacing and card shell.

**Library is also the all-content hub.** Its first section is a 3×2 calm grid of every destination:
Books (current), Music, Storytelling, My Doctor, My Captain and Habits. Each tile is a white card
with a hairline border and a muted icon tile; the active Books tile uses the sunshine accent.
Tiles navigate with the same routes as Home’s category pills.

Below the hub and the book rails, **All content** is one mixed feed: up to 8 books, then music,
stories, health tips, achievements and habits, each with a type badge. A chip row (All · Books ·
Music · Stories · Doctor · Captain · Habits) filters the feed and only shows types that have data.
Choosing Books switches to the paginated catalogue with a “See all books” return point from All.

## 10. Library detail audit

Reviewed `books_screen.dart`, `books_widgets.dart`, `books_cubit.dart` and the live screen. Fixed:

**Structure / states**
1. The all-content hub disappeared whenever the book request was loading or failed. The screen is now one
   `CustomScrollView` whose first sliver is the hub, so Music / Storytelling / Doctor / Captain / Habits are
   always reachable.
2. Loading showed a 2-column *card* skeleton while the result is a full-width *list* → list-row skeleton that
   matches the final layout.
3. Optional rails (authors, recent books) were awaited with the catalogue, so one slow request delayed the whole
   screen. The catalogue now renders first; rails fill in afterwards and their failures are ignored.
4. Filtering cleared no data and left the scroll position deep in the old list. Selecting a genre now clears the
   list, shows the skeleton and returns to the top.

**Filter correctness**
5. The genre filter listed CMS content types (Music, Habits, …) that have **0 books**, so every choice produced
   an empty list. It has been replaced by the all-content chip row (All · Books · Music · Stories · Doctor ·
   Captain · Habits), which only offers types that actually have items.
6. The old filter’s semantics node covered the whole header row and had no accessibility action; the chip row
   uses one precise button node per type.

**List tiles**
7. Fixed 130dp height could overflow with larger text → intrinsic height with a 132dp minimum.
8. Locked books had no indicator → `LOCKED` chip next to `PREMIUM` / `AUDIO`, wrapped instead of a rigid row.
9. Long genre meta could overflow → `Flexible` + ellipsis.
10. Bare `GestureDetector` tiles/cards → `AnimatedPressable` (button semantics + press feedback).
11. Cover images are aligned `topCenter` so book titles are not cropped away.
12. Removed the decorative gold arrow badge from author cards.

**Copy / navigation**
13. “Continue Reading” → “Continue” (the rail also contains audio books).
14. The book-only list and its genre pill were replaced by the **All content** feed and type chips.
15. “You’ve reached the end” only appears for lists of 6+ titles.
16. Habits highlighted the Profile tab → it now highlights Library, like Music and Storytelling.

**Mixed feed**
17. New `LibraryFeedCubit` loads music, stories, health tips, achievements and habits independently; each failing
    endpoint yields an empty rail instead of breaking the feed.
18. The feed interleaves content types under one **All content** header; “All” shows at most 8 books so music and
    stories are not buried, and “See all books” switches to the paginated books view.
19. Book pagination only runs in the Books filter, so new pages never re-order the mixed feed under the reader.

**Data note:** the production `/categories` response currently returns only six content-type categories, all with
`_count.books = 0` and no children. `/my-doctor/tips`, `/my-captain/achievements` and `/habits` are also empty
today, so the live feed shows books, one music track and two stories; the other chips appear automatically when
their data does.

## 11. Suggested next pass

1. Cover aspect-ratio review per content type (needs visual sign-off on a device).
2. Replace residual menu emoji with calm icons.
3. Open the music player directly from a feed row (needs the auth/lock gate reused).
4. Only then consider parent screen-time controls, which need a backend/product decision.
