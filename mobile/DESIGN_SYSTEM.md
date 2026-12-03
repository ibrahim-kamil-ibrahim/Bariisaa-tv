# Bariisaa TV — Complete Kids-First Design System Specification

## 1. Brand & Palette Identity

Bariisaa TV’s design language is built on a **warm, sunny, joyful foundation** that feels welcoming, trustworthy, and distinctly designed for young learners.

### Primary Colors
| Token | Hex | Role | Usage |
|---|---|---|---|
| `sunnyYellow` | `#FFC53D` | Primary Brand | Scaffolds, active cards, joyful CTA buttons |
| `offWhite` | `#FFFDF5` | Surface / Canvas | Reading background, high-contrast container surfaces |
| `white` | `#FFFFFF` | Surface Elevated | Cards, modals, dialogs, sheets |
| `skyBlue` | `#2196F3` | Primary Action | Active tabs, action buttons, progress indicators, links |
| `skyBlueLight` | `#81D4FA` | Decorative Blue | Soft badges, subtle highlights, playful chips |

### Accents
| Token | Hex | Role | Usage |
|---|---|---|---|
| `mintGreen` | `#4FD1A5` | Success / Habits | Completion badges, health badges, nature themes |
| `softPurple` | `#B79CEC` | Imagination | Storytelling shelves, creative tags, audio indicators |
| `playfulRed` | `#FF6B6B` | Energy / Warmth | Favorites hearts, notifications, friendly alerts |
| `softAmber` | `#FFB74D` | Warm Glow | Caution, bookmarks, premium stars |

### Typography / Ink Colors
| Token | Hex | Contrast Target |
|---|---|---|
| `deepNavy` | `#0F1A2E` | Primary titles, hero headings (AAA against yellow and white) |
| `darkNavy` | `#1F2A4A` | Section titles, secondary headers, primary button labels |
| `charcoal` | `#3E4A5E` | Body copy, story descriptions, subtitles |
| `silver` | `#90A4AE` | Muted hints, metadata, disabled controls |

---

## 2. Typography Hierarchy

The app uses two dedicated font families bundled locally:
1. **`Baloo 2`** (Display, Titles, Headings, Numbers, Key Badges)
2. **`Nunito`** (Body Text, Form Labels, Descriptions, Navigation)

| Style Token | Font Family | Size | Weight | Line Height |
|---|---|---|---|---|
| `displayLarge` | Baloo 2 | 40px | 700 (Bold) | 1.15 |
| `displayMedium` | Baloo 2 | 36px | 700 (Bold) | 1.15 |
| `headlineLarge` | Baloo 2 | 30px | 700 (Bold) | 1.20 |
| `headlineSmall` | Baloo 2 | 26px | 700 (Bold) | 1.20 |
| `titleLarge` | Baloo 2 | 24px | 700 (Bold) | 1.25 |
| `titleSmall` | Baloo 2 | 20px | 700 (Bold) | 1.25 |
| `bodyLarge` | Nunito | 18px | 600 (SemiBold) | 1.45 |
| `bodyMedium` | Nunito | 16px | 600 (SemiBold) | 1.40 |
| `bodySmall` | Nunito | 14px | 500 (Medium) | 1.35 |
| `labelLarge` | Nunito | 18px | 800 (ExtraBold)| 1.00 |
| `labelSmall` | Nunito | 12px | 700 (Bold) | 1.00 |

---

## 3. Spacing & Grid System

All layouts conform to an 8pt/4pt grid:
* `spaceXs`: **4px**
* `spaceSm`: **8px**
* `spaceCompact`: **12px**
* `spaceMd`: **16px**
* `spaceMedium`: **20px** (Standard horizontal screen padding)
* `spaceLg`: **24px**
* `spaceXl`: **32px**
* `spaceSection`: **40px**
* `spaceMajor`: **48px**

---

## 4. Radii & Shape System

* Small elements & badges: **8px**
* Input fields & search bars: **16px**
* Standard cards: **20px**
* Hero cards & modals: **24px**
* Bottom sheets: **28px**
* Action Buttons & Chips: **Pill (999px)**

---

## 5. Shadows & Tactile Elevation

* **`clayShadow`**: Soft organic drop shadow with low opacity Navy (`0x1A1F2A4A`), blur 24-30px, dy 8-10px, spread -4px.
* **`floatingShadow`**: Accent-colored soft glow under primary action buttons.

---

## 6. Component Standards

1. **`BariisaaAppBar`**:
   * Unified 68px height, rounded back pill button (`KidsIconButton`), bold `Baloo 2` title, optional actions.
2. **Buttons (`PrimaryButton`, `BigTapButton`, `KidsIconButton`)**:
   * Minimum touch target of **56px** for primary actions.
   * Built-in `BouncyScale` micro-interaction (scale 1.0 → 0.93 on tap).
3. **Cards (`KidsBookCard`, `StoryCard`, `GridMenuCard`)**:
   * High-contrast white surfaces on yellow background.
   * Tactile rounded edges (20-24px).
   * Visual indicators for offline availability (download badge).
4. **Parental Verification (`ParentalGateDialog`)**:
   * Protects in-app purchases, payment options, and device revocation from accidental child taps via a randomized math challenge.
5. **Persistent Mini-Player (`KidsMiniPlayer`)**:
   * Docks smoothly above `MainBottomNav` when audio or music is active.

