import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/services/biometric_service.dart';
import 'package:day_done/services/secure_storage_service.dart';
import 'package:day_done/views/auth/signin_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../configure/color.dart';
import '../../configure/frontfamily.dart';
import '../../configure/theme_helper.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: theme.isDarkMode ? bgbackground : white,
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          // User is authenticated in Firebase.
          // However, if local session is not set yet, it means SignInController is
          // currently processing the login (checking tenant, active status, etc).
          // We must NOT interrupt it by returning BiometricGate yet.
          if (!AppPreferences.isLoggedIn()) {
            return const SignInScreen();
          }
          return const BiometricGate();
        } else {
          // No user in Firebase yet. Check if we have a persistent session in preferences.
          if (AppPreferences.isLoggedIn()) {
            // We have a session but Firebase is not yet ready or token expired.
            // BiometricGate will handle the re-auth if needed.
            return const BiometricGate();
          }
          // Definitely no session
          return const SignInScreen();
        }
      },
    );
  }
}

class BiometricGate extends StatefulWidget {
  const BiometricGate({super.key});

  @override
  State<BiometricGate> createState() => _BiometricGateState();
}

class _BiometricGateState extends State<BiometricGate> {
  bool _isAuthenticating = false;
  bool _authFailed = false;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    bool biometricsEnabled = AppPreferences.isBiometricsEnabled();

    if (!biometricsEnabled) {
      if (FirebaseAuth.instance.currentUser == null) {
        bool reAuthSuccess = await _reAuthenticate();
        if (reAuthSuccess) {
          _navigateToHome();
        } else {
          await AppPreferences.clearUserSession();
          _navigateToSignIn();
        }
      } else {
        _navigateToHome();
      }
      return;
    }

    setState(() {
      _isAuthenticating = true;
      _authFailed = false;
    });

    try {
      bool canCheck = await BiometricService.canCheckBiometrics();
      bool isSupported = await BiometricService.isDeviceSupported();

      if (canCheck && isSupported) {
        bool authenticated = await BiometricService.authenticate(
          reason: 'Please authenticate to access DayDone',
        );

        if (authenticated) {
          // If we are "logged in" per preferences but Firebase lost session, try to re-auth
          if (FirebaseAuth.instance.currentUser == null) {
            bool reAuthSuccess = await _reAuthenticate();
            if (reAuthSuccess) {
              _navigateToHome();
            } else {
              // Re-auth failed, go to sign in
              await AppPreferences.clearUserSession();
              _navigateToSignIn();
            }
          } else {
            _navigateToHome();
          }
        } else {
          setState(() {
            _isAuthenticating = false;
            _authFailed = true;
          });
        }
      } else {
        // Fallback if biometrics enabled but hardware not available
        _navigateToHome();
      }
    } catch (e) {
      setState(() {
        _isAuthenticating = false;
        _authFailed = true;
      });
    }
  }

  Future<bool> _reAuthenticate() async {
    try {
      final creds = await SecureStorageService.getCredentials();
      final email = creds['email'];
      final password = creds['password'];

      if (email != null && password != null) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        return true;
      }
    } catch (e) {
      debugPrint("Re-authentication failed: $e");
    }
    return false;
  }

  void _navigateToHome() async {
    // If SignInController already handled navigation, skip to avoid double-navigation.
    // This is the fix for: GOING TO /empNav → REMOVING /empNav race condition.
    if (AppPreferences.consumeNavigationHandled()) {
      debugPrint(
        'AuthGate: Navigation already handled by SignInController, skipping.',
      );
      return;
    }

    // If already at a destination route, don't trigger navigation again
    if (Get.currentRoute == Routes.mainNav ||
        Get.currentRoute == Routes.empNav) {
      return;
    }

    String role = AppPreferences.getRole() ?? "";

    // Retry mechanism to wait for role (handles race conditions during login)
    int retries = 0;
    while (role.isEmpty && retries < 10) {
      await Future.delayed(const Duration(milliseconds: 200));
      role = AppPreferences.getRole() ?? "";
      retries++;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      debugPrint("AuthGate: Final detected role: '$role'");

      if (role.toLowerCase() == "employee") {
        Get.offAllNamed(Routes.empNav);
      } else {
        Get.offAllNamed(Routes.mainNav);
      }
    });
  }

  void _navigateToSignIn() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Get.offAllNamed(Routes.signIn);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    if (_authFailed) {
      return Scaffold(
        backgroundColor: theme.currentBgColor,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.activeColor.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 64,
                    color: theme.activeColor,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  "Authentication Required",
                  style: outfitBold(fontSize: 24, color: theme.MprimaryText),
                ),
                const SizedBox(height: 12),
                Text(
                  "Please use Face ID or Fingerprint to unlock DayDone",
                  textAlign: TextAlign.center,
                  style: outfitRegular(
                    fontSize: 16,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 48),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _checkBiometrics,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.activeColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: theme.activeColor, width: 1.5),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      "Retry Biometrics",
                      style: outfitMedium(fontSize: 18, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    await AppPreferences.clearUserSession();
                    Get.offAllNamed(Routes.signIn);
                  },
                  child: Text(
                    "Sign in with password instead",
                    style: outfitMedium(fontSize: 16, color: theme.activeColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.isDarkMode ? bgbackground : white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 24),
            Text(
              "Unlocking...",
              style: outfitMedium(fontSize: 16, color: theme.MprimaryText),
            ),
          ],
        ),
      ),
    );
  }
}
