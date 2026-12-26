import 'package:flutter/services.dart';

class SecurityService {
  static const _channel = MethodChannel('com.atomits.app/security');

  Future<void> setSecureFlag(bool enabled) async {
    try {
      await _channel.invokeMethod<bool>('setSecureFlag', {'enabled': enabled});
    } catch (_) {
      // Gracefully ignore on non-Android platforms or unit tests.
    }
  }
}
