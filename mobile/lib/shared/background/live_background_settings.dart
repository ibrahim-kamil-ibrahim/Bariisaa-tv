import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the parent's "Animated background" toggle.
///
/// Defaults to on. Loaded once by the background host; the Parent Zone switch
/// updates the same notifier so every screen reacts immediately.
class LiveBackgroundSettings {
  LiveBackgroundSettings._();

  static const String storageKey = 'live_background_enabled';
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final value = await _storage.read(key: storageKey);
      if (value == 'false') enabled.value = false;
    } catch (_) {
      // Secure storage unavailable: keep the default (on).
    }
  }

  static Future<void> setEnabled(bool value) async {
    enabled.value = value;
    try {
      await _storage.write(key: storageKey, value: value ? 'true' : 'false');
    } catch (_) {
      // The in-memory value still applies for this session.
    }
  }
}
