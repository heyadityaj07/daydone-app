import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/subscription_controller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/services/fcm_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SubscriptionGuard extends StatelessWidget {
  final Widget child;

  const SubscriptionGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final subscriptionController = Get.find<SubscriptionController>();

    return Obx(() {
      final status = subscriptionController.status.value;

      if (status.loading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }

      if (status.isAllowed) {
        return child;
      }

      return _SubscriptionBlockedScreen(status: status);
    });
  }
}

class _SubscriptionBlockedScreen extends StatelessWidget {
  final SubscriptionStatus status;

  const _SubscriptionBlockedScreen({required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final role = AppPreferences.getRole()?.toLowerCase();
    final isOwner = role == 'owner';

    return Scaffold(
      backgroundColor: theme.isDarkMode ? Colors.black : white,
      body: SafeArea(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeader(theme),
              const SizedBox(height: 40),
              _buildLogo(theme),
              const SizedBox(height: 24),
              _buildTitle(theme),
              const SizedBox(height: 12),
              _buildDescription(theme),
              const Spacer(),
              if (isOwner)
                _buildOwnerActions(theme)
              else
                _buildEmployeeActions(theme),
              const SizedBox(height: 16),
              _buildLogoutButton(theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeConfig theme) {
    return Column(
      children: [
        Text(
          status.businessName ?? "Business Access",
          style: outfitBold(fontSize: 20, color: theme.titleColor),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.red.withOpacity(0.1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            "Access Restricted",
            style: outfitMedium(fontSize: 12, color: Colors.red),
          ),
        ),
      ],
    );
  }

  Widget _buildLogo(ThemeConfig theme) {
    return Image.asset(
      theme.isDarkMode
          ? 'assets/images/darkmode/darkmode_logo.png'
          : 'assets/images/Logo.png',
      width: 180,
      errorBuilder: (c, e, s) => const SizedBox(height: 40),
    );
  }

  Widget _buildTitle(ThemeConfig theme) {
    String title;
    switch (status.reason) {
      case 'payment_failed':
        title = "Payment Required";
        break;
      case 'trial_expired':
      case 'cancelled':
      default:
        title = "Your access has ended";
        break;
    }

    return Text(
      title,
      style: outfitBold(fontSize: 24, color: theme.titleColor),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildDescription(ThemeConfig theme) {
    String desc;
    switch (status.reason) {
      case 'payment_failed':
        desc =
            "We couldn't process your last payment. Please update your payment method to restore access.";
        break;
      case 'trial_expired':
      case 'cancelled':
      default:
        desc =
            "Your access to DayDone is no longer available. We've sent more information and next steps to your registered email address.";
        break;
    }

    return Text(
      desc,
      style: outfitRegular(fontSize: 15, color: theme.bodyColor),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildOwnerActions(ThemeConfig theme) {
    return Column(
      children: [
        // Obx(() {
        //   final editController = Get.isRegistered<EditProfileController>()
        //       ? Get.find<EditProfileController>()
        //       : Get.put(EditProfileController());

        //   return ElevatedButton(
        //     onPressed: editController.isLoading.value
        //         ? null
        //         : () => editController.manageSubscription(),
        //     style: ElevatedButton.styleFrom(
        //       backgroundColor: bluecolor,
        //       foregroundColor: Colors.white,
        //       minimumSize: const Size(double.infinity, 54),
        //       shape: RoundedRectangleBorder(
        //         borderRadius: BorderRadius.circular(12),
        //       ),
        //       elevation: 0,
        //     ),
        //     child: editController.isLoading.value
        //         ? const SizedBox(
        //             height: 24,
        //             width: 24,
        //             child: CircularProgressIndicator(
        //               color: Colors.white,
        //               strokeWidth: 3,
        //             ),
        //           )
        //         : Text(
        //             "Manage Subscription",
        //             style: outfitBold(fontSize: 16, color: Colors.white),
        //           ),
        //   );
        // }),
        const SizedBox(height: 12),
        Text(
          "Manage your billing and plan settings in the portal",
          style: outfitRegular(
            fontSize: 12,
            color: theme.bodyColor.withOpacity(0.6),
          ),
        ),
      ],
    );
  }

  Widget _buildEmployeeActions(ThemeConfig theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          Icon(
            Icons.admin_panel_settings_outlined,
            color: theme.bodyColor,
            size: 24,
          ),
          const SizedBox(height: 12),
          Text(
            "Contact your Administrator",
            style: outfitBold(fontSize: 16, color: theme.titleColor),
          ),
          const SizedBox(height: 4),
          Text(
            "Your business subscription needs attention. Please contact your administrator to restore access.",
            style: outfitRegular(fontSize: 13, color: theme.bodyColor),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton(ThemeConfig theme) {
    return TextButton.icon(
      onPressed: () async {
        // Clear FCM token and badge
        await FCMService.instance.clearTokenOnLogout();
        await FirebaseAuth.instance.signOut();
        await AppPreferences.clearUserSession();
        Get.offAllNamed('/splash');
      },
      icon: const Icon(Icons.logout, size: 20, color: Colors.red),
      label: Text(
        "Sign Out",
        style: outfitMedium(fontSize: 15, color: Colors.red),
      ),
    );
  }
}
