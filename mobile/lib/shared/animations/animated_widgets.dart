import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:naik_mobile/shared/icons/kid_icons.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'kids_motion.dart';

/// ─────────────────────────────────────────────────────────────
///  Reusable animated widgets for Bariisaa TV.
///
///  All timing/curves come from [BariisaaMotion]. Every widget honours
///  the OS "reduce motion" setting and keeps its layout size stable.
/// ─────────────────────────────────────────────────────────────

/// Press-scale feedback for any tappable surface.
class AnimatedPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final String? semanticsLabel;
  final bool enabled;

  const AnimatedPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = BariisaaMotion.pressedScale,
    this.semanticsLabel,
    this.enabled = true,
  });

  @override
  State<AnimatedPressable> createState() => _AnimatedPressableState();
}

class _AnimatedPressableState extends State<AnimatedPressable> {
  bool _pressed = false;

  bool get _canTap =>
      widget.enabled && (widget.onTap != null || widget.onLongPress != null);

  void _setPressed(bool value) {
    if (!mounted || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = BariisaaMotion.reducedMotion(context);
    return Semantics(
      button: true,
      enabled: _canTap,
      label: widget.semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _canTap && !reduce ? (_) => _setPressed(true) : null,
        onTapUp: _canTap && !reduce ? (_) => _setPressed(false) : null,
        onTapCancel: _canTap && !reduce ? () => _setPressed(false) : null,
        onTap: _canTap ? widget.onTap : null,
        onLongPress: _canTap ? widget.onLongPress : null,
        child: AnimatedScale(
          scale: _pressed && !reduce ? widget.pressedScale : 1.0,
          duration: BariisaaMotion.adapt(context, BariisaaMotion.press),
          curve: BariisaaMotion.inOut,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Filled primary button with press, loading and success states.
class AnimatedPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isSuccess;
  final Color backgroundColor;
  final Color textColor;
  final double height;
  final double borderRadius;

  const AnimatedPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isSuccess = false,
    this.backgroundColor = AppTheme.sunnyYellow,
    this.textColor = AppTheme.deepNavy,
    this.height = 56,
    this.borderRadius = 22,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || isLoading || isSuccess;

    return SizedBox(
      width: double.infinity,
      height: height,
      child: AnimatedPressable(
        onTap: disabled ? null : onPressed,
        child: AnimatedContainer(
          duration: BariisaaMotion.adapt(context, BariisaaMotion.card),
          curve: BariisaaMotion.inOut,
          decoration: BoxDecoration(
            color: disabled && !isSuccess ? AppTheme.softGrey : backgroundColor,
            borderRadius: BorderRadius.circular(borderRadius),
            boxShadow: disabled
                ? null
                : [
                    BoxShadow(
                      color: backgroundColor.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Center(
            child: AnimatedSwitcher(
              duration: BariisaaMotion.adapt(context, BariisaaMotion.icon),
              switchInCurve: BariisaaMotion.standard,
              switchOutCurve: BariisaaMotion.inOut,
              child: isSuccess
                  ? _ButtonRow(
                      key: const ValueKey('success'),
                      color: textColor,
                      leading: const AppIcon(AppIcons.check_circle_rounded,
                        size: 22,
                        color: AppTheme.mintGreen,
                      ),
                      label: label,
                    )
                  : isLoading
                      ? _ButtonRow(
                          key: const ValueKey('loading'),
                          color: textColor,
                          leading: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: textColor,
                            ),
                          ),
                          label: label,
                        )
                      : _ButtonRow(
                          key: const ValueKey('label'),
                          color: textColor,
                          leading: icon == null
                              ? null
                              : KidIcon(icon!, size: 22, color: textColor),
                          label: label,
                        ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outlined secondary button with the same motion language.
class AnimatedSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color textColor;
  final Color borderColor;
  final double height;

  const AnimatedSecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.textColor = AppTheme.darkNavy,
    this.borderColor = AppTheme.softGrey,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: AnimatedPressable(
        onTap: onPressed,
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor, width: 1.5),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  KidIcon(icon!, size: 20, color: textColor),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _labelStyle(textColor, 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Square icon button with press feedback and optional tooltip.
class AnimatedIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final String? semanticsLabel;
  final double size;
  final Color color;
  final Color? backgroundColor;
  final double iconSize;

  const AnimatedIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.semanticsLabel,
    this.size = 48,
    this.color = AppTheme.darkNavy,
    this.backgroundColor,
    this.iconSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    final button = SizedBox(
      width: size,
      height: size,
      child: AnimatedPressable(
        onTap: onTap,
        semanticsLabel: semanticsLabel ?? tooltip,
        child: Container(
          decoration: BoxDecoration(
            color: backgroundColor,
            shape: BoxShape.circle,
          ),
          child: KidIcon(icon, size: iconSize, color: color),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// Card wrapper with press-scale and a soft elevation change.
class AnimatedCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double borderRadius;
  final Color shadowColor;
  final String? semanticsLabel;

  const AnimatedCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius = 24,
    this.shadowColor = AppTheme.deepNavy,
    this.semanticsLabel,
  });

  @override
  State<AnimatedCard> createState() => _AnimatedCardState();
}

class _AnimatedCardState extends State<AnimatedCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduce = BariisaaMotion.reducedMotion(context);
    final canTap = widget.onTap != null || widget.onLongPress != null;
    return Semantics(
      button: canTap,
      label: widget.semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: canTap && !reduce ? (_) => setState(() => _pressed = true) : null,
        onTapUp: canTap && !reduce ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: canTap && !reduce ? () => setState(() => _pressed = false) : null,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          scale: _pressed && !reduce ? 0.97 : 1.0,
          duration: BariisaaMotion.adapt(context, BariisaaMotion.card),
          curve: BariisaaMotion.inOut,
          child: AnimatedContainer(
            duration: BariisaaMotion.adapt(context, BariisaaMotion.card),
            curve: BariisaaMotion.inOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              boxShadow: [
                BoxShadow(
                  color: widget.shadowColor.withValues(
                    alpha: _pressed ? 0.06 : 0.12,
                  ),
                  blurRadius: _pressed ? 6 : 14,
                  offset: Offset(0, _pressed ? 2 : 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Heart button that pops + cross-fades when toggled.
class AnimatedFavoriteButton extends StatefulWidget {
  final bool isFavorite;
  final VoidCallback? onTap;
  final double size;
  final Color activeColor;
  final Color inactiveColor;
  final bool showBackground;
  final String? semanticsLabel;

  const AnimatedFavoriteButton({
    super.key,
    required this.isFavorite,
    this.onTap,
    this.size = 44,
    this.activeColor = AppTheme.playfulRed,
    this.inactiveColor = AppTheme.charcoal,
    this.showBackground = true,
    this.semanticsLabel,
  });

  @override
  State<AnimatedFavoriteButton> createState() => _AnimatedFavoriteButtonState();
}

class _AnimatedFavoriteButtonState extends State<AnimatedFavoriteButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop;

  @override
  void initState() {
    super.initState();
    _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  }

  @override
  void didUpdateWidget(covariant AnimatedFavoriteButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isFavorite && widget.isFavorite &&
        !BariisaaMotion.reducedMotion(context)) {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = BariisaaMotion.reducedMotion(context);
    return AnimatedPressable(
      onTap: widget.onTap,
      semanticsLabel:
          widget.semanticsLabel ?? (widget.isFavorite ? 'Remove favorite' : 'Add favorite'),
      child: AnimatedBuilder(
        animation: _pop,
        builder: (context, child) {
          final pop = reduce ? 1.0 : 1 + 0.28 * math.sin(math.pi * _pop.value);
          return Transform.scale(scale: pop, child: child);
        },
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: widget.showBackground
              ? BoxDecoration(
                  color: AppTheme.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 8,
                    ),
                  ],
                )
              : null,
          child: AnimatedSwitcher(
            duration: BariisaaMotion.adapt(context, BariisaaMotion.icon),
            switchInCurve: BariisaaMotion.emphasized,
            switchOutCurve: BariisaaMotion.inOut,
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: KidIcon(widget.isFavorite
                  ? AppIcons.favorite_rounded
                  : AppIcons.favorite_border_rounded,
              key: ValueKey(widget.isFavorite),
              size: widget.size * 0.5,
              color: widget.isFavorite ? widget.activeColor : widget.inactiveColor,
            ),
          ),
        ),
      ),
    );
  }
}

/// Play / pause / buffering with animated icon switching.
class AnimatedPlayButton extends StatelessWidget {
  final bool isPlaying;
  final bool isBuffering;
  final VoidCallback? onTap;
  final double size;
  final Color backgroundColor;
  final Color iconColor;

  const AnimatedPlayButton({
    super.key,
    required this.isPlaying,
    this.isBuffering = false,
    this.onTap,
    this.size = 64,
    this.backgroundColor = AppTheme.sunnyYellow,
    this.iconColor = AppTheme.deepNavy,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedPressable(
      onTap: onTap,
      semanticsLabel: isPlaying ? 'Pause' : 'Play',
      child: AnimatedContainer(
        duration: BariisaaMotion.adapt(context, BariisaaMotion.icon),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: backgroundColor.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: BariisaaMotion.adapt(context, BariisaaMotion.icon),
            switchInCurve: BariisaaMotion.emphasized,
            switchOutCurve: BariisaaMotion.inOut,
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: child,
            ),
            child: isBuffering
                ? SizedBox(
                    key: const ValueKey('buffering'),
                    width: size * 0.4,
                    height: size * 0.4,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.6,
                      color: iconColor,
                    ),
                  )
                : KidIcon(isPlaying ? AppIcons.pause_rounded : AppIcons.play_arrow_rounded,
                    key: ValueKey(isPlaying),
                    size: size * 0.5,
                    color: iconColor,
                  ),
          ),
        ),
      ),
    );
  }
}

enum DownloadVisualState { idle, downloading, paused, completed, failed }

/// Download control that reflects real progress/status.
class AnimatedDownloadButton extends StatelessWidget {
  final DownloadVisualState state;
  final double progress;
  final VoidCallback? onTap;
  final double size;
  final Color color;

  const AnimatedDownloadButton({
    super.key,
    required this.state,
    this.progress = 0,
    this.onTap,
    this.size = 44,
    this.color = AppTheme.skyBlue,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    Widget indicator;
    switch (state) {
      case DownloadVisualState.downloading:
        indicator = SizedBox(
          key: const ValueKey('downloading'),
          width: size * 0.62,
          height: size * 0.62,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: clamped == 0 ? null : clamped,
                strokeWidth: 2.4,
                color: color,
                backgroundColor: color.withValues(alpha: 0.18),
              ),
              AppIcon(AppIcons.arrow_downward_rounded, size: size * 0.26, color: color),
            ],
          ),
        );
        break;
      case DownloadVisualState.paused:
        indicator = AppIcon(AppIcons.pause_rounded,
          key: const ValueKey('paused'),
          size: size * 0.48,
          color: AppTheme.softAmber,
        );
        break;
      case DownloadVisualState.completed:
        indicator = AppIcon(AppIcons.check_circle_rounded,
          key: const ValueKey('completed'),
          size: size * 0.5,
          color: AppTheme.mintGreen,
        );
        break;
      case DownloadVisualState.failed:
        indicator = AppIcon(AppIcons.refresh_rounded,
          key: const ValueKey('failed'),
          size: size * 0.5,
          color: AppTheme.playfulRed,
        );
        break;
      case DownloadVisualState.idle:
        indicator = AppIcon(AppIcons.download_rounded,
          key: const ValueKey('idle'),
          size: size * 0.48,
          color: color,
        );
        break;
    }

    return AnimatedPressable(
      onTap: onTap,
      semanticsLabel: switch (state) {
        DownloadVisualState.downloading => 'Downloading ${(clamped * 100).round()} percent',
        DownloadVisualState.paused => 'Download paused',
        DownloadVisualState.completed => 'Downloaded',
        DownloadVisualState.failed => 'Retry download',
        DownloadVisualState.idle => 'Download',
      },
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: AnimatedSwitcher(
            duration: BariisaaMotion.adapt(context, BariisaaMotion.icon),
            switchInCurve: BariisaaMotion.standard,
            switchOutCurve: BariisaaMotion.inOut,
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: indicator,
          ),
        ),
      ),
    );
  }
}

/// Three-dot loading indicator with a gentle pulse.
class AnimatedLoadingDots extends StatefulWidget {
  final double dotSize;
  final Color color;
  final String? label;

  const AnimatedLoadingDots({
    super.key,
    this.dotSize = 9,
    this.color = AppTheme.skyBlue,
    this.label,
  });

  @override
  State<AnimatedLoadingDots> createState() => _AnimatedLoadingDotsState();
}

class _AnimatedLoadingDotsState extends State<AnimatedLoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = BariisaaMotion.reducedMotion(context);
    return Semantics(
      label: widget.label ?? 'Loading',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = reduce
                  ? 0.55
                  : (math.sin((_controller.value * 2 * math.pi) + i * 1.2) + 1) / 2;
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: widget.dotSize * 0.28),
                child: Opacity(
                  opacity: 0.35 + 0.65 * t,
                  child: Transform.translate(
                    offset: Offset(0, reduce ? 0 : -3.5 * t),
                    child: Container(
                      width: widget.dotSize,
                      height: widget.dotSize,
                      decoration: BoxDecoration(
                        color: widget.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}

/// Animated success check (scale + fade).
class AnimatedSuccessCheck extends StatefulWidget {
  final double size;
  final Color color;

  const AnimatedSuccessCheck({
    super.key,
    this.size = 96,
    this.color = AppTheme.mintGreen,
  });

  @override
  State<AnimatedSuccessCheck> createState() => _AnimatedSuccessCheckState();
}

class _AnimatedSuccessCheckState extends State<AnimatedSuccessCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (BariisaaMotion.reducedMotion(context)) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = 0.7 + 0.3 * Curves.easeOutBack.transform(
          _controller.value.clamp(0.0, 1.0),
        );
        return Opacity(
          opacity: _controller.value.clamp(0.0, 1.0),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: widget.color.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        child: AppIcon(AppIcons.check_rounded, size: widget.size * 0.55, color: widget.color),
      ),
    );
  }
}

/// Subtle one-shot shake for errors (2 cycles, settles).
class AnimatedErrorShake extends StatefulWidget {
  final Widget child;

  const AnimatedErrorShake({super.key, required this.child});

  @override
  State<AnimatedErrorShake> createState() => _AnimatedErrorShakeState();
}

class _AnimatedErrorShakeState extends State<AnimatedErrorShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !BariisaaMotion.reducedMotion(context)) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final offset = math.sin(t * math.pi * 4) * 6 * (1 - t);
        return Transform.translate(offset: Offset(offset, 0), child: child);
      },
      child: widget.child,
    );
  }
}

/// Fade + slide entrance used for headers, cards and empty states.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Offset offset;
  final Duration duration;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = const Offset(0, 0.05),
    this.duration = BariisaaMotion.basicDuration,
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    // Never read inherited widgets (MediaQuery for reduced motion) during
    // initState — start after the first frame instead.
    if (widget.delay == Duration.zero) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _start();
      });
    } else {
      _timer = Timer(widget.delay, _start);
    }
  }

  void _start() {
    if (!mounted) return;
    if (BariisaaMotion.reducedMotion(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: BariisaaMotion.standard,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(begin: widget.offset, end: Offset.zero)
            .animate(curved),
        child: widget.child,
      ),
    );
  }
}

