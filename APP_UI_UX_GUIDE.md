# Bariisaa TV — UI / UX & Screen Guide

This document describes the visual system, layout rules and every screen in the Flutter app.
It reflects the calm redesign documented in `CALM_DESIGN_REPORT.md`.

---

## 1. Design principles

1. **Calm first.** Neutral surfaces, ink text, one accent per screen. Fun lives in the content, not the chrome.
2. **Kid-safe.** Big targets, no ads, no dark patterns, no surprises, no fake controls.
3. **Predictable.** Four tabs, one back behaviour, the same header and section language everywhere.
4. **Parent-gated money and settings.** A child cannot reach checkout, plans or Parent Zone.
5. **Honest UI.** No dead buttons, no fake trial banners, no “screen time” that isn’t backed by data.
6. **Content-first.** Covers, titles and audio are the loudest things on screen.

---

## 2. Foundations

### 2.1 Colour

| Token | Value | Use |
|---|---|---|
| `surface` | `#FFFDF7` | App background |
| `surfaceCard` | `#FFFFFF` | Cards, sheets, bars, tiles |
| `surfaceMuted` | `#F5F7FA` | Placeholders, unselected chips, icon tiles |
| `ink` | `#12233F` | Primary text |
| `inkMuted` | `#5B6B82` | Secondary text, icons |
| `inkFaint` | `#90A0B5` | Hints, disabled, chevrons |
| `sunshine` | `#FFC53D` | Primary action, section dot, selected chip |
| `sky` | `#2D7FF9` | Links, “See all”, focus |
| `mint` | `#2FBF93` | Success / selected check |
| `coral` | `#E85D5D` | Errors, destructive |
| `lavender` | `#E9E4FF` | Category tint |
| `line` | `#E8EDF3` | Borders and dividers |
| `lineStrong` | `#D7DFE9` | Selected borders |

Legacy brand colours are still used **inside content** (premium gold pills, audio sky badge, story accents).

### 2.2 Type

| Role | Font | Size / weight |
|---|---|---|
| Display / page hero | Baloo 2 | 26 / 700 |
| Section title | Baloo 2 | 19 / 700 |
| Card title | Baloo 2 | 15–16 / 700 |
| Body | Nunito | 14–17 / 600 |
| Secondary | Nunito | 12–13 / 600 |
| Caption / meta | Nunito | 11–12 / 600 |
| Badge | Nunito | 9–10 / 800 |

Titles use `height: 1.15–1.2`. Long titles are capped at 2 lines with ellipsis.

### 2.3 Spacing and shape

- Screen content padding: **16dp** (some headers use 20).
- Vertical rhythm: 8 / 10 / 12 / 20 / 24 / 32.
- Card radius: **20** (`CalmTokens.radiusCard`).
- Button radius: **16–18**; sheets **26**; pills **999**.
- Elevation: one soft shadow `ink @ 6% · blur 16 · y 6`; otherwise hairline borders.

### 2.4 Imagery

- Covers use `BoxFit.cover`, aligned **topCenter** so book titles aren’t cropped.
- Placeholders are `surfaceMuted` with a faint icon or content emoji — never a broken image or loud gradient.
- Card covers render at 300–360px decode width, not full resolution.

### 2.5 Motion

`BariisaaMotion` centralises durations:

| Motion | Duration |
|---|---|
| Press scale | 140 ms |
| Icon / chevron | 220 ms |
| Card / colour | 200 ms |
| Dialog / sheet | 240 ms |

- Global page transitions via `pageTransitionsTheme`.
- Home sections stagger in with `FadeSlideIn`.
- **Reduced motion** is honoured: press scaling and transitions are skipped when the OS asks.

### 2.6 Accessibility

- Minimum 48dp targets; icon buttons carry tooltips/labels.
- Empty/error states take a real icon (content emoji only where intentional).
- One semantics node per control (no duplicated labels).
- Text scales: cards grow instead of clipping (intrinsic heights, `Wrap` for badges).
- Contrast: ink on white, muted only for secondary text.

---

## 3. App shell and navigation

### 3.1 Bottom navigation

Four tabs, always in this order:

