# Bariisaa TV · Kids Brand — Token & Component Mapping

> **Purpose:** Map the Figma "Bariisaa TV – Kids Brand UI/UX" design system onto the existing Flutter codebase. No screen changes. No logic changes. Only visuals.
>
> **Status:** Draft — ready for review before implementation.
>
> **Rule:** from now on, all screens use ONLY the tokens in `kids_brand.dart`. Legacy tokens (`sunnyYellow`, `skyBlue`, `darkNavy`, `charcoal`, `silver`, `offWhite`, `playfulRed`, `mintGreen`, `softPurple`, `CalmTokens.ink/inkMuted/sunshine/surface/surfaceCard/line...`) are mapped to the new tokens below, then deprecated. No hard-coded hex values or one-off radii in screens.

---

## 1. TOKEN MAPPING (legacy → Figma brand)

### Colors

| Figma Token | Hex | Legacy Equivalent | Notes |
|---|---|---|---|
| `sunny` | `#FFC53D` | `KidsDesignTokens.sunnyYellow`, `AppTheme.primaryYellow`, `AppTheme.gold`, `CalmTokens.sunshine` | Primary action, active, progress |
| `sunnyDeep` | `#E0A100` | **NEW** (no legacy equivalent) | 3D bottom edge of primary button |
| `sky` | `#2196F3` | `KidsDesignTokens.skyBlue`, `AppTheme.accentBlue`, `CalmTokens.sky` | Links, secondary button, info |
| `skyLight` | `#81D4FA` | `KidsDesignTokens.skyBlueLight`, `AppTheme.accentBlueLight` | Decorative, secondary button shadow |
| `mint` | `#4FD1A5` | `KidsDesignTokens.mintGreen`, `AppTheme.successGreen`, `CalmTokens.mint` | Success, PLAY badge |
| `red` | `#FF6B6B` | `KidsDesignTokens.playfulRed`, `AppTheme.errorRed`, `CalmTokens.coral` | LISTEN badge, love, warning |
| `purple` | `#B79CEC` | `KidsDesignTokens.softPurple`, `AppTheme.sectionPurple` | STORY badge |
| `navy` | `#1F2A4A` | `KidsDesignTokens.darkNavy`, `AppTheme.textDark`, `CalmTokens.ink` | Headings, main text |
| `deepNavy` | `#0F1A2E` | `KidsDesignTokens.deepNavy`, `AppTheme.textNavy` | Text on yellow button, hero bg |
| `charcoal` | `#3E4A5E` | `KidsDesignTokens.charcoal`, `AppTheme.textSecondary` | Body/secondary text |
| `silver` | `#90A4AE` | `KidsDesignTokens.silver`, `AppTheme.textMuted` | Placeholder, hints |
| `offWhite` | `#FFFDF5` | `KidsDesignTokens.offWhite`, `AppTheme.surfaceOffWhite` | Screen background |
| `white` | `#FFFFFF` | `KidsDesignTokens.white`, `AppTheme.surfaceWhite` | Cards, inputs |
| `line` | `#E8EDF3` | `KidsDesignTokens.divider` (was `0x141F2A4A`), `CalmTokens.line` | Borders |
| `lineStrong` | `#D5DCE6` | **NEW** (was `CalmTokens.lineStrong` = `#D7DFE9`) | Card shadow base, list card borders |

### Radii

| Figma Token | Value | Legacy Equivalent | Notes |
|---|---|---|---|
| `radiusCard` | 24 | `KidsDesignTokens.radiusCard` (24), `CalmTokens.radiusCard` (20) | Cards, book cards |
| `radiusButton` | 20 | `KidsDesignTokens.radiusButton` (999/pill), `CalmTokens.radiusButton` (16) | All buttons — NO pill |
| `radiusInput` | 20 | `KidsDesignTokens.radiusInput` (16), `CalmTokens.radiusInput` (16) | All inputs — NO pill |
| `radiusSheet` | 32 | `KidsDesignTokens.radiusSheet` (28), `CalmTokens.radiusSheet` (26) | Bottom sheets, auth cards |
| `radiusPill` | 100 | `KidsDesignTokens.radiusPill` (999), `KidsDesignTokens.radiusChip` (999), `KidsDesignTokens.radiusButton` (999) | Chips, status badges, progress bars, avatars |

