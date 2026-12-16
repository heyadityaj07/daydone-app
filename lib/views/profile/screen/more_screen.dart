import 'package:day_done/widgets/motion.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_forecast_controller.dart';
import 'package:day_done/controller/owner/settings/certificate_controller.dart';
import 'package:day_done/controller/owner/settings/contact_support_controller.dart';
import 'package:day_done/controller/owner/settings/enquiries_controller.dart';
import 'package:day_done/controller/owner/settings/morecontroller.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/profile/bottomsheet/delete_account_sheet.dart';
import 'package:day_done/views/profile/bottomsheet/logout_sheet.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// import 'profile/profile_screen.dart'; // Placeholder
// import 'calender_daily/my_holiday_screen.dart'; // Placeholder

class MoreScreen extends GetView<Morecontroller> {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Initialize Theme configuration
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.currentBgColor,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(0),
        child: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: revealAll([
              const SizedBox(height: 10),
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Obx(() {
                    return Container(
                      height: 50,
                      width: 50,
                      decoration: BoxDecoration(
                        color: gradientEnd.withOpacity(
                          theme.isDarkMode ? 0.1 : 0.2,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: controller.logoUrl.value.isEmpty
                          ? Icon(
                              Icons.add_a_photo_outlined,
                              color: theme.isDarkMode
                                  ? Colors.white54
                                  : Colors.grey,
                              size: 24,
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: CachedNetworkImage(
                                imageUrl: controller.logoUrl.value,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Center(
                                  child: const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: gradientEnd,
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
                              ),
                            ),
                    );
                  }),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Obx(() {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                controller.userName.value.isEmpty
                                    ? "No Display Name"
                                    : controller.userName.value,
                                style: outfitBold(
                                  fontSize: 18,
                                  color: theme.titleColor,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.badgeBg,
                                  borderRadius: BorderRadius.circular(8),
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
                          const SizedBox(height: 4),
                          Text(
                            controller.userEmail.value.isEmpty
                                ? "No Email"
                                : controller.userEmail.value,
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.subtitleColor,
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Menu List
              _buildMenuItem(
                "Profile",
                theme: theme,
                onTap: () {
                  if (!Get.isRegistered<EditProfileController>()) {
                    Get.put(EditProfileController());
                  }
                  Get.toNamed(Routes.profiledetailsscreen);
                },
              ),
              _buildMenuItem(
                "Holiday Management",
                theme: theme,
                onTap: () {
                  Get.toNamed(Routes.holidaymanagement);
                },
              ),
              _buildMenuItem(
                "Calendar Sync",
                theme: theme,
                onTap: () {
                  Get.toNamed(Routes.calendarSync);
                },
              ),
              Obx(() {
                final certController = Get.isRegistered<CertificateController>()
                    ? Get.find<CertificateController>()
                    : Get.put(CertificateController());

                final isTrial =
                    certController.isTrial.value || controller.isTrial.value;
                final showCerts =
                    certController.certificatesEnabled.value ||
                    certController.wasteManagementEnabled.value;

                if (showCerts) {
                  return _buildMenuItem(
                    "Certificates",
                    theme: theme,
                    onTap: () {
                      Get.toNamed(Routes.certificates);
                    },
                  );
                }

                if (isTrial) {
                  return _buildDiscoveryMenuItem(
                    title: "Certificate Management",
                    badgeText: "Try it",
                    isPurple: true,
                    theme: theme,
                    onTap: () {
                      Get.toNamed(
                        Routes.addonDiscovery,
                        arguments: {'initialAddon': 'certificates'},
                      );
                    },
                  );
                }

                return const SizedBox.shrink();
              }),
              _buildMenuItem(
                "Debt List",
                theme: theme,
                onTap: () {
                  Get.toNamed(Routes.dept);
                },
              ),
              _buildMenuItem(
                "Job Revenue",
                theme: theme,
                onTap: () {
                  if (!Get.isRegistered<JobForecastController>()) {
                    Get.put(JobForecastController());
                  }
                  Get.toNamed(Routes.jobForCast);
                },
              ),
              Obx(() {
                final certController = Get.isRegistered<CertificateController>()
                    ? Get.find<CertificateController>()
                    : Get.put(CertificateController());

                final isTrial =
                    certController.isTrial.value || controller.isTrial.value;
                final wasteEnabled =
                    certController.wasteManagementEnabled.value;

                if (wasteEnabled) {
                  return _buildMenuItem(
                    "Waste Report",
                    theme: theme,
                    onTap: () {
                      Get.toNamed(Routes.wasteReport);
                    },
                  );
                }

                if (isTrial) {
                  return _buildDiscoveryMenuItem(
                    title: "Waste Management",
                    badgeText: "Try it",
                    isPurple: false,
                    theme: theme,
                    onTap: () {
                      Get.toNamed(
                        Routes.addonDiscovery,
                        arguments: {'initialAddon': 'waste'},
                      );
                    },
                  );
                }

                return const SizedBox.shrink();
              }),
              // Obx(() {
              //   if (!controller.jobReportingCardsEnabled.value) return const SizedBox.shrink();
              //   return _buildMenuItem(
              //     "Job Reporting Cards",
              //     theme: theme,
              //     onTap: () {
              //       Get.toNamed(Routes.jobReportingCards);
              //     },
              //   );
              // }),
              _buildMenuItem(
                "Invoice Hub",
                theme: theme,
                onTap: () {
                  Get.toNamed(Routes.invoiceHub);
                },
              ),
              _buildMenuItem(
                "Expenses",
                theme: theme,
                onTap: () {
                  Get.toNamed(Routes.expenses);
                },
              ),
              // _buildMenuItem(
              //   "Profit & Loss",
              //   theme: theme,
              //   onTap: () {
              //     Get.toNamed(Routes.profitLoss);
              //   },
              // ),
              _buildMenuItem(
                "SMS Credits",
                theme: theme,
                onTap: () {
                  Get.toNamed(Routes.smscredit);
                },
              ),
              _buildMenuItem(
                "Past Employees",
                theme: theme,
                onTap: () {
                  Get.toNamed(Routes.pastemployee);
                },
              ),
              _buildMenuItem(
                "Contact Support",
                theme: theme,
                onTap: () {
                  if (!Get.isRegistered<ContactSupportController>()) {
                    Get.put(ContactSupportController());
                  }
                  Get.toNamed(Routes.contactsupport);
                },
              ),
              _buildMenuItem(
                "Settings",
                theme: theme,
                onTap: () {
                  Get.toNamed(Routes.settings);
                },
              ),
              _buildMenuItem(
                "Enquiries",
                theme: theme,
                onTap: () {
                  if (!Get.isRegistered<EnquiriesController>()) {
                    Get.put(EnquiriesController());
                  }
                  Get.toNamed(Routes.enquire);
                },
              ),
              _buildMenuItem(
                "Terms & Conditions",
                theme: theme,
                onTap: () {
                  Get.toNamed(Routes.termsConditions);
                },
              ),
              _buildMenuItem(
                "Privacy Policy",
                theme: theme,
                onTap: () {
                  Get.toNamed(Routes.privacyPolicy);
                },
              ),

              const SizedBox(height: 32),

              // Delete Account Link
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    Get.bottomSheet(
                      DeleteAccountSheet(
                        onDelete: () => controller.deleteAccount(),
                      ),
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444), // Red
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    "Delete My Account",
                    style: outfitMedium(fontSize: 16, color: white),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Logout Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    Get.bottomSheet(
                      LogoutSheet(onLogout: () => controller.logout()),
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444), // Red
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    "Logout",
                    style: outfitMedium(fontSize: 16, color: white),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Obx(() {
                if (controller.appVersion.value.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Center(
                  child: Text(
                    controller.appVersion.value,
                    style: outfitRegular(
                      fontSize: 14,
                      color: theme.subtitleColor,
                    ),
                  ),
                );
              }),
              const SizedBox(height: 20),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    String title, {
    required ThemeConfig theme,
    VoidCallback? onTap,
  }) {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            title,
            style: outfitMedium(fontSize: 16, color: theme.titleColor),
          ),
          trailing: const Icon(Icons.chevron_right, color: textGray),
          onTap: onTap,
        ),
        Divider(height: 1, color: theme.dividerColor),
      ],
    );
  }

  Widget _buildDiscoveryMenuItem({
    required String title,
    required String badgeText,
    required bool isPurple,
    required ThemeConfig theme,
    required VoidCallback onTap,
  }) {
    final isDark = theme.isDarkMode;

    final bgGradient = isPurple
        ? (isDark
              ? LinearGradient(
                  colors: [
                    const Color(0xFF6B21A8).withOpacity(0.25),
                    const Color(0xFF4C1D95).withOpacity(0.18),
                  ],
                )
              : const LinearGradient(
                  colors: [Color(0xFFF5F3FF), Color(0xFFEDE9FE)],
                ))
        : (isDark
              ? LinearGradient(
                  colors: [
                    const Color(0xFF047857).withOpacity(0.25),
                    const Color(0xFF064E3B).withOpacity(0.18),
                  ],
                )
              : const LinearGradient(
                  colors: [Color(0xFFECFDF5), Color(0xFFD1FAE5)],
                ));

    final textColor = isPurple
        ? (isDark ? const Color(0xFFDDD6FE) : const Color(0xFF581C87))
        : (isDark ? const Color(0xFFA7F3D0) : const Color(0xFF065F46));

    final pillBg = isPurple
        ? (isDark
              ? const Color(0xFF581C87).withOpacity(0.4)
              : const Color(0xFFF5F3FF))
        : (isDark
              ? const Color(0xFF065F46).withOpacity(0.4)
              : const Color(0xFFECFDF5));

    final pillBorder = isPurple
        ? (isDark ? const Color(0xFF8B5CF6) : const Color(0xFFDDD6FE))
        : (isDark ? const Color(0xFF10B981) : const Color(0xFFA7F3D0));

    final pillTextColor = isPurple
        ? (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9))
        : (isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857));

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            gradient: bgGradient,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: pillBorder.withOpacity(isDark ? 0.35 : 0.6),
              width: 1,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: outfitMedium(fontSize: 15.5, color: textColor),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: pillBorder, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            size: 13,
                            color: pillTextColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            badgeText,
                            style: outfitBold(
                              fontSize: 12,
                              color: pillTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Divider(height: 1, color: theme.dividerColor),
      ],
    );
  }
}
