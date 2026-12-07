import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────────────────────
///  KIDS BRAND — Bariisaa TV · Kids Brand Design System
///  Single source of truth for all brand tokens.
///
///  From now on, every screen uses ONLY these tokens.
///  Legacy tokens (sunnyYellow, skyBlue, darkNavy, charcoal,
///  silver, offWhite, playfulRed, mintGreen, softPurple,
///  CalmTokens.*) are mapped to the names below, then deprecated.
/// ─────────────────────────────────────────────────────────────
class KidsBrand {
  KidsBrand._();

  // ═══════════════════════════════════════════════
  //  COLORS
  // ═══════════════════════════════════════════════

  /// Primary brand / CTA / active / progress
  static const Color sunny = Color(0xFFFFC53D);

  /// 3D bottom edge of primary button
  static const Color sunnyDeep = Color(0xFFE0A100);

  /// Links, secondary button, info
  static const Color sky = Color(0xFF2196F3);

  /// Decorative light blue (secondary button shadow)
  static const Color skyLight = Color(0xFF81D4FA);

  /// Success / PLAY badge
  static const Color mint = Color(0xFF4FD1A5);

  /// LISTEN badge / love / warning / error
  static const Color red = Color(0xFFFF6B6B);

  /// STORY badge / secondary section
  static const Color purple = Color(0xFFB79CEC);

  /// Headings, main text
  static const Color navy = Color(0xFF1F2A4A);

  /// Text on yellow button, hero background
  static const Color deepNavy = Color(0xFF0F1A2E);

  /// Body / secondary text
  static const Color charcoal = Color(0xFF3E4A5E);

  /// Placeholder, hints, disabled
  static const Color silver = Color(0xFF90A4AE);

  /// Screen background
  static const Color offWhite = Color(0xFFFFFDF5);

  /// Cards, inputs, elevated surfaces
  static const Color white = Color(0xFFFFFFFF);

  /// Borders, dividers
  static const Color line = Color(0xFFE8EDF3);

  /// Card shadow base (replaces old #D5DCE6 / #E8EDF3)
  static const Color lineStrong = Color(0xFFD5DCE6);

  // ═══════════════════════════════════════════════
  //  BACKGROUND GRADIENT
  // ═══════════════════════════════════════════════

  /// Sky gradient: top #BFE9FF → bottom #FFFDF5 (offWhite)
  static const LinearGradient skyGradient = LinearGradient(
    colors: [Color(0xFFBFE9FF), Color(0xFFFFFDF5)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ═══════════════════════════════════════════════
  //  RADII
  // ═══════════════════════════════════════════════

  static const double radiusXs = 8;
  static const double radiusCard = 24;
  static const double radiusButton = 20;
  static const double radiusInput = 20;
  static const double radiusSheet = 32;
  static const double radiusPill = 100;

  // ═══════════════════════════════════════════════
  //  SIZES
  // ═══════════════════════════════════════════════

  static const double minTapTarget = 56;
  static const double buttonHeight = 56;
  static const double inputHeight = 56;
  static const double minFontSize = 12;

  // ═══════════════════════════════════════════════
  //  FONTS
  // ═══════════════════════════════════════════════

  static const String headingFont = 'Baloo2';
  static const String bodyFont = 'Nunito';

  /// Font fallbacks for Afaan Oromoo / Amharic / Ethiopic support
  static const List<String> fallbackFonts = [
    'NotoSansEthiopic',
    'NotoColorEmoji',
  ];

  // ═══════════════════════════════════════════════
  //  TYPE SCALE
  // ═══════════════════════════════════════════════

  /// H1 — large display
  static const double h1 = 28;

  /// Screen title (22–26 range)
  static const double screenTitle = 24;

  /// Section title
  static const double sectionTitle = 20;

  /// Card title
  static const double cardTitle = 16;

  /// Body text
  static const double body = 16;

  /// Secondary / caption
  static const double secondary = 14;

  /// Label (form fields, small annotations)
  static const double label = 13;

  /// Chip text
  static const double chip = 12;

  // ═══════════════════════════════════════════════
  //  SHADOWS
  // ═══════════════════════════════════════════════

  /// 3D bottom edge for primary buttons
  static List<BoxShadow> button3DEdge() => [
        BoxShadow(
          color: sunnyDeep,
          offset: const Offset(0, 4),
          blurRadius: 0,
        ),
      ];

  /// Card shadow (white cards on light background)
  static List<BoxShadow> cardShadow() => [
        BoxShadow(
          color: lineStrong,
          offset: const Offset(0, 4),
          blurRadius: 0,
        ),
      ];

  /// Small list card shadow (lighter)
  static List<BoxShadow> listCardShadow() => [
        BoxShadow(
          color: line,
          offset: const Offset(0, 4),
          blurRadius: 0,
        ),
      ];

  /// Featured card shadow (sky background)
  static List<BoxShadow> featuredCardShadow() => [
        BoxShadow(
          color: const Color(0xFF1565C0),
          offset: const Offset(0, 4),
          blurRadius: 0,
        ),
      ];

  // ═══════════════════════════════════════════════
  //  SPACING (aligned with KidsDesignTokens)
  // ═══════════════════════════════════════════════

  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceCompact = 12;
  static const double spaceMd = 16;
  static const double spaceMedium = 20;
  static const double spaceLg = 24;
  static const double spaceXl = 32;
  static const double spaceSection = 40;
  static const double spaceMajor = 48;
  static const double screenPadding = 20;

  // ═══════════════════════════════════════════════
  //  MOTION
  // ═══════════════════════════════════════════════

  static const Duration durationFast = Duration(milliseconds: 150);
  static const Duration durationBase = Duration(milliseconds: 250);
  static const Duration durationSlow = Duration(milliseconds: 300);
}
