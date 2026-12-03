# Bariisaa TV — Animation Audit

Date: 2026-11-15
Scope: `mobile/` Flutter application only. Backend, admin panel, database, API contracts and deployment were **not** modified.

## 1. Existing architecture (before changes)

| Area | Finding |
|---|---|
| State | BLoC / Cubit (`flutter_bloc`), provider-scoped cubits registered in `core/di/injection.dart` |
| Routing | GoRouter (`core/navigation/app_router.dart`), default platform page transitions |
| Theme | `core/theme/app_theme.dart` + `core/theme/kids_design_tokens.dart`; brand palette already defined |
| Shared UI | `shared/widgets/shared_widgets.dart` (~3.3k lines) and `shared/widgets/content_cards.dart` |
| Motion primitives | `shared/animations/kids_motion.dart` already had `BouncyScale`, `KidsMotion`, `GentlePageRoute`, `SparkleCelebration` |
| Animated widgets already present | `BigTapButton` (press-scale), `KidsIconButton` (press glow), `AnimatedLogo`, `AnimatedProgressRing`, `ConfettiBurst`, `StreakCounter`, `ShimmerLoading`, `ContentCardSkeleton` |
| Cards | `content_cards.dart` had `_TapScale` and a static `_FavoriteButton` |
| Players | Audio and music players use static `Icon(play/pause)` widgets |
| Downloads | `download_manager_screen.dart` used static emoji for status |
| Payments | Success/failure/pending used static emoji and a plain spinner |
| Dialogs | Platform `showDialog` / `showModalBottomSheet` only |
| Dependencies | No animation package (no Lottie/Rive/flutter_animate); animations are hand-written with `AnimationController`/implicit widgets |

## 2. Gaps found

1. No centralized motion configuration — durations were hard-coded per widget (120 ms, 150 ms, 180 ms, 200 ms, 250 ms).
2. No reduced-motion handling anywhere.
3. `BigTapButton` had a duplicate controller implementation; `_TapScale` duplicated it again.
4. Favorite buttons swapped icons instantly with no feedback.
5. Players had no play/pause transition or buffering state.
6. Download status was emoji-only, not animated and not tied to progress visually.
7. Payment success/failure/pending were static.
8. Page transitions were platform defaults, inconsistent between platforms.
9. No reusable animated icon button / card / success / error / loading-dots primitives.
10. No shared animated dialog or bottom-sheet helper.
11. No widget tests covering motion components.

## 3. Interaction inventory (key surfaces)

| Surface | File | Interaction before |
|---|---|---|
| Primary big buttons | `shared_widgets.dart` (`BigTapButton`) | scale 120 ms |
| Icon buttons | `shared_widgets.dart` (`KidsIconButton`) | glow + scale 150 ms |
| Primary/secondary pills | `shared_widgets.dart` (`PrimaryButton`, `SecondaryButton`) | `BouncyScale` |
| E-book / audio / story / music / category cards | `content_cards.dart` | 120 ms `_TapScale`; static favorite icon |
| Discover sections | `features/discovery/presentation/discovery_screen.dart` | none (instant) |
| Audio player transport | `features/audio_player/presentation/audio_player_screen.dart` | static play/pause icon |
| Music player transport | `features/music/presentation/music_player_screen.dart` | static play/pause icon |
| Downloads | `features/offline/presentation/download_manager_screen.dart` | emoji + linear progress |
| Payment result | `features/subscription/presentation/payment_*_screen.dart` | emoji / spinner |
| Cancel subscription dialog | `features/subscription/presentation/plans_screen.dart` | platform dialog |
| Page navigation | `core/navigation/app_router.dart` | platform default |

## 4. Constraints respected

- Existing BLoC/Cubit and DI untouched.
- Existing audio (`AudioPlayerCubit`) and PDF (`pdfrx`) architecture untouched.
- Payment flows, endpoints, credentials and backend untouched.
- No new packages added.
- Brand tokens (yellow `#FFC53D`, sky `#2196F3`, mint `#4FD1A5`, etc.) reused.
