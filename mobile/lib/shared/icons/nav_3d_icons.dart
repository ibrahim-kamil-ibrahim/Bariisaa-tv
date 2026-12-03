import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Which 3D navigation illustration to draw.
enum Nav3DType { home, library, leaderboard, downloads, profile }

/// One-shot tap signal shared across routes. Bottom-nav screens are rebuilt
/// when `context.go` changes tab, so the new nav instance reads this notice to
/// play the tapped icon's animation.
class Nav3DTapNotice {
  final Nav3DType type;
  final int id;
  final DateTime at;

  const Nav3DTapNotice(this.type, this.id, this.at);
}

final ValueNotifier<Nav3DTapNotice?> nav3dTapNotice =
    ValueNotifier<Nav3DTapNotice?>(null);

/// The 3D home-icon family from the supplied reference, drawn natively so each
/// part (roof, door, book page, arrow, face) can animate independently.
class Nav3DIcon extends StatefulWidget {
  final Nav3DType type;
  final bool selected;
  final double size;
  final int tapTick;

  const Nav3DIcon({
    super.key,
    required this.type,
    required this.selected,
    this.size = 58,
    this.tapTick = 0,
  });

  static int debugLiveControllers = 0;

  @override
  State<Nav3DIcon> createState() => _Nav3DIconState();
}

