# Changelog

## 2026-11-23 - Minimal Home header

- Home now uses a thin transparent app bar (10 px + status bar) with no logo,
  title, search, notifications, menu or profile avatar.
- The live background and content run edge-to-edge below the status bar.

## 2026-11-23 - Leaderboard centre tab

- Added a public **Leaderboard** screen (`/leaderboard`) with a top-3 podium,
  avatars, ranks, scores, empty/error states and pull-to-refresh.
- Added `LeaderboardRepository`, `LeaderboardCubit` and `LeaderboardEntry`.
- Added the gold **trophy** 3D nav icon in the centre of a five-tab bottom bar
  (Home, Library, Leaderboard, Downloads, Profile).
- Shifted Downloads to index 3 and Profile to index 4 on every screen.
- Added `test/leaderboard_model_test.dart` and the fifth icon to the nav test.

## 2026-11-23 - 3D bottom navigation

- Replaced the four bottom-nav badge icons with native 3D sticker illustrations
  (house, book, download box, child face).
- Added per-part tap animations: roof/door/window/smoke, page flip/star,
  arrow drop/box squash/sparkles, head tilt/blink/mouth.
- Added selected 42 ? 58 px growth, gold label, muted unselected state and a
  coloured particle burst.
- Added cross-route tap hand-off (`nav3dTapNotice`) so the animation survives
  tab navigation.
- Added `test/nav_3d_icons_test.dart` (render, animation/dispose, reduced
  motion).

## 2026-11-22 - Bariisaa icon system

- Added a custom two-style SVG icon set: 138 mono icons (`assets/icons/bariisaa`)
  and 138 kids sticker badges (`assets/icons/kids`), generated reproducibly from
  Flutter's Material glyph outlines.
- Added `AppIcon`, `KidIcon`, `AppIcons`, `KidIcons` and the shared
  `TapAnimatedIcon` widget with per-family presets, reduced-motion handling,
  haptics and 48 dp targets.
- Migrated every `Icons.*` usage in `mobile/lib` to the SVG widgets (182
  literal `Icon(...)` call sites across 38 files, plus the variable-icon
  widgets used by shared cards, buttons, nav and players) and kept the names
  identical to Material.
- Added `flutter_svg` and registered both icon folders in `pubspec.yaml`.
- Added the dev-only `/icon-gallery` screen with yellow/white/navy backgrounds,
  both styles and a reduced-motion toggle.
- Added icon asset/API/tap/dispose/gallery/reduced-motion/no-Material tests
  (6 new tests).
- Added reproducible tooling: `generate_bariisaa_icons.py`,
  `gen_dart_icons.py`, `render_icon_previews.js`, `migrate_icons.py`.
- Darkened the kids mint badge from `#4FD1A5` to `#2FA67D` so white glyphs pass
  3:1 contrast; purple is `#8A6BD0` (4.12:1).
