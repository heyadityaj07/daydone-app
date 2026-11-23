import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/addon_discovery_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AddonDiscoveryScreen extends GetView<AddonDiscoveryController> {
  const AddonDiscoveryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;

    return Scaffold(
      backgroundColor: theme.currentBgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.titleColor),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Add-ons",
          style: outfitBold(fontSize: 18, color: theme.titleColor),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Top Badge: ✨ Available Add-ons
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E3A8A).withOpacity(0.4)
                        : const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF3B82F6).withOpacity(0.4)
                          : const Color(0xFFBFDBFE),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        size: 14,
                        color: isDark
                            ? const Color(0xFF93C5FD)
                            : const Color(0xFF1D4ED8),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "Available Add-ons",
                        style: outfitBold(
                          fontSize: 12,
                          color: isDark
                              ? const Color(0xFF93C5FD)
                              : const Color(0xFF1D4ED8),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Main Heading
                Text(
                  "Get more from DayDone",
                  textAlign: TextAlign.center,
                  style: outfitBold(
                    fontSize: 24,
                    color: theme.titleColor,
                  ),
                ),

                const SizedBox(height: 8),

                // Subtitle
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Text(
                    "Take a closer look at Certificates and Waste Management - two powerful add-ons designed to help you get more from DayDone. Request free access and try them during your trial.",
                    textAlign: TextAlign.center,
                    style: outfitRegular(
                      fontSize: 13.5,
                      color: theme.subtitleColor,
                      height: 1.45,
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Card 1: Certificate Management
                _buildAddonCard(
                  context: context,
                  theme: theme,
                  addonKey: 'certificates',
                  title: "Certificate Management",
                  tagline: "Compliance certificates, handled end to end",
                  description:
                      "Create, issue and track compliance certificates (CP12, EICR, PAT Testing and more) with customer signature collection built in.",
                  benefits: const [
                    "CP12, EICR, PAT Testing and more certificate types",
                    "Customer signature collection on every certificate",
                    "All certificates organised per job and customer",
                  ],
                  icon: Icons.assignment_turned_in_outlined,
                  iconBgColor: isDark
                      ? const Color(0xFF1E3A8A).withOpacity(0.3)
                      : const Color(0xFFDBEAFE),
                  iconColor: isDark
                      ? const Color(0xFF93C5FD)
                      : const Color(0xFF2563EB),
                  buttonColor: const Color(0xFF2563EB),
                  monthlyPrice: controller.certMonthlyPrice.value,
                  yearlyPrice: controller.certYearlyPrice.value,
                  openLabel: "Open Certificates",
                ),

                const SizedBox(height: 20),

                // Card 2: Waste Management
                _buildAddonCard(
                  context: context,
                  theme: theme,
                  addonKey: 'waste',
                  title: "Waste Management",
                  tagline: "Waste disposal tracking and reporting",
                  description:
                      "Track waste disposal, skip numbers and weights per job, and generate Waste Transfer Notes for your records and customers.",
                  benefits: const [
                    "Waste tracking on every job (skip number, quantity, weight)",
                    "Waste Transfer Notes generated automatically",
                    "Waste Reports hub with per-customer history and PDF export",
                  ],
                  icon: Icons.recycling_outlined,
                  iconBgColor: isDark
                      ? const Color(0xFF065F46).withOpacity(0.3)
                      : const Color(0xFFDCFCE7),
                  iconColor: isDark
                      ? const Color(0xFF6EE7B7)
                      : const Color(0xFF16A34A),
                  buttonColor: const Color(0xFF16A34A),
                  monthlyPrice: controller.wasteMonthlyPrice.value,
                  yearlyPrice: controller.wasteYearlyPrice.value,
                  openLabel: "Open Waste Reports",
                ),

                const SizedBox(height: 24),

                // Bottom Banner: Want immediate access?
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2563EB).withOpacity(0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        "Want immediate access?",
                        textAlign: TextAlign.center,
                        style: outfitBold(fontSize: 19, color: Colors.white),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Subscribe now and add Certificates and Waste Management to your plan straight away.",
                        textAlign: TextAlign.center,
                        style: outfitRegular(
                          fontSize: 13,
                          color: const Color(0xFFDBEAFE),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        onPressed: () => controller.subscribeNow(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF1D4ED8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              "Subscribe Now",
                              style: outfitBold(
                                fontSize: 14,
                                color: const Color(0xFF1D4ED8),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.arrow_forward,
                              size: 16,
                              color: Color(0xFF1D4ED8),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildAddonCard({
    required BuildContext context,
    required ThemeConfig theme,
    required String addonKey,
    required String title,
    required String tagline,
    required String description,
    required List<String> benefits,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required Color buttonColor,
    required double monthlyPrice,
    required double yearlyPrice,
    required String openLabel,
  }) {
    final isDark = theme.isDarkMode;
    final isEnabled = controller.isAddonEnabled(addonKey);
    final isRequested = controller.isAddonRequested(addonKey);
    final isRequesting = controller.requestingAddon.value == addonKey;
    final isTrial = controller.isTrial.value;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF2E2E2E) : const Color(0xFFE5E7EB),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Icon + Title/Tagline + Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: outfitBold(
                        fontSize: 16.5,
                        color: theme.titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tagline,
                      style: outfitRegular(
                        fontSize: 12.5,
                        color: theme.subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isEnabled
                      ? (isDark
                          ? const Color(0xFF065F46).withOpacity(0.3)
                          : const Color(0xFFDCFCE7))
                      : (isDark
                          ? const Color(0xFF2E2E2E)
                          : const Color(0xFFF3F4F6)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isEnabled ? "ENABLED" : "ADD-ON",
                  style: outfitBold(
                    fontSize: 10,
                    color: isEnabled
                        ? (isDark
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFF15803D))
                        : (isDark
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFF6B7280)),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Description
          Text(
            description,
            style: outfitRegular(
              fontSize: 13,
              color: theme.bodyColor.withOpacity(0.85),
              height: 1.4,
            ),
          ),

          const SizedBox(height: 14),

          // Bullet benefits
          Column(
            children: benefits.map((b) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2.0),
                      child: Icon(
                        Icons.check_circle,
                        color: Color(0xFF16A34A),
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        b,
                        style: outfitRegular(
                          fontSize: 12.5,
                          color: theme.titleColor.withOpacity(0.9),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 14),

          // Pricing
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                "£${monthlyPrice.toStringAsFixed(2)}",
                style: outfitBold(fontSize: 22, color: theme.titleColor),
              ),
              const SizedBox(width: 4),
              Text(
                "/month",
                style: outfitRegular(fontSize: 13, color: theme.subtitleColor),
              ),
              const SizedBox(width: 6),
              Text(
                "(£${yearlyPrice.toStringAsFixed(0)}/year)",
                style: outfitRegular(fontSize: 12, color: theme.subtitleColor),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // CTA Action
          _buildCardCta(
            theme: theme,
            addonKey: addonKey,
            isEnabled: isEnabled,
            isRequested: isRequested,
            isRequesting: isRequesting,
            isTrial: isTrial,
            buttonColor: buttonColor,
            openLabel: openLabel,
          ),
        ],
      ),
    );
  }

  Widget _buildCardCta({
    required ThemeConfig theme,
    required String addonKey,
    required bool isEnabled,
    required bool isRequested,
    required bool isRequesting,
    required bool isTrial,
    required Color buttonColor,
    required String openLabel,
  }) {
    final isDark = theme.isDarkMode;

    if (isEnabled) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user_rounded,
                color: Color(0xFF16A34A),
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                "Enabled on your account",
                style: outfitMedium(
                  fontSize: 13,
                  color: const Color(0xFF16A34A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: () => controller.openAddon(addonKey),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark
                    ? const Color(0xFF2E2E2E)
                    : const Color(0xFF111827),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    openLabel,
                    style: outfitBold(fontSize: 14, color: Colors.white),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_forward, size: 16, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (isRequested) {
      return Container(
        width: double.infinity,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF065F46).withOpacity(0.2)
              : const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark
                ? const Color(0xFF059669).withOpacity(0.5)
                : const Color(0xFFA7F3D0),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_rounded,
              color: Color(0xFF15803D),
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              "Request Sent",
              style: outfitBold(
                fontSize: 14,
                color: const Color(0xFF15803D),
              ),
            ),
          ],
        ),
      );
    }

    if (isTrial) {
      return SizedBox(
        width: double.infinity,
        height: 44,
        child: ElevatedButton(
          onPressed: controller.requestingAddon.value != null
              ? null
              : () => controller.requestAccess(addonKey),
          style: ElevatedButton.styleFrom(
            backgroundColor: buttonColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 0,
          ),
          child: isRequesting
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "Requesting...",
                      style: outfitBold(fontSize: 14, color: Colors.white),
                    ),
                  ],
                )
              : Text(
                  "Request Access",
                  style: outfitBold(fontSize: 14, color: Colors.white),
                ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 44,
      child: ElevatedButton(
        onPressed: () => controller.subscribeNow(),
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Manage in Subscription",
              style: outfitBold(fontSize: 14, color: Colors.white),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.arrow_forward, size: 16, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
