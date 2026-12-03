import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:audio_service/audio_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/calm_tokens.dart';
import 'core/di/injection.dart';
import 'core/navigation/app_router.dart';
import 'shared/background/live_background.dart';
import 'features/auth/presentation/auth_cubit.dart';
import 'features/auth/domain/auth_state.dart';
import 'features/screen_theme/screen_theme_cubit.dart';
import 'features/audio_player/data/audio_handler.dart';
import 'firebase_options.dart';

/// Lightweight splash screen shown while app startup completes.
/// The UI is visible immediately; heavy startup work runs in the
/// background without blocking the render thread.
class StartupSplash extends StatefulWidget {
  final Future<void> Function() onStartupCompleted;

  const StartupSplash({super.key, required this.onStartupCompleted});

  @override
  State<StartupSplash> createState() => _StartupSplashState();
}

class _StartupSplashState extends State<StartupSplash> {
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await widget.onStartupCompleted();
      } catch (e) {
        // Never block the app on a startup failure — open it anyway.
        if (kDebugMode) debugPrint('Startup failed (opening app): $e');
      } finally {
        if (mounted) {
          setState(() {
            _loaded = true;
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loaded) {
      return const BariisaaTvApp();
    }
    // MaterialApp provides Directionality/Theme/MediaQuery — without it the
    // splash widgets throw on the first frame and the screen stays black.
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: appLightTheme,
      darkTheme: appDarkTheme,
      themeMode: ThemeMode.system,
      home: _buildSplash(),
    );
  }

  Widget _buildSplash() {
    return const Scaffold(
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
    );
  }
}

/// Heavy startup work that runs after the first frame is painted.
Future<void> _runStartup() async {
  await setupDependencies();
  await _initAudioService();
  getIt<ScreenThemeCubit>().load();
  getIt<AuthCubit>().initAuthCheck();
}

/// Enable background / lock-screen / Bluetooth media controls (Android/iOS).
/// No-op on web and desktop so `just_audio_media_kit` keeps working there.
Future<void> _initAudioService() async {
  if (kIsWeb) return;
  if (!Platform.isAndroid && !Platform.isIOS) return;
  try {
    await AudioService.init(
      builder: () => getIt<BariisaaTvAudioHandler>(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.naik.naik_mobile.channel.audio',
        androidNotificationChannelName: 'Audio Playback',
        androidNotificationOngoing: true,
      ),
    );
  } catch (e) {
    if (kDebugMode) debugPrint('AudioService.init failed: $e');
  }
}

Future<void> _initializeFirebase() async {
  if (kIsWeb) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Firebase init skipped: $e');
    }
    return;
  }
  if (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Firebase init skipped: $e');
    }
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    if (kDebugMode) debugPrint('FlutterError: ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) {
      debugPrint('Uncaught error: $error\n$stack');
    } else {
      // Keep release diagnostics without logging user data or stack contents.
      debugPrint('Uncaught error (${error.runtimeType})');
    }
    return true;
  };
  // Keep technical stack traces out of the UI. Details stay in the logs.
  ErrorWidget.builder = (details) {
    if (kDebugMode) {
      debugPrint('Widget build error: ${details.exceptionAsString()}');
    }
    return const ColoredBox(
      color: CalmTokens.surface,
      child: Center(
        child: SizedBox(
          width: 32,
          height: 32,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: CalmTokens.coral,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  };

  // Show splash first; heavy startup work runs after the first frame.
  // The real app replaces the splash when startup completes.
  runApp(const StartupSplash(onStartupCompleted: _runStartup));
  // Audio backend init off the critical path — no-op on Android/iOS but
  // blocks first frame on desktop (libmpv dlopen).
  JustAudioMediaKit.ensureInitialized();
  _initializeFirebase();
}

/// Key for the scaffold messenger used to show snackbars on the root scaffold.
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Main application widget with routing and theme configuration.
class BariisaaTvApp extends StatelessWidget {
  const BariisaaTvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: createProviders(),
      child: BlocListener<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthLogoutLoading) {
            createRouter().go(AppRoutes.login);
          }
          if (state is AuthSessionExpired) {
            createRouter().go(AppRoutes.login);
            rootScaffoldMessengerKey.currentState?.showSnackBar(
              SnackBar(
                content: Text(state.message),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        child: Builder(
          builder: (context) {
            final router = createRouter();
            return MaterialApp.router(
              title: 'Bariisaa Tv',
              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: rootScaffoldMessengerKey,
              theme: appLightTheme,
              darkTheme: appDarkTheme,
              themeMode: ThemeMode.system,
              routerConfig: router,
              builder: (context, child) => LiveBackgroundHost(
                router: router,
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
        ),
      ),
    );
  }
}