### Sizes

| Figma Token | Value | Legacy Equivalent |
|---|---|---|
| `minTapTarget` | 56 | `KidsDesignTokens.minTapSize` (56) |
| `buttonHeight` | 56 | `AppTheme` elevated button (60), `CalmPrimaryButton` (56) |
| `inputHeight` | 56 | `KidsDesignTokens.radiusInput` area |
| `minFontSize` | 12 | `KidsDesignTokens.fontCaptionSmall` (12) |

### Fonts

| Figma Token | Value | Legacy Equivalent |
|---|---|---|
| `headingFont` | Baloo2 w800 (titles) / w700 (section titles) | `AppStyles.baloo2` w700 default |
| `bodyFont` | Nunito w600 (body) / w700 (labels) / w800 (small labels) | `AppStyles.nunito` w600 default |
| `fallback` | NotoSansEthiopic + NotoColorEmoji | Same — unchanged |

### Type Scale (Figma spec → mapped to AppStyles)

| Figma Spec | Size | Weight | AppStyles call |
|---|---|---|---|
| H1 | 28 | w800 | `baloo2(fontSize: 28, fontWeight: w800)` |
| Screen title | 22–26 | w800 | `baloo2(fontSize: 22, fontWeight: w800)` or `fontSize: 26` |
| Section title | 20 | w700 | `baloo2(fontSize: 20, fontWeight: w700)` |
| Card title | 16 | w700 | `baloo2(fontSize: 16, fontWeight: w700)` |
| Body | 16 | w600 / w700 | `nunito(fontSize: 16, fontWeight: w600)` or `w700` |
| Secondary | 14 | w600 | `nunito(fontSize: 14, fontWeight: w600)` |
| Label | 13 | w800 | `nunito(fontSize: 13, fontWeight: w800)` |
| Chip | 12 | w800 | `nunito(fontSize: 12, fontWeight: w800)` |

### Background

| Figma Spec | Value | Legacy Equivalent |
|---|---|---|
| Sky gradient top | `#BFE9FF` | **NEW** |
| Sky gradient bottom | `#FFFDF5` (offWhite) | `CalmTokens.surface` = `#FFFDF7` (close) |
| Sunny sun | `#FFC53D` | Same |
| White clouds | `#FFFFFF` | Same |
| Mint hills | `#4FD1A5` at 35–50% opacity | `mintGreen` at alpha |

---

## 2. SHARED COMPONENT MAPPING (existing → new)

### Buttons

| Existing Widget | New Widget | Changes |
|---|---|---|
| `AnimatedPrimaryButton` (56h, r22, yellow bg) | `KidsButton.primary` | r20, 3D bottom edge (`sunnyDeep`), press translate down 3-4px |
| `AnimatedSecondaryButton` (54h, white bg, sky border) | `KidsButton.secondary` | 56h, r20, 2px sky border, skyLight shadow |
| Pill buttons (`radiusButton` = 999) | `KidsButton.primary` or `KidsButton.secondary` | All buttons become r20, no pill |
| `ElevatedButton` (r18, 60h) | `KidsButton.primary` | 56h, r20 |
| `OutlinedButton` (r18, 60h) | `KidsButton.secondary` | 56h, r20 |
| `TextButton` (sky, 18px) | `KidsButton.secondary` or `TextButton` (kept for inline links) | Keep TextButton for "Forgot Password?", "Skip for now" |
| `AnimatedPressable` (scale 0.95) | Kept as-is inside `KidsButton` | No change |

### Cards

| Existing Widget | New Widget | Changes |
|---|---|---|
| `CalmCard` (r20, white, CalmTokens.cardShadow) | `KidsCard` | r24, 1.5px line border, `Offset(0,4) blur 0 #E8EDF3` shadow |
| `CardThemeData` (r24, offWhite, clayShadow) | `KidsCard` via ThemeData | Use `KidsCard` style in ThemeData |
| Auth cards (r32, navy shadow) | `KidsCard` (padding 24) | r24, white, line border |
| `KidsBookCard` shelf cards (r20, navy shadow) | `KidsBookCard` | r24, 1.5px line, `#E8EDF3` shadow |

