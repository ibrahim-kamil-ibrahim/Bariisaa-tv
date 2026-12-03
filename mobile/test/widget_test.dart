import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naik_mobile/main.dart';
import 'package:naik_mobile/core/di/injection.dart';

void main() {
  testWidgets('App should render splash screen', (WidgetTester tester) async {
    await setupDependencies();
    await tester.pumpWidget(const BariisaaTvApp());
    await tester.pump();
    // The splash shows a CircularProgressIndicator while the intro video
    // initializes and the auth check completes; the 900 ms brand minimum
    // in _also ensures the splash stays up long enough for this check.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Unmount so the splash navigation is cancelled before teardown.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
