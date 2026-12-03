import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'live_background_tokens.dart';

class SparkleBurst {
  final Offset origin;
  final int bornMs;
  final List<SparkleParticle> particles;

  SparkleBurst({
    required this.origin,
    required this.bornMs,
    required this.particles,
  });
}

class SparkleParticle {
  final double angle;
  final double distance;
  final double size;
  final int colorIndex;

  const SparkleParticle({
    required this.angle,
    required this.distance,
    required this.size,
    required this.colorIndex,
  });
}

enum BigReactionKind { balloon, bird, butterfly, pop }

class BigReaction {
  final BigReactionKind kind;
  final Offset origin;
  final int startMs;

  const BigReaction({
    required this.kind,
    required this.origin,
    required this.startMs,
  });
}

/// Mutable state shared with the painter so reactions never rebuild the widget.
class LiveBackgroundRuntime {
  int nowMs = 0;
  int? nudgeStartMs;
  int? rainbowStartMs;
  BigReaction? big;
  final List<SparkleBurst> sparkles = [];

  void clearExpired(int now) {
    sparkles.removeWhere(
      (burst) => now - burst.bornMs > LiveBackgroundTokens.sparkleLife.inMilliseconds,
    );
    final active = big;
    if (active != null &&
        now - active.startMs > LiveBackgroundTokens.bigReactionLife.inMilliseconds) {
      big = null;
    }
  }
}

class _StarConfig {
  final double x;
  final double y;
  final double radius;
  final double phase;
  final double speed;

  const _StarConfig(this.x, this.y, this.radius, this.phase, this.speed);
}

class _CloudConfig {
  final double x;
  final double y;
  final double scale;
  final double speed;
  final double opacity;

  const _CloudConfig(this.x, this.y, this.scale, this.speed, this.opacity);
}

class _RestingCharacter {
  final BigReactionKind kind;
  final double x;
  final double y;
  final double scale;
  final double phase;
  final int colorIndex;

  const _RestingCharacter(
    this.kind,
    this.x,
    this.y,
    this.scale,
    this.phase,
    this.colorIndex,
  );
}

class LiveBackgroundPainter extends CustomPainter {
  final LiveBackgroundVariant variant;
  final Brightness brightness;
  final bool lowPower;
  final ValueListenable<double> clock;
  final LiveBackgroundRuntime runtime;

