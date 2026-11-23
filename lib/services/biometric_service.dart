import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

class BiometricService {
  static final LocalAuthentication _auth = LocalAuthentication();

  /// Check if biometrics are supported on the device
  static Future<bool> canCheckBiometrics() async {
    try {
      return await _auth.canCheckBiometrics;
    } on PlatformException catch (e) {
      debugPrint("canCheckBiometrics error: $e");
      return false;
    }
  }

  /// Check if there are any biometrics enrolled
  static Future<bool> isDeviceSupported() async {
    return await _auth.isDeviceSupported();
  }

  /// Get available biometrics (Face, Fingerprint, etc.)
  static Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } on PlatformException catch (e) {
      debugPrint("getAvailableBiometrics error: $e");
      return [];
    }
  }

  /// Authenticate the user
  static Future<bool> authenticate({
    String reason = 'Please authenticate to access DayDone',
  }) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        authMessages: const [
          AndroidAuthMessages(
            signInTitle: 'Biometric Authentication',
            cancelButton: 'No thanks',
          ),
          IOSAuthMessages(cancelButton: 'No thanks'),
        ],
        biometricOnly: true,
      );
    } on PlatformException catch (e) {
      debugPrint("authenticate error: $e");
      return false;
    }
  }
}
