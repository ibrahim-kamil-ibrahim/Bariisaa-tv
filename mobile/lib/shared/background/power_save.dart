import 'package:flutter/services.dart';

/// Reads Android's battery-saver flag. Returns false on other platforms or
/// when the channel is not available (widget tests, iOS).
class PowerSaveMonitor {
  PowerSaveMonitor._();

  static const MethodChannel _channel =
      MethodChannel('com.naik.naik_mobile/power');

  static Future<bool> isPowerSaveMode() async {
    try {
      final value = await _channel.invokeMethod<bool>('isPowerSaveMode');
      return value ?? false;
    } catch (_) {
      return false;
    }
  }
}