/// Staggered entrance for a list of children (first ~8 items only).
class StaggeredEntrance extends StatelessWidget {
  final List<Widget> children;
  final int? maxAnimated;
  final Offset offset;

  const StaggeredEntrance({
    super.key,
    required this.children,
    this.maxAnimated = 8,
    this.offset = const Offset(0, 0.06),
  });

  @override
  Widget build(BuildContext context) {
    final limit = maxAnimated ?? children.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++)
          i < limit
              ? FadeSlideIn(
                  delay: BariisaaMotion.stagger * i,
                  offset: offset,
                  child: children[i],
                )
              : children[i],
      ],
    );
  }
}

/// Fade + scale dialog with barrier fade.
Future<T?> showBariisaaDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: BariisaaMotion.adapt(context, BariisaaMotion.dialog),
    pageBuilder: (ctx, _, _) => Material(
      type: MaterialType.transparency,
      child: builder(ctx),
    ),
    transitionBuilder: (ctx, animation, _, child) {
      if (BariisaaMotion.reducedMotion(ctx)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: BariisaaMotion.standard,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Bottom sheet with a slide-up + fade entrance.
Future<T?> showBariisaaSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: isDismissible,
    barrierLabel: 'Close',
    barrierColor: Colors.black.withValues(alpha: 0.4),
    transitionDuration: BariisaaMotion.adapt(context, BariisaaMotion.dialog),
    pageBuilder: (ctx, _, _) => Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        type: MaterialType.transparency,
        child: builder(ctx),
      ),
    ),
    transitionBuilder: (ctx, animation, _, child) {
      if (BariisaaMotion.reducedMotion(ctx)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: BariisaaMotion.standard,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
              .animate(curved),
          child: child,
        ),
      );
    },
  );
}

TextStyle _labelStyle(Color color, double size) {
  return TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w800,
    color: color,
  );
}

class _ButtonRow extends StatelessWidget {
  final Color color;
  final Widget? leading;
  final String label;

  const _ButtonRow({
    super.key,
    required this.color,
    required this.label,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 8)],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _labelStyle(color, 17),
          ),
        ),
      ],
    );
  }
}
