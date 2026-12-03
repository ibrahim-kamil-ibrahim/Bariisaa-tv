import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/calm_tokens.dart';
import 'live_background_painter.dart';
import 'live_background_settings.dart';
import 'live_background_tokens.dart';
import 'power_save.dart';

export 'live_background_tokens.dart' show LiveBackgroundVariant;
export 'live_background_painter.dart' show BigReactionKind;

/// Bumped by [LiveBackgroundRouteObserver]; the host reads the current path.
final ValueNotifier<int> liveBackgroundRouteRevision = ValueNotifier<int>(0);

/// Number of launch-video screens currently holding the background paused.
/// A counter (rather than a bool) makes disposal race-safe: an old splash can
/// release its hold after a new one has already taken one.
final ValueNotifier<int> liveIntroPauseCount = ValueNotifier<int>(0);

/// Backwards-compatible view: true while any intro video is on screen.
bool get liveIntroVideoActive => liveIntroPauseCount.value > 0;

/// A single, idempotent hold on [liveIntroPauseCount].
///
/// Each launch screen owns one lease. Releasing twice is a no-op, and the count
/// is clamped at zero so a late release (for example from a post-frame callback
/// after `dispose`) can never drive it negative or unpause a newer intro.
class IntroPauseLease {
  bool _held = false;

  bool get isHeld => _held;

  void hold() {
    if (_held) return;
    _held = true;
    liveIntroPauseCount.value++;
  }

  void release() {
    if (!_held) return;
    _held = false;
    final next = liveIntroPauseCount.value - 1;
    liveIntroPauseCount.value = next < 0 ? 0 : next;
  }
}

class LiveBackgroundRouteObserver extends NavigatorObserver {
  void _bump() {
    // Navigator notifies observers during build/restore; defer the rebuild.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      liveBackgroundRouteRevision.value++;
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _bump();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _bump();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _bump();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => _bump();
}

LiveBackgroundVariant liveBackgroundVariantForPath(String path) {
  if (path.startsWith('/audio-player') ||
      path.startsWith('/ebook-reader') ||
      path.startsWith('/video/')) {
    return LiveBackgroundVariant.immersive;
  }
  if (path.startsWith('/parent-zone') ||
      path.startsWith('/parent-pin') ||
      path.startsWith('/verify-identity') ||
      path.startsWith('/national-id') ||
      path.startsWith('/plans') ||
      path.startsWith('/paywall') ||
      path.startsWith('/payment') ||
      path.startsWith('/checkout') ||
      path.startsWith('/login') ||
      path.startsWith('/signup')) {
    return LiveBackgroundVariant.calm;
  }
  return LiveBackgroundVariant.standard;
}

/// Global host: background behind the Navigator, screen-reader hidden, with a
/// non-intercepting tap layer for sparkles.
class LiveBackgroundHost extends StatefulWidget {
  final GoRouter router;
  final Widget child;

  const LiveBackgroundHost({
    super.key,
    required this.router,
    required this.child,
  });

  @override
  State<LiveBackgroundHost> createState() => _LiveBackgroundHostState();
}

class _LiveBackgroundHostState extends State<LiveBackgroundHost> {
  final GlobalKey<LiveBackgroundState> _backgroundKey =
      GlobalKey<LiveBackgroundState>();
  late final Listenable _rebuild = Listenable.merge([
    liveBackgroundRouteRevision,
    LiveBackgroundSettings.enabled,
    liveIntroPauseCount,
  ]);
  Timer? _longPress;
  Offset? _downPosition;

  @override
  void dispose() {
    _longPress?.cancel();
    super.dispose();
  }

  bool _isInteractive(PointerDownEvent event) {
    final result = HitTestResult();
    RendererBinding.instance.hitTestInView(
      result,
      event.position,
      event.viewId,
    );
    for (final entry in result.path) {
      final target = entry.target;
      if (target is RenderSemanticsAnnotations &&
          target.properties.button == true) {
        return true;
      }
      if (target is RenderSemanticsGestureHandler &&
          (target.onTap != null || target.onLongPress != null)) {
        return true;
      }
    }
    return false;
  }

