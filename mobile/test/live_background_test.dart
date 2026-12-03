import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/background/live_background.dart';
import 'package:naik_mobile/shared/background/live_background_settings.dart';
import 'package:naik_mobile/core/theme/app_theme.dart';
import 'package:naik_mobile/core/theme/calm_tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> disposeBackground(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  testWidgets('reduced motion renders a static frame', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.transparent,
          body: LiveBackground(reducedMotion: true, animate: true),
        ),
      ),
    );

    final state = tester.state<LiveBackgroundState>(find.byType(LiveBackground));
    expect(state.isAnimating, isFalse);
    state.debugTap(const Offset(100, 100));
    await tester.pump(const Duration(seconds: 1));
    expect(state.isAnimating, isFalse);
    expect(state.sparkleCount, 0);
    await disposeBackground(tester);
  });

  testWidgets('animation pauses when the app goes to the background',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.transparent,
          body: LiveBackground(animate: true),
        ),
      ),
    );

    final state = tester.state<LiveBackgroundState>(find.byType(LiveBackground));
    expect(state.isAnimating, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(state.isAnimating, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(state.isAnimating, isTrue);

    await disposeBackground(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('only two sparkle bursts stay on screen', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.transparent,
          body: LiveBackground(animate: true),
        ),
      ),
    );
    final state = tester.state<LiveBackgroundState>(find.byType(LiveBackground));
    for (var i = 0; i < 30; i++) {
      state.debugTap(Offset(40.0 + i, 100));
      expect(state.sparkleCount, lessThanOrEqualTo(2));
    }
    expect(state.sparkleCount, 2);
    await disposeBackground(tester);
  });

  testWidgets('ticker is muted when the route is offstage', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TickerMode(
          enabled: false,
          child: LiveBackground(animate: true),
        ),
      ),
    );

    final state = tester.state<LiveBackgroundState>(find.byType(LiveBackground));
    expect(state.tickerMuted, isTrue);
    await disposeBackground(tester);
  });

  testWidgets('taps pass through to buttons and spawn sparkles', (tester) async {
    var tapped = false;
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            backgroundColor: Colors.transparent,
            body: Center(
              child: ElevatedButton(
                onPressed: () => tapped = true,
                child: const Text('Tap me'),
              ),
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => LiveBackgroundHost(
          router: router,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('Tap me'));
    await tester.pump();

    expect(tapped, isTrue);
    final state = tester.state<LiveBackgroundState>(find.byType(LiveBackground));
    expect(state.sparkleCount, greaterThan(0));

    // Button/card taps only sparkle; the 3rd tap is still interactive.
    await tester.tap(find.text('Tap me'));
    await tester.tap(find.text('Tap me'));
    await tester.pump();
    expect(state.hasActiveBigReaction, isFalse);

    // Empty background taps can trigger the every-3rd-tap reaction.
    for (var i = 0; i < 3; i++) {
      await tester.tapAt(const Offset(20, 300));
      await tester.pump();
    }
    expect(state.hasActiveBigReaction, isTrue);

    // Long-press on empty background pops a balloon burst.
    final gesture = await tester.startGesture(const Offset(40, 300));
    await tester.pump(const Duration(milliseconds: 700));
    expect(state.activeBigKind, BigReactionKind.pop);
    await gesture.up();
    await tester.pump();

    await disposeBackground(tester);
    router.dispose();
  });

  testWidgets('host does not change the screen layout', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const appBarKey = ValueKey('app-bar');
    const heroKey = ValueKey('hero');
    const chipsKey = ValueKey('chips');
    const cardKey = ValueKey('card');
    const navKey = ValueKey('nav');

    Widget page() => Scaffold(
          appBar: AppBar(
            key: appBarKey,
            toolbarHeight: 56,
            title: const Text('Home'),
          ),
          body: Column(
            children: [
              Container(key: heroKey, height: 180, color: Colors.white),
              Container(key: chipsKey, height: 44, color: Colors.white),
              Container(key: cardKey, height: 120, color: Colors.white),
              const Spacer(),
            ],
          ),
          bottomNavigationBar: const SizedBox(key: navKey, height: 64),
        );

    final router = GoRouter(
      initialLocation: '/',
      routes: [GoRoute(path: '/', builder: (context, state) => page())],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    final keys = [appBarKey, heroKey, chipsKey, cardKey, navKey];
    final before = keys.map((key) => tester.getRect(find.byKey(key))).toList();

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => LiveBackgroundHost(
          router: router,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump();
    final after = keys.map((key) => tester.getRect(find.byKey(key))).toList();

    expect(after, before);
    await disposeBackground(tester);
    router.dispose();
  });

  testWidgets('parent toggle removes the animated layer', (tester) async {
    LiveBackgroundSettings.enabled.value = false;
    addTearDown(() => LiveBackgroundSettings.enabled.value = true);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('Plain'))),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => LiveBackgroundHost(
          router: router,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(LiveBackground), findsNothing);
    expect(find.text('Plain'), findsOneWidget);
    await disposeBackground(tester);
    router.dispose();
  });

  testWidgets('immersive routes are static', (tester) async {
    expect(
      liveBackgroundVariantForPath('/audio-player'),
      LiveBackgroundVariant.immersive,
    );
    expect(
      liveBackgroundVariantForPath('/ebook-reader'),
      LiveBackgroundVariant.immersive,
    );
    expect(
      liveBackgroundVariantForPath('/parent-zone'),
      LiveBackgroundVariant.calm,
    );
    expect(
      liveBackgroundVariantForPath('/discovery'),
      LiveBackgroundVariant.standard,
    );
  });

  testWidgets('background does not block a scrolling list', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            fit: StackFit.expand,
            children: [
              const LiveBackground(animate: true),
              ListView.builder(
                itemCount: 40,
                itemBuilder: (context, index) => ListTile(
                  title: Text('Item $index'),
                  tileColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.byType(ListView), findsOneWidget);

    await disposeBackground(tester);
  });

  testWidgets('standard light preview', (tester) async {
    await _pumpPreview(tester, LiveBackgroundVariant.standard, Brightness.light);
    await expectLater(
      find.byKey(_previewKey),
      matchesGoldenFile('../../docs/background_previews/standard_light.png'),
    );
    await disposeBackground(tester);
  });

  testWidgets('standard dark preview', (tester) async {
    await _pumpPreview(tester, LiveBackgroundVariant.standard, Brightness.dark);
    await expectLater(
      find.byKey(_previewKey),
      matchesGoldenFile('../../docs/background_previews/standard_dark.png'),
    );
    await disposeBackground(tester);
  });

  testWidgets('calm light preview', (tester) async {
    await _pumpPreview(tester, LiveBackgroundVariant.calm, Brightness.light);
    await expectLater(
      find.byKey(_previewKey),
      matchesGoldenFile('../../docs/background_previews/calm_light.png'),
    );
    await disposeBackground(tester);
  });

  testWidgets('immersive dark preview', (tester) async {
    await _pumpPreview(tester, LiveBackgroundVariant.immersive, Brightness.dark);
    await expectLater(
      find.byKey(_previewKey),
      matchesGoldenFile('../../docs/background_previews/immersive_dark.png'),
    );
    await disposeBackground(tester);
  });

  testWidgets('home before / after / tap previews', (tester) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final key = GlobalKey();
    Widget screen({required bool background, bool animate = false}) {
      return MaterialApp(
        theme: AppTheme.lightTheme(),
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: 360,
              height: 720,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (background) LiveBackground(animate: animate),
                  Scaffold(
                    backgroundColor: background
                        ? Colors.transparent
                        : CalmTokens.surface,
                    appBar: AppBar(
                      toolbarHeight: 56,
                      title: const Text('Bariisaa TV'),
                      backgroundColor: CalmTokens.surface
                          .withValues(alpha: background ? 0.78 : 1),
                    ),
                    body: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Container(
                          height: 160,
                          decoration: BoxDecoration(
                            color: CalmTokens.surfaceCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: CalmTokens.line),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (var i = 0; i < 3; i++)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: CalmTokens.surfaceCard,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: CalmTokens.line),
                                ),
                                child: Text('Chip $i'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          height: 110,
                          decoration: BoxDecoration(
                            color: CalmTokens.surfaceCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: CalmTokens.line),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          height: 110,
                          decoration: BoxDecoration(
                            color: CalmTokens.surfaceCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: CalmTokens.line),
                          ),
                        ),
                      ],
                    ),
                    bottomNavigationBar: Container(
                      height: 64,
                      color: CalmTokens.surface.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(screen(background: false));
    await tester.pump();
    await expectLater(
      find.byKey(key),
      matchesGoldenFile('../../docs/background_previews/home_before.png'),
    );

    await tester.pumpWidget(screen(background: true, animate: true));
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(
      find.byKey(key),
      matchesGoldenFile('../../docs/background_previews/home_after.png'),
    );

    final state = tester.state<LiveBackgroundState>(find.byType(LiveBackground));
    state.debugTap(const Offset(24, 600));
    await tester.pump(const Duration(milliseconds: 120));
    await expectLater(
      find.byKey(key),
      matchesGoldenFile('../../docs/background_previews/home_tap_1.png'),
    );

    state.debugTap(const Offset(300, 540));
    state.debugTap(const Offset(60, 560));
    await tester.pump(const Duration(milliseconds: 160));
    await expectLater(
      find.byKey(key),
      matchesGoldenFile('../../docs/background_previews/home_tap_3.png'),
    );

    for (var i = 4; i <= 8; i++) {
      state.debugTap(Offset(30.0 + i * 35, 560));
      await tester.pump(const Duration(milliseconds: 80));
    }
    await expectLater(
      find.byKey(key),
      matchesGoldenFile('../../docs/background_previews/home_tap_8.png'),
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });
}

final GlobalKey _previewKey = GlobalKey();

Future<void> _pumpPreview(
  WidgetTester tester,
  LiveBackgroundVariant variant,
  Brightness brightness,
) async {
  tester.view.physicalSize = const Size(360, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: RepaintBoundary(
            key: _previewKey,
            child: SizedBox(
              width: 360,
              height: 720,
              child: LiveBackground(
                variant: variant,
                brightness: brightness,
                animate: false,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}