### Inputs

| Existing Widget | New Widget | Changes |
|---|---|---|
| `InputDecorationTheme` (r16, sky border 2px, yellow focus 3px) | `KidsInput` | r20, sky border 2px, yellow focus, label above |
| Pill inputs (r999) | `KidsInput` | r20, no pill |
| `#2B6CB0` border in signup | Mapped to `sky` (#2196F3) | No hard-coded hex |

### Badges / Chips

| Existing Widget | New Widget | Changes |
|---|---|---|
| `CalmBadge` (r999, surfaceMuted bg, inkMuted text) | `KidsChip` | r100, brand color at 30% opacity fill, emoji + label |
| `_BadgeChip` (Premium=gold, Free=mintGreen) | `KidsChip` | Premium=sunny, Free=mint |
| Status pills in discovery | `KidsChip` | READ=sunny, LISTEN=red, PLAY=mint, STORY=purple |

### Section Headers

| Existing Widget | New Widget | Changes |
|---|---|---|
| `CalmSectionHeader` (8px dot, Baloo2 19, "See all" sky) | `KidsSectionHeader` | 10px sunny dot, Baloo2 w700 20 navy, "See all ›" Nunito w800 14 sky |
| `CalmSectionHeader` in discovery | `KidsSectionHeader` | Same mapping |

### App Bar

| Existing Widget | New Widget | Changes |
|---|---|---|
| `BariisaaAppBar` (calm: true, transparent) | `KidsAppBar` | 44px logo tile (sunny, r20, "B"), title Baloo2 w800 22 navy, 48px white tile actions |
| `BariisaaAppBar` (non-calm, yellow bg) | `KidsAppBar` (non-calm variant) | yellow bg, navy title, back button = white tile |

### Bottom Navigation

| Existing Widget | New Widget | Changes |
|---|---|---|
| `MainBottomNav` (blurred surface, r24 top) | `KidsBottomNav` | h88, white fill, 1.5px line, r32 top, 5 items with icon 22 + label Nunito w800 12 |
| Active item | `KidsBottomNav` active | pill sunny 30% fill, navy label |
| Inactive item | `KidsBottomNav` inactive | charcoal label |

### Sheets

| Existing Widget | New Widget | Changes |
|---|---|---|
| `showBariisaaSheet` (r26, surfaceCard) | `KidsSheet` | white fill, r32 top, drag handle 44×5 |
| Auth guard bottom sheet | `KidsSheet` | Same |
| Download bottom sheet | `KidsSheet` | Same |
| Parent gate dialog | `KidsSheet` | Same |

### Loading / Empty / Error States

| Existing Widget | New Widget | Changes |
|---|---|---|
| `LoadingMascot` (⏳ bouncing emoji) | `KidsLoadingState` | white KidsCard, Baloo2 title, Nunito subtitle, KidsButton.primary "Try again" |
| `FunEmptyState` (emoji + text) | `KidsEmptyState` | white KidsCard, emoji, Baloo2 title, Nunito subtitle |
| `FunErrorState` (wifi-off + retry) | `KidsErrorState` | white KidsCard, emoji, Baloo2 title, KidsButton.primary "Try again" |
| Custom "Oops!" error on Discovery | `KidsErrorState` | Replace with standard `KidsErrorState` |
| `ShimmerLoading` / `ShimmerListTile` | Kept as-is | Shimmer is a loading primitive, not a brand component |

### Icons

| Existing System | New Rule |
|---|---|
| `AppIcon` (mono, tinted) | **Parent zone only** (auth, calm app bars, menu back) |
| `KidIcon` (sticker, colored) | **All kids screens** including buttons, forms, app bar, nav, badges |
| `AnimatedIconButton` | Replaced by `KidsButton.primary` / `KidsButton.secondary` with `TapAnimatedIcon` inside |

### Background

| Existing | New |
|---|---|
| `LiveBackgroundHost` (sky gradient, sun, clouds, hills) | Keep, align to brand: sky `#BFE9FF→#FFFDF5`, sunny sun, white clouds, mint hills (35–50% opacity) |
| `Scaffold.backgroundColor` | `Colors.transparent` (all screens sit on live background) |

---

## 3. NEW FILES TO CREATE

### `mobile/lib/core/theme/kids_brand.dart`

Single source of truth. Contains:
- All color tokens (sunny, sunnyDeep, sky, skyLight, mint, red, purple, navy, deepNavy, charcoal, silver, offWhite, white, line, lineStrong)
- All radius tokens (card 24, button 20, input 20, sheet 32, pill 100)
- All size tokens (minTapTarget 56, buttonHeight 56, inputHeight 56, minFontSize 12)
- All spacing tokens (same as KidsDesignTokens, aligned)
- All font tokens (Baloo2 w800/w700, Nunito w600/w700/w800, fallbacks)
- Type scale constants (h1: 28, screenTitle: 22-26, sectionTitle: 20, cardTitle: 16, body: 16, secondary: 14, label: 13, chip: 12)
- Background gradient (sky: #BFE9FF → #FFFDF5)
- 3D button shadow helper (sunnyDeep, Offset(0,4), blur 0)
- Card shadow helper (lineStrong, Offset(0,4), blur 0)

### `mobile/lib/shared/widgets/kids_button.dart`
- `KidsButton.primary` — 56h, r20, sunny fill, deepNavy text, 3D edge, press animation
- `KidsButton.secondary` — 56h, r20, white fill, 2px sky border, skyLight shadow, sky text
- Both support leading icon, loading spinner, disabled state

### `mobile/lib/shared/widgets/kids_card.dart`
- `KidsCard` — white fill, 1.5px line border, r24, padding 16 (24 on auth), shadow Offset(0,4) blur 0 #E8EDF3

### `mobile/lib/shared/widgets/kids_input.dart`
- `KidsInput` — label above (Nunito w800 13 charcoal), field h56, white fill, 2px line border (focus: sunny, error: red), r20, padding 16, leading icon 20, text Nunito w600 16 navy, placeholder silver, cursor sunny

### `mobile/lib/shared/widgets/kids_chip.dart`
- `KidsChip` — pill r100, padding 10×4, brand color 30% fill, emoji/KidIcon 12 + label Nunito w800 12 navy
- Variants: READ=sunny, LISTEN=red, PLAY=mint, STORY=purple

### `mobile/lib/shared/widgets/kids_app_bar.dart`
- `KidsAppBar` — transparent over sky bg, 44px logo tile (sunny, r20, "B"), title Baloo2 w800 22 navy, 48px white tile actions

### `mobile/lib/shared/widgets/kids_bottom_nav.dart`
- `KidsBottomNav` — h88, white fill, 1.5px line, r32 top, 5 items, icon 22 + label Nunito w800 12

### `mobile/lib/shared/widgets/kids_section_header.dart`
- `KidsSectionHeader` — 10px sunny dot + Baloo2 w700 20 navy + "See all ›" Nunito w800 14 sky

### `mobile/lib/shared/widgets/kids_state.dart`
- `KidsLoadingState`, `KidsEmptyState`, `KidsErrorState` — unified white KidsCard + Baloo2 + Nunito + KidsButton.primary

---

## 4. APP_THEME.MIGRATION PLAN

The existing `AppTheme.lightTheme()` / `AppTheme.darkTheme()` / `AppTheme.parentTheme()` use a mix of legacy tokens and CalmTokens. Migration plan:

### Light Theme (Kids)
| Existing Token | New Token | Change |
|---|---|---|
| `sunnyYellow` (primary) | `sunny` | Same value, new name |
| `skyBlue` (secondary) | `sky` | Same value, new name |
| `darkNavy` (onPrimary) | `navy` | Same value, new name |
| `offWhite` (surface) | `offWhite` | Same value |
| `white` (card) | `white` | Same value |
| `playfulRed` (error) | `red` | Same value, new name |
| `mintGreen` (success) | `mint` | Same value, new name |
| `softPurple` (tertiary) | `purple` | Same value, new name |
| `silver` (hint) | `silver` | Same value |
| `charcoal` (body) | `charcoal` | Same value |
| `deepNavy` (hero bg) | `deepNavy` | Same value |
| `cardShadow` (#1A1F2A4A) | `lineStrong` shadow | Replace with `Offset(0,4) blur 0 #E8EDF3` |
| `clayShadow` (blur 30, dy 10) | Remove from cards | Use `KidsCard` shadow instead |
| `radiusButton` (999) | `radiusButton` (20) | Change in ThemeData |
| `radiusCard` (24) | `radiusCard` (24) | Keep |
| `radiusChip` (999) | `radiusPill` (100) | Change in ThemeData |

### Dark Theme (Kids' Night)
| Existing Token | New Token | Change |
|---|---|---|
| `deepNavy` (surface) | `deepNavy` | Same |
| `sunnyYellow` (primary) | `sunny` | Same |
| `textMain` (#F5F3E8) | Map to `offWhite` | Use `offWhite` on dark |
| `textMuted` (#B9C2D4) | Map to `silver` | Use `silver` on dark |
| `surfaceDark` (#2E3C5C) | Map to `deepNavy` | Use `deepNavy` |

### Parent Theme
| Existing Token | New Token | Change |
|---|---|---|
| `parentBg` (#FFF8E1) | Keep as-is | Intentional muted zone |
| `parentCard` (#FFFFFF) | `white` | Use `white` |
| `parentText` (#444444) | Map to `charcoal` | Use `charcoal` |
| `parentMuted` (#999999) | Map to `silver` | Use `silver` |
| `parentTheme` primary (#607D8B) | Keep as-is | Slate is intentional for parent zone |

---

## 5. SCREEN-BY-SCREEN MAPPING (no changes, just reference)

### Already Documented in README.md
All 46 mobile screens are documented in `README.md` under `## App UI/UX Guide`. Each screen's current tokens, radii, button heights, and color usage are listed. The mapping above tells you what each should become.

### Key Inconsistencies to Fix (per screen)

| Screen | Current Inconsistency | Figma Spec |
|---|---|---|
| Login | Card r32, navy shadow | KidsCard r24, line border + `#E8EDF3` shadow |
| Login | Button r18, height 56 | KidsButton.primary r20, h56 |
| Login | Input r16, sky border 1.6 | KidsInput r20, sky border 2px |
| Signup | Progress bar r3, height 6 | Progress bar r100 (pill), height 8 |
| Signup | Gender cards r22 | KidsCard r24 |
| Discovery | Featured card r24, sky bg, #1565C0 shadow | KidsCard r24, sky bg, `Offset(0,4) blur 0 #1565C0` |
| Discovery | Category pills r999 | KidsCategoryPill r100 |
| Discovery | "Oops!" custom error | KidsErrorState |
| Book detail | SliverAppBar expandedHeight 380 | Keep layout, align tokens |
| Book detail | Action buttons 54h, r18 | KidsButton.primary r20, h56 |
| Search | Chips h36 (below 48dp) | KidsChip r100, h44 min |
| Library | Book tile minHeight 132, r20 | KidsBookCard r24, 1.5px line |
| Audio player | Mini player controls | KidsButton.primary/secondary |
| Profile | Avatar 80px circle | Keep, but align to brand tokens |
| Parent zone | Cream bg, slate buttons | Keep muted palette, align radii (card 24, button 20, h56) |
| Splash | Black media-only | Keep as-is (no change per spec) |

---

## 6. DEPRECATION PLAN (do not delete yet)

These legacy tokens and widgets will be deprecated after all screens are migrated:

### Tokens to Deprecate
- `KidsDesignTokens.sunnyYellow` → alias `sunny`
- `KidsDesignTokens.warmOrange` → remove (not in Figma spec)
- `KidsDesignTokens.skyBlue` → alias `sky`
- `KidsDesignTokens.skyBlueLight` → alias `skyLight`
- `KidsDesignTokens.playfulRed` → alias `red`
- `KidsDesignTokens.mintGreen` → alias `mint`
- `KidsDesignTokens.softPurple` → alias `purple`
- `KidsDesignTokens.softAmber` → remove (not in Figma spec)
- `KidsDesignTokens.creamBg` → alias `sunny` (same value, different name)
- `KidsDesignTokens.radiusButton` (999) → `radiusPill` (100) for chips/pills only; `radiusButton` (20) for buttons
- `KidsDesignTokens.radiusInput` (16) → `radiusInput` (20)
- `KidsDesignTokens.radiusChip` (999) → `radiusPill` (100)
- `KidsDesignTokens.radiusBlob` (24) → remove (not in Figma spec)
- `KidsDesignTokens.radiusSheet` (28) → `radiusSheet` (32)
- `AppTheme.sunnyYellow` → alias `sunny`
- `AppTheme.primaryYellow` → alias `sunny`
- `AppTheme.gold` → alias `sunny`
- `AppTheme.primaryOrange` → remove
- `AppTheme.accentBlue` → alias `sky`
- `AppTheme.accentBlueLight` → alias `skyLight`
- `AppTheme.errorRed` → alias `red`
- `AppTheme.successGreen` → alias `mint`
- `AppTheme.sectionPurple` → alias `purple`
- `AppTheme.textDark` → alias `navy`
- `AppTheme.textNavy` → alias `deepNavy`
- `AppTheme.textSecondary` → alias `charcoal`
- `AppTheme.textMuted` → alias `silver`
- `AppTheme.surfaceWhite` → alias `white`
- `AppTheme.surfaceOffWhite` → alias `offWhite`
- `AppTheme.bgYellow` → alias `sunny`
- `AppTheme.cardShadow` → remove (use `lineStrong` shadow)
- `AppTheme.clayShadow` → remove (use `KidsCard` shadow)
- `AppTheme.softGrey` → remove
- `CalmTokens` → keep as additive aliases during migration, then remove

### Widgets to Deprecate
- `AnimatedPrimaryButton` → `KidsButton.primary`
- `AnimatedSecondaryButton` → `KidsButton.secondary`
- `CalmCard` → `KidsCard`
- `CalmBadge` → `KidsChip`
- `CalmSectionHeader` → `KidsSectionHeader`
- `CalmPrimaryButton` → `KidsButton.primary`
- `CalmPageHeader` → `KidsPageHeader` (new)
- `FunEmptyState` → `KidsEmptyState`
- `FunErrorState` → `KidsErrorState`
- `LoadingMascot` → `KidsLoadingState`
- `BouncyScale` → kept (used inside `KidsButton`)
- `AnimatedPressable` → kept (used inside `KidsButton`)

---

## 7. EXECUTION ORDER (implementation, not now)

1. Create `kids_brand.dart` (tokens)
2. Create `kids_button.dart`, `kids_card.dart`, `kids_input.dart`, `kids_chip.dart`, `kids_app_bar.dart`, `kids_bottom_nav.dart`, `kids_section_header.dart`, `kids_state.dart`
3. Migrate `app_theme.dart` to use new tokens (ThemeData)
4. Migrate screens in order: Login → Signup → Discovery → Book detail → Library/Search/Category → Audio player → Profile → Plans/Paywall/Payment → remaining
5. After each group, run `flutter analyze`
6. Remove deprecated aliases
7. Final audit: zero legacy tokens remaining

---

## 8. CONSTRAINTS (unchanged)

- No business logic, routing, cubits, API calls, or guest gating changes
- Keep reduced-motion support, tooltips, 56dp tap targets, minimum text size 12
- Keep Ethiopic/Afaan Oromoo text working (font fallbacks)
- No auto-advancing carousels, no flashing, no dark patterns
- Keep code compiling after every step (`flutter analyze`)
- Splash stays black and media-only (no change)
- Parent zone stays intentionally muted (cream #FFF8E1 bg, slate #607D8B buttons, plain Nunito), but align radii (card 24, button 20, height 56) and font sizes with this system