| Index | Tab | Icon | Route |
|---|---|---|---|
| 0 | Home | `home_rounded` | `/discovery` |
| 1 | Library | `menu_book_rounded` | `/books` |
| 2 | Downloads | `download_rounded` | `/downloads` |
| 3 | Profile | `person_rounded` | `/profile` |

- Pushed content screens use `currentIndex: 1` (Library) or `-1` (none selected).
- A **mini player** sits above the nav whenever audio or music is playing (cover, title, play/pause, close).

### 3.2 App bar (`BariisaaAppBar`)

- Height 56dp, calm off-white (`calm: true`), ink title, no shadow.
- Leading: back button when the route can pop; otherwise avatar/menu.
- Actions: search, notifications, screen-specific (filter, edit, share…).
- Optional `bottom` for tabs (History).
- Home passes the user avatar; Library/Profile use titles.

### 3.3 Scroll + padding pattern

- Screens are `CustomScrollView` (slivers) or `ListView`/`GridView` with 16dp padding.
- Pull-to-refresh uses `RefreshIndicator` with sunshine spinner on white.
- Sticky action bars use `SafeArea(top: false)`.
- Lists are lazy (`SliverList`/`builder`); skeletons match the final layout.

---

## 4. Shared components

| Component | Description |
|---|---|
| `CalmCard` | White card, 20 radius, hairline, soft shadow |
| `CalmSectionHeader` | Sunshine dot + 19px ink title + optional sky text action; accepts `padding` |
| `CalmBadge` | Small pill for state/labels |
| `CalmPageHeader` | Title + optional subtitle for inner pages |
| `AnimatedPrimaryButton` | Sunshine fill, ink label, loading/success states, press scale |
| `AnimatedSecondaryButton` | White fill, hairline, ink label |
| `KidsIconButton` | 56dp target, pressed feedback, tooltip |
| `FunEmptyState` | 84dp muted circle (icon or emoji) + 24px title + 15px muted subtitle + optional action |
| `FunErrorState` | Same shell; “Something went wrong”, message, “Try again” |
| `LoadingMascot` | Bouncing emoji + message for first loads |
| `ShimmerListTile` / `ContentCardSkeleton` | Layout-matched skeletons |
| `showBariisaaSheet` | Calm bottom sheet with drag handle and SafeArea |
| `ParentalGate` | Math challenge dialog before money/settings |
| Content cards | `KidsBookCard`, `EbookCard`, `AudioBookCard`, `StoryCard`, `MusicCard`, `FeaturedContentCard`, `ContinueCard` |
| Library tiles | Full-width media rows with cover/emoji, type badge, title, meta, chevron |

---

## 5. Screen catalogue

### A. Entry and authentication

#### 1. Splash — `/`
- Off-white surface, centred animated logo (fade + elastic scale + gentle float), ink “Bariisaa Tv” title.
- No buttons. Routes to Home (guest) or restores the saved session.
- Reduced motion: animations short-circuit.

#### 2. Login — `/login`
- Calm app bar, scrollable card with logo/heading, “Username” and “Password” fields, visibility toggle.
- White fields, hairline border, sky focus ring; hints in `inkMuted`.
- Full-width sunshine **Login** button with loading spinner; “Create Account” link below.
- Errors appear inline; validation before submit.

#### 3. Signup — `/signup`
- Five-step flow with a progress indicator:
  1. Name
  2. Age
  3. Gender
  4. Avatar (catalog grid + preview)
  5. Account (email/phone + password)
- Every step uses the same sunshine **Continue** button; back preserves entered values.
- Parental/child-safety copy is part of the flow; no marketing noise.

### B. Home and discovery

#### 4. Home — `/discovery`
- **App bar:** avatar, Search, Notifications.
- **Hero:** featured content card, cover image, type badge, title, Play CTA, pagination dots. No auto-rotation while the user is reading (timer only advances pages on a quiet screen).
- **Quick category pills:** white pills with hairline, ink text (Books, Storytelling, Music, My Doctor, My Captain, Habits).
- **Shelves** (each a `CalmSectionHeader` + horizontal pager of 60%-width cards, 126dp tall, cover left / text right):
  - Books, Audio Books, Music, Stories
