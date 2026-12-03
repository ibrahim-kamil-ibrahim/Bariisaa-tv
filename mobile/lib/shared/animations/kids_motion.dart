import 'dart:math';
import 'package:flutter/material.dart';
import 'package:naik_mobile/core/theme/app_theme.dart';

/// ─────────────────────────────────────────────────────────────
///  KIDS MOTION — reusable micro-animations (150–300ms, snappy)
///   1. BouncyScale    → button-press bounce
///   2. ConfettiBurst  → success sparkle/confetti overlay
///   3. GentlePageRoute→ soft fade + slide-up page transition
/// ─────────────────────────────────────────────────────────────

/// Wraps a child in a press-bounce (scale 1.0 → 0.93) — used for any
/// tappable surface that isn't already `BigTapButton`.
class BouncyScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const BouncyScale({super.key, required this.child, this.onTap});

  @override
  State<BouncyScale> createState() => _BouncyScaleState();
}

class _BouncyScaleState extends State<BouncyScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: BariisaaMotion.press,
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.93,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = BariisaaMotion.reducedMotion(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: reduceMotion ? null : (_) => _controller.forward(),
      onTapUp: reduceMotion ? null : (_) => _controller.reverse(),
      onTapCancel: reduceMotion ? null : () => _controller.reverse(),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (context, child) => Transform.scale(
          scale: reduceMotion ? 1.0 : _scale.value,
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// One-shot sparkle + confetti celebration (plays on mount, ~2s).
/// Distinct from `ConfettiBurst` in shared_widgets.dart (which is
/// trigger-based); this is a self-contained "success!" burst.
class SparkleCelebration extends StatefulWidget {
  final double size;
  final String emoji;
  const SparkleCelebration({super.key, this.size = 200, this.emoji = '🎉'});

  @override
  State<SparkleCelebration> createState() => _SparkleCelebrationState();
}

class _SparkleCelebrationState extends State<SparkleCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => CustomPaint(
          painter: _ConfettiPainter(progress: _controller.value),
          child: child,
        ),
        child: Center(
          child: Opacity(
            opacity: (1.0 - _controller.value).clamp(0.0, 1.0),
            child: Text(widget.emoji, style: const TextStyle(fontSize: 56)),
          ),
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  _ConfettiPainter({required this.progress});

  static const List<Color> _colors = [
    AppTheme.sunnyYellow,
    AppTheme.skyBlue,
    AppTheme.playfulRed,
    AppTheme.mintGreen,
    AppTheme.softPurple,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(42);
    final center = Offset(size.width / 2, size.height / 2);

    for (int i = 0; i < 24; i++) {
      final angle = (i * 2 * pi / 24) + progress * pi;
      final distance =
          20.0 + progress * (size.width * 0.45) + random.nextDouble() * 20;
      final x = center.dx + cos(angle) * distance;
      final y = center.dy + sin(angle) * distance - progress * 30;
      final radius = 2.5 + random.nextDouble() * 4.5;
      final opacity = (1.0 - progress).clamp(0.0, 1.0);

      final paint = Paint()
        ..color = _colors[i % _colors.length].withValues(alpha: opacity)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Gentle page transition: fade + subtle slide-up, 250ms.
class GentlePageRoute<T> extends PageRouteBuilder<T> {
  GentlePageRoute({required Widget page, super.settings})
    : super(
        transitionDuration: const Duration(milliseconds: 250),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
}

/// Motion durations shared across the system (see KidsDesignTokens).
class KidsMotion {
  KidsMotion._();
  static const Duration durationFast = Duration(milliseconds: 150);
  static const Duration durationBase = Duration(milliseconds: 250);
  static const Duration durationSlow = Duration(milliseconds: 300);
}

/// ─────────────────────────────────────────────────────────────
///  BARIISAA MOTION — single source of truth for app-wide motion.
///
///  Every reusable animated widget reads its timing from here so the
///  whole app shares one animation language.
/// ─────────────────────────────────────────────────────────────
class BariisaaMotion {
  BariisaaMotion._();

  // Durations
  static const Duration press = Duration(milliseconds: 140);
  static const Duration basicDuration = Duration(milliseconds: 250);
  static const Duration icon = Duration(milliseconds: 220);
  static const Duration card = Duration(milliseconds: 200);
  static const Duration screen = Duration(milliseconds: 300);
  static const Duration dialog = Duration(milliseconds: 240);
  static const Duration success = Duration(milliseconds: 550);
  static const Duration stagger = Duration(milliseconds: 60);
  static const Duration reduced = Duration.zero;

  // Curves
  static const Curve standard = Curves.easeOutCubic;
  static const Curve inOut = Curves.easeInOut;
  static const Curve emphasized = Curves.easeOutBack;
  static const Curve playful = Curves.easeOutBack;

  /// Press feedback scale used by buttons and cards.
  static const double pressedScale = 0.95;

  /// True when the OS asks apps to reduce motion.
  static bool reducedMotion(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    return media?.disableAnimations ?? false;
  }

  /// Zero when reduced motion is on, otherwise [duration].
  static Duration adapt(BuildContext context, Duration duration) {
    return reducedMotion(context) ? reduced : duration;
  }
}

/// App-wide page transition: fade + small slide, with an optional
/// scale-down of the outgoing page. Respects reduced motion.
class BariisaaPageTransitionsBuilder extends PageTransitionsBuilder {
  const BariisaaPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (BariisaaMotion.reducedMotion(context)) return child;

    final curved = CurvedAnimation(
      parent: animation,
      curve: BariisaaMotion.standard,
      reverseCurve: Curves.easeInCubic,
    );

    final outgoing = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOut),
    );

    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.025),
          end: Offset.zero,
        ).animate(curved),
        child: ScaleTransition(scale: outgoing, child: child),
      ),
    );
  }
}
