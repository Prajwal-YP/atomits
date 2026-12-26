import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class AuthResult {
  const AuthResult({required this.success, this.message});
  final bool success;
  final String? message;
}

class AuthService {
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> isDeviceSecure() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<AuthResult> authenticate({required String reason}) async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canBiometric = await _auth.canCheckBiometrics;
      if (!supported && !canBiometric) {
        return const AuthResult(
          success: false,
          message:
              'Set up a fingerprint, face unlock, or screen lock PIN on this phone to unlock private habits.',
        );
      }

      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );
      return AuthResult(
        success: ok,
        message: ok ? null : 'Authentication cancelled.',
      );
    } on PlatformException catch (e) {
      return AuthResult(
        success: false,
        message: e.message ?? 'Could not verify identity (${e.code}).',
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Could not verify identity: $e',
      );
    }
  }
}