class _Nav3DIconState extends State<Nav3DIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tap;

  @override
  void initState() {
    super.initState();
    Nav3DIcon.debugLiveControllers++;
    _tap = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.tapTick > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _tap.forward(from: 0);
      });
    }
  }

  @override
  void didUpdateWidget(covariant Nav3DIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tapTick > 0 && widget.tapTick != oldWidget.tapTick) {
      _tap.forward(from: 0);
    }
  }

  @override
  void dispose() {
    Nav3DIcon.debugLiveControllers--;
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: AnimatedScale(
          scale: widget.selected ? 1.0 : 0.72,
          duration: reduced ? Duration.zero : const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: widget.selected ? 1 : 0.62,
            duration: reduced ? Duration.zero : const Duration(milliseconds: 220),
            child: AnimatedBuilder(
              animation: _tap,
              builder: (context, _) {
                return CustomPaint(
                  size: Size.square(widget.size),
                  painter: Nav3DPainter(
                    type: widget.type,
                    progress: reduced ? 0 : _tap.value,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class Nav3DPainter extends CustomPainter {
  final Nav3DType type;
  final double progress;

  Nav3DPainter({required this.type, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 200;
    canvas.save();
    canvas.scale(scale);
    final p = progress.clamp(0.0, 1.0).toDouble();
    switch (type) {
      case Nav3DType.home:
        _home(canvas, p);
      case Nav3DType.library:
        _library(canvas, p);
      case Nav3DType.leaderboard:
        _leaderboard(canvas, p);
      case Nav3DType.downloads:
        _downloads(canvas, p);
      case Nav3DType.profile:
        _profile(canvas, p);
    }
    _burst(canvas, p);
    canvas.restore();
  }

  // ── shared helpers ────────────────────────────────────────────────────────
  Paint _fill(int color, [double opacity = 1]) =>
      Paint()..color = Color(color).withValues(alpha: opacity);

  Paint _stroke(int color, double width, [double opacity = 1]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = Color(color).withValues(alpha: opacity);

  void _shadow(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 176), width: 124, height: 16),
      _fill(0xFF1F2A4A, 0.13),
    );
  }

  void _roundedRect(
    Canvas canvas,
    Rect rect,
    double radius,
    Paint paint, {
    bool stroke = false,
  }) {
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    if (stroke) {
      canvas.drawRRect(rrect, paint..style = PaintingStyle.stroke);
    } else {
      canvas.drawRRect(rrect, paint);
    }
  }

  void _circle(Canvas canvas, Offset center, double radius, Paint paint) {
    canvas.drawCircle(center, radius, paint);
  }

  double _frames(double p, List<Offset> frames) {
    if (p <= frames.first.dx) return frames.first.dy;
    for (var i = 1; i < frames.length; i++) {
      if (p <= frames[i].dx) {
        final span = frames[i].dx - frames[i - 1].dx;
        final t = span <= 0 ? 1.0 : (p - frames[i - 1].dx) / span;
        return frames[i - 1].dy +
            (frames[i].dy - frames[i - 1].dy) *
                Curves.easeInOut.transform(t.clamp(0.0, 1.0));
      }
    }
    return frames.last.dy;
  }

  double _bump(double p) => math.sin(math.pi * p);

  double _local(double p, double delayMs, double durationMs) =>
      ((p * 900 - delayMs) / durationMs).clamp(0.0, 1.0).toDouble();

  // ── Home: roof bounce, opening door, window pop, bush wiggle, smoke ───────
  void _home(Canvas canvas, double p) {
    _shadow(canvas);

    canvas.drawRect(
      const Rect.fromLTWH(132, 24, 22, 52),
      _fill(0xFFF3D3A0),
    );
    _roundedRect(
      canvas,
      const Rect.fromLTWH(128, 14, 30, 11),
      3,
      _fill(0xFFE8321E),
    );
    _roundedRect(
      canvas,
      const Rect.fromLTWH(128, 21, 30, 4),
      2,
      _fill(0xFFB8281A),
    );

    final body = Path()
      ..moveTo(24, 94)
      ..lineTo(100, 32)
      ..lineTo(176, 94)
      ..lineTo(176, 158)
      ..arcToPoint(const Offset(168, 166), radius: const Radius.circular(8))
      ..lineTo(32, 166)
      ..arcToPoint(const Offset(24, 158), radius: const Radius.circular(8))
      ..close();
    canvas.drawPath(body, _fill(0xFFF8D9A8));
    canvas.drawPath(body, _stroke(0xFFEBC48C, 2));

    canvas.drawRect(
      const Rect.fromLTWH(52, 112, 26, 54),
      _fill(0xFFFFD66B),
    );

    final doorSx = _frames(p, const [
      Offset(0, 1),
      Offset(0.25, 0.18),
      Offset(0.70, 0.18),
      Offset(1, 1),
    ]);
    canvas.save();
    canvas.translate(48, 140);
    canvas.scale(doorSx, 1);
    canvas.translate(-48, -140);
    _roundedRect(
      canvas,
      const Rect.fromLTWH(48, 108, 34, 58),
      3,
      _fill(0xFFFBE6C0),
    );
    canvas.drawRect(
      const Rect.fromLTWH(52, 112, 26, 54),
      _fill(0xFF8B4A22),
    );
    _roundedRect(
      canvas,
      const Rect.fromLTWH(56, 116, 18, 18),
      1.5,
      _stroke(0xFF6E3818, 1.5),
      stroke: true,
    );
    _roundedRect(
      canvas,
      const Rect.fromLTWH(56, 139, 18, 22),
      1.5,
      _stroke(0xFF6E3818, 1.5),
      stroke: true,
    );
    _circle(canvas, const Offset(73, 141), 3.2, _fill(0xFFF2B01E));
    canvas.restore();

    final windowScale = 1 + 0.13 * _bump(p);
    _homeWindow(
      canvas,
      const Rect.fromLTWH(84, 62, 32, 30),
      const Offset(100, 77),
      windowScale,
      panes: const [
        Rect.fromLTWH(88, 66, 11, 10),
        Rect.fromLTWH(88, 78, 11, 10),
        Rect.fromLTWH(101, 66, 11, 10),
        Rect.fromLTWH(101, 78, 11, 10),
      ],
      sill: const Rect.fromLTWH(81, 92, 38, 5),
    );
    _homeWindow(
      canvas,
      const Rect.fromLTWH(122, 104, 38, 38),
      const Offset(141, 123),
      windowScale,
      panes: const [
        Rect.fromLTWH(126, 108, 14, 14),
        Rect.fromLTWH(126, 124, 14, 14),
        Rect.fromLTWH(142, 108, 14, 14),
        Rect.fromLTWH(142, 124, 14, 14),
      ],
      sill: const Rect.fromLTWH(119, 142, 44, 5),
    );

    canvas.drawRect(const Rect.fromLTWH(48, 166, 34, 6), _fill(0xFFB0B0B0));
    _roundedRect(
      canvas,
      const Rect.fromLTWH(44, 171, 42, 6),
      2,
      _fill(0xFF8E8E8E),
    );

    canvas.save();
    canvas.translate(0, -11 * _bump(p));
    _roof(canvas);
    canvas.restore();

    final bushAngle = 0.12 * math.sin(2 * math.pi * p) * (1 - p);
    _bush(canvas, const Offset(28, 172), -bushAngle, left: true);
    _bush(canvas, const Offset(165, 172), bushAngle, left: false);

    for (var i = 0; i < 3; i++) {
      final local = _local(p, 150 + i * 220.0, 1200);
      if (local <= 0 || local >= 1) continue;
      final ease = Curves.easeOut.transform(local);
      final x = 143.0 + (i == 0 ? 0 : (i == 1 ? 3 : 6)) + (8 + i * 4) * ease;
      final y = 12.0 - 34 * ease;
      final radius = (4 + i) * (0.5 + ease);
      final paint = Paint()
        ..style = PaintingStyle.fill
        ..color = Colors.white.withValues(alpha: 0.9 * (1 - local));
      final ring = _stroke(0xFFCFD8DC, 1.5, 0.8 * (1 - local));
      canvas.drawCircle(Offset(x, y), radius, paint);
      canvas.drawCircle(Offset(x, y), radius, ring);
    }
  }

  void _homeWindow(
    Canvas canvas,
    Rect frame,
    Offset origin,
    double scale, {
    required List<Rect> panes,
    required Rect sill,
  }) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    canvas.translate(-origin.dx, -origin.dy);
    _roundedRect(canvas, frame, 3, _fill(0xFF8B4A22));
    for (final pane in panes) {
      _roundedRect(canvas, pane, 1, _fill(0xFF5BB8F0));
    }
    _roundedRect(canvas, sill, 2, _fill(0xFF8B4A22));
    canvas.restore();
  }

  void _roof(Canvas canvas) {
    final roof = Path()
      ..moveTo(12, 95)
      ..lineTo(100, 23)
      ..lineTo(188, 95);
    canvas.save();
    canvas.translate(0, 3);
    canvas.drawPath(roof, _stroke(0xFFB8281A, 19));
    canvas.restore();
    canvas.drawPath(roof, _stroke(0xFFE53A25, 18));
    final highlight = Path()
      ..moveTo(20, 86)
      ..lineTo(100, 20.5)
      ..lineTo(180, 86);
    canvas.drawPath(highlight, _stroke(0xFFFF6A55, 4, 0.7));
  }

  void _bush(Canvas canvas, Offset origin, double angle, {required bool left}) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(angle);
    canvas.translate(-origin.dx, -origin.dy);
    final back = _fill(0xFF4C9A1B);
    final front = _fill(0xFF6BBF2A);
    if (left) {
      _circle(canvas, const Offset(22, 158), 11.5, back);
      _circle(canvas, const Offset(33, 152), 13.5, back);
      _circle(canvas, const Offset(40, 162), 10.5, back);
      _circle(canvas, const Offset(16, 166), 9.5, back);
      _circle(canvas, const Offset(22, 157), 10, front);
      _circle(canvas, const Offset(33, 151), 12, front);
      _circle(canvas, const Offset(40, 161), 9, front);
      _circle(canvas, const Offset(16, 165), 8, front);
    } else {
      _circle(canvas, const Offset(150, 164), 12.5, back);
      _circle(canvas, const Offset(163, 156), 15.5, back);
      _circle(canvas, const Offset(178, 162), 11.5, back);
      _circle(canvas, const Offset(170, 170), 10.5, back);
      _circle(canvas, const Offset(150, 163), 11, front);
      _circle(canvas, const Offset(163, 155), 14, front);
      _circle(canvas, const Offset(178, 161), 10, front);
      _circle(canvas, const Offset(170, 169), 9, front);
    }
    canvas.restore();
  }

  // ── Library: page flip + spinning star ───────────────────────────────────
  void _library(Canvas canvas, double p) {
    _shadow(canvas);

    final back = Path()
      ..moveTo(16, 70)
      ..quadraticBezierTo(100, 50, 184, 70)
      ..lineTo(184, 156)
      ..quadraticBezierTo(100, 140, 16, 156)
      ..close();
    canvas.drawPath(back, _fill(0xFFB8281A));

    final front = Path()
      ..moveTo(16, 66)
      ..quadraticBezierTo(100, 46, 184, 66)
      ..lineTo(184, 152)
      ..quadraticBezierTo(100, 136, 16, 152)
      ..close();
    canvas.drawPath(front, _fill(0xFFE53A25));

    final leftPage = Path()
      ..moveTo(26, 74)
      ..quadraticBezierTo(64, 64, 98, 78)
      ..lineTo(98, 146)
      ..quadraticBezierTo(64, 132, 26, 142)
      ..close();
    canvas.drawPath(leftPage, _fill(0xFFFFF3DA));
    canvas.drawPath(leftPage, _stroke(0xFFEBC48C, 2.5));
    final lines = Path()
      ..moveTo(38, 92)
      ..quadraticBezierTo(62, 88, 86, 98)
      ..moveTo(38, 108)
      ..quadraticBezierTo(62, 104, 86, 114);
    canvas.drawPath(lines, _stroke(0xFFEBC48C, 3));

    canvas.drawRect(const Rect.fromLTWH(97, 78, 6, 70), _fill(0xFFD9A860));

    final rightPage = Path()
      ..moveTo(174, 74)
      ..quadraticBezierTo(136, 64, 102, 78)
      ..lineTo(102, 146)
      ..quadraticBezierTo(136, 132, 174, 142)
      ..close();
    canvas.drawPath(rightPage, _fill(0xFFFFF3DA));
    canvas.drawPath(rightPage, _stroke(0xFFEBC48C, 2.5));

    final flipSx = _frames(p, const [
      Offset(0, 1),
      Offset(0.55, -1),
      Offset(1, 1),
    ]);
    canvas.save();
    canvas.translate(102, 112);
    canvas.scale(flipSx, 1);
    canvas.translate(-102, -112);
    final flip = Path()
      ..moveTo(102, 82)
      ..quadraticBezierTo(136, 72, 170, 84)
      ..lineTo(170, 142)
      ..quadraticBezierTo(136, 132, 102, 148)
      ..close();
    canvas.drawPath(flip, _fill(0xFFFFFAEE));
    canvas.drawPath(flip, _stroke(0xFFEBC48C, 2.5));
    canvas.restore();

    final starScale = 1 + 0.4 * _bump(p);
    final starAngle = 2 * math.pi * p;
    canvas.save();
    canvas.translate(100, 36);
    canvas.rotate(starAngle);
    canvas.scale(starScale);
    canvas.translate(-100, -36);
    final star = Path()
      ..moveTo(100, 17)
      ..lineTo(105.3, 28.7)
      ..lineTo(118.1, 30.1)
      ..lineTo(108.6, 38.8)
      ..lineTo(111.2, 51.4)
      ..lineTo(100, 45)
      ..lineTo(88.8, 51.4)
      ..lineTo(91.4, 38.8)
      ..lineTo(81.9, 30.1)
      ..lineTo(94.7, 28.7)
      ..close();
    canvas.drawPath(star, _fill(0xFFFFC53D));
    canvas.drawPath(star, _stroke(0xFFD99A00, 3.5));
    canvas.restore();
  }

  // ── Downloads: arrow drops into a squashing box + sparkles ───────────────
  // Leaderboard: trophy lift, spinning star, confetti.
  void _leaderboard(Canvas canvas, double p) {
    _shadow(canvas);

    final lift = -10 * _bump(p);
    canvas.save();
    canvas.translate(0, lift);

    final handles = _stroke(0xFFD99A00, 9);
    final leftHandle = Path()
      ..moveTo(58, 58)
      ..cubicTo(22, 58, 22, 106, 62, 102);
    final rightHandle = Path()
      ..moveTo(142, 58)
      ..cubicTo(178, 58, 178, 106, 138, 102);
    canvas.drawPath(leftHandle, handles);
    canvas.drawPath(rightHandle, handles);

    final cup = Path()
      ..moveTo(58, 50)
      ..lineTo(142, 50)
      ..quadraticBezierTo(142, 92, 120, 108)
      ..quadraticBezierTo(100, 120, 80, 108)
      ..quadraticBezierTo(58, 92, 58, 50)
      ..close();
    canvas.drawPath(cup.shift(const Offset(0, 5)), _fill(0xFFD99A00));
    canvas.drawPath(cup, _fill(0xFFFFC53D));

    final shine = Path()
      ..moveTo(72, 60)
      ..lineTo(84, 60)
      ..lineTo(78, 98)
      ..lineTo(68, 94)
      ..close();
    canvas.drawPath(shine, _fill(0xFFFFE08A, 0.45));

    _roundedRect(
      canvas,
      const Rect.fromLTWH(54, 44, 92, 12),
      6,
      _fill(0xFFF2B01E),
    );
    _roundedRect(
      canvas,
      const Rect.fromLTWH(60, 47, 80, 4),
      2,
      _fill(0xFFFFE08A, 0.8),
    );

    final starScale = 1 + 0.35 * _bump(p);
    canvas.save();
    canvas.translate(100, 78);
    canvas.rotate(2 * math.pi * p);
    canvas.scale(starScale);
    canvas.translate(-100, -78);
    final star = _starPath(const Offset(100, 78), 18, 7.5);
    canvas.drawPath(star, _fill(0xFFFFF3DA));
    canvas.drawPath(star, _stroke(0xFFD99A00, 3));
    canvas.restore();

    canvas.drawRect(const Rect.fromLTWH(92, 112, 16, 14), _fill(0xFFD99A00));
    _roundedRect(
      canvas,
      const Rect.fromLTWH(70, 126, 60, 16),
      6,
      _fill(0xFFFFC53D),
    );
    _roundedRect(
      canvas,
      const Rect.fromLTWH(70, 136, 60, 6),
      3,
      _fill(0xFFD99A00),
    );

    canvas.restore();

    final bp = (p / 0.72).clamp(0.0, 1.0).toDouble();
    if (bp > 0 && bp < 1) {
      const colors = [
        0xFFFFC53D,
        0xFFFF6B6B,
        0xFF4FD1A5,
        0xFF2196F3,
        0xFFB79CEC,
      ];
      for (var i = 0; i < 5; i++) {
        final angle = i / 5 * 2 * math.pi - math.pi / 2;
        final radius = 42 + (i % 3) * 6;
        final pos = Offset(
          100 + math.cos(angle) * radius,
          74 + math.sin(angle) * radius,
        );
        canvas.drawCircle(
          pos,
          4.5 * (1 - bp * 0.7),
          _fill(colors[i], 1 - bp),
        );
      }
    }
  }

  Path _starPath(Offset center, double outer, double inner) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 5;
      final point = Offset(
        center.dx + math.cos(a) * r,
        center.dy + math.sin(a) * r,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  void _downloads(Canvas canvas, double p) {
    _shadow(canvas);

    _roundedRect(
      canvas,
      const Rect.fromLTWH(34, 99, 132, 70),
      16,
      _fill(0xFF1769B5),
    );
    _roundedRect(
      canvas,
      const Rect.fromLTWH(34, 94, 132, 70),
      16,
      _fill(0xFF2196F3),
    );

    final arrowDy = _frames(p, const [
      Offset(0, 0),
      Offset(0.35, 34),
      Offset(0.65, -8),
      Offset(1, 0),
    ]);
    canvas.save();
    canvas.translate(0, arrowDy);
    final shaft = Path()
      ..moveTo(92, 26)
      ..lineTo(108, 26)
      ..arcToPoint(const Offset(114, 32), radius: const Radius.circular(6))
      ..lineTo(114, 70)
      ..lineTo(86, 70)
      ..lineTo(86, 32)
      ..arcToPoint(const Offset(92, 26), radius: const Radius.circular(6))
      ..close();
    canvas.drawPath(shaft, _fill(0xFFFFC53D));
    final head = Path()
      ..moveTo(62, 68)
      ..lineTo(100, 108)
      ..lineTo(138, 68)
      ..close();
    canvas.drawPath(head, _fill(0xFFFFC53D));
    canvas.drawPath(head, _stroke(0xFFFFC53D, 10));
    final shine = Path()
      ..moveTo(92, 30)
      ..lineTo(92, 66);
    canvas.drawPath(shine, _stroke(0xFFFFE08A, 4));
    canvas.restore();

    final sx = _frames(p, const [
      Offset(0, 1),
      Offset(0.38, 1.06),
      Offset(0.60, 0.98),
      Offset(1, 1),
    ]);
    final sy = _frames(p, const [
      Offset(0, 1),
      Offset(0.38, 0.92),
      Offset(0.60, 1.04),
      Offset(1, 1),
    ]);
    canvas.save();
    canvas.translate(100, 166);
    canvas.scale(sx, sy);
    canvas.translate(-100, -166);
    final boxFront = Path()
      ..moveTo(34, 114)
      ..quadraticBezierTo(34, 108, 40, 108)
      ..lineTo(160, 108)
      ..quadraticBezierTo(166, 108, 166, 114)
      ..lineTo(166, 150)
      ..arcToPoint(const Offset(150, 166), radius: const Radius.circular(16))
      ..lineTo(50, 166)
      ..arcToPoint(const Offset(34, 150), radius: const Radius.circular(16))
      ..close();
    canvas.drawPath(boxFront, _fill(0xFF5BB8F0));
    _roundedRect(
      canvas,
      const Rect.fromLTWH(42, 114, 64, 5),
      2.5,
      _fill(0xFFFFFFFF, 0.55),
    );
    final shade = Path()
      ..moveTo(34, 150)
      ..arcToPoint(const Offset(50, 166), radius: const Radius.circular(16))
      ..lineTo(150, 166)
      ..arcToPoint(const Offset(166, 150), radius: const Radius.circular(16))
      ..lineTo(166, 154)
      ..arcToPoint(const Offset(150, 170), radius: const Radius.circular(16))
      ..lineTo(50, 170)
      ..arcToPoint(const Offset(34, 154), radius: const Radius.circular(16))
      ..close();
    canvas.drawPath(shade, _fill(0xFF2196F3, 0.5));
    canvas.restore();

    _downloadSparkle(canvas, p, const Offset(36, 52), 300, 0.9);
    _downloadSparkle(canvas, p, const Offset(166, 48), 440, 0.9);
    _downloadSparkle(canvas, p, const Offset(150, 20), 580, 0.8);
  }

  void _downloadSparkle(
    Canvas canvas,
    double p,
    Offset center,
    double delay,
    double size,
  ) {
    final local = _local(p, delay, 900);
    if (local <= 0 || local >= 1) return;
    final opacity = math.sin(math.pi * local);
    final scale = (0.3 + 0.9 * local) * size;
    final angle = (40 + 50 * local) * math.pi / 180;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.scale(scale);
    final path = Path()
      ..moveTo(0, -8)
      ..lineTo(2.4, -2.2)
      ..lineTo(8, -1.8)
      ..lineTo(3.5, 2)
      ..lineTo(5, 7.8)
      ..lineTo(0, 4.4)
      ..lineTo(-5, 7.8)
      ..lineTo(-3.5, 2)
      ..lineTo(-8, -1.8)
      ..lineTo(-2.4, -2.2)
      ..close();
    canvas.drawPath(path, _fill(0xFFFFC53D, opacity));
    canvas.drawPath(path, _stroke(0xFFD99A00, 1.4, opacity));
    canvas.restore();
  }

  // ── Profile: head tilt, double blink, mouth pop ──────────────────────────
  void _profile(Canvas canvas, double p) {
    _shadow(canvas);

    final shirtBack = Path()
      ..moveTo(38, 172)
      ..quadraticBezierTo(38, 134, 100, 134)
      ..quadraticBezierTo(162, 134, 162, 172)
      ..close();
    canvas.drawPath(shirtBack, _fill(0xFF2FA67D));

    final shirtFront = Path()
      ..moveTo(38, 169)
      ..quadraticBezierTo(38, 131, 100, 131)
      ..quadraticBezierTo(162, 131, 162, 169)
      ..close();
    canvas.drawPath(shirtFront, _fill(0xFF4FD1A5));

    final headAngle = _frames(p, const [
      Offset(0, 0),
      Offset(0.3, -9 * math.pi / 180),
      Offset(0.6, 8 * math.pi / 180),
      Offset(1, 0),
    ]);
    canvas.save();
    canvas.translate(100, 134);
    canvas.rotate(headAngle);
    canvas.translate(-100, -134);

    _circle(canvas, const Offset(58, 90), 9, _fill(0xFFC98F66));
    _circle(canvas, const Offset(142, 90), 9, _fill(0xFFC98F66));
    _circle(canvas, const Offset(100, 88), 43, _fill(0xFFC98F66));
    _circle(canvas, const Offset(100, 85), 43, _fill(0xFFE8B48A));

    final hair = Path()
      ..moveTo(56, 82)
      ..quadraticBezierTo(56, 34, 100, 34)
      ..quadraticBezierTo(144, 34, 144, 82)
      ..quadraticBezierTo(130, 58, 100, 58)
      ..quadraticBezierTo(70, 58, 56, 82)
      ..close();
    canvas.drawPath(hair, _fill(0xFF3E2A1E));
    final highlight = Path()
      ..moveTo(66, 60)
      ..quadraticBezierTo(80, 44, 100, 44);
    canvas.drawPath(highlight, _stroke(0xFF7A5A44, 4));

    _circle(canvas, const Offset(72, 104), 7, _fill(0xFFFF8FB1, 0.6));
    _circle(canvas, const Offset(128, 104), 7, _fill(0xFFFF8FB1, 0.6));

    final eyeScale = _frames(p, const [
      Offset(0, 1),
      Offset(0.15, 0.1),
      Offset(0.30, 1),
      Offset(0.70, 1),
      Offset(0.80, 0.1),
      Offset(1, 1),
    ]);
    canvas.save();
    canvas.translate(100, 90);
    canvas.scale(1, eyeScale);
    canvas.translate(-100, -90);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(84, 90), width: 11, height: 15),
      _fill(0xFF1F2A4A),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(116, 90), width: 11, height: 15),
      _fill(0xFF1F2A4A),
    );
    _circle(canvas, const Offset(86, 87), 2, _fill(0xFFFFFFFF));
    _circle(canvas, const Offset(118, 87), 2, _fill(0xFFFFFFFF));
    canvas.restore();

    final mouthScale = 1 + 0.3 * _bump(p);
    canvas.save();
    canvas.translate(100, 106);
    canvas.scale(mouthScale);
    canvas.translate(-100, -106);
    final mouth = Path()
      ..moveTo(87, 105)
      ..quadraticBezierTo(100, 120, 113, 105);
    canvas.drawPath(mouth, _stroke(0xFF8B4A22, 4.5));
    canvas.restore();

    canvas.restore();
  }

  void _burst(Canvas canvas, double p) {
    final bp = (p / 0.72).clamp(0.0, 1.0).toDouble();
    if (bp <= 0 || bp >= 1) return;
    const colors = [0xFFFFC53D, 0xFFFF6B6B, 0xFF4FD1A5, 0xFF2196F3, 0xFFB79CEC];
    final ease = Curves.easeOut.transform(bp);
    for (var i = 0; i < 8; i++) {
      final angle = i / 8 * 2 * math.pi + 0.28;
      final radius = (34 + (i % 5) * 4) * ease;
      final center = Offset(
        100 + math.cos(angle) * radius,
        100 + math.sin(angle) * radius,
      );
      final dot = 6 * (1 - bp * 0.75);
      canvas.drawCircle(
        center,
        dot,
        _fill(colors[i % colors.length], 1 - bp),
      );
    }
  }

  @override
  bool shouldRepaint(covariant Nav3DPainter old) =>
      old.type != type || old.progress != progress;
}
