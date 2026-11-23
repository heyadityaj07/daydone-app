import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/phone_formatter.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/auth_controller/signup_controller.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:pinput/pinput.dart';

class SignupScreen extends GetView<SignupController> {
  const SignupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<SignupController>()) {
      Get.put(SignupController());
    }
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.isDarkMode ? Colors.black : white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.titleColor),
          onPressed: () {
            if (controller.step.value == 2) {
              controller.step.value = 1;
            } else {
              Get.back();
            }
          },
        ),
      ),
      body: SafeArea(
        child: Obx(
          () => controller.step.value == 1
              ? _buildRegistrationForm(context, theme)
              : _buildOtpVerification(context, theme),
        ),
      ),
    );
  }

  Widget _buildRegistrationForm(BuildContext context, ThemeConfig theme) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                Center(
                  child: Column(
                    children: [
                      Image.asset(
                        theme.isDarkMode
                            ? 'assets/images/darkmode/darkmode_logo.png'
                            : 'assets/images/Logo.png',
                        width: 180,
                        errorBuilder: (c, e, s) => const SizedBox(height: 40),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'We\'ll send a verification code to your email',
                        textAlign: TextAlign.center,
                        style: outfitRegular(
                          fontSize: 14,
                          color: theme.bodyColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                _buildLabel(theme, 'Full Name'),
                _buildTextField(
                  controller: controller.fullNameController,
                  hint: 'Enter your name',
                  theme: theme,
                  icon: Icons.person_outline,
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 20),

                _buildLabel(theme, 'Business Name (Optional)'),
                _buildTextField(
                  controller: controller.businessNameController,
                  hint: 'Enter your business name',
                  theme: theme,
                  icon: Icons.business_outlined,
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 20),

                _buildLabel(theme, 'Email Address'),
                _buildTextField(
                  controller: controller.emailController,
                  hint: 'Enter your email address',
                  theme: theme,
                  icon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 20),

                _buildLabel(theme, 'Phone Number'),
                _buildTextField(
                  controller: controller.phoneController,
                  hint: 'Enter your phone number',
                  theme: theme,
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [SignupPhoneFormatter()],
                ),
                const SizedBox(height: 20),

                _buildLabel(theme, 'Password'),
                Obx(
                  () => _buildTextField(
                    controller: controller.passwordController,
                    hint: 'Create a secure password',
                    theme: theme,
                    icon: Icons.lock_outline,
                    obscureText: !controller.showPassword.value,
                    suffixIcon: IconButton(
                      icon: Icon(
                        controller.showPassword.value
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: theme.eyeIconColor,
                        size: 20,
                      ),
                      onPressed: () => controller.showPassword.toggle(),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                _buildLabel(theme, 'Confirm Password'),
                Obx(
                  () => _buildTextField(
                    controller: controller.confirmPasswordController,
                    hint: 'Confirm your password',
                    theme: theme,
                    icon: Icons.lock_outline,
                    obscureText: !controller.showConfirmPassword.value,
                    suffixIcon: IconButton(
                      icon: Icon(
                        controller.showConfirmPassword.value
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: theme.eyeIconColor,
                        size: 20,
                      ),
                      onPressed: () => controller.showConfirmPassword.toggle(),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 24,
                      width: 24,
                      child: Obx(
                        () => Checkbox(
                          value: controller.agreeToTerms.value,
                          onChanged: (v) =>
                              controller.agreeToTerms.value = v ?? false,
                          activeColor: primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        children: [
                          Text(
                            'I agree to the ',
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.bodyColor,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Get.toNamed(Routes.termsConditions),
                            child: Text(
                              'Terms & Conditions',
                              style: outfitMedium(fontSize: 14, color: primary),
                            ),
                          ),
                          Text(
                            ' and ',
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.bodyColor,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Get.toNamed(Routes.privacyPolicy),
                            child: Text(
                              'Privacy Policy',
                              style: outfitMedium(fontSize: 14, color: primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
        _buildBottomButton(
          text: 'Continue',
          onTap: controller.sendOtp,
          theme: theme,
          isLoading: controller.isLoading.value,
        ),
        _buildLoginLink(theme),
      ],
    );
  }

  Widget _buildOtpVerification(BuildContext context, ThemeConfig theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 40),
          Container(
            height: 80,
            width: 80,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.key_rounded, color: primary, size: 40),
          ),
          const SizedBox(height: 32),
          Text(
            'Verify Your Email',
            style: outfitBold(fontSize: 28, color: theme.titleColor),
          ),
          const SizedBox(height: 12),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: outfitRegular(fontSize: 14, color: theme.bodyColor),
              children: [
                const TextSpan(text: 'We sent a 6-digit code to\n'),
                TextSpan(
                  text: controller.emailController.text,
                  style: outfitBold(fontSize: 14, color: theme.titleColor),
                ),
              ],
            ),
          ),
          const SizedBox(height: 48),

          Pinput(
            length: 6,
            defaultPinTheme: PinTheme(
              width: 45,
              height: 55,
              textStyle: outfitBold(fontSize: 24, color: theme.titleColor),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: theme.inputBorderColor, width: 2),
                ),
              ),
            ),
            focusedPinTheme: PinTheme(
              width: 45,
              height: 55,
              textStyle: outfitBold(fontSize: 24, color: theme.titleColor),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: primary, width: 2)),
              ),
            ),
            onChanged: (pin) {
              for (int i = 0; i < 6; i++) {
                controller.otpControllers[i].text = i < pin.length
                    ? pin[i]
                    : "";
              }
            },
          ),
          const SizedBox(height: 48),

          Obx(
            () => Text(
              controller.otpTimer.value > 0
                  ? 'Code expires in ${controller.formatTime(controller.otpTimer.value)}'
                  : 'Code expired! Please request a new one.',
              style: outfitRegular(
                fontSize: 14,
                color: controller.otpTimer.value > 0
                    ? theme.bodyColor
                    : errorRed,
              ),
            ),
          ),
          const SizedBox(height: 48),

          _buildBottomButton(
            text: 'Verify & Create Account',
            onTap: controller.verifyOtp,
            theme: theme,
            isLoading: controller.isLoading.value,
          ),
          const SizedBox(height: 24),

          Obx(
            () => GestureDetector(
              onTap: controller.canResend.value ? controller.resendOtp : null,
              child: Text(
                controller.canResend.value
                    ? "Didn't receive the code? Resend"
                    : "Resend in ${controller.formatTime(controller.otpTimer.value)}",
                style: outfitMedium(
                  fontSize: 14,
                  color: controller.canResend.value ? primary : theme.hintColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          GestureDetector(
            onTap: () => controller.step.value = 1,
            child: Text(
              '← Change email address',
              style: outfitRegular(fontSize: 14, color: theme.bodyColor),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildLabel(ThemeConfig theme, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: outfitMedium(fontSize: 14, color: theme.labelColor),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required ThemeConfig theme,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      textCapitalization: textCapitalization,
      inputFormatters: inputFormatters,
      style: outfitRegular(fontSize: 15, color: theme.titleColor),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: outfitRegular(fontSize: 14, color: theme.hintColor),
        prefixIcon: Icon(icon, color: theme.hintColor, size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: theme.inputBgColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: theme.inputBorderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: theme.inputBorderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
      ),
      keyboardType: keyboardType,
    );
  }

  Widget _buildBottomButton({
    required String text,
    required VoidCallback onTap,
    required ThemeConfig theme,
    required bool isLoading,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: GestureDetector(
        onTap: isLoading ? null : onTap,
        child: Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [gradientStart, gradientEnd],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: 0.3),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      color: white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(text, style: outfitBold(fontSize: 16, color: white)),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginLink(ThemeConfig theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Already have an account? ',
            style: outfitRegular(fontSize: 14, color: theme.bodyColor),
          ),
          GestureDetector(
            onTap: () => Get.back(),
            child: Text(
              'Login here',
              style: outfitBold(fontSize: 14, color: primary),
            ),
          ),
        ],
      ),
    );
  }
}