- **Explore:** 2-column grid of category cards (white, hairline, muted icon tile, title, description).
- Loading: matched shimmer. Empty: calm empty state. Error: retry.
- Bottom nav index 0.

#### 5. Search — `/search`
- Search field in the app bar + voice/camera entry points.
- Empty state with suggestions; results in a 2-column grid of `KidsBookCard`s.
- Category/language filters in a calm sheet with real dropdowns.
- Result tap → book detail.

#### 6. Category browse — `/category/:id`
- Calm app bar with the category name.
- Horizontal filter chips (subcategories/languages).
- 2-column grid of `EbookCard`/`AudioBookCard` at `0.62` aspect.
- Loading shimmer, empty state, retry.

#### 7. Book detail — `/book/:id`
- **Collapsing cover header** (SliverAppBar), back + share/bookmark.
- Title, author, star rating + count (or “No ratings yet”), Premium/Free badges, view count.
- **About Book** card with expandable description.
- Format rows: audio duration and PDF page info.
- Reviews preview + “See all”.
- **Bottom action bar:** sunshine **Listen** (audio) and outlined **Read** (PDF); locked books route to the paywall.
- Related books shelf.

#### 8. Author profile — `/author/:id`
- 300dp photo header with name overlay, bio, stats.
- Books grid/list; empty and error states.

#### 9. Reviews — `/reviews/:bookId`
- Rating summary (average + count), list of reviews with avatars, stars, dates.
- “Write a review” CTA; empty state invites the first review.

#### 10. Write review — `/write-review/:bookId`
- Star selector, text field, submit button with loading/success.
- Validation (rating required), inline errors, dismiss keyboard.

### C. Reading, listening, watching

#### 11. Audio player — `/audio-player`
- Full-screen immersive stage (ink→navy gradient), cover art, title/author.
- Seek bar with elapsed/remaining, ±15s skip, play/pause, next/previous, speed, sleep timer.
- Chapter/bookmark list in a sheet.
- Mini player persists above the bottom nav on other tabs.
- Cover, progress and the yellow play button are the only bright elements.

#### 12. E-book / PDF reader — `/ebook-reader`
- Off-white reader page, top bar with back, page indicator, settings.
- Settings sheet: theme (light/sepia/dark), font size, bookmarks.
- PDF renders via `pdfrx`; desktop/browser fallback opens externally.
- Loading/error states; reading position saved.

#### 13. Music list — `/music`
- Calm app bar, featured track card, “All Tracks” section.
- 2-column grid of music cards (cover, title, artist, duration) at `0.62`.
- Tap → music player (auth/paywall gate when locked).

#### 14. Music player — `/music-player`
- Cover, title/artist, seek, play/pause, next/prev, speed, sleep timer.
- Optional PDF viewer action.
- Off-white calm chrome; content cover is the visual focus.

#### 15. Storytelling — `/storytelling`
- Header card with yellow icon tile and intro copy.
- Grid/list of story cards (cover, title, category, duration).
- No category chip strip (removed for calm).
- Empty/error states.

#### 16. Story detail — `/storytelling/:id`
- Collapsing cover/video header, title, views, quality, language, age range.
- Action row: Like, Save, Share, Download.
- Safety & quality highlights card, learning themes, description card.
- Storyteller card with avatar, parental screen-time tip, related stories shelf.
- Locked stories route to the paywall.

#### 17. Video player — `/video/:id`
- Full-width video player with controls.
- Below: action row, safety highlights, learning themes, video info card, parent tip.
- Loading/error overlays, orientation-safe layout.

### D. Library and downloads

#### 18. Library — `/books`
Top → bottom:
1. **Content hub:** “Content” header + 3×2 grid of Books, Music, Storytelling, My Doctor, My Captain, Habits. Active Books tile uses the sunshine accent. Tiles navigate to their screens.
2. **Continue** rail (books with progress) and **Author Spotlight** rail (only in All/Books view).
3. **All content** header + type chips (`All · Books · Music · Stories · Doctor · Captain · Habits`; only types with data shown).
4. **Mixed feed:** up to 8 books, then music tracks, stories, health tips, achievements, habits. Every row has a type badge, cover/emoji, title, subtitle, chevron.
5. **See all books** switches to the paginated Books filter (infinite scroll, end label).
- The hub stays visible during loading/error; optional rails load after the catalogue.
- Book pagination runs only in the Books filter so the mixed feed never re-orders.
- Empty and error states are inline; a book error doesn’t hide other content.
- Bottom nav index 1.

