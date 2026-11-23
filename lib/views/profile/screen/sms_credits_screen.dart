import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/profile/sms_credits_controller.dart';
import 'package:day_done/views/profile/bottomsheet/sms_credits_help_sheet.dart';
import 'package:day_done/views/profile/screen/sms_logs_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SmsCreditsScreen extends GetView<SmsCreditsController> {
  const SmsCreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    // Ensure controller is initialized
    Get.lazyPut(() => SmsCreditsController());

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBalanceCard(context),
                      const SizedBox(height: 32),
                      _buildSectionTitle('Purchase Credits', context),
                      const SizedBox(height: 16),
                      _buildPurchasePackage(
                        context: context,
                        credits: '50 Credits',
                        price: '£2.5',
                        pricePerCredit: '£0.05 per credit',
                        amount: 50,
                        priceValue: 2.5,
                      ),
                      const SizedBox(height: 24),
                      _buildPurchasePackage(
                        context: context,
                        credits: '100 Credits',
                        price: '£5',
                        pricePerCredit: '£0.05 per credit',
                        isPopular: true,
                        amount: 100,
                        priceValue: 5,
                      ),
                      const SizedBox(height: 24),
                      _buildPurchasePackage(
                        context: context,
                        credits: '500 Credits',
                        price: '£22.5',
                        pricePerCredit: '£0.045 per credit',
                        amount: 500,
                        priceValue: 22.5,
                      ),
                      const SizedBox(height: 32),
                      _buildSectionTitle('Quick Actions', context),
                      const SizedBox(height: 16),
                      _buildQuickAction(
                        context: context,
                        icon: Icons.description_outlined,
                        title: 'View SMS Log',
                        subtitle: 'View delivery status and message history',
                        onTap: () => Get.to(() => const SmsLogsScreen()),
                      ),
                      const SizedBox(height: 12),
                      _buildQuickAction(
                        context: context,
                        icon: Icons.help_outline,
                        title: 'Help & FAQ',
                        subtitle: 'Get help with SMS credits and messaging',
                        onTap: () {
                          Get.bottomSheet(
                            const SmsCreditsHelpSheet(),
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      _buildHowItWorks(context),
                      const SizedBox(height: 20),
                    ],
                  ),
                );
              }),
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
                color: theme.MsecondaryText,
                size: 20,
              ),
            ),
          ),
          Text(
            'SMS Credits',
            style: outfitMedium(fontSize: 22, color: theme.MprimaryText),
          ),
          const SizedBox(width: 44), // To balance the back button
        ],
      ),
    );
  }

  Widget _buildBalanceCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [gradientStart, gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: gradientStart.withOpacity(0.3),
            offset: const Offset(0, 8),
            blurRadius: 20,
            spreadRadius: -5,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${controller.credits.value}',
                style: outfitMedium(fontSize: 56, color: white),
              ),
              if (controller.isLowCredits)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.yellow,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Running low',
                        style: outfitRegular(
                          fontSize: 12,
                          color: white,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Credits Available',
            style: outfitRegular(fontSize: 16, color: white.withOpacity(0.8)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, BuildContext context) {
    final theme = ThemeConfig(context);
    return Text(
      title,
      style: outfitMedium(fontSize: 18, color: theme.MprimaryText),
    );
  }

  Widget _buildPurchasePackage({
    required String credits,
    required String price,
    required String pricePerCredit,
    required BuildContext context,
    required int amount,
    required double priceValue,
    bool isPopular = false,
  }) {
    final theme = ThemeConfig(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isPopular ? primary : theme.MstrokeColor,
              width: isPopular ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: primary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.toll_outlined,
                          color: primary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        credits,
                        style: outfitMedium(
                          fontSize: 20,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        price,
                        style: outfitMedium(fontSize: 22, color: primary),
                      ),
                      Text(
                        pricePerCredit,
                        style: outfitRegular(fontSize: 12, color: textGray),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Obx(() {
                final isThisLoading = controller.isPurchasing.value &&
                    controller.purchasingAmount.value == amount;
                return GestureDetector(
                  onTap: controller.isPurchasing.value
                      ? null
                      : () => controller.handlePurchase(amount, priceValue),
                  child: Container(
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(25),
                      gradient: LinearGradient(
                        colors: controller.isPurchasing.value && !isThisLoading
                            ? [
                                gradientStart.withOpacity(0.5),
                                gradientEnd.withOpacity(0.5),
                              ]
                            : [gradientStart, gradientEnd],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: gradientStart.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: isThisLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'Purchase',
                              style: outfitMedium(fontSize: 16, color: white),
                            ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        if (isPopular)
          Positioned(
            top: -12,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Popular',
                  style: outfitMedium(fontSize: 12, color: white),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.MstrokeColor),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: primary.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: primary, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: outfitMedium(
                      fontSize: 16,
                      color: theme.MprimaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: outfitRegular(
                      fontSize: 13,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: theme.MsecondaryText, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildHowItWorks(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How SMS Credits Work',
            style: outfitMedium(fontSize: 16, color: theme.MprimaryText),
          ),
          const SizedBox(height: 16),
          _buildHelpStep('1.', 'Purchase SMS credits using the packages above'),
          const SizedBox(height: 12),
          _buildHelpStep('2.', 'Each SMS sent to customers costs 1 credit'),
          const SizedBox(height: 12),
          _buildHelpStep('3.', 'Credits never expire and can be used anytime'),
          const SizedBox(height: 12),
          _buildHelpStep('4.', 'Send payment reminders with automatic links'),
        ],
      ),
    );
  }

  Widget _buildHelpStep(String number, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          number,
          style: outfitMedium(fontSize: 14, color: primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: outfitRegular(fontSize: 14, color: textGray),
          ),
        ),
      ],
    );
  }
}
