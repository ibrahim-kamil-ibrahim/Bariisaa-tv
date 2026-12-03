# Bariisaa TV — Animation Implementation Plan

Date: 2026-11-15

## Phase 1 — Audit (completed)

See `ANIMATION_AUDIT.md`. The app already had hand-written motion (`KidsMotion`, `BouncyScale`, `BigTapButton`, `KidsIconButton`, shimmer, confetti) but no shared timing/curve tokens, no reduced-motion support, and several static interaction surfaces (players, downloads, payment results, navigation).

## Phase 2 — Core motion system (completed)

1. Extend the existing `shared/animations/kids_motion.dart` instead of creating a second system:
   - `BariisaaMotion`: press/icon/card/screen/dialog/success/stagger durations, curves (`easeOutCubic`, `easeInOut`, `easeOutBack`), `pressedScale`, `reducedMotion(context)`, `adapt(context, duration)`.
   - `BariisaaPageTransitionsBuilder`: fade + 2.5% slide + outgoing 0.98 scale, reduced-motion aware.
2. Wire the transition globally through `ThemeData.pageTransitionsTheme` (light + dark) so every GoRouter page gets the same transition without touching 60 route definitions.
3. Keep `KidsMotion` as a backwards-compatible alias.

## Phase 3 — Reusable animated widgets (completed)

New file: `mobile/lib/shared/animations/animated_widgets.dart`

| Widget | Behaviour |
|---|---|
| `AnimatedPressable` | press-scale, semantics, enabled state, reduced-motion aware |
| `AnimatedPrimaryButton` | press + loading + success states with stable size |
| `AnimatedSecondaryButton` | outlined press feedback |
| `AnimatedIconButton` | press-scale icon with tooltip/semantics |
| `AnimatedCard` | press-scale + shadow change, no layout jump |
| `AnimatedFavoriteButton` | heart cross-fade + pop (sin curve) |
| `AnimatedPlayButton` | play/pause/buffering with `AnimatedSwitcher` |
| `AnimatedDownloadButton` | idle / downloading (real progress) / paused / completed / failed |
| `AnimatedLoadingDots` | three-dot pulse, static under reduced motion |
| `AnimatedSuccessCheck` | scale + fade check |
| `AnimatedErrorShake` | two-cycle subtle shake |
| `FadeSlideIn` / `StaggeredEntrance` | one-shot entrance animations with delays |
| `showBariisaaDialog` / `showBariisaaSheet` | fade+scale dialog, slide-up sheet |

No new third-party dependency was added.

## Phase 4 — Integration targets

| Area | Planned integration | Status |
|---|---|---|
| Buttons | `BigTapButton` → `AnimatedPressable`; `KidsIconButton` reduced motion + single tap path | Done |
| Cards | `_TapScale` → `AnimatedPressable`; `_FavoriteButton` → `AnimatedFavoriteButton` | Done |
| Navigation | Global page transition in theme | Done |
| Discover | Staggered `FadeSlideIn` for sections | Done |
| Audio player | `AnimatedPlayButton` for transport | Done |
| Music player | `AnimatedPlayButton` for transport | Done |
| Downloads | `AnimatedDownloadButton` bound to real `item.progress`/status, tap pause/resume/open | Done |
| Payment | `AnimatedSuccessCheck`, `AnimatedErrorShake`, `AnimatedLoadingDots`, animated cancel dialog | Done |
| Dialogs/sheets | Cancel-subscription dialog converted to `showBariisaaDialog` | Done |
| E-book reader | Toolbar/bookmark animations | Deferred (PDF engine untouched) |
| Mini-player | Expand/collapse rework | Deferred |
| Remaining legacy dialogs | Convert remaining platform dialogs | Deferred (platform transitions kept) |

## Phase 5 — Verification

- `flutter analyze lib` → 0 errors; only pre-existing warnings/infos.
- `flutter test` → full suite.
- New widget tests in `mobile/test/animation_widgets_test.dart`.
- Build a debug APK and launch on the `naik_dev` emulator.
