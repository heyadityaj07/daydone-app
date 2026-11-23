import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/auth_controller/signincontroller.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SignInScreen extends GetView<SignInController> {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Ensure controller is registered if not already present (e.g. when called from AuthGate)
    if (!Get.isRegistered<SignInController>()) {
      Get.put(SignInController());
    }
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.isDarkMode ? Colors.black : white,
      body: SafeArea(
        child: Column(
          children: [
            // Scrollable content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 60),

                    // Logo & Subtitle
                    Center(
                      child: Column(
                        children: [
                          Image.asset(
                            theme.isDarkMode
                                ? 'assets/images/darkmode/darkmode_logo.png'
                                : 'assets/images/Logo.png',
                            width: 180,
                            errorBuilder: (c, e, s) =>
                                const SizedBox(height: 40),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Sign in to manage your business, jobs, and team.',
                            textAlign: TextAlign.center,
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.bodyColor,
                            ),
                          ),
                        ],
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
                          borderSide: BorderSide(color: theme.inputBorderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: theme.inputBorderColor),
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
                    const SizedBox(height: 24),

                    // Password Field
                    Text(
                      'Password',
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.labelColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Obx(
                      () => TextField(
                        controller: controller.passwordController,
                        focusNode: controller.passwordFocusNode,
                        obscureText: !controller.isPasswordVisible.value,
                        style: outfitRegular(
                          fontSize: 15,
                          color: theme.titleColor,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Enter your password',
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
                          suffixIcon: GestureDetector(
                            onTap: controller.togglePasswordVisibility,
                            child: Icon(
                              controller.isPasswordVisible.value
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: theme.eyeIconColor,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Forgot Password
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: controller.forgotPassword,
                        child: Text(
                          'Forgot your password?',
                          style: outfitMedium(fontSize: 13, color: errorRed),
                        ),
                      ),
                    ),
                    const SizedBox(height: 48),
                  ],
                ),
              ),
            ),

            // Bottom CTA Button — pinned outside scroll
            Obx(
              () => Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  0,
                  24,
                  MediaQuery.of(context).padding.bottom + 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: controller.isLoading.value
                          ? null
                          : controller.signIn,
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
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      white,
                                    ),
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  'Sign in',
                                  style: outfitBold(fontSize: 16, color: white),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Don\'t have an account? ',
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.bodyColor,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Get.toNamed(Routes.signUp),
                          child: Text(
                            'Sign up here',
                            style: outfitBold(fontSize: 14, color: primary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