  void _onPointerDown(PointerDownEvent event) {
    final background = _backgroundKey.currentState;
    if (background == null) return;
    final interactive = _isInteractive(event);
    background.addTap(event.localPosition, interactive: interactive);
    _downPosition = event.localPosition;
    _longPress?.cancel();
    if (!interactive) {
      _longPress = Timer(const Duration(milliseconds: 650), () {
        if (_downPosition != null) {
          background.addLongPress(_downPosition!);
        }
      });
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    final down = _downPosition;
    if (down != null && (event.localPosition - down).distance > 12) {
      _longPress?.cancel();
      _longPress = null;
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    _longPress?.cancel();
    _longPress = null;
    _downPosition = null;
  }

  void _cancelLongPress(PointerCancelEvent event) {
    _longPress?.cancel();
    _longPress = null;
    _downPosition = null;
  }

  @override
  void initState() {
    super.initState();
    LiveBackgroundSettings.load();
  }

  @override
  Widget build(BuildContext context) {
    final reduced =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return AnimatedBuilder(
      animation: _rebuild,
      builder: (context, _) {
        final path =
            widget.router.routerDelegate.currentConfiguration.uri.path;
        final variant = liveBackgroundVariantForPath(path);
        final enabled = LiveBackgroundSettings.enabled.value &&
            liveIntroPauseCount.value == 0;
        // The app's content surfaces are light in both themes, so the sky stays
        // light for standard/calm. Only the immersive player goes dark.
        final backgroundBrightness = variant == LiveBackgroundVariant.immersive
            ? Brightness.dark
            : Brightness.light;
        final canSparkle =
            enabled && variant == LiveBackgroundVariant.standard && !reduced;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: backgroundBrightness == Brightness.dark
              ? SystemUiOverlayStyle.light.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: Colors.transparent,
                  systemNavigationBarIconBrightness: Brightness.light,
                )
              : SystemUiOverlayStyle.dark.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: Colors.transparent,
                  systemNavigationBarIconBrightness: Brightness.dark,
                ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (enabled)
                LiveBackground(
                  key: _backgroundKey,
                  variant: variant,
                  brightness: backgroundBrightness,
                  reducedMotion: reduced,
                  animate: variant == LiveBackgroundVariant.standard && !reduced,
                )
              else
                ColoredBox(
                  color: backgroundBrightness == Brightness.dark
                      ? const Color(0xFF0B2036)
                      : CalmTokens.surface,
                ),
              widget.child,
              if (canSparkle)
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: _onPointerDown,
                    onPointerMove: _onPointerMove,
                    onPointerUp: _onPointerUp,
                    onPointerCancel: _cancelLongPress,
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class LiveBackground extends StatefulWidget {
  final LiveBackgroundVariant variant;
  final Brightness brightness;
  final bool reducedMotion;
  final bool animate;

  const LiveBackground({
    super.key,
    this.variant = LiveBackgroundVariant.standard,
    this.brightness = Brightness.light,
    this.reducedMotion = false,
    this.animate = true,
  });

  @override
  State<LiveBackground> createState() => LiveBackgroundState();
}

class LiveBackgroundState extends State<LiveBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final ValueNotifier<double> _clock = ValueNotifier<double>(0.18);
  final ValueNotifier<int> _reactionTick = ValueNotifier<int>(0);
  final LiveBackgroundRuntime _runtime = LiveBackgroundRuntime();
  final math.Random _random = math.Random(20261118);
  final List<int> _frameTimes = [];
  int _tapCount = 0;

  late final Ticker _ticker;
  late final Listenable _repaint =
      Listenable.merge([_clock, _reactionTick]);

  bool _lowPower = false;
  bool _batterySaver = false;
  bool _tickerRunning = false;
  Duration _lastRepaint = Duration.zero;

  @visibleForTesting
  bool get isAnimating => _tickerRunning;

  @visibleForTesting
  int get sparkleCount => _runtime.sparkles.length;

  @visibleForTesting
  bool get lowPower => _lowPower;

  @visibleForTesting
  bool get tickerMuted => _ticker.muted;

  @visibleForTesting
  bool get hasActiveBigReaction {
    final big = _runtime.big;
    return big != null &&
        _runtime.nowMs - big.startMs <=
            LiveBackgroundTokens.bigReactionLife.inMilliseconds;
  }

  @visibleForTesting
  BigReactionKind? get activeBigKind => _runtime.big?.kind;

  @visibleForTesting
  bool get rainbowActive => _runtime.rainbowStartMs != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick);
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    if (_shouldAnimate) {
      _start();
      _checkBatterySaver();
    }
  }

  bool get _shouldAnimate => widget.animate && !widget.reducedMotion;

  @override
  void didUpdateWidget(covariant LiveBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldAnimate && !_tickerRunning) {
      _start();
    } else if (!_shouldAnimate && _tickerRunning) {
      _stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _ticker.dispose();
    _clock.dispose();
    _reactionTick.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_shouldAnimate) return;
    if (state == AppLifecycleState.resumed) {
      _start();
      _checkBatterySaver();
    } else {
      _stop();
    }
  }

  void _start() {
    if (_tickerRunning || !_shouldAnimate) return;
    _ticker.start();
    _tickerRunning = true;
    _lastRepaint = Duration.zero;
  }

  void _stop() {
    if (!_tickerRunning) return;
    _ticker.stop();
    _tickerRunning = false;
  }

  void _onTick(Duration elapsed) {
    final lowPower = _lowPower || _batterySaver;
    if (lowPower && elapsed - _lastRepaint < const Duration(milliseconds: 32)) {
      return;
    }
    _lastRepaint = elapsed;
    final seconds = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    _clock.value =
        (seconds % LiveBackgroundTokens.cycle.inSeconds) /
            LiveBackgroundTokens.cycle.inSeconds;
  }

  void _onTimings(List<FrameTiming> timings) {
    if (!_shouldAnimate) return;
    for (final timing in timings) {
      _frameTimes.add(timing.totalSpan.inMicroseconds);
    }
    while (_frameTimes.length > 30) {
      _frameTimes.removeAt(0);
    }
    if (_frameTimes.length >= 20 && !_lowPower) {
      final average =
          _frameTimes.reduce((a, b) => a + b) / _frameTimes.length;
      if (average > 22000) {
        setState(() => _lowPower = true);
      }
    }
  }

  Future<void> _checkBatterySaver() async {
    final saver = await PowerSaveMonitor.isPowerSaveMode();
    if (!mounted) return;
    if (saver != _batterySaver) {
      setState(() => _batterySaver = saver);
    }
  }

  /// Called by the host's transparent tap layer.
  void addTap(Offset position, {required bool interactive}) {
    if (!_shouldAnimate || widget.variant != LiveBackgroundVariant.standard) {
      return;
    }
    final now = _runtime.nowMs;
    _tapCount++;
    _runtime.nudgeStartMs = now;
    _addBurst(
      position,
      count: (_lowPower || _batterySaver)
          ? 7
          : LiveBackgroundTokens.sparkleParticles,
    );

    if (!interactive) {
      final activeBig = _runtime.big;
      if (activeBig == null ||
          now - activeBig.startMs >
              LiveBackgroundTokens.bigReactionLife.inMilliseconds) {
        if (_tapCount % LiveBackgroundTokens.rainbowEvery == 0) {
          _runtime.rainbowStartMs = now;
        } else if (_tapCount % LiveBackgroundTokens.bigReactionEvery == 0) {
          const kinds = [
            BigReactionKind.balloon,
            BigReactionKind.bird,
            BigReactionKind.butterfly,
          ];
          _runtime.big = BigReaction(
            kind: kinds[_random.nextInt(kinds.length)],
            origin: position,
            startMs: now,
          );
        }
      }
    }
    _reactionTick.value++;
  }

  void addLongPress(Offset position) {
    if (!_shouldAnimate || widget.variant != LiveBackgroundVariant.standard) {
      return;
    }
    final now = _runtime.nowMs;
    _addBurst(position, count: (_lowPower || _batterySaver) ? 10 : 18);
    _runtime.big = BigReaction(
      kind: BigReactionKind.pop,
      origin: position,
      startMs: now,
    );
    _reactionTick.value++;
  }

  void _addBurst(Offset position, {required int count}) {
    final now = _runtime.nowMs;
    _runtime.clearExpired(now);
    while (_runtime.sparkles.length >=
        LiveBackgroundTokens.maxSparkleBursts) {
      _runtime.sparkles.removeAt(0);
    }
    final particles = List<SparkleParticle>.generate(
      count,
      (_) => SparkleParticle(
        angle: _random.nextDouble() * math.pi * 2,
        distance: 8 + _random.nextDouble() * 22,
        size: 1.1 + _random.nextDouble() * 1.6,
        colorIndex: _random.nextInt(5),
      ),
    );
    _runtime.sparkles.add(
      SparkleBurst(origin: position, bornMs: now, particles: particles),
    );
  }

  @visibleForTesting
  void debugTap(Offset position, {bool interactive = false}) {
    addTap(position, interactive: interactive);
  }

  @visibleForTesting
  void debugLongPress(Offset position) => addLongPress(position);

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: LiveBackgroundPainter(
            variant: widget.variant,
            brightness: widget.brightness,
            lowPower: _lowPower || _batterySaver,
            clock: _clock,
                  runtime: _runtime,
            repaint: _repaint,
          ),
          isComplex: true,
          willChange: _shouldAnimate,
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