#### 19. Downloads — `/downloads`
- Storage card (used space, item count, Clear All).
- Filter chips: All / Books / Music / Videos.
- Download rows with cover, type, progress bar, pause/resume, menu (play, delete).
- Empty state with “Browse content” CTA.
- Bottom nav index 2.

### E. Profile and personal

#### 20. Profile — `/profile`
- **Member:** identity card (avatar, name, language), stats row (Books, Favorites, Listening), subscription card with plan + ACTIVE badge and “View plans”.
- Menu sections: Settings, Parent Zone, Edit Profile, Reading History, Listening History, Favorites, Payments, Devices, Help.
- **Guest:** sign-in card with Login / Create account and the same menu where allowed.
- Bottom nav index 3.

#### 21. Edit profile — `/edit-profile`
- Avatar (catalog, gallery, camera) with preview.
- Live plan card (FREE/active), “View plans”.
- Language selector.
- Email and Phone rows with verification status and OTP flow.
- Password row (set/change).
- Sticky **Save changes** sunshine button; success/error snackbars.

#### 22. Devices — `/devices`
- List of signed-in devices with platform icon, name, last-seen, “This device” badge.
- Remove action with confirmation; empty state.

#### 23. Favorites — `/favorites`
- 2-column grid of `KidsBookCard`s; favourite toggle on each.
- Empty state: heart icon, explanation, sunshine “Explore books” action.

#### 24. History — `/history`
- Two tabs: Reading / Listening.
- Rows with cover, title, progress/date; swipe or menu to remove; Clear All.
- Empty state per tab.

#### 25. Notifications — `/notifications`
- List with unread dot, icon, title, body, relative time.
- Tap marks read and can deep-link; Clear All; empty state.

#### 26. Menu (all destinations) — `/menu-all`
- Grid of shortcut tiles (emoji/icon + label) for every destination: Home, Books, Music, Stories, Doctor, Captain, Habits, Plans, Search, Downloads, Favorites, Settings, Parent Zone, etc.
- Used as the full sitemap when a screen isn’t in the four tabs.

### F. Parent and payments

#### 27. Parent Zone — `/parent-zone`
- Entered through a **math challenge** (`ParentalGate`).
- Cards: account summary, current plan, payment history, safety notes, devices, sign out.
- Real data only; no fake limits or toggles.

#### 28. Plans — `/plans`
- Calm app bar; current subscription card (plan, renewal, ACTIVE badge) when signed in.
- Plan cards: name, price in ETB, duration, features, “Choose plan”.
- Payment section with coupons; parent gate before checkout.
- Signed-out users are sent to login first.

#### 29. Paywall — `/paywall`
- Lock icon in a calm card, explanation of the locked content, plan teaser, parent gate, “View plans” CTA.
- Access-granted variant shows a success card and continue action.

#### 30. Payment — `/payment`
- Method sections: manual transfer, payment sheet, ChechePay.
- Coupon field with apply/clear, amount summary, pay button.
- Loading/disabled states, validation, error banner.

#### 31. Checkout webview — `/checkout`
- In-app `WebView` for the hosted ChechePay page.
- Progress indicator, back handling, error page with retry.
- On return, the app verifies the payment status server-side and routes to pending/success/failure.

#### 32–34. Payment pending / success / failure — `/payment-pending`, `/payment-success`, `/payment-failure`
- Off-white scaffold, calm app bar.
- Pending: animated dots + “Confirming payment” + retry/status refresh.
- Success: mint check animation + plan summary + “Start listening”.
- Failure: coral shake + reason + “Try again” / support.

#### 35. Payment history — `/payment-history`
- Rows with amount, plan, method, date, status badge (paid/pending/failed).
- Empty state.

### G. Wellbeing content

#### 36. My Doctor — `/my-doctor`
- Quick actions row.
- “Top Tips” cards (emoji + title).
- “Doctors” horizontal cards with photo, name, specialty, action.
- Empty/error states.

