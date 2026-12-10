import 'package:cached_network_image/cached_network_image.dart';
import 'package:day_done/configure/api_config.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/widget/AppSwitch.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../configure/frontfamily.dart';
import '../../../configure/theme_helper.dart';
import '../bottomsheet/edit_bank_details_sheet.dart';
import '../bottomsheet/edit_business_profile_sheet.dart';
import '../bottomsheet/edit_vat_settings_sheet.dart';
import '../bottomsheet/quickbooks_settings_sheet.dart';
import '../bottomsheet/quote_validity_period_sheet.dart';
import '../bottomsheet/xero_payment_accounts_sheet.dart';
import '../bottomsheet/xero_settings_sheet.dart';

class ProfileBusinessDetailsScreen extends GetView<EditProfileController> {
  const ProfileBusinessDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuild the complete page when a Light/Dark/System option is tapped so
    // every card, label and icon receives the same active theme.
    return Obx(() {
      // Read the observable so GetX registers this Obx for theme rebuilds
      final _ = controller.currentThemeMode.value;
      final theme = ThemeConfig(context);
      return Scaffold(
        backgroundColor: theme.currentBgColor,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Ensure listener is active
                Builder(
                  builder: (context) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      controller.startTenantListener();
                    });
                    return const SizedBox.shrink();
                  },
                ),
                // Header
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.cardBg,
                          border: Border.all(color: theme.dividerColor),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.arrow_back, color: theme.titleColor),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          "Profile",
                          style: outfitBold(
                            fontSize: 20,
                            color: theme.titleColor,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 40), // Balance
                  ],
                ),
                SizedBox(height: 24),

                // User Info
                Row(
                  children: [
                    Container(
                      height: 56,
                      width: 56,
                      decoration: BoxDecoration(
                        color: Color(
                          0xFF8B5CF6,
                        ).withOpacity(theme.isDarkMode ? 0.1 : 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.person,
                        color: Color(0xFF8B5CF6),
                        size: 32,
                      ),
                    ),
                    SizedBox(width: 12),
                    Obx(() {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            controller.userName.value.isEmpty
                                ? "User"
                                : controller.userName.value,
                            style: outfitBold(
                              fontSize: 18,
                              color: theme.titleColor,
                            ),
                          ),
                          Text(
                            controller.userEmail.value.isEmpty
                                ? "No Email"
                                : controller.userEmail.value,
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.bodyColor,
                            ),
                          ),
                        ],
                      );
                    }),

                    Spacer(),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.badgeBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "Active",
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.badgeText,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 24),
                _buildSectionHeader(
                  "APPEARANCE",
                  "",
                  onEditTap: () {},
                  theme: theme,
                ),
                const SizedBox(height: 12),
                Obx(
                  () => Container(
                    padding: EdgeInsets.all(16),
                    decoration: _cardDecoration(theme: theme),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _appearanceOption("Light", theme, ThemeMode.light),
                        _appearanceOption("Dark", theme, ThemeMode.dark),
                        _appearanceOption("System", theme, ThemeMode.system),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 24),

                // Tabs
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: 15,
                    children: [
                      _buildTabButton(
                        controller,
                        "Business Details",
                        0,
                        theme: theme,
                      ),
                      if (AppPreferences.getRole()?.toLowerCase() != 'manager')
                        _buildTabButton(
                          controller,
                          "Payments",
                          1,
                          theme: theme,
                        ),
                      // if (AppPreferences.getRole()?.toLowerCase() == 'owner')
                      //   _buildTabButton(
                      //     controller,
                      //     "Subscription",
                      //     2,
                      //     theme: theme,
                      //   ),
                      // _buildTabButton(controller, "Marketing", 3, theme: theme),
                    ],
                  ),
                ),
                SizedBox(height: 24),

                // Content based on selected tab
                Obx(() {
                  if (controller.selectedTab.value == 0) {
                    return _buildBusinessDetails(theme: theme);
                  } else if (controller.selectedTab.value == 1) {
                    return _buildPaymentsTab(theme: theme);
                  } else if (controller.selectedTab.value == 2) {
                    return _buildSubscriptionTab(theme: theme);
                  }
                  //  else if (controller.selectedTab.value == 3) {
                  //   return _buildMarketingDetails(theme: theme);
                  // }
                  return SizedBox.shrink();
                }),

                _buildSharedBottomSections(theme),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildSharedBottomSections(ThemeConfig theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 24),
        // // Quick Actions
        // if (AppPreferences.getRole() != 'manager') ...[
        //   _buildSectionHeader("QUICK ACTIONS", "", theme: theme),
        // ],
        // SizedBox(height: 12),
        // Row(
        //   children: [
        //     if (AppPreferences.getRole() != 'manager') ...[
        //       OutlinedButton.icon(
        //         onPressed: () => Get.bottomSheet(
        //           EditBusinessProfileSheet(),
        //           isScrollControlled: true,
        //           backgroundColor: Colors.transparent,
        //         ),
        //         icon: Icon(
        //           Icons.edit_outlined,
        //           size: 14,
        //           color: theme.titleColor,
        //         ),
        //         label: Text(
        //           "Edit Profile",
        //           style: outfitMedium(fontSize: 13, color: theme.titleColor),
        //         ),
        //         style: OutlinedButton.styleFrom(
        //           side: BorderSide(color: theme.dividerColor),
        //           shape: RoundedRectangleBorder(
        //             borderRadius: BorderRadius.circular(20),
        //           ),
        //           padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        //         ),
        //       ),
        //       SizedBox(width: 8),
        //     ],
        if (AppPreferences.getRole() != 'manager') ...[
          OutlinedButton.icon(
            onPressed: () => Get.toNamed(Routes.privacyPolicy),
            icon: Icon(
              Icons.shield_outlined,
              size: 14,
              color: theme.titleColor,
            ),
            label: Text(
              "Privacy Policy",
              style: outfitMedium(fontSize: 13, color: theme.titleColor),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: theme.dividerColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
          ),
        ],
        //   ],
        // ),
        if (AppPreferences.getRole() != 'manager') ...[SizedBox(height: 24)],
        // Profile Information
        _buildSectionHeader("PROFILE INFORMATION", "", theme: theme),
        SizedBox(height: 12),
        Obx(
          () => Container(
            padding: EdgeInsets.all(16),
            decoration: _cardDecoration(theme: theme),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Created At",
                      style: outfitRegular(
                        fontSize: 14,
                        color: theme.bodyColor,
                      ),
                    ),
                    Text(
                      controller.createdAt.value.isEmpty
                          ? "N/A"
                          : controller.createdAt.value,
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.titleColor,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Account type",
                      style: outfitRegular(
                        fontSize: 14,
                        color: theme.bodyColor,
                      ),
                    ),
                    Text(
                      controller.accountType.value.isEmpty
                          ? "Business Owner"
                          : controller.accountType.value,
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.titleColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 40),
      ],
    );
  }

  Widget _appearanceOption(String label, ThemeConfig theme, ThemeMode mode) {
    // We use the controller's reactive theme mode to ensure it redraws instantly
    final bool isSelected = controller.currentThemeMode.value == mode;

    return GestureDetector(
      onTap: () {
        controller.updateThemeMode(mode);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected ? theme.activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? theme.activeColor : theme.dividerColor,
          ),
        ),
        child: Text(
          label,
          style: outfitMedium(
            fontSize: 12,
            color: isSelected ? white : theme.bodyColor,
          ),
        ),
      ),
    );
  }

  Widget _buildBusinessDetails({required ThemeConfig theme}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Business Information Section
        _buildSectionHeader(
          "BUSINESS INFORMATION",
          "Edit",
          theme: theme,
          onEditTap: () => Get.bottomSheet(
            EditBusinessProfileSheet(),
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
          ),
        ),
        SizedBox(height: 12),
        Container(
          padding: EdgeInsets.all(16),
          decoration: _cardDecoration(theme: theme),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    height: 48,
                    width: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.secondaryBg,
                      border: Border.all(color: theme.dividerColor),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: controller.logoUrl.value.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: controller.logoUrl.value,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: theme.activeColor,
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Icon(
                              Icons.add_a_photo_outlined,
                              color: theme.isDarkMode
                                  ? Colors.white54
                                  : Colors.grey,
                              size: 24,
                            ),
                          )
                        : Icon(
                            Icons.add_a_photo_outlined,
                            color: theme.isDarkMode
                                ? Colors.white54
                                : Colors.grey,
                            size: 24,
                          ),
                  ),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Company",
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.bodyColor.withOpacity(0.7),
                        ),
                      ),
                      Text(
                        controller.businessName.value.isEmpty
                            ? "No Name"
                            : controller.businessName.value,
                        style: outfitBold(
                          fontSize: 16,
                          color: theme.titleColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 16),

              if (controller.address.value.isNotEmpty)
                _buildIconTextRow(
                  Icons.location_on_outlined,
                  controller.address.value,
                  theme: theme,
                ),
              SizedBox(height: 8),
              _buildIconTextRow(
                Icons.phone_outlined,
                controller.businessPhone.value.isEmpty
                    ? "No Phone"
                    : controller.businessPhone.value,
                theme: theme,
              ),
              SizedBox(height: 8),
              Obx(
                () => _buildIconTextRow(
                  Icons.people_outlined,
                  controller.employeeLimit.value == 0
                      ? '${controller.employeeCount.value} / Unlimited Employees'
                      : '${controller.employeeCount.value} / ${controller.employeeLimit.value} Employees',
                  theme: theme,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 24),

        // Accounting Software
        Text(
          "ACCOUNTING SOFTWARE",
          style: outfitRegular(fontSize: 12, color: theme.bodyColor),
        ),
        SizedBox(height: 12),
        Obx(
          () => Container(
            padding: EdgeInsets.all(16),
            decoration: _cardDecoration(theme: theme).copyWith(
              border: Border.all(
                color: controller.isAccountingConnected.value
                    ? Colors.green.withOpacity(0.5)
                    : theme.dividerColor,
              ),
            ),
            child: Column(
              children: [
                // QuickBooks
                Opacity(
                  opacity:
                      controller.isAccountingConnected.value &&
                          controller.accountingProvider.value != 'quickbooks'
                      ? 0.5
                      : 1.0,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 40,
                        width: 40,
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(
                            theme.isDarkMode ? 0.1 : 0.05,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                height: 2,
                                width: 20,
                                color: Colors.blue,
                              ),
                              SizedBox(height: 3),
                              Container(
                                height: 2,
                                width: 20,
                                color: Colors.blue,
                              ),
                              SizedBox(height: 3),
                              Container(
                                height: 2,
                                width: 20,
                                color: Colors.blue,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  "QuickBooks Online",
                                  style: outfitMedium(
                                    fontSize: 16,
                                    color: theme.titleColor,
                                  ),
                                ),
                                Spacer(),
                                if (controller.isAccountingConnected.value &&
                                    controller.accountingProvider.value ==
                                        'quickbooks')
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      "Connected",
                                      style: outfitRegular(
                                        fontSize: 10,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (controller.isAccountingConnected.value &&
                                controller.accountingProvider.value ==
                                    'quickbooks') ...[
                              Text(
                                "Last synced: ${controller.accountingLastSyncedAt.value}",
                                style: outfitRegular(
                                  fontSize: 12,
                                  color: theme.bodyColor.withOpacity(0.7),
                                ),
                              ),
                              SizedBox(height: 8),
                              Row(
                                children: [
                                  Text(
                                    "Auto-sync: ${controller.accountingAutoSync.value ? 'ON' : 'OFF'}",
                                    style: outfitMedium(
                                      fontSize: 12,
                                      color: theme.badgeText,
                                    ),
                                  ),
                                  Spacer(),
                                  GestureDetector(
                                    onTap: () {
                                      Get.bottomSheet(
                                        QuickBooksSettingsSheet(),
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                      );
                                    },
                                    child: Text(
                                      "Settings",
                                      style: outfitMedium(
                                        fontSize: 12,
                                        color: theme.linkColor,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  GestureDetector(
                                    onTap: () =>
                                        controller.disconnectAccounting(),
                                    child: Text(
                                      "Disconnect",
                                      style: outfitMedium(
                                        fontSize: 12,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ] else ...[
                              SizedBox(height: 4),
                              GestureDetector(
                                onTap: () {
                                  if (!controller.isAccountingLoading.value &&
                                      !controller.isAccountingConnected.value) {
                                    controller.connectAccounting('quickbooks');
                                  }
                                },
                                child: Text(
                                  "Connect QuickBooks",
                                  style: outfitMedium(
                                    fontSize: 14,
                                    color: theme.linkColor,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 32, color: theme.dividerColor),
                // Xero
                Opacity(
                  opacity:
                      controller.isAccountingConnected.value &&
                          controller.accountingProvider.value != 'xero'
                      ? 0.5
                      : 1.0,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 40,
                        width: 40,
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(
                            theme.isDarkMode ? 0.1 : 0.05,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.receipt, color: Colors.blue),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  "Xero",
                                  style: outfitMedium(
                                    fontSize: 16,
                                    color: theme.titleColor,
                                  ),
                                ),
                                Spacer(),
                                if (controller.isAccountingConnected.value &&
                                    controller.accountingProvider.value ==
                                        'xero')
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      "Connected",
                                      style: outfitRegular(
                                        fontSize: 10,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            Text(
                              "Sync invoices, customers, and payments",
                              style: outfitRegular(
                                fontSize: 12,
                                color: theme.bodyColor,
                              ),
                            ),
                            SizedBox(height: 8),
                            if (controller.isAccountingConnected.value &&
                                controller.accountingProvider.value ==
                                    'xero') ...[
                              if (controller.accountingIntegrationError.value.isNotEmpty) ...[
                                Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.error_outline, size: 14, color: Colors.red),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          controller.accountingIntegrationError.value,
                                          style: outfitRegular(fontSize: 11, color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              GestureDetector(
                                onTap: () {
                                  controller.checkXeroPaymentAccount();
                                  Get.bottomSheet(
                                    const XeroPaymentAccountsSheet(),
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                  );
                                },
                                child: Obx(() {
                                    final code = controller.accountingPaymentAccountCode.value;
                                    final accId = controller.accountingPaymentAccountId.value;
                                    final name = controller.accountingPaymentAccountName.value;
                                    final warning = controller.xeroPaymentAccountWarning.value;
                                    final bool isConfigured =
                                        (code.isNotEmpty || accId.isNotEmpty) &&
                                        warning.isEmpty;
                                    final String accountLabel = name.isNotEmpty
                                        ? (code.isNotEmpty && code != accId
                                            ? "$code — $name"
                                            : name)
                                        : (code.isNotEmpty ? code : "Not configured");
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: isConfigured
                                            ? primary.withValues(alpha: 0.08)
                                            : Colors.orange.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: isConfigured
                                              ? primary.withValues(alpha: 0.3)
                                              : Colors.orange.withValues(alpha: 0.4),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isConfigured
                                                ? Icons.account_balance
                                                : Icons.warning_amber_rounded,
                                            size: 14,
                                            color: isConfigured
                                                ? primary
                                                : Colors.orange,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              warning.isNotEmpty
                                                  ? warning
                                                  : isConfigured
                                                  ? "Payment Account: $accountLabel"
                                                  : "Payment Account: Not configured",
                                              style: outfitMedium(
                                                fontSize: 11,
                                                color: isConfigured
                                                    ? primary
                                                    : Colors.orange.shade800,
                                              ),
                                            ),
                                          ),
                                          Icon(
                                            Icons.chevron_right,
                                            size: 14,
                                            color: isConfigured
                                                ? primary
                                                : Colors.orange,
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    "Auto-sync: ${controller.accountingAutoSync.value ? 'ON' : 'OFF'}",
                                    style: outfitMedium(
                                      fontSize: 12,
                                      color: theme.badgeText,
                                    ),
                                  ),
                                  Spacer(),
                                  GestureDetector(
                                    onTap: () {
                                      Get.bottomSheet(
                                        const XeroSettingsSheet(),
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        ignoreSafeArea: false,
                                      );
                                    },
                                    child: Text(
                                      "Settings",
                                      style: outfitMedium(
                                        fontSize: 12,
                                        color: theme.linkColor,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  GestureDetector(
                                    onTap: () =>
                                        controller.disconnectAccounting(),
                                    child: Text(
                                      "Disconnect",
                                      style: outfitMedium(
                                        fontSize: 12,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ] else ...[
                              // The backend disconnects on a failed token
                              // refresh and records why.
                              if (controller.accountingProvider.value ==
                                      'xero' &&
                                  controller
                                      .accountingIntegrationError
                                      .value
                                      .isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    controller.accountingIntegrationError.value,
                                    style: outfitRegular(
                                      fontSize: 11,
                                      color: Colors.red,
                                    ),
                                  ),
                                ),
                              GestureDetector(
                                onTap: () {
                                  if (!controller.isAccountingLoading.value &&
                                      !controller.isAccountingConnected.value) {
                                    controller.connectAccounting('xero');
                                  }
                                },
                                child: Text(
                                  "Connect Xero",
                                  style: outfitMedium(
                                    fontSize: 14,
                                    color: theme.linkColor,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 24),

        // Quote Validity Period
        _buildSectionHeader(
          "QUOTE VALIDITY PERIOD",
          "Edit",
          theme: theme,
          onEditTap: () => Get.bottomSheet(
            QuoteValidityPeriodSheet(),
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
          ),
        ),
        SizedBox(height: 12),
        Obx(() {
          int days = controller.quoteValidityDays.value;
          DateTime now = DateTime.now();
          DateTime validityDate = now.add(Duration(days: days));
          String previewDate = DateFormat('d MMMM yyyy').format(validityDate);

          return Container(
            decoration: _cardDecoration(theme: theme),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.secondaryBg,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Current Setting",
                            style: outfitRegular(
                              fontSize: 12,
                              color: theme.bodyColor.withOpacity(0.7),
                            ),
                          ),
                          Text(
                            "$days days",
                            style: outfitBold(
                              fontSize: 18,
                              color: Colors.purple,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            "Example Valid Until",
                            style: outfitRegular(
                              fontSize: 12,
                              color: theme.bodyColor.withOpacity(0.7),
                            ),
                          ),
                          Text(
                            previewDate,
                            style: outfitBold(
                              fontSize: 14,
                              color: theme.titleColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "How it works:",
                        style: outfitMedium(
                          fontSize: 12,
                          color: theme.bodyColor,
                        ),
                      ),
                      SizedBox(height: 4),
                      _buildBulletPoint(
                        "All new quotes will automatically expire after $days days",
                        theme: theme,
                      ),
                      _buildBulletPoint(
                        "The \"Valid Until\" date on quotes is calculated from the date sent",
                        theme: theme,
                      ),
                      _buildBulletPoint(
                        "Existing quotes are not affected by changes to this setting",
                        theme: theme,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
        SizedBox(height: 24),

        // Communication Preferences
        _buildSectionHeader(
          "COMMUNICATION PREFERENCES",
          "Save",
          theme: theme,
          onEditTap: () => controller.updateCommunicationPreferences(),
        ),
        SizedBox(height: 12),
        Obx(
          () => Container(
            padding: EdgeInsets.all(16),
            decoration: _cardDecoration(theme: theme),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (controller.isTrial.value) ...[
                  Container(
                    margin: EdgeInsets.only(bottom: 16),
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Colors.amber.shade700,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: InkWell(
                            onTap: () => Get.toNamed(Routes.smscredit),
                            child: RichText(
                              text: TextSpan(
                                style: outfitMedium(
                                  fontSize: 12,
                                  color: Colors.amber.shade900,
                                ),
                                children: [
                                  const TextSpan(
                                    text:
                                        "NOTE: SMS text notifications require credits (ADDON). Tap here to visit the ",
                                  ),
                                  TextSpan(
                                    text: "SMS Addon page",
                                    style:
                                        outfitBold(
                                          fontSize: 12,
                                          color: const Color(0xFF6366F1),
                                        ).copyWith(
                                          decoration: TextDecoration.underline,
                                        ),
                                  ),
                                  const TextSpan(text: " to purchase credits."),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Text(
                  "Choose how you want to send quotes, invoices, and payment reminders to your customers",
                  style: outfitRegular(fontSize: 12, color: theme.bodyColor),
                ),
                SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Quotes
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.purple.shade50.withOpacity(
                          theme.isDarkMode ? 0.05 : 0.5,
                        ),
                        border: Border.all(
                          color: Colors.purple.shade200,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.receipt_long,
                                color: Colors.purple.shade600,
                                size: 16,
                              ),
                              SizedBox(width: 6),
                              Text(
                                "Quotes",
                                style: outfitMedium(
                                  fontSize: 14,
                                  color: theme.titleColor,
                                ),
                              ),
                            ],
                          ),

                          SizedBox(height: 10),
                          _buildStyledCheckboxOption(
                            title: "Email",
                            subtitle: "Detailed quotes",
                            icon: Icons.mail_outline,
                            value: controller.quoteEmail.value,
                            onTap: (v) => controller.quoteEmail.value = v!,
                            activeColor: Colors.purple,
                            theme: theme,
                          ),
                          SizedBox(height: 6),
                          _buildStyledCheckboxOption(
                            title: "SMS",
                            subtitle: "Quick text",
                            icon: Icons.chat_bubble_outline,
                            value: controller.quoteSms.value,
                            onTap: (v) => controller.quoteSms.value = v!,
                            activeColor: Colors.purple,
                            theme: theme,
                            disabled: controller.isTrial.value,
                            badgeText: controller.isTrial.value
                                ? "ADDON"
                                : null,
                            onDisabledTap: controller.isTrial.value
                                ? () => Get.toNamed(Routes.smscredit)
                                : null,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 12),
                    // Invoices
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50.withOpacity(
                          theme.isDarkMode ? 0.05 : 0.5,
                        ),
                        border: Border.all(
                          color: Colors.blue.shade200,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.credit_card,
                                color: Colors.blue.shade600,
                                size: 16,
                              ),
                              SizedBox(width: 6),
                              Text(
                                "Invoices",
                                style: outfitMedium(
                                  fontSize: 14,
                                  color: theme.titleColor,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 10),
                          _buildStyledCheckboxOption(
                            title: "Email",
                            subtitle: "With payment links",
                            icon: Icons.mail_outline,
                            value: controller.invoiceEmail.value,
                            onTap: (v) => controller.invoiceEmail.value = v!,
                            activeColor: Colors.blue,
                            theme: theme,
                          ),
                          SizedBox(height: 6),
                          _buildStyledCheckboxOption(
                            title: "SMS",
                            subtitle: "Quick text",
                            icon: Icons.chat_bubble_outline,
                            value: controller.invoiceSms.value,
                            onTap: (v) => controller.invoiceSms.value = v!,
                            activeColor: Colors.blue,
                            theme: theme,
                            disabled: controller.isTrial.value,
                            badgeText: controller.isTrial.value
                                ? "ADDON"
                                : null,
                            onDisabledTap: controller.isTrial.value
                                ? () => Get.toNamed(Routes.smscredit)
                                : null,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 12),
                    // Reminders
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50.withOpacity(
                          theme.isDarkMode ? 0.05 : 0.5,
                        ),
                        border: Border.all(
                          color: Colors.red.shade200,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.notifications_none,
                                color: Colors.red.shade600,
                                size: 16,
                              ),
                              SizedBox(width: 6),
                              Text(
                                "Reminders",
                                style: outfitMedium(
                                  fontSize: 14,
                                  color: theme.titleColor,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 10),
                          _buildStyledCheckboxOption(
                            title: "Email",
                            subtitle: "Payment reminders",
                            icon: Icons.mail_outline,
                            value: controller.reminderEmail.value,
                            onTap: (v) => controller.reminderEmail.value = v!,
                            activeColor: Colors.red,
                            theme: theme,
                          ),
                          SizedBox(height: 6),
                          _buildStyledCheckboxOption(
                            title: "SMS",
                            subtitle: "Quick text",
                            icon: Icons.chat_bubble_outline,
                            value: controller.reminderSms.value,
                            onTap: (v) => controller.reminderSms.value = v!,
                            activeColor: Colors.red,
                            theme: theme,
                            disabled: controller.isTrial.value,
                            badgeText: controller.isTrial.value
                                ? "ADDON"
                                : null,
                            onDisabledTap: controller.isTrial.value
                                ? () => Get.toNamed(Routes.smscredit)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50.withOpacity(
                      theme.isDarkMode ? 0.05 : 1.0,
                    ),
                    border: Border.all(color: Colors.blue.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.blue.shade600,
                        size: 16,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RichBullet(
                              boldText: "Quotes: ",
                              normalText:
                                  "Send quotations for customer approval with accept/reject options",
                              theme: theme,
                            ),
                            RichBullet(
                              boldText: "Invoices: ",
                              normalText:
                                  "Send invoices after work completion with payment links",
                              theme: theme,
                            ),
                            RichBullet(
                              boldText: "Reminders: ",
                              normalText:
                                  "Manually send payment reminders for outstanding balances",
                              theme: theme,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 24),

        // Automatic Reminders
        _buildSectionHeader(
          "AUTOMATIC REMINDERS",
          "Save",
          theme: theme,
          onEditTap: () => controller.updateReminderSettings(),
        ),
        SizedBox(height: 12),
        Obx(
          () => Column(
            children: [
              // Quote Reminders
              Container(
                padding: EdgeInsets.all(16),
                decoration: _cardDecoration(theme: theme).copyWith(
                  border: Border.all(
                    color: controller.quoteRemindersEnabled.value
                        ? Colors.purple.withOpacity(0.3)
                        : theme.dividerColor,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.receipt_outlined,
                              color: Colors.purple,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              "Quote Reminders",
                              style: outfitMedium(
                                fontSize: 16,
                                color: theme.titleColor,
                              ),
                            ),
                          ],
                        ),
                        AppSwitch(
                          value: controller.quoteRemindersEnabled.value,
                          onChanged: (v) =>
                              controller.quoteRemindersEnabled.value = v,
                          activeColor: white,
                          activeTrackColor: theme.switchActiveTrack,
                          inactiveThumbColor: white,
                          inactiveTrackColor: theme.switchInactiveTrack,
                        ),
                      ],
                    ),
                    if (controller.quoteRemindersEnabled.value) ...[
                      const SizedBox(height: 16),
                      Text(
                        "Send reminders after *",
                        style: outfitMedium(
                          fontSize: 13,
                          color: theme.bodyColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildReminderDaySelector(
                        days: controller.quoteReminderDays,
                        presets: const [3, 7, 14],
                        customController:
                            controller.quoteReminderDaysController,
                        activeColor: Colors.purple,
                        theme: theme,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "One reminder is sent for each selected day if the customer hasn't responded",
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.bodyColor,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "Send reminder via *",
                        style: outfitMedium(
                          fontSize: 13,
                          color: theme.bodyColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildDetailedCheckbox(
                        title: "Email",
                        subtitle: "Send detailed email reminder",
                        icon: Icons.mail_outline,
                        value: controller.quoteReminderEmail.value,
                        onChanged: (v) =>
                            controller.quoteReminderEmail.value = v!,
                        theme: theme,
                        activeColor: Colors.purple,
                      ),
                      const SizedBox(height: 8),
                      _buildDetailedCheckbox(
                        title: "SMS",
                        subtitle: "Send quick text reminder",
                        icon: Icons.chat_bubble_outline,
                        value: controller.quoteReminderSms.value,
                        onChanged: (v) =>
                            controller.quoteReminderSms.value = v!,
                        theme: theme,
                        activeColor: Colors.purple,
                        disabled: controller.isTrial.value,
                        badgeText: controller.isTrial.value ? "ADDON" : null,
                        onDisabledTap: controller.isTrial.value
                            ? () => Get.toNamed(Routes.smscredit)
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Invoice Reminders
              Container(
                padding: EdgeInsets.all(16),
                decoration: _cardDecoration(theme: theme).copyWith(
                  border: Border.all(
                    color: controller.invoiceRemindersEnabled.value
                        ? Colors.blue.withOpacity(0.3)
                        : theme.dividerColor,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.credit_card_outlined,
                              color: Colors.blue,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              "Invoice Reminders",
                              style: outfitMedium(
                                fontSize: 16,
                                color: theme.titleColor,
                              ),
                            ),
                          ],
                        ),
                        AppSwitch(
                          value: controller.invoiceRemindersEnabled.value,
                          onChanged: (v) =>
                              controller.invoiceRemindersEnabled.value = v,
                          activeColor: white,
                          activeTrackColor: theme.switchActiveTrack,
                          inactiveThumbColor: white,
                          inactiveTrackColor: theme.switchInactiveTrack,
                        ),
                      ],
                    ),
                    if (controller.invoiceRemindersEnabled.value) ...[
                      const SizedBox(height: 16),
                      Text(
                        "Send reminders after *",
                        style: outfitMedium(
                          fontSize: 13,
                          color: theme.bodyColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildReminderDaySelector(
                        days: controller.invoiceReminderDays,
                        presets: const [7, 14, 21, 30],
                        customController:
                            controller.invoiceReminderDaysController,
                        activeColor: Colors.blue,
                        theme: theme,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "One reminder is sent for each selected day while the invoice remains unpaid",
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.bodyColor,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "Send reminder via *",
                        style: outfitMedium(
                          fontSize: 13,
                          color: theme.bodyColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildDetailedCheckbox(
                        title: "Email",
                        subtitle: "Send detailed email reminder",
                        icon: Icons.mail_outline,
                        value: controller.invoiceReminderEmail.value,
                        onChanged: (v) =>
                            controller.invoiceReminderEmail.value = v!,
                        theme: theme,
                        activeColor: Colors.blue,
                      ),
                      const SizedBox(height: 8),
                      _buildDetailedCheckbox(
                        title: "SMS",
                        subtitle: "Send quick text reminder",
                        icon: Icons.chat_bubble_outline,
                        value: controller.invoiceReminderSms.value,
                        onChanged: (v) =>
                            controller.invoiceReminderSms.value = v!,
                        theme: theme,
                        activeColor: Colors.blue,
                        disabled: controller.isTrial.value,
                        badgeText: controller.isTrial.value ? "ADDON" : null,
                        onDisabledTap: controller.isTrial.value
                            ? () => Get.toNamed(Routes.smscredit)
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 24),

        // Invoicing Automation
        _buildSectionHeader(
          "INVOICING AUTOMATION",
          "Save",
          theme: theme,
          onEditTap: () => controller.updateAutomationSettings(),
        ),
        SizedBox(height: 12),
        Obx(
          () => Container(
            padding: EdgeInsets.all(16),
            decoration: _cardDecoration(theme: theme),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Send Invoice on Complete",
                            style: outfitMedium(
                              fontSize: 14,
                              color: theme.titleColor,
                            ),
                          ),
                          Text(
                            "Invoices are sent automatically when job is marked complete",
                            style: outfitRegular(
                              fontSize: 11,
                              color: theme.bodyColor.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSwitch(
                      value: controller.sendInvoiceOnComplete.value,
                      onChanged: (v) =>
                          controller.sendInvoiceOnComplete.value = v,
                      activeColor: Colors.white,
                      activeTrackColor: theme.switchActiveTrack,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: theme.switchInactiveTrack,
                    ),
                  ],
                ),
                Divider(height: 32, color: theme.dividerColor),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Booking Confirmation",
                                style: outfitMedium(
                                  fontSize: 14,
                                  color: theme.titleColor,
                                ),
                              ),
                              Text(
                                "Send confirmation when a job is scheduled",
                                style: outfitRegular(
                                  fontSize: 11,
                                  color: theme.bodyColor.withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                        AppSwitch(
                          value: controller.bookingConfirmationEnabled.value,
                          onChanged: (v) =>
                              controller.bookingConfirmationEnabled.value = v,
                          activeColor: Colors.white,
                          activeTrackColor: theme.switchActiveTrack,
                          inactiveThumbColor: Colors.white,
                          inactiveTrackColor: theme.switchInactiveTrack,
                        ),
                      ],
                    ),
                    if (controller.bookingConfirmationEnabled.value) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildDetailedCheckbox(
                              title: "Email",
                              subtitle: "",
                              icon: Icons.mail_outline,
                              value: controller.bookingConfirmationEmail.value,
                              onChanged: (v) =>
                                  controller.bookingConfirmationEmail.value =
                                      v!,
                              theme: theme,
                              activeColor: Colors.blue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildDetailedCheckbox(
                              title: "SMS",
                              subtitle: "",
                              icon: Icons.chat_bubble_outline,
                              value: controller.bookingConfirmationSms.value,
                              onChanged: (v) =>
                                  controller.bookingConfirmationSms.value = v!,
                              theme: theme,
                              activeColor: Colors.blue,
                              disabled: controller.isTrial.value,
                              badgeText: controller.isTrial.value
                                  ? "ADDON"
                                  : null,
                              onDisabledTap: controller.isTrial.value
                                  ? () => Get.toNamed(Routes.smscredit)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      if (controller.isTrial.value) ...[
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () => Get.toNamed(Routes.smscredit),
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 4,
                              horizontal: 2,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.open_in_new,
                                  size: 13,
                                  color: Color(0xFF6366F1),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  "SMS notifications require credits. Visit SMS Addon page",
                                  style: outfitMedium(
                                    fontSize: 12,
                                    color: const Color(0xFF6366F1),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 10),
        // Notification Preferences
        _buildSectionHeader(
          "NOTIFICATION PREFERENCES",
          "Save",
          theme: theme,
          onEditTap: () => controller.updateNotificationPreferences(),
        ),
        SizedBox(height: 12),
        Obx(
          () => Container(
            decoration: _cardDecoration(theme: theme),
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Choose which notifications appear in your Notification Centre",
                  style: outfitRegular(fontSize: 12, color: theme.bodyColor),
                ),
                SizedBox(height: 12),
                _buildNotifCheckbox(
                  "Quote Opened",
                  controller.notifyQuoteOpened.value,
                  (v) => controller.notifyQuoteOpened.value = v!,
                  theme: theme,
                ),
                _buildNotifCheckbox(
                  "Invoice Opened",
                  controller.notifyInvoiceOpened.value,
                  (v) => controller.notifyInvoiceOpened.value = v!,
                  theme: theme,
                ),
                _buildNotifCheckbox(
                  "Job / Task Status Changed",
                  controller.notifyJobStatus.value,
                  (v) => controller.notifyJobStatus.value = v!,
                  theme: theme,
                ),
                _buildNotifCheckbox(
                  "Quote Accepted / Declined",
                  controller.notifyQuoteAccepted.value,
                  (v) => controller.notifyQuoteAccepted.value = v!,
                  theme: theme,
                ),
                _buildNotifCheckbox(
                  "Payment Status Changed",
                  controller.notifyPaymentStatusChanged.value,
                  (v) => controller.notifyPaymentStatusChanged.value = v!,
                  theme: theme,
                ),
                _buildNotifCheckbox(
                  "Job / Task Overdue",
                  controller.notifyJobOverdue.value,
                  (v) => controller.notifyJobOverdue.value = v!,
                  theme: theme,
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 24),

        // 24hr Customer Job Reminder
        _buildSectionHeader(
          "24HR CUSTOMER JOB REMINDER",
          "Save",
          theme: theme,
          onEditTap: () => controller.updateJobReminderSettings(),
        ),
        SizedBox(height: 12),
        Obx(
          () => Container(
            padding: EdgeInsets.all(16),
            decoration: _cardDecoration(theme: theme),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "When enabled, customers will automatically receive a reminder notification 24 hours before their scheduled job.",
                  style: outfitRegular(fontSize: 12, color: theme.bodyColor),
                ),
                SizedBox(height: 16),

                // Main Toggle Card
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(
                      theme.isDarkMode ? 0.05 : 0.1,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Enable 24hr Reminders",
                              style: outfitBold(
                                fontSize: 14,
                                color: Colors.amber.shade900,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              "Automatically notify customers the day before their job",
                              style: outfitRegular(
                                fontSize: 11,
                                color: Colors.amber.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppSwitch(
                        value: controller.jobRemindersEnabled.value,
                        onChanged: (v) =>
                            controller.jobRemindersEnabled.value = v,
                        activeColor: white,
                        activeTrackColor: theme.switchActiveTrack,
                        inactiveThumbColor: white,
                        inactiveTrackColor: theme.switchInactiveTrack,
                      ),
                    ],
                  ),
                ),

                if (controller.jobRemindersEnabled.value) ...[
                  SizedBox(height: 16),
                  Text(
                    "Notify via *",
                    style: outfitMedium(fontSize: 13, color: theme.bodyColor),
                  ),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDetailedCheckbox(
                          title: "Email",
                          subtitle: "",
                          icon: Icons.mail_outline,
                          value: controller.jobReminderEmail.value,
                          onChanged: (v) =>
                              controller.jobReminderEmail.value = v!,
                          theme: theme,
                          activeColor: Colors.amber,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: _buildDetailedCheckbox(
                          title: "SMS",
                          subtitle: "",
                          icon: Icons.chat_bubble_outline,
                          value: controller.jobReminderSms.value,
                          onChanged: (v) =>
                              controller.jobReminderSms.value = v!,
                          theme: theme,
                          activeColor: Colors.amber,
                          disabled: controller.isTrial.value,
                          badgeText: controller.isTrial.value ? "ADDON" : null,
                          onDisabledTap: controller.isTrial.value
                              ? () => Get.toNamed(Routes.smscredit)
                              : null,
                        ),
                      ),
                    ],
                  ),
                ],

                SizedBox(height: 16),
                // How it works info box
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50.withOpacity(
                      theme.isDarkMode ? 0.05 : 1.0,
                    ),
                    border: Border.all(color: Colors.blue.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.blue.shade600,
                        size: 16,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "How it works",
                              style: outfitMedium(
                                fontSize: 13,
                                color: Colors.blue.shade700,
                              ),
                            ),
                            SizedBox(height: 6),
                            _buildBulletPoint(
                              "Enable this setting globally here, then tick \"Remind customer 24hrs before\" when creating a job",
                              theme: theme,
                            ),
                            _buildBulletPoint(
                              "A reminder is automatically dispatched 24 hours before the job's scheduled time",
                              theme: theme,
                            ),
                            _buildBulletPoint(
                              "Only jobs with the per-job reminder flag ticked will trigger reminders",
                              theme: theme,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Widget _buildPaymentsTab({required ThemeConfig theme}) {
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       // Tax (VAT) Settings
  //       _buildSectionHeader(
  //         "TAX (VAT) SETTINGS",
  //         "Edit",
  //         theme: theme,
  //         onEditTap: () => Get.bottomSheet(
  //           EditVatSettingsSheet(),
  //           isScrollControlled: true,
  //           backgroundColor: Colors.transparent,
  //         ),
  //       ),
  //       SizedBox(height: 12),
  //       Obx(
  //         () => Container(
  //           padding: EdgeInsets.all(16),
  //           decoration: _cardDecoration(theme: theme),
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Row(
  //                 children: [
  //                   Container(
  //                     padding: EdgeInsets.symmetric(
  //                       horizontal: 10,
  //                       vertical: 4,
  //                     ),
  //                     decoration: BoxDecoration(
  //                       color: controller.isVatRegistered.value
  //                           ? Colors.green.withOpacity(0.1)
  //                           : Colors.red.withOpacity(0.1),
  //                       borderRadius: BorderRadius.circular(20),
  //                     ),
  //                     child: Row(
  //                       mainAxisSize: MainAxisSize.min,
  //                       children: [
  //                         Icon(
  //                           controller.isVatRegistered.value
  //                               ? Icons.check_circle_outline
  //                               : Icons.cancel_outlined,
  //                           size: 14,
  //                           color: controller.isVatRegistered.value
  //                               ? Colors.green
  //                               : Colors.red,
  //                         ),
  //                         SizedBox(width: 4),
  //                         Text(
  //                           controller.isVatRegistered.value
  //                               ? "VAT Enabled"
  //                               : "VAT Disabled",
  //                           style: outfitMedium(
  //                             fontSize: 12,
  //                             color: controller.isVatRegistered.value
  //                                 ? Colors.green
  //                                 : Colors.red,
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //               if (controller.isVatRegistered.value) ...[
  //                 SizedBox(height: 16),
  //                 Row(
  //                   children: [
  //                     Expanded(
  //                       child: Column(
  //                         crossAxisAlignment: CrossAxisAlignment.start,
  //                         children: [
  //                           Text(
  //                             "VAT Number",
  //                             style: outfitRegular(
  //                               fontSize: 11,
  //                               color: theme.bodyColor,
  //                             ),
  //                           ),
  //                           SizedBox(height: 2),
  //                           Text(
  //                             controller.vatNumber.value.isEmpty
  //                                 ? "Not set"
  //                                 : controller.vatNumber.value,
  //                             style: outfitBold(
  //                               fontSize: 14,
  //                               color: theme.titleColor,
  //                             ),
  //                           ),
  //                         ],
  //                       ),
  //                     ),
  //                     Expanded(
  //                       child: Column(
  //                         crossAxisAlignment: CrossAxisAlignment.start,
  //                         children: [
  //                           Text(
  //                             "Default VAT Rate",
  //                             style: outfitRegular(
  //                               fontSize: 11,
  //                               color: theme.bodyColor,
  //                             ),
  //                           ),
  //                           SizedBox(height: 2),
  //                           Text(
  //                             "${controller.defaultVatRate.value.toStringAsFixed(0)}%",
  //                             style: outfitBold(
  //                               fontSize: 14,
  //                               color: theme.titleColor,
  //                             ),
  //                           ),
  //                         ],
  //                       ),
  //                     ),
  //                   ],
  //                 ),
  //                 SizedBox(height: 16),
  //                 Column(
  //                   crossAxisAlignment: CrossAxisAlignment.start,
  //                   children: [
  //                     Text(
  //                       "Price Display",
  //                       style: outfitRegular(
  //                         fontSize: 11,
  //                         color: theme.bodyColor,
  //                       ),
  //                     ),
  //                     SizedBox(height: 2),
  //                     Text(
  //                       controller.pricesIncludeVat.value
  //                           ? "Prices include VAT"
  //                           : "Prices exclude VAT",
  //                       style: outfitBold(
  //                         fontSize: 14,
  //                         color: theme.titleColor,
  //                       ),
  //                     ),
  //                   ],
  //                 ),
  //                 SizedBox(height: 16),
  //                 Container(
  //                   padding: EdgeInsets.all(12),
  //                   decoration: BoxDecoration(
  //                     color: Colors.blue.shade50.withOpacity(
  //                       theme.isDarkMode ? 0.05 : 1.0,
  //                     ),
  //                     border: Border.all(color: Colors.blue.shade100),
  //                     borderRadius: BorderRadius.circular(8),
  //                   ),
  //                   child: Column(
  //                     crossAxisAlignment: CrossAxisAlignment.start,
  //                     children: [
  //                       Text(
  //                         "Active VAT Features:",
  //                         style: outfitMedium(
  //                           fontSize: 12,
  //                           color: Colors.blue.shade800,
  //                         ),
  //                       ),
  //                       SizedBox(height: 6),
  //                       _buildVatFeatureBullet(
  //                         "VAT breakdown on all documents",
  //                         theme,
  //                       ),
  //                       _buildVatFeatureBullet(
  //                         "VAT number displayed on documents",
  //                         theme,
  //                       ),
  //                       _buildVatFeatureBullet(
  //                         "Per-item VAT rates available",
  //                         theme,
  //                       ),
  //                       _buildVatFeatureBullet(
  //                         "Customer VAT exemption options",
  //                         theme,
  //                       ),
  //                     ],
  //                   ),
  //                 ),
  //               ],
  //             ],
  //           ),
  //         ),
  //       ),
  //       SizedBox(height: 24),

  //       // Bank Details Section
  //       _buildSectionHeader(
  //         "BANK DETAILS",
  //         "Edit",
  //         theme: theme,
  //         onEditTap: () => Get.bottomSheet(
  //           EditBankDetailsSheet(),
  //           isScrollControlled: true,
  //           backgroundColor: Colors.transparent,
  //         ),
  //       ),
  //       SizedBox(height: 12),
  //       Obx(
  //         () => Container(
  //           padding: EdgeInsets.all(16),
  //           decoration: _cardDecoration(theme: theme),
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Row(
  //                 children: [
  //                   Expanded(
  //                     child: Column(
  //                       crossAxisAlignment: CrossAxisAlignment.start,
  //                       children: [
  //                         Text(
  //                           "Account Name",
  //                           style: outfitRegular(
  //                             fontSize: 11,
  //                             color: theme.bodyColor,
  //                           ),
  //                         ),
  //                         SizedBox(height: 2),
  //                         Text(
  //                           controller.accountName.value.isEmpty
  //                               ? "Not set"
  //                               : controller.accountName.value,
  //                           style: outfitBold(
  //                             fontSize: 14,
  //                             color: controller.accountName.value.isEmpty
  //                                 ? Colors.orange
  //                                 : theme.titleColor,
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),
  //                   Expanded(
  //                     child: Column(
  //                       crossAxisAlignment: CrossAxisAlignment.start,
  //                       children: [
  //                         Text(
  //                           "Bank Name",
  //                           style: outfitRegular(
  //                             fontSize: 11,
  //                             color: theme.bodyColor,
  //                           ),
  //                         ),
  //                         SizedBox(height: 2),
  //                         Text(
  //                           controller.bankName.value.isEmpty
  //                               ? "Not set"
  //                               : controller.bankName.value,
  //                           style: outfitBold(
  //                             fontSize: 14,
  //                             color: controller.bankName.value.isEmpty
  //                                 ? Colors.orange
  //                                 : theme.titleColor,
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //               SizedBox(height: 12),
  //               Row(
  //                 children: [
  //                   Expanded(
  //                     child: Column(
  //                       crossAxisAlignment: CrossAxisAlignment.start,
  //                       children: [
  //                         Text(
  //                           "Account Number",
  //                           style: outfitRegular(
  //                             fontSize: 11,
  //                             color: theme.bodyColor,
  //                           ),
  //                         ),
  //                         SizedBox(height: 2),
  //                         Text(
  //                           controller.accountNumber.value.isEmpty
  //                               ? "Not set"
  //                               : "••••${controller.accountNumber.value.length > 4 ? controller.accountNumber.value.substring(controller.accountNumber.value.length - 4) : controller.accountNumber.value}",
  //                           style: outfitBold(
  //                             fontSize: 14,
  //                             color: theme.titleColor,
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),
  //                   Expanded(
  //                     child: Column(
  //                       crossAxisAlignment: CrossAxisAlignment.start,
  //                       children: [
  //                         Text(
  //                           "Sort Code",
  //                           style: outfitRegular(
  //                             fontSize: 11,
  //                             color: theme.bodyColor,
  //                           ),
  //                         ),
  //                         SizedBox(height: 2),
  //                         Text(
  //                           controller.sortCode.value.isEmpty
  //                               ? "Not set"
  //                               : controller.sortCode.value,
  //                           style: outfitBold(
  //                             fontSize: 14,
  //                             color: theme.titleColor,
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ],
  //           ),
  //         ),
  //       ),
  //       SizedBox(height: 24),
  //     ],
  //   );
  // }

  Widget _buildPaymentsTab({required ThemeConfig theme}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tax (VAT) Settings
        _buildSectionHeader(
          "TAX (VAT) SETTINGS",
          "Edit",
          theme: theme,
          onEditTap: () => Get.bottomSheet(
            EditVatSettingsSheet(),
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
          ),
        ),
        SizedBox(height: 12),
        Obx(
          () => Container(
            padding: EdgeInsets.all(16),
            decoration: _cardDecoration(theme: theme),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (controller.isVatRegistered.value) ...[
                  // Status Badge
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, size: 16, color: Colors.green),
                        SizedBox(width: 6),
                        Text(
                          "VAT Enabled",
                          style: outfitMedium(
                            fontSize: 13,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),
                  // Details Box
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.isDarkMode
                          ? theme.secondaryBg
                          : Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "VAT Number",
                                    style: outfitRegular(
                                      fontSize: 12,
                                      color: theme.bodyColor.withOpacity(0.7),
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    controller.vatNumber.value.isEmpty
                                        ? "Not set"
                                        : controller.vatNumber.value,
                                    style: outfitBold(
                                      fontSize: 15,
                                      color: theme.titleColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Default VAT Rate",
                                    style: outfitRegular(
                                      fontSize: 12,
                                      color: theme.bodyColor.withOpacity(0.7),
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    "${controller.defaultVatRate.value.toStringAsFixed(1)}%",
                                    style: outfitBold(
                                      fontSize: 15,
                                      color: theme.titleColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Price Display",
                                    style: outfitRegular(
                                      fontSize: 12,
                                      color: theme.bodyColor.withOpacity(0.7),
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    controller.pricesIncludeVat.value
                                        ? "Prices include VAT"
                                        : "Prices exclude VAT (VAT added at checkout)",
                                    style: outfitBold(
                                      fontSize: 14,
                                      color: theme.titleColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),
                  // Active Features Info Box
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Active VAT Features:",
                          style: outfitBold(
                            fontSize: 13,
                            color: Colors.blue.shade800,
                          ),
                        ),
                        SizedBox(height: 8),
                        _buildVatFeatureBullet(
                          "VAT breakdown on all documents",
                          theme,
                        ),
                        _buildVatFeatureBullet(
                          "VAT number displayed on documents",
                          theme,
                        ),
                        _buildVatFeatureBullet(
                          "Per-item VAT rates available",
                          theme,
                        ),
                        _buildVatFeatureBullet(
                          "Customer VAT exemption options",
                          theme,
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  // Disabled State
                  Center(
                    child: Column(
                      children: [
                        SizedBox(height: 24),
                        Icon(
                          Icons.receipt_long,
                          size: 48,
                          color: theme.bodyColor.withOpacity(0.2),
                        ),
                        SizedBox(height: 12),
                        Text(
                          "VAT is currently disabled",
                          style: outfitMedium(
                            fontSize: 16,
                            color: theme.titleColor,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Enable VAT to add tax calculations to your documents",
                          textAlign: TextAlign.center,
                          style: outfitRegular(
                            fontSize: 13,
                            color: theme.bodyColor,
                          ),
                        ),
                        SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => Get.bottomSheet(
                            EditVatSettingsSheet(),
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                          ),
                          icon: Icon(Icons.receipt, size: 16),
                          label: Text("Enable VAT"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                        SizedBox(height: 24),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        SizedBox(height: 24),

        // Bank Details
        Row(
          children: [
            Text(
              "BANK DETAILS",
              style: outfitRegular(fontSize: 12, color: theme.bodyColor),
            ),
            Spacer(),
            Obx(
              () => GestureDetector(
                onTap: controller.isRefreshingBankDetails.value
                    ? null
                    : () async {
                        controller.isRefreshingBankDetails.value = true;
                        try {
                          await controller.fetchTenantData(forceServer: true);
                          AppSnackbar().show(
                            title: "Refreshed",
                            message: "Bank details updated",
                            type: SnackType.success,
                          );
                        } finally {
                          controller.isRefreshingBankDetails.value = false;
                        }
                      },
                child: controller.isRefreshingBankDetails.value
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: theme.linkColor,
                            ),
                          ),
                          SizedBox(width: 6),
                          Text(
                            "Refreshing...",
                            style: outfitMedium(
                              fontSize: 13,
                              color: theme.linkColor,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        "Refresh",
                        style: outfitMedium(
                          fontSize: 13,
                          color: theme.linkColor,
                        ),
                      ),
              ),
            ),
            SizedBox(width: 12),
            GestureDetector(
              onTap: () => Get.bottomSheet(
                EditBankDetailsSheet(),
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
              ),
              child: Text(
                "Edit",
                style: outfitMedium(fontSize: 13, color: theme.linkColor),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Obx(
          () => Container(
            padding: EdgeInsets.all(16),
            decoration: _cardDecoration(theme: theme),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Account Name",
                            style: outfitRegular(
                              fontSize: 11,
                              color: theme.bodyColor,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            controller.accountName.value.isEmpty
                                ? "Not set"
                                : controller.accountName.value,
                            style: outfitBold(
                              fontSize: 14,
                              color: controller.accountName.value.isEmpty
                                  ? Colors.orange
                                  : theme.titleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Bank Name",
                            style: outfitRegular(
                              fontSize: 11,
                              color: theme.bodyColor,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            controller.bankName.value.isEmpty
                                ? "Not set"
                                : controller.bankName.value,
                            style: outfitBold(
                              fontSize: 14,
                              color: controller.bankName.value.isEmpty
                                  ? Colors.orange
                                  : theme.titleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Account Number",
                            style: outfitRegular(
                              fontSize: 11,
                              color: theme.bodyColor,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            controller.accountNumber.value.isEmpty
                                ? "Not set"
                                : "••••${controller.accountNumber.value.length > 4 ? controller.accountNumber.value.substring(controller.accountNumber.value.length - 4) : controller.accountNumber.value}",
                            style: outfitBold(
                              fontSize: 14,
                              color: theme.titleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Sort Code",
                            style: outfitRegular(
                              fontSize: 11,
                              color: theme.bodyColor,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            controller.sortCode.value.isEmpty
                                ? "Not set"
                                : controller.sortCode.value,
                            style: outfitBold(
                              fontSize: 14,
                              color: controller.sortCode.value.isEmpty
                                  ? Colors.orange
                                  : theme.titleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 24),

        // Payout Account (Stripe)
        Row(
          children: [
            Text(
              "PAYOUT ACCOUNT",
              style: outfitRegular(fontSize: 12, color: theme.bodyColor),
            ),
            Spacer(),
            Obx(
              () => GestureDetector(
                onTap: controller.isRefreshingPayout.value
                    ? null
                    : () => controller.checkStripeStatus(),
                child: controller.isRefreshingPayout.value
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: theme.linkColor,
                            ),
                          ),
                          SizedBox(width: 6),
                          Text(
                            "Refreshing...",
                            style: outfitMedium(
                              fontSize: 13,
                              color: theme.linkColor,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        "Refresh",
                        style: outfitMedium(
                          fontSize: 13,
                          color: theme.linkColor,
                        ),
                      ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Obx(
          () => Container(
            padding: EdgeInsets.all(16),
            decoration: _cardDecoration(theme: theme),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (controller.stripeAccountId.value.isNotEmpty) ...[
                  // Connected State
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Status",
                            style: outfitRegular(
                              fontSize: 12,
                              color: theme.bodyColor,
                            ),
                          ),
                          SizedBox(height: 4),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: controller.stripeStatus.value == 'active'
                                  ? Colors.green.withOpacity(0.1)
                                  : Colors.orange.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  controller.stripeStatus.value == 'active'
                                      ? Icons.check_circle_outline
                                      : Icons.info_outline,
                                  size: 14,
                                  color:
                                      controller.stripeStatus.value == 'active'
                                      ? Colors.green
                                      : Colors.orange,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  controller.stripeStatus.value == 'active'
                                      ? "Active"
                                      : "Pending",
                                  style: outfitMedium(
                                    fontSize: 12,
                                    color:
                                        controller.stripeStatus.value ==
                                            'active'
                                        ? Colors.green
                                        : Colors.orange,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _buildStripeFeatureRow(
                            "Charges:",
                            controller.stripeChargesEnabled.value,
                          ),
                          SizedBox(height: 4),
                          _buildStripeFeatureRow(
                            "Payouts:",
                            controller.stripePayoutsEnabled.value,
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  _buildPayoutDetailRow(
                    "Account ID",
                    controller.stripeAccountId.value,
                    theme,
                  ),
                  _buildPayoutDetailRow("Country", "GB", theme),
                  if (controller.stripeConnectedOn.value.isNotEmpty)
                    _buildPayoutDetailRow(
                      "Connected On",
                      controller.stripeConnectedOn.value,
                      theme,
                    ),

                  if (controller.stripeStatus.value != 'active') ...[
                    SizedBox(height: 16),
                    Text(
                      "Complete the verification to start accepting payments.",
                      style: outfitRegular(fontSize: 12, color: Colors.orange),
                    ),
                  ],

                  SizedBox(height: 16),
                  Wrap(
                    spacing: 15,
                    runSpacing: 15,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => controller.openStripeDashboard(),
                        icon: Icon(
                          Icons.dashboard_outlined,
                          size: 14,
                          color: Colors.white,
                        ),
                        label: Text(
                          "Manage Account",
                          style: outfitMedium(
                            fontSize: 13,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF635BFF),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          elevation: 0,
                        ),
                      ),
                      if (controller.stripeStatus.value != 'active') ...[
                        OutlinedButton(
                          onPressed: () => controller.completeStripeSetup(),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: theme.activeColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                          ),
                          child: Text(
                            "Complete Setup",
                            style: outfitMedium(
                              fontSize: 13,
                              color: theme.activeColor,
                            ),
                          ),
                        ),
                      ],
                      SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => controller.disconnectStripe(),
                        icon: Icon(
                          Icons.cancel_outlined,
                          color: Colors.red,
                          size: 20,
                        ),
                        label: Text(
                          "Disconnect",
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.red.withOpacity(0.05),
                          side: BorderSide(
                            color: Colors.red.withOpacity(0.5),
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  // Disconnected State
                  // Premium Stripe Section
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Color(0xFF635BFF).withOpacity(0.2),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              height: 48,
                              width: 48,
                              decoration: BoxDecoration(
                                color: Color(0xFF635BFF).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.payments_rounded,
                                color: Color(0xFF635BFF),
                                size: 28,
                              ),
                            ),
                            SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Stripe Connect",
                                    style: outfitBold(
                                      fontSize: 18,
                                      color: theme.titleColor,
                                    ),
                                  ),
                                  Text(
                                    "Accept secure card payments",
                                    style: outfitRegular(
                                      fontSize: 13,
                                      color: theme.bodyColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: Colors.orange,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    "Disconnected",
                                    style: outfitMedium(
                                      fontSize: 11,
                                      color: Colors.orange,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 20),
                        Text(
                          "Enable automated payments and faster payouts by connecting your Stripe account. Your customers will be able to pay directly via the app or invoices.",
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.bodyColor.withOpacity(0.8),
                            height: 1.5,
                          ),
                        ),
                        SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () => controller.connectStripe(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF635BFF),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            minimumSize: Size(double.infinity, 50),
                            elevation: 0,
                          ),
                          child: controller.isPaymentLoading.value
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.link, size: 20),
                                    SizedBox(width: 10),
                                    Text(
                                      "Connect Account",
                                      style: outfitBold(
                                        fontSize: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubscriptionTab({required ThemeConfig theme}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader("CURRENT PLAN", "", theme: theme),
        SizedBox(height: 12),
        Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Color(0xFF635BFF),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Color(0xFF635BFF).withOpacity(0.3),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Obx(
                      () => Text(
                        controller.planType.value.isEmpty
                            ? "Free Plan"
                            : "${controller.planType.value.toUpperCase()} PLAN",
                        style: outfitBold(fontSize: 20, color: Colors.white),
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      "Active",
                      style: outfitMedium(fontSize: 12, color: Colors.white),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      "Manage your subscription and plan limits easily on our website.",
                      style: outfitRegular(fontSize: 14, color: Colors.white),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  final url = Uri.parse("${ApiConfig.webUrl}subscription");
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url, mode: LaunchMode.externalApplication);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Color(0xFF635BFF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  minimumSize: Size(double.infinity, 44),
                ),
                child: Text(
                  "Manage Subscription",
                  style: outfitMedium(fontSize: 14),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 24),
        _buildSectionHeader("USAGE", "", theme: theme),
        SizedBox(height: 12),
        Container(
          padding: EdgeInsets.all(16),
          decoration: _cardDecoration(theme: theme),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Employees",
                    style: outfitRegular(fontSize: 14, color: theme.bodyColor),
                  ),
                  Obx(
                    () => Text(
                      controller.employeeLimit.value == 0
                          ? "${controller.employeeCount.value} / Unlimited"
                          : "${controller.employeeCount.value} / ${controller.employeeLimit.value}",
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.titleColor,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Obx(() {
                double progress = controller.employeeLimit.value > 0
                    ? controller.employeeCount.value /
                          controller.employeeLimit.value
                    : 0;
                return LinearProgressIndicator(
                  value: progress,
                  backgroundColor: theme.dividerColor,
                  color: progress > 0.9
                      ? Colors.red
                      : (progress > 0.7 ? Colors.orange : Colors.green),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                );
              }),
            ],
          ),
        ),
        SizedBox(height: 40),
      ],
    );
  }

  Widget _buildMarketingDetails({required ThemeConfig theme}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Container(
          padding: EdgeInsets.all(16),
          decoration: _cardDecoration(theme: theme),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.mail_outline, size: 20, color: theme.bodyColor),
                  SizedBox(width: 8),
                  Text(
                    "Email Marketing",
                    style: outfitBold(fontSize: 18, color: theme.titleColor),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(
                "Automatically sync your customers and enquiries to MailerLite for automated marketing campaigns and lead nurturing.",
                style: outfitRegular(fontSize: 13, color: theme.bodyColor),
              ),
            ],
          ),
        ),
        SizedBox(height: 16),

        // Connected State
        Obx(() {
          // if (controller.isMailerLiteConnected.value) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gradient Connected Card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFF0FDF4), Color(0xFFECFDF5)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: Color(0xFFBBF7D0), width: 1.5),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withOpacity(0.08),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Circle Icon
                    Container(
                      height: 56,
                      width: 56,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Color(0xFFBBF7D0),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.withOpacity(0.1),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.check_circle_outline,
                        color: Color(0xFF22C55E),
                        size: 28,
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "MailerLite Integration: Connected",
                            style: outfitBold(
                              fontSize: 16,
                              color: Color(0xFF14532D),
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            "Your platform is now connected to MailerLite. All new enquiries, customers, and business signups are automatically synced in real-time.",
                            style: outfitRegular(
                              fontSize: 12,
                              color: Color(0xFF166534),
                            ),
                          ),
                          SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (controller.mailerLiteSyncEnquiries.value)
                                _buildPulseSyncBadge("Syncing Enquiries"),
                              if (controller.mailerLiteSyncCustomers.value)
                                _buildPulseSyncBadge("Syncing Customers"),
                              if (controller.mailerLiteSyncUsers.value)
                                _buildPulseSyncBadge("Syncing Platform Users"),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),

              // Feature Grid
              Column(
                children: [
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.secondaryBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.table_chart_outlined,
                                color: Colors.blue.shade600,
                                size: 16,
                              ),
                            ),
                            SizedBox(width: 10),
                            Text(
                              "Lead Generation",
                              style: outfitBold(
                                fontSize: 14,
                                color: theme.titleColor,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Every time someone submits an enquiry form on your site, they are added as a subscriber. You can trigger automated "Thank You" or "Follow-up" emails.',
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.bodyColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12),
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.secondaryBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.purple.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.person_add_alt_1_outlined,
                                color: Colors.purple.shade600,
                                size: 16,
                              ),
                            ),
                            SizedBox(width: 10),
                            Text(
                              "Platform Growth",
                              style: outfitBold(
                                fontSize: 14,
                                color: theme.titleColor,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10),
                        Text(
                          "New business owners joining the platform are synced as primary contacts, allowing you to send onboarding sequences and platform updates.",
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.bodyColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),

              // Dashboard Link
              Container(
                padding: EdgeInsets.all(16),
                decoration: _cardDecoration(theme: theme),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Manage Marketing Campaigns",
                      style: outfitBold(fontSize: 14, color: theme.titleColor),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Create automations and segmented groups based on the "type" field (Enquiry, Customer, or Owner) in your dashboard.',
                      style: outfitRegular(
                        fontSize: 12,
                        color: theme.bodyColor,
                      ),
                    ),
                    SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final uri = Uri.parse(
                            "https://accounts.mailerlite.com/login",
                          );
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.platformDefault,
                            );
                          }
                        },
                        icon: Icon(
                          Icons.open_in_new,
                          size: 16,
                          color: Colors.white,
                        ),
                        label: Text(
                          "Open MailerLite Dashboard",
                          style: outfitBold(fontSize: 14, color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF2563EB),
                          padding: EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
          // }

          // Disconnected State
          // return Container(
          //   padding: EdgeInsets.all(20),
          //   decoration: _cardDecoration(theme: theme),
          //   child: Column(
          //     crossAxisAlignment: CrossAxisAlignment.start,
          //     children: [
          //       Row(
          //         children: [
          //           Container(
          //             height: 48,
          //             width: 48,
          //             decoration: BoxDecoration(
          //               color: Color(0xFF2563EB).withOpacity(0.1),
          //               borderRadius: BorderRadius.circular(12),
          //             ),
          //             child: Icon(
          //               Icons.mail_outline,
          //               color: Color(0xFF2563EB),
          //               size: 24,
          //             ),
          //           ),
          //           SizedBox(width: 14),
          //           Expanded(
          //             child: Column(
          //               crossAxisAlignment: CrossAxisAlignment.start,
          //               children: [
          //                 Text(
          //                   "MailerLite",
          //                   style: outfitBold(
          //                     fontSize: 15,
          //                     color: theme.titleColor,
          //                   ),
          //                 ),
          //                 SizedBox(height: 2),
          //                 Text(
          //                   "Connect to sync customers and run automated campaigns",
          //                   style: outfitRegular(
          //                     fontSize: 12,
          //                     color: theme.bodyColor,
          //                   ),
          //                 ),
          //               ],
          //             ),
          //           ),
          //         ],
          //       ),
          //       SizedBox(height: 16),
          //       SizedBox(
          //         width: double.infinity,
          //         child: ElevatedButton(
          //           onPressed: () => controller.connectMailerLite(),
          //           style: ElevatedButton.styleFrom(
          //             backgroundColor: Color(0xFF2563EB),
          //             padding: EdgeInsets.symmetric(vertical: 14),
          //             shape: RoundedRectangleBorder(
          //               borderRadius: BorderRadius.circular(12),
          //             ),
          //             elevation: 0,
          //           ),
          //           child: Text(
          //             "Connect MailerLite",
          //             style: outfitBold(fontSize: 14, color: Colors.white),
          //           ),
          //         ),
          //       ),
          //     ],
          //   ),
          // );
        }),
      ],
    );
  }

  Widget _buildPulseSyncBadge(String label) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Color(0xFFBBF7D0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // _PulseDot(),
          SizedBox(width: 6),
          Text(
            label,
            style: outfitMedium(fontSize: 11, color: Color(0xFF15803D)),
          ),
        ],
      ),
    );
  }
}

// Helper methods
Widget _buildLabel(BuildContext context, String text, ThemeConfig theme) {
  return Text(text, style: outfitMedium(fontSize: 14, color: theme.titleColor));
}

Widget _buildTextField(
  BuildContext context,
  TextEditingController textController,
  String hint,
  ThemeConfig theme, {
  TextInputType? keyboardType,
  int? maxLines = 1,
  int? maxLength,
  bool isUppercase = false,
}) {
  return TextField(
    controller: textController,
    keyboardType: keyboardType,
    maxLines: maxLines,
    maxLength: maxLength,
    textCapitalization: isUppercase
        ? TextCapitalization.characters
        : TextCapitalization.none,
    onChanged: (val) {
      if (isUppercase && val != val.toUpperCase()) {
        textController.text = val.toUpperCase();
        textController.selection = TextSelection.fromPosition(
          TextPosition(offset: textController.text.length),
        );
      }
    },
    decoration: InputDecoration(
      hintText: hint,
      counterText: "",
      hintStyle: outfitRegular(
        fontSize: 14,
        color: theme.bodyColor.withOpacity(0.5),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.dividerColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.dividerColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.activeColor),
      ),
    ),
    style: outfitRegular(fontSize: 14, color: theme.titleColor),
  );
}

Widget _buildSectionHeader(
  String title,
  String action, {
  required ThemeConfig theme,
  VoidCallback? onEditTap,
}) {
  final isManager = AppPreferences.getRole() == 'manager';

  // Restrict managers from editing specific sensitive details
  const restrictedManagerSections = ["BUSINESS INFORMATION"];

  if (isManager && restrictedManagerSections.contains(title)) {
    action = "";
    onEditTap = () {};
  }

  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        title,
        style: outfitRegular(
          fontSize: 12,
          color: theme.bodyColor.withOpacity(0.7),
        ),
      ),
      Obx(() {
        // Find controller to access its isLoading state
        final controller = Get.isRegistered<EditProfileController>()
            ? Get.find<EditProfileController>()
            : null;
        final bool isLoading = controller?.isLoading.value ?? false;

        return GestureDetector(
          onTap: isLoading
              ? null
              : (onEditTap ??
                    () {
                      // Handle default actions
                      if (title == "BUSINESS INFORMATION") {
                        if (!Get.isRegistered<EditProfileController>()) {
                          Get.put(EditProfileController());
                        }
                        Get.bottomSheet(
                          EditBusinessProfileSheet(),
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                        );
                      } else if (title == "BANK DETAILS") {
                        if (!Get.isRegistered<EditProfileController>()) {
                          Get.put(EditProfileController());
                        }
                        Get.bottomSheet(
                          EditBankDetailsSheet(),
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                        );
                      } else if (title == "TAX (VAT) SETTINGS") {
                        if (!Get.isRegistered<EditProfileController>()) {
                          Get.put(EditProfileController());
                        }
                        Get.bottomSheet(
                          EditVatSettingsSheet(),
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                        );
                      } else if (title == "QUOTE VALIDITY PERIOD") {
                        Get.bottomSheet(
                          QuoteValidityPeriodSheet(),
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                        );
                      } else if (title == "COMMUNICATION PREFERENCES") {
                        if (!Get.isRegistered<EditProfileController>()) {
                          Get.put(EditProfileController());
                        }
                        Get.find<EditProfileController>()
                            .updateCommunicationPreferences();
                      } else if (title == "AUTOMATIC REMINDERS") {
                        if (!Get.isRegistered<EditProfileController>()) {
                          Get.put(EditProfileController());
                        }
                        Get.find<EditProfileController>()
                            .updateReminderSettings();
                      } else if (title == "AUTOMATION SETTINGS") {
                        if (!Get.isRegistered<EditProfileController>()) {
                          Get.put(EditProfileController());
                        }
                        Get.find<EditProfileController>()
                            .updateAutomationSettings();
                      } else if (title == "24HR JOB REMINDERS") {
                        if (!Get.isRegistered<EditProfileController>()) {
                          Get.put(EditProfileController());
                        }
                        Get.find<EditProfileController>()
                            .updateJobReminderSettings();
                      } else if (title == "NOTIFICATION PREFERENCES") {
                        if (!Get.isRegistered<EditProfileController>()) {
                          Get.put(EditProfileController());
                        }
                        Get.find<EditProfileController>()
                            .updateNotificationPreferences();
                      }
                    }),
          child: isLoading && action == "Save"
              ? SizedBox(
                  height: 14,
                  width: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.activeColor,
                  ),
                )
              : Text(
                  action,
                  style: outfitMedium(
                    fontSize: 14,
                    color: isLoading ? theme.dividerColor : theme.linkColor,
                  ),
                ),
        );
      }),
    ],
  );
}

Widget _buildTabButton(
  EditProfileController controller,
  String text,
  int index, {
  required ThemeConfig theme,
}) {
  return Obx(() {
    bool isSelected = controller.selectedTab.value == index;
    return GestureDetector(
      onTap: () {
        controller.selectedTab.value = index;
      },
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? theme.activeColor : theme.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? theme.activeColor : theme.dividerColor,
          ),
        ),
        child: Center(
          child: Text(
            text,
            style: outfitMedium(
              fontSize: 12,
              color: isSelected ? Colors.white : theme.bodyColor,
            ),
          ),
        ),
      ),
    );
  });
}

BoxDecoration _cardDecoration({required ThemeConfig theme}) {
  return BoxDecoration(
    color: theme.cardBg,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(theme.isDarkMode ? 0.2 : 0.05),
        blurRadius: 10,
        offset: Offset(0, 4),
      ),
    ],
    border: Border.all(color: theme.dividerColor),
  );
}

Widget _buildIconTextRow(
  IconData icon,
  String text, {
  required ThemeConfig theme,
}) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2.0),
        child: Icon(icon, size: 18, color: theme.bodyColor),
      ),
      SizedBox(width: 12),
      Expanded(
        child: Text(
          text,
          style: outfitRegular(fontSize: 14, color: theme.bodyColor),
        ),
      ),
    ],
  );
}

Widget _buildStyledCheckboxOption({
  required String title,
  required String subtitle,
  required IconData icon,
  required bool value,
  required Function(bool?) onTap,
  required Color activeColor,
  required ThemeConfig theme,
  bool disabled = false,
  String? badgeText,
  VoidCallback? onDisabledTap,
}) {
  return GestureDetector(
    onTap: disabled ? onDisabledTap : null,
    child: Container(
      decoration: BoxDecoration(
        color: disabled ? theme.cardBg.withOpacity(0.5) : theme.cardBg,
        border: Border.all(color: theme.dividerColor, width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: EdgeInsets.all(12),
      child: Row(
        children: [
          GestureDetector(
            onTap: disabled ? onDisabledTap : () => onTap(!value),
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: disabled
                    ? Colors.grey.withOpacity(0.3)
                    : (value ? activeColor : theme.cardBg),
                border: Border.all(
                  color: disabled
                      ? Colors.grey.withOpacity(0.5)
                      : (value ? activeColor : theme.dividerColor),
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: value
                  ? Icon(
                      Icons.check,
                      size: 14,
                      color: disabled ? Colors.grey : Colors.white,
                    )
                  : null,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 16, color: theme.bodyColor),
                    SizedBox(width: 8),
                    Text(
                      title,
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.titleColor,
                      ),
                    ),
                    if (badgeText != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          badgeText,
                          style: outfitBold(
                            fontSize: 9,
                            color: const Color(0xFF6366F1),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 2),
                Text(
                  subtitle,
                  style: outfitRegular(fontSize: 10, color: theme.bodyColor),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _buildDetailedCheckbox({
  required String title,
  required String subtitle,
  required IconData icon,
  required bool value,
  required Function(bool?) onChanged,
  required ThemeConfig theme,
  Color activeColor = Colors.blue,
  bool disabled = false,
  String? badgeText,
  VoidCallback? onDisabledTap,
}) {
  return GestureDetector(
    onTap: disabled ? onDisabledTap : () => onChanged(!value),
    child: Opacity(
      opacity: disabled ? 0.7 : 1.0,
      child: Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: value
              ? activeColor.withOpacity(0.1)
              : theme.isDarkMode
              ? Colors.white.withOpacity(0.05)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: value ? activeColor : theme.dividerColor,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: value ? activeColor : theme.dividerColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 16,
                color: value ? Colors.white : theme.bodyColor,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: outfitMedium(
                          fontSize: 14,
                          color: theme.titleColor,
                        ),
                      ),
                      if (badgeText != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6366F1).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            badgeText,
                            style: outfitBold(
                              fontSize: 9,
                              color: const Color(0xFF6366F1),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: outfitRegular(
                        fontSize: 11,
                        color: theme.bodyColor.withOpacity(0.7),
                      ),
                    ),
                ],
              ),
            ),
            if (value) Icon(Icons.check_circle, color: activeColor, size: 20),
          ],
        ),
      ),
    ),
  );
}

Widget _buildReminderDaySelector({
  required RxList<int> days,
  required List<int> presets,
  required TextEditingController customController,
  required Color activeColor,
  required ThemeConfig theme,
}) {
  final profileController = Get.find<EditProfileController>();

  return Obx(() {
    final customDays = days.where((day) => !presets.contains(day)).toList()
      ..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ...presets.map((day) {
              final isSelected = days.contains(day);
              return GestureDetector(
                onTap: () => profileController.toggleReminderDay(days, day),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? activeColor : theme.cardBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected ? activeColor : theme.dividerColor,
                    ),
                  ),
                  child: Text(
                    "$day Days",
                    style: outfitMedium(
                      fontSize: 12,
                      color: isSelected ? Colors.white : theme.bodyColor,
                    ),
                  ),
                ),
              );
            }),
            ...customDays.map((day) {
              return Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: activeColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: activeColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "$day Days",
                      style: outfitMedium(fontSize: 12, color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () =>
                          profileController.removeReminderDay(days, day),
                      child: const Icon(
                        Icons.close,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              );
            }),
            SizedBox(
              width: 92,
              height: 38,
              child: TextField(
                controller: customController,
                keyboardType: TextInputType.numberWithOptions(
                  signed: false,
                  decimal: false,
                ),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onSubmitted: (_) => profileController.addCustomReminderDay(
                  days: days,
                  textController: customController,
                ),
                decoration: InputDecoration(
                  hintText: "Custom",
                  hintStyle: outfitRegular(
                    fontSize: 12,
                    color: theme.bodyColor.withOpacity(0.7),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 0,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.dividerColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.dividerColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: activeColor),
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: () => profileController.addCustomReminderDay(
                days: days,
                textController: customController,
              ),
              child: Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: activeColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add, color: Colors.white, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      "Add custom day",
                      style: outfitMedium(fontSize: 12, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  });
}

Widget _buildBulletPoint(String text, {required ThemeConfig theme}) {
  return Padding(
    padding: EdgeInsets.only(bottom: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("• ", style: TextStyle(color: theme.bodyColor, fontSize: 12)),
        Expanded(
          child: Text(
            text,
            style: outfitRegular(fontSize: 12, color: theme.bodyColor),
          ),
        ),
      ],
    ),
  );
}

Widget _buildNotifCheckbox(
  String title,
  bool value,
  Function(bool?) onChanged, {
  required ThemeConfig theme,
}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.start,
    children: [
      Checkbox(
        value: value,
        onChanged: onChanged,
        activeColor: theme.activeColor,
      ),
      SizedBox(width: 15),
      Text(title, style: outfitRegular(fontSize: 14, color: theme.titleColor)),
    ],
  );
}

Widget _buildPayoutDetailRow(String label, String value, ThemeConfig theme) {
  return Padding(
    padding: EdgeInsets.only(bottom: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: outfitRegular(fontSize: 12, color: theme.bodyColor)),
        Text(value, style: outfitMedium(fontSize: 12, color: theme.titleColor)),
      ],
    ),
  );
}

Widget _buildVatFeatureBullet(String text, ThemeConfig theme) {
  return Padding(
    padding: EdgeInsets.only(bottom: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("• ", style: TextStyle(color: Colors.blue.shade600, fontSize: 12)),
        Expanded(
          child: Text(
            text,
            style: outfitRegular(fontSize: 11, color: theme.bodyColor),
          ),
        ),
      ],
    ),
  );
}

Widget _buildSyncBadge(String text, Color color) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(text, style: outfitMedium(fontSize: 11, color: color)),
  );
}

Widget _buildStripeFeatureRow(String label, bool enabled) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        "$label: ",
        style: outfitRegular(fontSize: 12, color: Colors.grey.shade600),
      ),
      Text(
        enabled ? "Enabled" : "Disabled",
        style: outfitMedium(
          fontSize: 12,
          color: enabled ? Colors.green : Colors.red,
        ),
      ),
    ],
  );
}

Widget _buildPulseSyncBadge(String text) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.green.withOpacity(0.1),
          blurRadius: 4,
          spreadRadius: 1,
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: Color(0xFF22C55E),
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 8),
        Text(text, style: outfitMedium(fontSize: 11, color: Color(0xFF166534))),
      ],
    ),
  );
}

class RichBullet extends StatelessWidget {
  final String boldText;
  final String normalText;
  final ThemeConfig theme;

  const RichBullet({
    super.key,
    required this.boldText,
    required this.normalText,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("•  ", style: TextStyle(color: theme.bodyColor)),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(fontSize: 12, color: theme.titleColor),
                children: [
                  TextSpan(
                    text: boldText,
                    style: outfitRegular(fontSize: 12, color: theme.titleColor),
                  ),
                  TextSpan(
                    text: normalText,
                    style: outfitRegular(fontSize: 12, color: theme.bodyColor),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
