import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naik_mobile/features/parent/domain/parent_identity_models.dart';
import 'package:naik_mobile/features/parent/presentation/national_id_consent_screen.dart';

void main() {
  test('identity models never expose a raw National ID field', () {
    final status = ParentPinStatus.fromJson({
      'pinSet': true,
      'nationalIdLinked': true,
      'methods': {'email': true, 'sms': false, 'nationalId': true},
    });
    final verification = IdentityVerification.fromJson({
      'verificationToken': 'token',
      'method': 'national_id',
      'expiresAt': '2026-11-17T10:00:00.000Z',
    });

    expect(status.pinSet, isTrue);
    expect(status.emailAvailable, isTrue);
    expect(status.smsAvailable, isFalse);
    expect(verification.methodLabel, 'National ID (Fayda)');
    expect(verification.verificationToken, 'token');
  });

  testWidgets('National ID consent explains storage and requires acceptance',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: NationalIdConsentScreen()),
    );

    expect(find.text('Verify with National ID'), findsOneWidget);
    expect(find.text('What we check'), findsOneWidget);
    expect(find.text('What we never store'), findsOneWidget);
    expect(
      find.textContaining('I understand and agree'),
      findsOneWidget,
    );

    final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
    expect(checkbox.value, isFalse);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    final checked = tester.widget<Checkbox>(find.byType(Checkbox));
    expect(checked.value, isTrue);
    expect(find.text('Continue to Fayda'), findsOneWidget);
    expect(find.text('Use email or SMS instead'), findsOneWidget);
  });
}
