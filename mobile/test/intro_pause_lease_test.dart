import 'package:flutter_test/flutter_test.dart';
import 'package:naik_mobile/shared/background/live_background.dart';

void main() {
  setUp(() => liveIntroPauseCount.value = 0);
  tearDown(() => liveIntroPauseCount.value = 0);

  test('a lease is idempotent', () {
    final lease = IntroPauseLease();

    lease
      ..hold()
      ..hold();
    expect(lease.isHeld, isTrue);
    expect(liveIntroPauseCount.value, 1);
    expect(liveIntroVideoActive, isTrue);

    lease
      ..release()
      ..release();
    expect(lease.isHeld, isFalse);
    expect(liveIntroPauseCount.value, 0);
    expect(liveIntroVideoActive, isFalse);
  });

  test('overlapping leases stay paused until the last release', () {
    final first = IntroPauseLease()..hold();
    final second = IntroPauseLease()..hold();
    expect(liveIntroPauseCount.value, 2);

    first.release();
    expect(liveIntroPauseCount.value, 1);
    expect(liveIntroVideoActive, isTrue);

    second.release();
    expect(liveIntroPauseCount.value, 0);
    expect(liveIntroVideoActive, isFalse);
  });

  test('a late release cannot drive the count negative', () {
    final lease = IntroPauseLease()..hold();
    // Simulate an old splash / reset leaving the shared counter at zero.
    liveIntroPauseCount.value = 0;

    lease.release();

    expect(liveIntroPauseCount.value, 0);
    expect(liveIntroVideoActive, isFalse);
  });
}
