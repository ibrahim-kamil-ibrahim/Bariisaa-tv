import 'package:flutter/material.dart';

enum LiveBackgroundVariant { standard, calm, immersive }

/// Shared tokens for the animated kids background.
///
/// One place for colours, counts and speeds. The painter never reads theme
/// colours directly so light/dark variants stay consistent.
class LiveBackgroundTokens {
  LiveBackgroundTokens._();

  /// One full visual cycle. All element speeds are fractions of this.
  static const Duration cycle = Duration(seconds: 36);

  static const int standardStars = 18;
  static const int standardStarsDark = 30;
  static const int standardClouds = 6;
  static const int standardGrass = 24;

  static const int lowPowerStars = 10;
  static const int lowPowerClouds = 4;
  static const int lowPowerGrass = 10;

  static const int calmStars = 0;
  static const int calmClouds = 3;
  static const double calmOpacity = 0.035;

  static const int immersiveStars = 30;

  static const int sparkleParticles = 13;
  static const int maxSparkleBursts = 2;
  static const Duration sparkleLife = Duration(milliseconds: 1050);

  static const double cloudScale = 1.0;
  static const double characterScale = 0.9;
  static const double hillHeight = 0.22;
  static const double hillReference = 0.22;

  static const int bigReactionEvery = 3;
  static const int rainbowEvery = 8;
  static const bool idleMotionEnabled = true;
  static const bool tapReactionsEnabled = true;

  static const Duration nudgeDuration = Duration(seconds: 3);
  static const Duration bigReactionLife = Duration(seconds: 3);
  static const Duration popLife = Duration(milliseconds: 900);
  static const Duration rainbowLife = Duration(seconds: 2);

  static LiveBackgroundPalette palette(Brightness brightness) {
    return brightness == Brightness.dark
        ? LiveBackgroundPalette.dark
        : LiveBackgroundPalette.light;
  }
}

class LiveBackgroundPalette {
  final Color skyTop;
  final Color skyMiddle;
  final Color skyBottom;
  final Color sun;
  final Color sunGlow;
  final Color star;
  final Color cloud;
  final double cloudOpacity;
  final Color hillBack;
  final Color hillMiddle;
  final Color hillFront;
  final Color grass;
  final Color bird;
  final double birdOpacity;
  final Color balloonOne;
  final Color balloonTwo;
  final Color balloonThree;
  final Color butterflyOne;
  final Color butterflyTwo;
  final Color sparkle;

  const LiveBackgroundPalette({
    required this.skyTop,
    required this.skyMiddle,
    required this.skyBottom,
    required this.sun,
    required this.sunGlow,
    required this.star,
    required this.cloud,
    required this.cloudOpacity,
    required this.hillBack,
    required this.hillMiddle,
    required this.hillFront,
    required this.grass,
    required this.bird,
    required this.birdOpacity,
    required this.balloonOne,
    required this.balloonTwo,
    required this.balloonThree,
    required this.butterflyOne,
    required this.butterflyTwo,
    required this.sparkle,
  });

  static const light = LiveBackgroundPalette(
    skyTop: Color(0xFFBFE3FF),
    skyMiddle: Color(0xFFFFF3C9),
    skyBottom: Color(0xFFDDF1CF),
    sun: Color(0xFFFFD76A),
    sunGlow: Color(0xFFFFE9A8),
    star: Color(0xFFFFE8A3),
    cloud: Color(0xFFFFFFFF),
    cloudOpacity: 0.92,
    hillBack: Color(0xFFBDE3B4),
    hillMiddle: Color(0xFF9FD39A),
    hillFront: Color(0xFF7FC383),
    grass: Color(0xFF6CAF73),
    bird: Color(0xFF12233F),
    birdOpacity: 0.52,
    balloonOne: Color(0xFFFFC53D),
    balloonTwo: Color(0xFF8CC3FF),
    balloonThree: Color(0xFFC9BDF7),
    butterflyOne: Color(0xFFFFC53D),
    butterflyTwo: Color(0xFFC9BDF7),
    sparkle: Color(0xFFFFC53D),
  );

  static const dark = LiveBackgroundPalette(
    skyTop: Color(0xFF061424),
    skyMiddle: Color(0xFF0B2036),
    skyBottom: Color(0xFF0E2A44),
    sun: Color(0xFFF5F1D9),
    sunGlow: Color(0xFFF5F1D9),
    star: Color(0xFFFFE8A3),
    cloud: Color(0xFFD8E6F5),
    cloudOpacity: 0.16,
    hillBack: Color(0xFF14403A),
    hillMiddle: Color(0xFF0F332F),
    hillFront: Color(0xFF0A2624),
    grass: Color(0xFF1E5A4E),
    bird: Color(0xFFE8F1FF),
    birdOpacity: 0.62,
    balloonOne: Color(0xFFE0A92E),
    balloonTwo: Color(0xFF6FA9E8),
    balloonThree: Color(0xFFA99BE0),
    butterflyOne: Color(0xFFE0A92E),
    butterflyTwo: Color(0xFFA99BE0),
    sparkle: Color(0xFFFFE8A3),
  );
}