  LiveBackgroundPainter({
    required this.variant,
    required this.brightness,
    required this.lowPower,
    required this.clock,
    required this.runtime,
    required Listenable repaint,
  })  : _palette = LiveBackgroundTokens.palette(brightness),
        super(repaint: repaint) {
    final random = math.Random(20261118);
    final starCount = switch (variant) {
      LiveBackgroundVariant.immersive => LiveBackgroundTokens.immersiveStars,
      LiveBackgroundVariant.calm => LiveBackgroundTokens.calmStars,
      LiveBackgroundVariant.standard => lowPower
          ? LiveBackgroundTokens.lowPowerStars
          : (brightness == Brightness.dark
              ? LiveBackgroundTokens.standardStarsDark
              : LiveBackgroundTokens.standardStars),
    };
    for (var i = 0; i < starCount; i++) {
      _stars.add(
        _StarConfig(
          random.nextDouble(),
          random.nextDouble() * 0.55,
          0.7 + random.nextDouble() * 1.3,
          random.nextDouble(),
          0.4 + random.nextDouble() * 1.1,
        ),
      );
    }

    final cloudCount = variant == LiveBackgroundVariant.calm
        ? LiveBackgroundTokens.calmClouds
        : variant == LiveBackgroundVariant.immersive
            ? 0
            : (lowPower
                ? LiveBackgroundTokens.lowPowerClouds
                : LiveBackgroundTokens.standardClouds);
    for (var i = 0; i < cloudCount; i++) {
      _clouds.add(
        _CloudConfig(
          random.nextDouble(),
          0.06 + random.nextDouble() * 0.38,
          0.85 + random.nextDouble() * 0.55,
          0.32 + random.nextDouble() * 0.35,
          variant == LiveBackgroundVariant.calm
              ? LiveBackgroundTokens.calmOpacity
              : 0.85 + random.nextDouble() * 0.15,
        ),
      );
    }

    if (variant == LiveBackgroundVariant.standard) {
      // Resting characters live at the edges, never in card space.
      _resting.addAll([
        const _RestingCharacter(
          BigReactionKind.balloon,
          0.075,
          0.48,
          0.85,
          0.1,
          0,
        ),
        const _RestingCharacter(
          BigReactionKind.bird,
          0.91,
          0.19,
          0.9,
          0.35,
          0,
        ),
        const _RestingCharacter(
          BigReactionKind.butterfly,
          0.09,
          0.8,
          0.75,
          0.7,
          1,
        ),
      ]);

      final grassCount =
          lowPower ? LiveBackgroundTokens.lowPowerGrass : LiveBackgroundTokens.standardGrass;
      for (var i = 0; i < grassCount; i++) {
        _grass.add((random.nextDouble(), random.nextDouble(), random.nextDouble()));
      }
    }

    _cloudPath = Path()
      ..addOval(Rect.fromCircle(center: const Offset(-34, 2), radius: 18))
      ..addOval(Rect.fromCircle(center: const Offset(-9, -10), radius: 25))
      ..addOval(Rect.fromCircle(center: const Offset(20, -2), radius: 19))
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-52, 2, 104, 24),
          const Radius.circular(13),
        ),
      );

    _birdPath = Path()
      ..moveTo(-12, 0)
      ..quadraticBezierTo(-6, -8, 0, -1)
      ..quadraticBezierTo(6, -8, 12, 0);

    _balloonPath = Path()
      ..moveTo(0, -46)
      ..cubicTo(28, -46, 32, -4, 0, 22)
      ..cubicTo(-32, -4, -28, -46, 0, -46)
      ..close();
  }

  final LiveBackgroundPalette _palette;
  final List<_StarConfig> _stars = [];
  final List<_CloudConfig> _clouds = [];
  final List<_RestingCharacter> _resting = [];
  final List<(double, double, double)> _grass = [];

  late final Path _cloudPath;
  late final Path _birdPath;
  late final Path _balloonPath;
  final Path _hillBack = Path();
  final Path _hillMiddle = Path();
  final Path _hillFront = Path();
  final Paint _fill = Paint()..style = PaintingStyle.fill;
  final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  Shader? _skyShader;
  Size _shaderSize = Size.zero;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = clock.value;
    final now = runtime.nowMs;
    runtime.clearExpired(now);

    _paintSky(canvas, size);

    switch (variant) {
      case LiveBackgroundVariant.calm:
        _paintClouds(canvas, size, t, nudge: 0);
        return;
      case LiveBackgroundVariant.immersive:
        _paintStars(canvas, size, t, opacityScale: 0.85);
        _paintMoon(canvas, size);
        return;
      case LiveBackgroundVariant.standard:
        _paintRainbow(canvas, size, now);
        _paintStars(canvas, size, t, opacityScale: 1);
        if (brightness == Brightness.dark) {
          _paintMoon(canvas, size);
        } else {
          _paintSun(canvas, size, t);
        }
        final nudge = _nudge(now);
        _paintClouds(canvas, size, t, nudge: nudge);
        _paintHills(canvas, size, t);
        _paintGrass(canvas, size, t);
        _paintRestingCharacters(canvas, size, t);
        _paintBigReaction(canvas, size, now);
        _paintSparkles(canvas, now);
    }
  }

  double _nudge(int now) {
    final start = runtime.nudgeStartMs;
    if (start == null) return 0;
    final progress =
        ((now - start) / LiveBackgroundTokens.nudgeDuration.inMilliseconds)
            .clamp(0.0, 1.0);
    if (progress >= 1) return 0;
    // Drifts forward then eases back to the idle position.
    return math.sin(math.pi * progress) * 0.16;
  }

  void _paintSky(Canvas canvas, Size size) {
    if (_skyShader == null || _shaderSize != size) {
      _skyShader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _palette.skyTop,
          _palette.skyMiddle,
          _palette.skyBottom,
        ],
        stops: const [0, 0.55, 1],
      ).createShader(Offset.zero & size);
      _shaderSize = size;
    }
    _fill.shader = _skyShader;
    canvas.drawRect(Offset.zero & size, _fill);
    _fill.shader = null;
  }

  void _paintStars(Canvas canvas, Size size, double t, {double opacityScale = 1}) {
    final baseOpacity = brightness == Brightness.dark ? 0.7 : 0.22;
    for (final star in _stars) {
      final twinkle = 0.55 +
          0.45 * (0.5 + 0.5 * math.sin(2 * math.pi * (t * 2 + star.phase)));
      final alpha = baseOpacity * twinkle * opacityScale;
      if (alpha <= 0.01) continue;
      _fill.color = _palette.star.withValues(alpha: alpha);
      canvas.drawCircle(
        Offset(star.x * size.width, star.y * size.height),
        star.radius,
        _fill,
      );
    }
  }

  void _paintSun(Canvas canvas, Size size, double t) {
    final radius = math.min(size.width, size.height) * 0.1;
    final center = Offset(size.width * 0.84, size.height * 0.12);
    final pulse = 1 + 0.02 * math.sin(2 * math.pi * t * 2);

    _stroke
      ..color = _palette.sunGlow.withValues(alpha: 0.55)
      ..strokeWidth = 2.6;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(2 * math.pi * t);
    for (var i = 0; i < 12; i++) {
      final angle = (2 * math.pi / 12) * i;
      final start = Offset(
        math.cos(angle) * radius * 1.2,
        math.sin(angle) * radius * 1.2,
      );
      final end = Offset(
        math.cos(angle) * radius * 1.5,
        math.sin(angle) * radius * 1.5,
      );
      canvas.drawLine(start, end, _stroke);
    }
    canvas.restore();

    _fill.color = _palette.sunGlow.withValues(alpha: 0.25);
    canvas.drawCircle(center, radius * 1.8 * pulse, _fill);
    _fill.color = _palette.sun;
    canvas.drawCircle(center, radius * pulse, _fill);
  }

  void _paintMoon(Canvas canvas, Size size) {
    final radius = math.min(size.width, size.height) * 0.075;
    final center = Offset(size.width * 0.8, size.height * 0.14);
    _fill.color = _palette.sunGlow.withValues(alpha: 0.12);
    canvas.drawCircle(center, radius * 1.8, _fill);
    _fill.color = _palette.sun;
    canvas.drawCircle(center, radius, _fill);
    _fill.color = Colors.black.withValues(alpha: 0.07);
    canvas.drawCircle(center + Offset(-radius * 0.28, -radius * 0.18), radius * 0.2, _fill);
    canvas.drawCircle(center + Offset(radius * 0.24, radius * 0.06), radius * 0.14, _fill);
    canvas.drawCircle(center + Offset(-radius * 0.02, radius * 0.32), radius * 0.1, _fill);
  }

  void _paintClouds(Canvas canvas, Size size, double t, {required double nudge}) {
    for (final cloud in _clouds) {
      final x =
          (((cloud.x + t * cloud.speed + nudge) % 1.2) - 0.1) * size.width;
      final y = cloud.y * size.height;
      final scale = cloud.scale *
          LiveBackgroundTokens.cloudScale *
          size.width /
          360;
      _fill.color = _palette.cloud.withValues(
        alpha: _palette.cloudOpacity * cloud.opacity,
      );
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(scale);
      canvas.drawPath(_cloudPath, _fill);
      canvas.restore();
    }
  }

  void _paintRestingCharacters(Canvas canvas, Size size, double t) {
    for (final character in _resting) {
      final bob = math.sin(2 * math.pi * (t * 1.2 + character.phase)) * 3;
      final x = character.x * size.width +
          math.sin(2 * math.pi * (t * 0.7 + character.phase)) * 5;
      final y = character.y * size.height + bob;
      final scale = character.scale *
          LiveBackgroundTokens.characterScale *
          size.width /
          360;
      switch (character.kind) {
        case BigReactionKind.balloon:
          _drawBalloon(canvas, Offset(x, y), scale, character.colorIndex, 0.75);
        case BigReactionKind.bird:
          _drawBird(canvas, Offset(x, y), scale, 0.25);
        case BigReactionKind.butterfly:
          _drawButterfly(
            canvas,
            Offset(x, y),
            scale,
            character.colorIndex,
            0.25,
          );
        case BigReactionKind.pop:
          break;
      }
    }
  }

  void _paintBigReaction(Canvas canvas, Size size, int now) {
    final big = runtime.big;
    if (big == null) return;
    final duration = big.kind == BigReactionKind.pop
        ? LiveBackgroundTokens.popLife.inMilliseconds
        : LiveBackgroundTokens.bigReactionLife.inMilliseconds;
    final age = (now - big.startMs).clamp(0, duration);
    final progress = age / duration;

    switch (big.kind) {
      case BigReactionKind.balloon:
        final y = size.height + 60 - (size.height + 160) * progress;
        final sway = math.sin(progress * math.pi * 3) * 18;
        _drawBalloon(
          canvas,
          Offset(big.origin.dx + sway, y),
          1.1 * size.width / 360,
          0,
          1 - progress,
        );
      case BigReactionKind.bird:
        final fromLeft = big.origin.dx < size.width / 2;
        final x = fromLeft
            ? -50 + (size.width + 100) * progress
            : size.width + 50 - (size.width + 100) * progress;
        _drawBird(
          canvas,
          Offset(x, big.origin.dy),
          1.0 * size.width / 360,
          1 - progress,
          flapSpeed: 9,
        );
      case BigReactionKind.butterfly:
        final x = big.origin.dx +
            math.sin(progress * math.pi * 4) * 60;
        final y = big.origin.dy - progress * 80 +
            math.cos(progress * math.pi * 5) * 16;
        _drawButterfly(
          canvas,
          Offset(x, y),
          1.0 * size.width / 360,
          1,
          1 - progress,
        );
      case BigReactionKind.pop:
        _drawPop(canvas, big.origin, progress);
    }
  }

  void _drawBalloon(
    Canvas canvas,
    Offset center,
    double scale,
    int colorIndex,
    double opacity,
  ) {
    final color = switch (colorIndex % 3) {
      0 => _palette.balloonOne,
      1 => _palette.balloonTwo,
      _ => _palette.balloonThree,
    };
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    _fill.color = color.withValues(alpha: opacity);
    canvas.drawPath(_balloonPath, _fill);
    _stroke
      ..color = color.withValues(alpha: opacity * 0.7)
      ..strokeWidth = 1.4;
    canvas.drawLine(const Offset(-8, 22), const Offset(-4, 34), _stroke);
    canvas.drawLine(const Offset(8, 22), const Offset(4, 34), _stroke);
    _fill.color = _palette.sun.withValues(alpha: opacity);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-7, 32, 14, 10),
        const Radius.circular(3),
      ),
      _fill,
    );
    canvas.restore();
  }

  void _drawBird(
    Canvas canvas,
    Offset center,
    double scale,
    double opacity, {
    double flapSpeed = 2,
  }) {
    final t = clock.value;
    final flap = 0.3 +
        0.7 *
            math.sin(2 * math.pi * (t * flapSpeed + center.dx / 200)).abs();
    _stroke
      ..strokeWidth = 1.8
      ..color = _palette.bird.withValues(alpha: _palette.birdOpacity * opacity);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale, scale * flap);
    canvas.drawPath(_birdPath, _stroke);
    canvas.restore();
  }

  void _drawButterfly(
    Canvas canvas,
    Offset center,
    double scale,
    int colorIndex,
    double opacity,
  ) {
    final t = clock.value;
    final flap = 0.25 +
        0.75 *
            math.sin(2 * math.pi * (t * 6 + center.dx / 150)).abs();
    final color = colorIndex == 0
        ? _palette.butterflyOne
        : _palette.butterflyTwo;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale * flap, scale);
    _fill.color = color.withValues(alpha: 0.75 * opacity);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-4, 0), width: 9, height: 13),
      _fill,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(4, 0), width: 9, height: 13),
      _fill,
    );
    canvas.restore();
    _fill.color = _palette.bird.withValues(alpha: opacity);
    canvas.drawCircle(center, 1.6 * scale, _fill);
  }

  void _drawPop(Canvas canvas, Offset origin, double progress) {
    final alpha = (1 - progress).clamp(0.0, 1.0);
    _stroke
      ..strokeWidth = 2.5
      ..color = _palette.balloonOne.withValues(alpha: alpha);
    canvas.drawCircle(origin, 16 + progress * 52, _stroke);
    for (var i = 0; i < 8; i++) {
      final angle = (2 * math.pi / 8) * i;
      final distance = 10 + progress * 60;
      _fill.color = _palette.sparkle.withValues(alpha: alpha * 0.8);
      canvas.drawCircle(
        origin + Offset(math.cos(angle) * distance, math.sin(angle) * distance),
        2.2,
        _fill,
      );
    }
  }

  void _paintHills(Canvas canvas, Size size, double t) {
    final heightFactor = LiveBackgroundTokens.hillHeight /
        LiveBackgroundTokens.hillReference;
    _drawHill(
      canvas,
      size,
      _hillBack,
      baseY: size.height * (0.70 + (1 - heightFactor) * 0.02),
      amplitude: size.height * 0.03,
      frequency: 1.4,
      phase: t,
      color: _palette.hillBack,
    );
    _drawHill(
      canvas,
      size,
      _hillMiddle,
      baseY: size.height * (0.78 + (1 - heightFactor) * 0.02),
      amplitude: size.height * 0.035,
      frequency: 1.1,
      phase: t + 0.25,
      color: _palette.hillMiddle,
    );
    _drawHill(
      canvas,
      size,
      _hillFront,
      baseY: size.height * (0.86 + (1 - heightFactor) * 0.02),
      amplitude: size.height * 0.04,
      frequency: 0.9,
      phase: t + 0.5,
      color: _palette.hillFront,
    );
  }

  void _drawHill(
    Canvas canvas,
    Size size,
    Path path, {
    required double baseY,
    required double amplitude,
    required double frequency,
    required double phase,
    required Color color,
  }) {
    path.reset();
    path.moveTo(0, size.height);
    const steps = 26;
    for (var i = 0; i <= steps; i++) {
      final x = size.width * i / steps;
      final y = baseY +
          math.sin(
                (x / size.width) * 2 * math.pi * frequency +
                    phase * 2 * math.pi,
              ) *
              amplitude;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.close();
    _fill.color = color;
    canvas.drawPath(path, _fill);
  }

  void _paintGrass(Canvas canvas, Size size, double t) {
    _stroke
      ..strokeWidth = 1.5
      ..color = _palette.grass.withValues(alpha: 0.7);
    for (final tuft in _grass) {
      final x = tuft.$1 * size.width;
      final baseY = size.height * (0.9 + tuft.$2 * 0.07);
      final sway = math.sin(2 * math.pi * (t * 1.6 + tuft.$3)) * 4;
      final height = 8 + tuft.$2 * 9;
      canvas.drawLine(Offset(x, baseY), Offset(x + sway, baseY - height), _stroke);
      canvas.drawLine(
        Offset(x, baseY),
        Offset(x - 4 + sway * 0.6, baseY - height * 0.8),
        _stroke,
      );
      canvas.drawLine(
        Offset(x, baseY),
        Offset(x + 4 + sway * 0.7, baseY - height * 0.75),
        _stroke,
      );
    }
  }

  void _paintRainbow(Canvas canvas, Size size, int now) {
    final start = runtime.rainbowStartMs;
    if (start == null) return;
    final progress =
        (now - start) / LiveBackgroundTokens.rainbowLife.inMilliseconds;
    if (progress < 0 || progress > 1) return;
    final alpha = math.sin(math.pi * progress) * 0.45;
    if (alpha <= 0.01) return;

    final rect = Rect.fromCircle(
      center: Offset(size.width * 0.5, size.height * 0.46),
      radius: math.min(size.width * 0.48, size.height * 0.34),
    );
    const colors = [
      Color(0xFFE85D5D),
      Color(0xFFFFC53D),
      Color(0xFF2FBF93),
      Color(0xFF2D7FF9),
      Color(0xFFC9BDF7),
    ];
    _stroke
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < colors.length; i++) {
      _stroke.color = colors[i].withValues(alpha: alpha);
      canvas.drawArc(
        Rect.fromCircle(
          center: rect.center,
          radius: rect.width * (0.62 + i * 0.08),
        ),
        math.pi,
        math.pi,
        false,
        _stroke,
      );
    }
    _stroke.style = PaintingStyle.stroke;
  }

  void _paintSparkles(Canvas canvas, int now) {
    if (runtime.sparkles.isEmpty) return;
    const colors = [
      Color(0xFFFFC53D),
      Color(0xFFE85D5D),
      Color(0xFF2FBF93),
      Color(0xFF2D7FF9),
      Color(0xFFC9BDF7),
    ];
    for (final burst in runtime.sparkles) {
      final age = (now - burst.bornMs) /
          LiveBackgroundTokens.sparkleLife.inMilliseconds;
      if (age < 0 || age > 1) continue;
      final eased = 1 - math.pow(1 - age, 2).toDouble();
      for (final particle in burst.particles) {
        final distance = particle.distance * (0.25 + eased * 0.9);
        final position = burst.origin +
            Offset(
              math.cos(particle.angle) * distance,
              math.sin(particle.angle) * distance,
            );
        final alpha = (1 - age).clamp(0.0, 1.0);
        final size = particle.size * (0.7 + (1 - age) * 0.6);
        final color = colors[particle.colorIndex % colors.length];
        _fill.color = color.withValues(alpha: alpha);
        canvas.drawCircle(position, size, _fill);
        _stroke
          ..strokeWidth = 1.1
          ..color = color.withValues(alpha: alpha * 0.8);
        canvas.drawLine(
          position - Offset(size * 1.9, 0),
          position + Offset(size * 1.9, 0),
          _stroke,
        );
        canvas.drawLine(
          position - Offset(0, size * 1.9),
          position + Offset(0, size * 1.9),
          _stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant LiveBackgroundPainter oldDelegate) {
    return oldDelegate.variant != variant ||
        oldDelegate.brightness != brightness ||
        oldDelegate.lowPower != lowPower;
  }
}
