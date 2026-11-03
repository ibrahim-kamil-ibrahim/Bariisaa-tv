import 'package:flutter_test/flutter_test.dart';
import 'package:naik_mobile/core/constants/app_constants.dart';

void main() {
  const prod = 'https://bariisaa-tv.skoolific.com';

  group('resolveMediaUrl', () {
    test('null passes through', () {
      expect(AppConstants.resolveMediaUrl(null), isNull);
    });

    test('empty string passes through', () {
      expect(AppConstants.resolveMediaUrl(''), '');
    });

    test('whitespace-only passes through unchanged', () {
      expect(AppConstants.resolveMediaUrl('   '), '   ');
    });

    test('external https URL is never rewritten', () {
      const u = 'https://cdn.example.com/audio/foo.mp3';
      expect(AppConstants.resolveMediaUrl(u, baseUrl: prod), u);
    });

    test('external http (non-loopback) URL is never rewritten', () {
      const u = 'http://media.example.com/foo.mp3';
      expect(AppConstants.resolveMediaUrl(u, baseUrl: prod), u);
    });

    test('already-correct production URL is left alone', () {
      const u = 'https://bariisaa-tv.skoolific.com/uploads/foo.mp3';
      expect(AppConstants.resolveMediaUrl(u, baseUrl: prod), u);
    });

    test('localhost:3000 URL is rewritten to the media origin', () {
      expect(
        AppConstants.resolveMediaUrl(
          'http://localhost:3000/uploads/foo.mp3',
          baseUrl: prod,
        ),
        '$prod/uploads/foo.mp3',
      );
    });

    test('localhost with any port is rewritten', () {
      expect(
        AppConstants.resolveMediaUrl(
          'http://localhost:47352/uploads/foo.mp3',
          baseUrl: prod,
        ),
        '$prod/uploads/foo.mp3',
      );
    });

    test('127.0.0.1 is rewritten', () {
      expect(
        AppConstants.resolveMediaUrl(
          'http://127.0.0.1:3000/uploads/foo.mp3',
          baseUrl: prod,
        ),
        '$prod/uploads/foo.mp3',
      );
    });

    test('10.0.2.2 (emulator alias) is rewritten', () {
      expect(
        AppConstants.resolveMediaUrl(
          'http://10.0.2.2:3000/uploads/foo.mp3',
          baseUrl: prod,
        ),
        '$prod/uploads/foo.mp3',
      );
    });

    test('query and fragment are preserved', () {
      expect(
        AppConstants.resolveMediaUrl(
          'http://localhost:3000/uploads/foo.mp3?token=abc#t=5',
          baseUrl: prod,
        ),
        '$prod/uploads/foo.mp3?token=abc#t=5',
      );
    });

    test('relative /uploads path is prefixed', () {
      expect(
        AppConstants.resolveMediaUrl('/uploads/foo.mp3', baseUrl: prod),
        '$prod/uploads/foo.mp3',
      );
    });

    test('relative uploads path (no leading slash) is prefixed', () {
      expect(
        AppConstants.resolveMediaUrl('uploads/foo.mp3', baseUrl: prod),
        '$prod/uploads/foo.mp3',
      );
    });

    test('encoded characters are preserved', () {
      expect(
        AppConstants.resolveMediaUrl(
          'http://localhost:3000/uploads/my%20file.mp3',
          baseUrl: prod,
        ),
        '$prod/uploads/my%20file.mp3',
      );
    });
  });
}
