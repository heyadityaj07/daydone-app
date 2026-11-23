import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/auth_controller/forgotpasswordcontroller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ForgotPasswordScreen extends GetView<ForgotPasswordController> {
  const ForgotPasswordScreen({super.key});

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
                      ? [Colors.transparent, black.withOpacity(0.9), black]
                      : [Colors.transparent, white.withOpacity(0.5), white],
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 80),
                        // Heading
                        Text(
                          'Forgot your password?',
                          style: outfitBold(
                            fontSize: 32,
                            color: theme.titleColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'We\'ll send you a reset link to your email',
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.bodyColor,
                          ),
                        ),
                        const SizedBox(height: 48),

                        // Email Address Field
                        Text(
                          'Email address',
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.labelColor,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: controller.emailController,
                          focusNode: controller.emailFocusNode,
                          style: outfitRegular(
                            fontSize: 15,
                            color: theme.titleColor,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Enter your email',
                            hintStyle: outfitRegular(
                              fontSize: 14,
                              color: theme.hintColor,
                            ),
                            filled: true,
                            fillColor: theme.inputBgColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: theme.inputBorderColor,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: theme.inputBorderColor,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: primary,
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                          ),
                          keyboardType: TextInputType.emailAddress,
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
                      // Send Reset Link Button
                      Obx(
                        () => GestureDetector(
                          onTap: controller.isLoading.value
                              ? null
                              : controller.sendResetLink,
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
                                  color: primary.withOpacity(0.3),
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
                                      'Send reset link',
                                      style: outfitBold(
                                        fontSize: 16,
                                        color: white,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Back to Sign In Link
                      GestureDetector(
                        onTap: () => Get.back(),
                        child: Text(
                          'Back to Sign in',
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.linkColor,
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