#### 37. My Captain — `/my-captain`
- Captain header/profile, streak counter, stats row.
- “New Achievements” 3-column grid (emoji, title, points).
- “Top Players” leaderboard rows with medals.
- Empty/error states.

#### 38. Habits — `/habits`
- Progress card (day streak, completed, total).
- “Top Habits” first three, “New Habits” the rest.
- Habit rows: emoji, title, category, complete button.
- Completing shows a sparkle celebration overlay.
- Empty/error states.

### H. Messaging

#### 39. Conversations — `/conversations`
- List of conversations: avatar, name, last message, time, unread badge.
- New conversation action; empty state explains how to start.

#### 40. Chat — `/chat/:conversationId`
- App bar with the other user; message list (own/other bubbles, timestamps).
- Composer with text field and send; empty prompt “Say hello to …”.
- Keyboard-safe layout, scroll-to-bottom on send.

---

## 6. UX patterns

### States
- **First load:** mascot or layout-matched skeleton.
- **Refresh:** pull-to-refresh, content stays visible.
- **Empty:** muted circle, friendly title, one clear action.
- **Error:** plain explanation + Try again; optional inline variant that keeps the page usable.
- **Offline:** downloads screen + cached content; failures never show raw server text.

### Gating
- **Auth:** only for sync, favourites, downloads account, reviews, messaging.
- **Parent:** math gate before Parent Zone, plans, checkout and payment.
- **Premium:** locked cards route to the paywall; the lock is visible before tapping.

### Forms
- Labels above fields, 15px Nunito input text, white fill, hairline border, sky focus.
- Inline validation, disabled buttons while submitting, success confirmation.
- OTP: 6-digit entry with resend timer.

### Content rules
- 2-line titles, 1-line author, ellipsis.
- One star + numeric rating (no 5-star rows in lists).
- Badges: PREMIUM (gold), AUDIO (sky tint), LOCKED (muted), NEW (white), OFFLINE (mint).
- Covers are top-aligned and never broken.

---

## 7. Layout cheat sheet

| Screen | Header | Body | Footer / action |
|---|---|---|---|
| Splash | none | centred logo + title | auto-route |
| Login / Signup | calm app bar | scrollable form / step | full-width sunshine button |
| Home | avatar + search + notifications | hero, pills, shelves, explore grid | bottom nav |
| Search | search field | results grid | bottom nav |
| Library | title + search + notifications | hub, rails, chips, mixed feed | bottom nav |
| Downloads | title | storage, filters, rows | bottom nav |
| Profile | title + settings | identity, stats, plan, menu | bottom nav |
| Book detail | collapsing cover | meta, about, formats, reviews, related | Listen / Read bar |
| Audio player | back | cover, seek, controls, extras | immersive stage |
| Reader | back + settings | PDF page | settings sheet |
| Music | title | featured, grid | bottom nav + mini player |
| Music player | back | cover, seek, controls | player |
| Storytelling | title | header card, story grid | bottom nav |
| Story detail | collapsing cover | meta, actions, safety, themes, storyteller, related | action row |
| Video | back | video + info cards | player |
| Author | collapsing photo | bio, books | — |
| Reviews | title | summary + list | write review |
| Plans | title | current plan, plan cards, coupons | gate + pay |
| Paywall | calm app bar | lock card, plans teaser | gate + CTA |
| Payment | calm app bar | methods, coupon, summary | pay |
| Parent Zone | title | account, plan, payments, safety | sign out |
| My Doctor | title | quick actions, tips, doctors | — |
| My Captain | title | header, streak, stats, achievements, leaderboard | — |
| Habits | title | stats, habit lists | celebration |
| Conversations | title | list | new chat |
| Chat | other user | messages | composer |

---

## 8. Known gaps

1. Screen-time controls are intentionally absent until the backend supports them.
2. Book genres are not populated in production, so Library shows type chips rather than genres.
3. Music rows open the Music screen; direct playback needs the auth/lock gate reused.
4. Cover uploads are still large; the admin needs the recommended sizes enforced.
5. Some pushed screens keep a bottom nav with no selected tab (`-1`); intentional, but worth a design review.
