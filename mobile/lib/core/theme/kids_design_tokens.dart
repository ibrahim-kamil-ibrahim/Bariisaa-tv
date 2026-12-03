import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────────────────────
///  KIDS DESIGN TOKENS — Bariisaa TV Mobile
///  Single source of truth for the branded design system.
///
///  Brand focus: yellow background / surfaces, blue accents.
///  White is used for cards and readable text on yellow.
///  Supporting accents are kept low-saturation so yellow stays dominant.
/// ─────────────────────────────────────────────────────────────
class KidsDesignTokens {
  KidsDesignTokens._();

  // ── Brand primary ──
  static const Color sunnyYellow = Color(0xFFFFC53D); // primary brand / CTA
  static const Color warmOrange = Color(0xFFFF9800); // warm brand orange
  static const Color skyBlue = Color(0xFF2196F3); // primary accent / active
  static const Color skyBlueLight = Color(0xFF81D4FA); // decorative light blue
  static const Color playfulRed = Color(0xFFFF6B6B); // warm coral / error

  // ── Brand gradients ──
  static const LinearGradient yellowOrangeGradient = LinearGradient(
    colors: [Color(0xFFFFC53D), Color(0xFFFF9800)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ── Supporting accents ──
  static const Color mintGreen = Color(0xFF4FD1A5); // success / nature / habits
  static const Color softPurple = Color(0xFFB79CEC); // secondary section / stories
  static const Color softAmber = Color(0xFFFFB74D); // gentle warning / bookmarks

  // ── Typography / Ink ──
  static const Color deepNavy = Color(0xFF0F1A2E); // primary text
  static const Color darkNavy = Color(0xFF1F2A4A); // secondary text
  static const Color charcoal = Color(0xFF3E4A5E); // body muted
  static const Color silver = Color(0xFF90A4AE); // hints / disabled

  // ── Surfaces ──
  static const Color creamBg = Color(0xFFFFC53D); // warm brand yellow scaffold
  static const Color white = Color(0xFFFFFFFF); // elevated cards
  static const Color offWhite = Color(0xFFFFFDF5); // alternate background / cards
  static const Color surfaceMuted = Color(0xFFF5F7FA);

  // ── Semantic ──
  static const Color success = mintGreen;
  static const Color warning = softAmber;
  static const Color error = playfulRed;
  static const Color info = skyBlue;
  static const Color border = Color(0x1F1F2A4A);
  static const Color divider = Color(0x141F2A4A);
  static const Color disabled = Color(0xFFE2E8F0);

  // ── Spacing scale (4pt/8pt grid) ──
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

  // ── Radii ──
  static const double radiusXs = 8;
  static const double radiusInput = 16;
  static const double radiusCardSm = 20;
  static const double radiusCard = 24;
  static const double radiusBlob = 24;
  static const double radiusSheet = 28;
  static const double radiusPill = 999;
  static const double radiusButton = 999;
  static const double radiusChip = 999;

  // ── Tap targets ──
  static const double minTapSize = 56;

  // ── Typography sizes ──
  static const double fontDisplayLarge = 40;
  static const double fontDisplay = 36;
  static const double fontHeadline = 30;
  static const double fontTitle = 24;
  static const double fontTitleSmall = 20;
  static const double fontBody = 18;
  static const double fontBodySmall = 16;
  static const double fontCaption = 14;
  static const double fontCaptionSmall = 12;

  static const String headingFontFamily = 'Baloo2';
  static const String bodyFontFamily = 'Nunito';

  // ── Motion durations ──
  static const Duration durationFast = Duration(milliseconds: 150);
  static const Duration durationBase = Duration(milliseconds: 250);
  static const Duration durationSlow = Duration(milliseconds: 300);
}
