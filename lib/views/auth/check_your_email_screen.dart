import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/checkyouremailcontroller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CheckYourEmailScreen extends GetView<CheckYourEmailController> {
  const CheckYourEmailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Initialize Theme configuration
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.currentBgColor,
      body: Stack(
        children: [
          // Background Image with Pattern
          Positioned.fill(
            child: Image.asset(
              theme.isDarkMode
                  ? "assets/images/darkmode/darkmodesplash.png"
                  : "assets/images/Frame.png",
              fit: BoxFit.cover,
            ),
          ),

          // Smooth Gradient Overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: theme.isDarkMode
                      ? [Colors.transparent, black.withValues(alpha: 0.9), black]
                      : [Colors.transparent, white.withValues(alpha: 0.5), white],
                  stops: const [0.0, 0.4, 0.8],
                ),
              ),
            ),
          ),

          // Main Content
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 80),
                        // Heading
                        Text(
                          'Check your email',
                          style: outfitBold(
                            fontSize: 32,
                            color: theme.titleColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'We\'ve sent a password reset link to your email address. Follow the link to create a new password.',
                          textAlign: TextAlign.center,
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.bodyColor,
                          ),
                        ),
                        const SizedBox(height: 48),

                        // Email Illustration
                        Image.asset(
                          'assets/images/Mail sent-rafiki.png',
                          height: 240,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 48),

                        // Helper Text
                        Text(
                          'Didn\'t receive the email? Check your spam folder.',
                          textAlign: TextAlign.center,
                          style: outfitRegular(
                            fontSize: 13,
                            color: theme.bodyColor,
                          ),
                        ),
                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                ),

                // Bottom Controls
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    0,
                    24,
                    MediaQuery.of(context).padding.bottom + 20,
                  ),
                  child: Column(
                    children: [
                      // Resend Link Button (Primary - gradient)
                      Obx(
                        () => GestureDetector(
                          onTap: controller.isLoading.value
                              ? null
                              : controller.resendLink,
                          child: Container(
                            width: double.infinity,
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [gradientStart, gradientEnd],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: primary.withValues(alpha: 0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: controller.isLoading.value
                                  ? const SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: CircularProgressIndicator(
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              white,
                                            ),
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      'Resend link',
                                      style: outfitBold(
                                        fontSize: 16,
                                        color: white,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Back to Login Button (Secondary)
                      GestureDetector(
                        onTap: () => controller.backtologin(),
                        child: Container(
                          width: double.infinity,
                          height: 56,
                          decoration: BoxDecoration(
                            color: theme.secondaryButtonBg,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: Text(
                              'Back to Sign in',
                              style: outfitBold(
                                fontSize: 16,
                                color: theme.linkColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
