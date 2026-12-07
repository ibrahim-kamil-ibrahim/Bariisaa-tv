import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'icon_data.dart';
import 'icon_presets.dart';

/// A tap-animated SVG icon used by the whole app.
///
/// The icon is rendered once by [SvgPicture] (cached) and only transforms and
/// a tiny overlay painter rebuild per frame. Callbacks fire immediately, before
/// the animation starts, so navigation and playback are never delayed.
///
/// When [layers] is supplied the icon is drawn as its real 3D parts (edge,
/// face and glyph) and a tap pulls those parts apart before snapping them back
/// together. Icons without layers keep their single-picture preset animation.
class TapAnimatedIcon extends StatefulWidget {
  final IconData icon;
  final double? size;
  final Color? color;
  final VoidCallback? onTap;
  final bool selected;
  final IconData? selectedIcon;
  final IconAsset? asset;
  final IconAsset? selectedAsset;

  /// Decomposed 3D layers for the tap split/rejoin motion.
  final IconLayers? layers;
  final IconLayers? selectedLayers;
  final IconAnimationPreset? preset;
  final String? semanticLabel;
  final bool enableHaptics;

  /// Kids icons are full-colour and must not be tinted.
  final bool tinted;

  const TapAnimatedIcon({
    super.key,
    required this.icon,
    this.size,
    this.color,
    this.onTap,
    this.selected = false,
    this.selectedIcon,
    this.asset,
    this.selectedAsset,
    this.layers,
    this.selectedLayers,
    this.preset,
    this.semanticLabel,
    this.enableHaptics = true,
    this.tinted = true,
  });

  /// Number of live controllers; used by the leak widget test.
  static int debugLiveControllers = 0;

  @override
  State<TapAnimatedIcon> createState() => _TapAnimatedIconState();
}

