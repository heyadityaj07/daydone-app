import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:day_done/controller/subscription_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PlanFeatureGate extends StatelessWidget {
  final String featureKey;
  final Widget child;
  final String? message;

  const PlanFeatureGate({
    super.key,
    required this.featureKey,
    required this.child,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    final subscriptionController = Get.find<SubscriptionController>();

    return Obx(() {
      final isEnabled = subscriptionController.isFeatureEnabled(featureKey);

      if (isEnabled) {
        return child;
      }

      // Feature is disabled - show greyed out version
      return Stack(
        children: [
          Opacity(
            opacity: 0.4,
            child: AbsorbPointer(child: child),
          ),
          Positioned.fill(
            child: GestureDetector(
              onTap: () => _showUpgradePrompt(context, featureKey),
              behavior: HitTestBehavior.opaque,
              child: const SizedBox.shrink(),
            ),
          ),
        ],
      );
    });
  }

  void _showUpgradePrompt(BuildContext context, String featureKey) {
    final theme = ThemeConfig(context);
    final subscriptionController = Get.find<SubscriptionController>();
    final currentPlan = subscriptionController.status.value.plan.toUpperCase();
    
    String requiredPlan = "TRADE";
    if (['customer_reschedule', 'bulk_invoice', 'productivity_reporting'].contains(featureKey)) {
      requiredPlan = "PRO";
    }

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.MprimaryBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                color: Color(0xFF6366F1),
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "Feature Locked",
              style: outfitBold(fontSize: 22, color: theme.MprimaryText),
            ),
            const SizedBox(height: 8),
            Text(
              message ?? "This feature is available on the $requiredPlan plan. You are currently on the $currentPlan plan.",
              style: outfitRegular(fontSize: 15, color: theme.MsecondaryText),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Get.back();
                final editController = Get.isRegistered<EditProfileController>()
                    ? Get.find<EditProfileController>()
                    : Get.put(EditProfileController());
                editController.manageSubscription();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text("View Plans & Upgrade", style: outfitBold(fontSize: 16)),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Get.back(),
              child: Text(
                "Maybe Later",
                style: outfitMedium(fontSize: 15, color: theme.MsecondaryText),
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }
}
