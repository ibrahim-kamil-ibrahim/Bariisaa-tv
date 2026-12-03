import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/navigation/app_router.dart';
import '../../../shared/background/live_background.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../auth/domain/auth_state.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with WidgetsBindingObserver {

  /// Sound-on by default, but quieter than full volume for young viewers.
  static const double _introVolume = 0.7;

  /// Persists across launches: the intro plays only on the very first open
  /// (after install), not on every app start.
  static const String _introShownKey = 'intro_shown_once';
  final FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// The splash is only created once per process, but this keeps a future
  /// re-entry from replaying the intro in the same session.
  static bool _playedIntroThisSession = false;

  bool _navigated = false;
  Timer? _navDelayTimer;
  Timer? _playbackSafetyTimer;
  Timer? _sessionCapTimer;
  late final DateTime _startedAt;

  VideoPlayerController? _video;
  bool _videoDone = false;
  bool _appPaused = false;
  bool _authReady = false;
  bool _videoActive = false;
  bool _safetyArmedWithDuration = false;
  /// True while the intro comes from the server (admin-managed) rather than
  /// the bundled asset — a remote failure can then fall back to the asset.
  bool _usingRemote = false;
  /// Ensures the bundled fallback is only tried once per launch.
  bool _assetFallbackTried = false;
  final IntroPauseLease _pauseLease = IntroPauseLease();

  @override
  void initState() {
    super.initState();

    _startedAt = DateTime.now();
    WidgetsBinding.instance.addObserver(this);
    // Stop the live background as soon as the first frame is done; the video
    // is the only heavy work during startup.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _holdBackgroundPause();
      unawaited(_startIntroVideo());
      await _checkStatus();
    });
  }

  /// Awaits the shared auth check started at app launch. The splash's
  /// BlocListeners also observe the state, so this never duplicates requests.
  Future<void> _checkStatus() async {
    try {
      final auth = context.read<AuthCubit>();
      if (auth.isClosed) return;
      await auth.initAuthCheck();
    } catch (_) {
      // The post-video session cap handles a hung check.
    }
    if (!mounted) return;
    try {
      final auth = context.read<AuthCubit>();
      if (auth.isClosed) return;
      final state = auth.state;
      if (state is AuthGuest ||
          state is AuthAuthenticated ||
          state is AuthSessionExpired) {
        _authReady = true;
      } else {
        auth.continueAsGuest();
        _authReady = true;
      }
      _maybeNavigate();
    } catch (_) {}
  }

  void _cancelTimers() {
    _navDelayTimer?.cancel();
    _playbackSafetyTimer?.cancel();
    _sessionCapTimer?.cancel();
  }

  /// Starts the one session-hang guard once the video phase is over.
  void _completeVideoPhase() {
    if (!mounted || _navigated) return;
    _sessionCapTimer ??= Timer(
      const Duration(seconds: 10),
      _fallbackToGuest,
    );
    _maybeNavigate();
  }

  /// The session check has had the whole video plus ten seconds. Never trap a
  /// child on the splash because a network call hangs.
  void _fallbackToGuest() {
    if (!mounted || _navigated) return;
    try {
      final auth = context.read<AuthCubit>();
      if (!auth.isClosed) {
        final state = auth.state;
        if (state is AuthGuest ||
            state is AuthAuthenticated ||
            state is AuthSessionExpired) {
          _authReady = true;
        } else {
          auth.continueAsGuest();
          _authReady = true;
        }
      } else {
        _authReady = true;
      }
    } catch (_) {
      _authReady = true;
    }
    _maybeNavigate();
  }

  void _onPlaybackSafety() {
    if (!mounted || _navigated || _videoDone) return;
    if (kDebugMode) debugPrint('Intro playback safety timeout');
    _finishVideo();
  }

  void _armPlaybackSafety(Duration remaining) {
    _playbackSafetyTimer?.cancel();
    if (remaining > Duration.zero) {
      _safetyArmedWithDuration = true;
      _playbackSafetyTimer = Timer(
        remaining + const Duration(seconds: 5),
        _onPlaybackSafety,
      );
    } else {
      _safetyArmedWithDuration = false;
      // Duration not yet reported by the decoder; allow enough time until
      // _onVideoTick receives the real duration and re-arms the safety timer.
      _playbackSafetyTimer = Timer(
        const Duration(seconds: 30),
        _onPlaybackSafety,
      );
    }
  }

  void _maybeNavigate() {
    if (_navigated || !mounted || !_authReady || !_videoDone) return;
    final elapsed = DateTime.now().difference(_startedAt).inMilliseconds;
    if (elapsed < 900) {
      // Keep the brand minimum without dropping the navigation.
      _navDelayTimer?.cancel();
      _navDelayTimer = Timer(
        Duration(milliseconds: 900 - elapsed),
        _maybeNavigate,
      );
      return;
    }
    _navigated = true;
    _cancelTimers();
    // Auth/MediaQuery can change while the splash is building. Defer the
    // router update so GoRouter never calls setState during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go(AppRoutes.discovery);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = context.read<AuthCubit>().state;
    if (state is AuthGuest ||
        state is AuthAuthenticated ||
        state is AuthSessionExpired) {
      _authReady = true;
      _maybeNavigate();
    }
  }

  void _holdBackgroundPause() => _pauseLease.hold();

  void _releaseBackgroundPause() => _pauseLease.release();

  Future<void> _startIntroVideo() async {
    if (!mounted) {
      _releaseBackgroundPause();
      return;
    }
    if (_videoDone) {
      _releaseBackgroundPause();
      return;
    }
    if (_playedIntroThisSession) {
      // Already shown in this process — go straight to navigation.
      _videoDone = true;
      _releaseBackgroundPause();
      _completeVideoPhase();
      return;
    }
    // Play only on the very first open after install; later opens skip it.
    var alreadyShown = false;
    try {
      alreadyShown = await _storage.read(key: _introShownKey) == '1';
    } catch (_) {
      // If the flag can't be read, show the intro rather than lose it.
    }
    if (!mounted) {
      _releaseBackgroundPause();
      return;
    }
    if (alreadyShown) {
      _playedIntroThisSession = true;
      _videoDone = true;
      _releaseBackgroundPause();
      _completeVideoPhase();
      return;
    }
    _playedIntroThisSession = true;
    // Ask the server for an admin-managed intro (public, pre-login). Offline,
    // older backend, or nothing configured → null → bundled intro instead.
    final remoteUrl = await _fetchRemoteIntroUrl();
    if (!mounted) {
      _releaseBackgroundPause();
      return;
    }
    await _openIntro(remoteUrl);
  }

  /// `GET /app-config/intro-video` — short timeouts so a slow network only
  /// delays the intro, never the app (the bundled video is the fallback).
  Future<String?> _fetchRemoteIntroUrl() async {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.apiBaseUrl,
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 4),
        headers: const {'Accept': 'application/json'},
      ),
    );
    try {
      final res = await dio.get<dynamic>('/app-config/intro-video');
      final body = res.data;
      if (body is Map<String, dynamic>) {
        final payload = body['data'];
        if (payload is Map<String, dynamic>) {
          final url = payload['url'];
          if (url is String && url.trim().isNotEmpty) return url.trim();
        }
      }
    } catch (_) {
      // Offline / endpoint missing / any hiccup → bundled intro.
    } finally {
      dio.close(force: true);
    }
    return null;
  }

  /// Initializes and starts the intro from [url] (null = bundled asset).
  /// A remote intro that fails to start falls back to the bundled one, so a
  /// bad link can never leave a child staring at a black screen.
  Future<void> _openIntro(String? url) async {
    _usingRemote = url != null;
    final controller = url == null
        ? VideoPlayerController.asset(
            'assets/videos/intro.mp4',
            videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
          )
        : VideoPlayerController.networkUrl(
            Uri.parse(url),
            videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
          );
    _video = controller;
    try {
      await controller.initialize().timeout(const Duration(seconds: 20));
      if (!mounted || _videoDone) {
        await controller.dispose();
        if (identical(_video, controller)) _video = null;
        _releaseBackgroundPause();
        return;
      }
      await controller.setLooping(false);
      await controller.setVolume(_introVolume);
      if (!_appPaused) {
        await controller.play();
      }
      controller.addListener(_onVideoTick);
      _holdBackgroundPause();
      if (mounted) {
        setState(() => _videoActive = true);
        if (!_appPaused) {
          _armPlaybackSafety(controller.value.duration);
        }
      }
    } catch (_) {
      _playbackSafetyTimer?.cancel();
      await controller.dispose();
      if (identical(_video, controller)) _video = null;
      if (url != null && !_assetFallbackTried) {
        // Remote intro unreachable (expired link, 404, no network yet).
        _assetFallbackTried = true;
        if (!mounted) {
          _releaseBackgroundPause();
          return;
        }
        await _openIntro(null);
        return;
      }
      _releaseBackgroundPause();
      if (!mounted) return;
      setState(() {
        _videoDone = true;
        _videoActive = false;
      });
      _completeVideoPhase();
    }
  }

  /// Swaps a failing remote intro for the bundled one mid-playback.
  Future<void> _restartWithBundledAsset() async {
    final old = _video;
    _video = null;
    _playbackSafetyTimer?.cancel();
    _safetyArmedWithDuration = false;
    if (old != null) {
      old.removeListener(_onVideoTick);
      old.pause();
      // Dispose after this frame so the player widget stops using it first.
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    if (mounted) {
      setState(() => _videoActive = false);
    }
    if (!mounted || _videoDone) return;
    await _openIntro(null);
  }

  void _onVideoTick() {
    final video = _video;
    if (_videoDone || video == null) return;
    final value = video.value;
    // A decoder/network failure never advances the position, so without this
    // the splash would stay on a black video surface until the fallback fires.
    // Check the error first: VideoPlayerValue.erroneous clears `isInitialized`.
    if (value.hasError) {
      if (kDebugMode) {
        debugPrint('Intro video failed: ${value.errorDescription}');
      }
      // The admin's remote copy died mid-play (expired link, network drop):
      // switch to the bundled intro instead of showing nothing. If the asset
      // itself also fails, _finishVideo marks the intro as seen so a broken
      // video never delays every future launch.
      if (_usingRemote && !_assetFallbackTried) {
        _assetFallbackTried = true;
        unawaited(_restartWithBundledAsset());
        return;
      }
      _finishVideo();
      return;
    }
    if (!value.isInitialized) return;
    if (!_safetyArmedWithDuration &&
        value.duration > Duration.zero &&
        !_appPaused) {
      final remaining = value.duration - value.position;
      if (remaining > Duration.zero) {
        _armPlaybackSafety(remaining);
      }
    }
    if (value.isCompleted ||
        (value.duration > Duration.zero &&
            value.position >= value.duration)) {
      _finishVideo();
    }
  }

  void _finishVideo() {
    if (_videoDone) return;
    _videoDone = true;
    _videoActive = false;
    _playbackSafetyTimer?.cancel();
    _releaseBackgroundPause();
    // Remember that the intro has been seen so only the first open replays it.
    unawaited(() async {
      try {
        await _storage.write(key: _introShownKey, value: '1');
      } catch (_) {}
    }());
    final video = _video;
    _video = null;
    video?.removeListener(_onVideoTick);
    video?.pause();
    if (mounted) {
      setState(() {});
    }
    // Dispose after this frame so the player widget is no longer using it.
    WidgetsBinding.instance.addPostFrameCallback((_) => video?.dispose());
    if (mounted) {
      try {
        final auth = context.read<AuthCubit>();
        if (!auth.isClosed) {
          final authState = auth.state;
          if (authState is AuthGuest ||
              authState is AuthAuthenticated ||
              authState is AuthSessionExpired) {
            _authReady = true;
          }
        }
      } catch (_) {}
    }
    _completeVideoPhase();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // `inactive` is transient (permission dialogs, notification shade, app
    // switcher). Treating it as background could leave a freshly initialized
    // intro frozen on its first frame, so only real background states pause.
    _appPaused =
        state == AppLifecycleState.paused || state == AppLifecycleState.hidden;
    final video = _video;
    if (video == null || _videoDone) return;
    if (_appPaused) {
      _playbackSafetyTimer?.cancel();
      video.pause();
    } else if (video.value.isInitialized) {
      video.play();
      final remaining = video.value.duration - video.value.position;
      _armPlaybackSafety(remaining);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_pauseLease.isHeld) {
      // Never notify listeners while the widget tree is locked. Release the
      // hold after the current frame; the counter keeps this safe if a new
      // splash has already taken its own hold.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _pauseLease.release();
      });
    }
    _cancelTimers();
    _video?.removeListener(_onVideoTick);
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    if (_videoActive &&
        video != null &&
        video.value.isInitialized &&
        !_videoDone) {
      return BlocListener<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthGuest ||
              state is AuthAuthenticated ||
              state is AuthSessionExpired) {
            _authReady = true;
            _maybeNavigate();
          }
        },
        child: PopScope(
          canPop: false,
          child: Scaffold(
            backgroundColor: Colors.black,
            body: _buildVideoOverlay(video),
          ),
        ),
      );
    }

    return BlocListener<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthGuest ||
            state is AuthAuthenticated ||
            state is AuthSessionExpired) {
          _authReady = true;
          _maybeNavigate();
        }
      },
      child: const PopScope(
        canPop: false,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white54,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoOverlay(VideoPlayerController video) {
    final size = video.value.size;
    final width = size.width > 0 ? size.width : 480.0;
    final height = size.height > 0 ? size.height : 854.0;
    return ColoredBox(
      color: Colors.black,
      child: RepaintBoundary(
        child: SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: width,
              height: height,
              child: VideoPlayer(video),
            ),
          ),
        ),
      ),
    );
  }
}