class _TapAnimatedIconState extends State<TapAnimatedIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _pressed = false;
  bool _reducedMotion = false;
  Offset? _downPosition;
  DateTime? _downAt;

  @override
  void initState() {
    super.initState();
    TapAnimatedIcon.debugLiveControllers++;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  @override
  void dispose() {
    TapAnimatedIcon.debugLiveControllers--;
    _controller.dispose();
    super.dispose();
  }

  IconData get _effectiveIcon {
    if (widget.selected && widget.selectedIcon != null) {
      return widget.selectedIcon!;
    }
    return widget.icon;
  }

  IconAsset? get _effectiveAsset {
    if (widget.selected && widget.selectedAsset != null) {
      return widget.selectedAsset;
    }
    return widget.asset;
  }

  IconLayers? get _effectiveLayers {
    if (widget.selected && widget.selectedLayers != null) {
      return widget.selectedLayers;
    }
    return widget.layers;
  }

  String? get _iconName => _effectiveAsset?.name;

  String? get _asset => _effectiveAsset?.asset;

  bool get _isKidIcon => !widget.tinted;

  void _trigger({bool haptic = true}) {
    if (_reducedMotion) {
      _controller
        ..duration = const Duration(milliseconds: 100)
        ..forward(from: 0);
      return;
    }
    _controller
      ..duration = const Duration(milliseconds: 460)
      ..forward(from: 0);
    if (widget.enableHaptics && haptic) {
      HapticFeedback.selectionClick();
    }
  }

  void _handleTap() {
    // Fire the real action first; the animation must never delay it.
    widget.onTap?.call();
    _trigger();
  }

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final size = widget.size ?? theme.size ?? 24;
    final color = widget.color ?? theme.color ?? const Color(0xFF12233F);
    final asset = _asset;
    final layers = _effectiveLayers;
    final hasLayers = layers != null && layers.supportsSplit;
    // Layered icons always use the real-parts split; flat icons keep the
    // per-name preset chosen by the caller.
    final preset = hasLayers
        ? IconAnimationPreset.layerSplit
        : (widget.preset ?? presetFor(_iconName ?? ''));
    final requestedLabel = widget.semanticLabel;

    final layerWidgets = <Widget>[];
    Widget? core;
    if (hasLayers) {
      for (final part in layers.ordered) {
        layerWidgets.add(_svgPart(part.asset, size, color));
      }
    } else if (asset != null) {
      core = _svgPart(asset, size, color);
    } else {
      core = Icon(_effectiveIcon, size: size, color: color);
    }

    if (core != null) {
      core = RepaintBoundary(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 160),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: KeyedSubtree(
            key: ValueKey(_effectiveIcon),
            child: core,
          ),
        ),
      );
    }

    final animated = AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final pressScale = _pressed && !_reducedMotion ? 0.9 : 1.0;
        if (hasLayers) {
          final count = layerWidgets.length;
          final reducedScale =
              _reducedMotion ? 1 - 0.03 * math.sin(math.pi * t) : 1.0;
          final parts = <Widget>[];
          for (var i = 0; i < count; i++) {
            final motion = _layerMotionFor(i, count, t, size);
            parts.add(
              Transform.translate(
                offset: motion.offset,
                child: Transform.rotate(
                  angle: motion.angle,
                  child: Transform.scale(
                    scale: motion.scale * pressScale * reducedScale,
                    child: layerWidgets[i],
                  ),
                ),
              ),
            );
          }
          return SizedBox.square(
            dimension: size,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: parts,
            ),
          );
        }
        final transform = _transformFor(preset, t, size);
        final painter = _painterFor(preset, t, color);
        return Transform.translate(
          offset: transform.offset,
          child: Transform.rotate(
            angle: transform.angle,
            alignment: transform.alignment,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(
                transform.scale * transform.scaleX * pressScale,
                transform.scale * transform.scaleY * pressScale,
                1,
              ),
              child: CustomPaint(
                foregroundPainter: painter,
                child: child,
              ),
            ),
          ),
        );
      },
      child: hasLayers ? null : SizedBox.square(dimension: size, child: core),
    );

    Widget hitArea;
    if (widget.onTap != null) {
      hitArea = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _handleTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(child: animated),
        ),
      );
    } else {
      // Existing IconButton/InkWell parents keep their own callback; the
      // Listener only observes the press to play the animation.
      hitArea = Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (event) {
          _downPosition = event.position;
          _downAt = DateTime.now();
          setState(() => _pressed = true);
          _trigger(haptic: false);
        },
        onPointerUp: (event) {
          setState(() => _pressed = false);
          final down = _downPosition;
          final at = _downAt;
          _downPosition = null;
          _downAt = null;
          if (down != null &&
              at != null &&
              widget.enableHaptics &&
              !_reducedMotion &&
              (event.position - down).distance < 12 &&
              DateTime.now().difference(at).inMilliseconds < 600) {
            HapticFeedback.selectionClick();
          }
        },
        onPointerCancel: (_) {
          _downPosition = null;
          _downAt = null;
          setState(() => _pressed = false);
        },
        child: animated,
      );
    }

    // Decorative icons inside existing buttons must not add a "search_rounded"
    // semantics node. Only label an icon when the caller asked for it or when
    // the icon itself is the tap target.
    if (requestedLabel != null || widget.onTap != null) {
      return Semantics(
        container: true,
        button: widget.onTap != null,
        selected: widget.selected,
        label: requestedLabel ?? _iconName,
        child: hitArea,
      );
    }
    return hitArea;
  }

  Widget _svgPart(String asset, double size, Color color) {
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      colorFilter: (widget.tinted && !_isKidIcon)
          ? ColorFilter.mode(color, BlendMode.srcIn)
          : null,
      excludeFromSemantics: true,
      placeholderBuilder: (_) => SizedBox.square(dimension: size),
    );
  }

  /// Splits the real 3D parts outward on a 0 -> 1 -> 0 curve, then snaps them
  /// back together. The base plate sinks, the face lifts, and the badge glyph
  /// pops furthest toward the viewer.
  _LayerMotion _layerMotionFor(int index, int count, double t, double size) {
    if (_reducedMotion) return const _LayerMotion();
    final split = math.sin(math.pi * t.clamp(0.0, 1.0));
    final isBase = index == 0;
    final isGlyph = count > 2 && index == count - 1;
    final depth = isBase ? 0.10 : (isGlyph ? 0.16 : 0.06);
    return _LayerMotion(
      offset: Offset(0, (isBase ? 1.0 : -1.0) * size * depth * split),
      scale: isGlyph ? 1 + 0.12 * split : 1 + 0.02 * split,
      angle: isGlyph ? 0.07 * split : 0.0,
    );
  }

  _IconTransform _transformFor(
    IconAnimationPreset preset,
    double t,
    double size,
  ) {
    if (_reducedMotion) {
      // A single quiet fade/scale, never a spin or particle burst.
      final p = Curves.easeOut.transform(t);
      return _IconTransform(scale: 1 - 0.03 * math.sin(math.pi * p));
    }
    final p = t;
    final eased = Curves.easeOutBack.transform(p.clamp(0.0, 1.0).toDouble());
    final settle = Curves.elasticOut.transform(p.clamp(0.0, 1.0).toDouble());
    final squish = _squish(p);

    switch (preset) {
      case IconAnimationPreset.layerSplit:
        // Layer offsets are applied per part in the builder.
        return const _IconTransform();
      case IconAnimationPreset.squish:
        return _IconTransform(scale: squish);
      case IconAnimationPreset.pop:
        return _IconTransform(scale: 1 + 0.28 * math.sin(math.pi * p));
      case IconAnimationPreset.spin:
        return _IconTransform(angle: 2 * math.pi * eased);
      case IconAnimationPreset.settingsSpin:
        return _IconTransform(angle: math.pi / 2 * eased);
      case IconAnimationPreset.globeSpin:
        return _IconTransform(angle: math.pi / 2 * eased);
      case IconAnimationPreset.rotateCw:
        return _IconTransform(angle: math.pi / 4 * math.sin(math.pi * p));
      case IconAnimationPreset.rotateCcw:
        return _IconTransform(angle: -math.pi / 4 * math.sin(math.pi * p));
      case IconAnimationPreset.bellRing:
        return _IconTransform(
          angle: 0.30 * math.sin(6 * math.pi * p) * (1 - p),
          alignment: Alignment.topCenter,
        );
      case IconAnimationPreset.lockShake:
        return _IconTransform(
          offset: Offset(math.sin(8 * math.pi * p) * 2.0 * (1 - p), 0),
        );
      case IconAnimationPreset.shine:
        return _IconTransform(scale: 1 + 0.08 * math.sin(math.pi * p));
      case IconAnimationPreset.playPulse:
        return _IconTransform(scale: 1 + 0.10 * math.sin(math.pi * p));
      case IconAnimationPreset.pauseSquash:
        return _IconTransform(scaleX: 1 - 0.22 * math.sin(math.pi * p));
      case IconAnimationPreset.nudgeLeft:
        return _IconTransform(
          offset: Offset(-5 * math.sin(math.pi * p), 0),
        );
      case IconAnimationPreset.nudgeRight:
        return _IconTransform(
          offset: Offset(5 * math.sin(math.pi * p), 0),
        );
      case IconAnimationPreset.nudgeUp:
        return _IconTransform(
          offset: Offset(0, -5 * math.sin(math.pi * p)),
        );
      case IconAnimationPreset.nudgeDown:
        return _IconTransform(
          offset: Offset(0, 5 * math.sin(math.pi * p)),
        );
      case IconAnimationPreset.wiggle:
        return _IconTransform(angle: 0.13 * math.sin(6 * math.pi * p) * (1 - p));
      case IconAnimationPreset.blink:
      case IconAnimationPreset.eyeBlink:
        return _IconTransform(scaleY: 1 - 0.88 * math.sin(math.pi * p));
      case IconAnimationPreset.bounce:
        return _IconTransform(
          offset: Offset(0, -6 * math.sin(math.pi * p)),
          scale: 1 + 0.04 * math.sin(math.pi * p),
        );
      case IconAnimationPreset.tilt:
        return _IconTransform(angle: 0.12 * math.sin(2 * math.pi * p) * (1 - p));
      case IconAnimationPreset.flash:
        return _IconTransform(scale: 1 + 0.08 * math.sin(math.pi * p));
      case IconAnimationPreset.wave:
        return _IconTransform(angle: 0.10 * math.sin(4 * math.pi * p) * (1 - p));
      case IconAnimationPreset.hearts:
        return _IconTransform(scale: 1 + 0.30 * math.sin(math.pi * p));
      case IconAnimationPreset.starTwinkle:
        return _IconTransform(
          angle: math.pi * eased,
          scale: 1 + 0.24 * math.sin(math.pi * p),
        );
      case IconAnimationPreset.bookmarkDrop:
        return _IconTransform(
          offset: Offset(0, -7 * math.sin(math.pi * p)),
          scale: 1 + 0.05 * math.sin(math.pi * p),
        );
      case IconAnimationPreset.giftHop:
        return _IconTransform(
          offset: Offset(0, -5 * math.sin(math.pi * p)),
          scale: 1 + 0.08 * math.sin(math.pi * p),
        );
      case IconAnimationPreset.tuneSlide:
        return _IconTransform(
          offset: Offset(3 * math.sin(2 * math.pi * p) * (1 - p), 0),
        );
      case IconAnimationPreset.gridPop:
        return _IconTransform(scale: 1 + 0.12 * math.sin(math.pi * p));
      case IconAnimationPreset.fullscreenOut:
        return _IconTransform(scale: 1 + 0.10 * math.sin(math.pi * p));
      case IconAnimationPreset.loginSlide:
        return _IconTransform(
          offset: Offset(5 * math.sin(math.pi * p), 0),
        );
      case IconAnimationPreset.mailHop:
        return _IconTransform(
          offset: Offset(0, -4 * math.sin(math.pi * p)),
        );
      case IconAnimationPreset.phoneRing:
        return _IconTransform(angle: 0.18 * math.sin(6 * math.pi * p) * (1 - p));
      case IconAnimationPreset.devicesHop:
        return _IconTransform(
          offset: Offset(0, -3 * math.sin(math.pi * p)),
        );
      case IconAnimationPreset.tagSwing:
        return _IconTransform(
          angle: 0.20 * math.sin(3 * math.pi * p) * (1 - p),
          alignment: Alignment.topCenter,
        );
      case IconAnimationPreset.walletTilt:
        return _IconTransform(
          angle: 0.08 * math.sin(2 * math.pi * p) * (1 - p),
        );
      case IconAnimationPreset.pencilWrite:
        return _IconTransform(
          offset: Offset(2 * math.sin(3 * math.pi * p) * (1 - p),
              -2 * math.sin(2 * math.pi * p) * (1 - p)),
        );
      case IconAnimationPreset.textSwap:
        return _IconTransform(scale: 1 + 0.06 * math.sin(math.pi * p));
      case IconAnimationPreset.pinDots:
        return _IconTransform(scale: 1 + 0.10 * math.sin(math.pi * p));
      case IconAnimationPreset.volumeWave:
        return _IconTransform(scale: 1 + 0.09 * math.sin(3 * math.pi * p) * (1 - p));
      case IconAnimationPreset.moreDots:
        return _IconTransform(scale: 1 + 0.14 * math.sin(math.pi * p));
      case IconAnimationPreset.helpWobble:
        return _IconTransform(angle: 0.10 * math.sin(4 * math.pi * p) * (1 - p));
      case IconAnimationPreset.infoPulse:
        return _IconTransform(scale: 1 + 0.07 * math.sin(2 * math.pi * p));
      case IconAnimationPreset.shareNodes:
        return _IconTransform(scale: 1 + 0.10 * math.sin(math.pi * p));
      case IconAnimationPreset.searchWiggle:
        return _IconTransform(
          offset: Offset(2.5 * math.sin(2 * math.pi * p) * (1 - p),
              2.5 * math.cos(2 * math.pi * p) * (1 - p)),
        );
      case IconAnimationPreset.drawCheck:
        return _IconTransform(scale: 1 + 0.08 * settle);
    }
  }

  CustomPainter? _painterFor(
    IconAnimationPreset preset,
    double t,
    Color color,
  ) {
    if (_reducedMotion || t <= 0 || t >= 1) return null;
    switch (preset) {
      case IconAnimationPreset.hearts:
        return _BurstPainter(t, _BurstKind.hearts, color);
      case IconAnimationPreset.starTwinkle:
        return _BurstPainter(t, _BurstKind.stars, color);
      case IconAnimationPreset.giftHop:
        return _BurstPainter(t, _BurstKind.confetti, color);
      case IconAnimationPreset.shine:
        return _ShinePainter(t, color);
      case IconAnimationPreset.drawCheck:
        return _CheckPainter(t, color);
      case IconAnimationPreset.playPulse:
        return _RingPainter(t, color);
      case IconAnimationPreset.flash:
        return _FlashPainter(t);
      default:
        return null;
    }
  }

  double _squish(double p) {
    if (p < 0.35) return 1 - 0.15 * (p / 0.35);
    if (p < 0.70) return 0.85 + 0.27 * ((p - 0.35) / 0.35);
    return 1.12 - 0.12 * ((p - 0.70) / 0.30);
  }
}

