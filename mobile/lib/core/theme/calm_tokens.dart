import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────────────────────
///  CALM TOKENS — pilot design language for Bariisaa TV.
///
///  Principle: neutral surfaces, ink text, one accent per screen.
///  Yellow stays the brand action colour, but is no longer a
///  background. These tokens are additive; existing screens keep
///  working while they are migrated screen by screen.
/// ─────────────────────────────────────────────────────────────
class CalmTokens {
  CalmTokens._();

  // Surfaces
  static const Color surface = Color(0xFFFFFDF7);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF5F7FA);

  // Ink
  static const Color ink = Color(0xFF12233F);
  static const Color inkMuted = Color(0xFF5B6B82);
  static const Color inkFaint = Color(0xFF90A0B5);

  // Accents (use one per screen)
  static const Color sunshine = Color(0xFFFFC53D);
  static const Color sky = Color(0xFF2D7FF9);
  static const Color mint = Color(0xFF2FBF93);
  static const Color coral = Color(0xFFE85D5D);
  static const Color lavender = Color(0xFFE9E4FF);

  // Lines
  static const Color line = Color(0xFFE8EDF3);
  static const Color lineStrong = Color(0xFFD7DFE9);

  // Shape / spacing
  static const double radiusCard = 20;
  static const double radiusButton = 16;
  static const double radiusSheet = 26;
  static const double screenPadding = 20;
  static const double gapXs = 4;
  static const double gapSm = 8;
  static const double gap = 12;
  static const double gapMd = 16;
  static const double gapLg = 24;
  static const double gapXl = 32;

  // Typography sizes
  static const double displaySize = 26;
  static const double titleSize = 20;
  static const double bodySize = 15;
  static const double captionSize = 12;

  // Elevation (single, soft)
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: ink.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];
}
