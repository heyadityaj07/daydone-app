import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:day_done/controller/owner/settings/contact_support_controller.dart';

class ContactSupportScreen extends GetView<ContactSupportController> {
  const ContactSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      'Have questions? We\'re here to help. Reach out to our UK-based support team.',
                      textAlign: TextAlign.center,
                      style: outfitRegular(fontSize: 14, color: textGray),
                    ),
                    const SizedBox(height: 32),
                    _buildInputField(
                      'Full Name',
                      'Enter your full name',
                      context,
                      controller: controller.nameController,
                    ),
                    const SizedBox(height: 20),
                    _buildInputField(
                      'Email',
                      'Enter your email',
                      context,
                      controller: controller.emailController,
                    ),
                    const SizedBox(height: 20),
                    _buildInputField(
                      'Message',
                      'Tell us how we can help...',
                      context,
                      maxLines: 5,
                      controller: controller.messageController,
                    ),
                    const SizedBox(height: 40),
                    Obx(
                      () => _buildSendMessageButton(
                        context,
                        controller.isLoading.value,
                        controller.submitContactForm,
                      ),
                    ),
                    const SizedBox(height: 48),
                    Text(
                      'Need Help?',
                      style: outfitRegular(fontSize: 14, color: textGray),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Our support team is here to assist you with any questions or issues.',
                      textAlign: TextAlign.center,
                      style: outfitRegular(fontSize: 13, color: textGray),
                    ),
                    const SizedBox(height: 24),
                    _buildEmailDirectlyButton(context),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.MstrokeColor),
                color: theme.McardBackground,
              ),
              child: Icon(
                Icons.arrow_back,
                color: theme.MprimaryText,
                size: 20,
              ),
            ),
          ),
          Text(
            'Get in Touch',
            style: outfitBold(fontSize: 20, color: theme.MprimaryText),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  Widget _buildInputField(
    String label,
    String hint,
    BuildContext context, {
    int maxLines = 1,
    TextEditingController? controller,
  }) {
    final theme = ThemeConfig(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
            filled: true,
            fillColor: theme.McardBackground,
            contentPadding: const EdgeInsets.all(16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: theme.MstrokeColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: theme.MstrokeColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSendMessageButton(
    BuildContext context,
    bool isLoading,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            colors: [gradientStart, gradientEnd],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          boxShadow: [
            BoxShadow(
              color: primary.withOpacity(0.3),
              blurRadius: 12,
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
              : Text(
                  'Send Message',
                  style: outfitMedium(fontSize: 16, color: white),
                ),
        ),
      ),
    );
  }

  Widget _buildEmailDirectlyButton(BuildContext context) {
    final theme = ThemeConfig(context);
    return GestureDetector(
      onTap: controller.emailSupportDirectly,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: theme.isDarkMode ? darkSecondaryBackground : accent4,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            'Email Us Directly',
            style: outfitMedium(fontSize: 16, color: primary),
          ),
        ),
      ),
    );
  }
}
