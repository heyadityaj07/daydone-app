import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../routes/routes.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _animationController.forward();
    _navigateNext();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _navigateNext() async {
    // Keep splash screen visible for 3 seconds for brand presence
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;

    // Check local onboarding status
    bool isOnBoardingDone = AppPreferences.isOnBoardingCompleted();

    if (!isOnBoardingDone) {
      Get.offAllNamed(Routes.onboarding);
      return;
    }

    // Hand off to AuthGate (handles logged-in session, biometrics, or Sign In screen)
    Get.offAllNamed(Routes.authGate);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.isDarkMode ? Colors.black : white,
      body: SafeArea(
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  // Logo
                  Image.asset(
                    theme.isDarkMode
                        ? "assets/images/darkmode/darkmode_logo.png"
                        : "assets/images/Logo.png",
                    height: 180,
                    width: 180,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 24),
                  // App Title
                  Text(
                    'DayDone',
                    style: outfitBold(fontSize: 32, color: theme.MprimaryText),
                  ),
                  const SizedBox(height: 8),
                  // Tagline
                  Text(
                    'Manage your business, jobs, and team.',
                    style: outfitRegular(
                      fontSize: 14,
                      color: theme.MsecondaryText,
                    ),
                  ),
                  const Spacer(),
                  // Subtle loader at bottom
                  const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(primary),
                    ),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