class _IconTransform {
  final double scale;
  final double scaleX;
  final double scaleY;
  final double angle;
  final Offset offset;
  final Alignment alignment;

  const _IconTransform({
    this.scale = 1,
    this.scaleX = 1,
    this.scaleY = 1,
    this.angle = 0,
    this.offset = Offset.zero,
    this.alignment = Alignment.center,
  });
}

class _LayerMotion {
  final Offset offset;
  final double scale;
  final double angle;

  const _LayerMotion({
    this.offset = Offset.zero,
    this.scale = 1,
    this.angle = 0,
  });
}

enum _BurstKind { hearts, stars, confetti }

class _BurstPainter extends CustomPainter {
  final double progress;
  final _BurstKind kind;
  final Color color;

  _BurstPainter(this.progress, this.kind, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final fade = (1 - progress).clamp(0.0, 1.0).toDouble();
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: fade * 0.9);
    final count = kind == _BurstKind.confetti ? 7 : 6;
    for (var i = 0; i < count; i++) {
      final angle = (2 * math.pi / count) * i - math.pi / 2;
      final radius = 6 + 10 * progress;
      final p = center +
          Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      final scale = (kind == _BurstKind.confetti ? 1.2 : 1.6) * (1 - progress * .35);
      if (kind == _BurstKind.hearts) {
        _heart(canvas, p, scale * 2.4, paint);
      } else if (kind == _BurstKind.stars) {
        _star(canvas, p, scale * 2.2, paint);
      } else {
        canvas.save();
        canvas.translate(p.dx, p.dy);
        canvas.rotate(angle);
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: 3.0 * (1 - progress * .4),
            height: 1.6 * (1 - progress * .4),
          ),
          paint,
        );
        canvas.restore();
      }
    }
  }

  void _heart(Canvas canvas, Offset c, double s, Paint paint) {
    final path = Path()
      ..moveTo(c.dx, c.dy + s * .35)
      ..cubicTo(c.dx - s, c.dy - s * .35, c.dx - s * .55, c.dy - s, c.dx, c.dy - s * .45)
      ..cubicTo(c.dx + s * .55, c.dy - s, c.dx + s, c.dy - s * .35, c.dx, c.dy + s * .35)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _star(Canvas canvas, Offset c, double s, Paint paint) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final r = i.isEven ? s : s * .36;
      final a = -math.pi / 2 + i * math.pi / 4;
      final p = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_BurstPainter old) =>
      old.progress != progress || old.kind != kind || old.color != color;
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  _RingPainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = 5 + 14 * progress;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = color.withValues(alpha: (1 - progress) * .55);
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

class _ShinePainter extends CustomPainter {
  final double progress;
  final Color color;
  _ShinePainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final x = -size.width + (size.width * 2.4) * progress;
    final band = Rect.fromLTWH(x, -size.height, size.width * .42, size.height * 3);
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          color.withValues(alpha: 0),
          Colors.white.withValues(alpha: .55 * (1 - progress * .2)),
          color.withValues(alpha: 0),
        ],
      ).createShader(band);
    canvas.save();
    canvas.rotate(-0.5);
    canvas.drawRect(band, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShinePainter old) => old.progress != progress;
}

class _CheckPainter extends CustomPainter {
  final double progress;
  final Color color;
  _CheckPainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .26, size.height * .52)
      ..lineTo(size.width * .44, size.height * .70)
      ..lineTo(size.width * .78, size.height * .30);
    final metric = path.computeMetrics().first;
    final draw = metric.extractPath(0, metric.length * progress);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    canvas.drawPath(draw, paint);
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.progress != progress;
}

class _FlashPainter extends CustomPainter {
  final double progress;
  _FlashPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: (1 - progress) * .65);
    canvas.drawCircle(center, size.width * .55 * progress, paint);
  }

  @override
  bool shouldRepaint(_FlashPainter old) => old.progress != progress;
}
