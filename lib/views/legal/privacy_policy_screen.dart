import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      appBar: AppBar(
        backgroundColor: theme.MprimaryBackground,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: theme.MprimaryText,
            size: 20,
          ),
        ),
        title: Text(
          "Privacy Policy",
          style: AppStyle.tx16W500White.copyWith(
            color: theme.MprimaryText,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSection(
                theme,
                "1. INTRODUCTION",
                "This Privacy Policy explains how DayDone (“we”, “us”, “our”) collects, uses, stores, and shares your personal data when using our Service.\n\nYou must be at least 18 years old to use DayDone.",
              ),
              _buildSection(
                theme,
                "2. WHO WE ARE",
                "DayDone is the Data Controller for the information you submit. For customer and employee data uploaded by businesses, we act as a Data Processor.",
              ),
              _buildSection(
                theme,
                "3. DATA WE COLLECT",
                "We may collect:\n– Customer details (name, address, email, phone)\n– Employee details (name, role, permissions, leave records)\n– Job details, photos, receipts, notes\n– Quotes, invoices, VAT and financial preferences\n– Communications preferences\n– Device and usage data (IP, browser, device identifiers)\n– GPS/location data if enabled (future feature)\n– Payment processing data (via Stripe & GoCardless)\n– Calendar and scheduling data\n– Forecasting, revenue, and job history\n– SMS usage and tokens",
              ),
              _buildSection(
                theme,
                "4. CUSTOMER PORTAL",
                "Customers may access quotes and invoices via secure links without creating an account. They may approve or decline quotes and view invoices.",
              ),
              _buildSection(
                theme,
                "5. HOW WE USE DATA",
                "We use data to:\n– Provide the Service\n– Send essential job communications via email/SMS\n– Manage employees and permissions\n– Track job progress and scheduling\n– Provide forecasting and analytics\n– Handle payments and deposits\n– Sync with QuickBooks and Xero\n– Improve functionality and performance\n– Comply with legal obligations\n\nWe do not sell your personal data.",
              ),
              _buildSection(
                theme,
                "6. TRANSACTIONAL COMMUNICATIONS",
                "We send essential operational emails/SMS such as:\n– Quotes, invoices, reminders\n– Payment confirmations\n– Job updates and schedule changes\n– Status changes\n– Notifications selected by the owner\n\nThese are necessary for the Service and cannot be opted out of except by closing your account.\n\nMarketing communications (e.g., new features) require specific opt-in and can be opted out at any time.",
              ),
              _buildSection(
                theme,
                "7. LAWFUL BASIS (UK GDPR)",
                "We process data under:\n– Contract performance\n– Legitimate interests\n– Consent (marketing, GPS)\n– Legal obligation",
              ),
              _buildSection(
                theme,
                "8. EMPLOYEE DATA",
                "Employee data is controlled by the employer. Employees should contact their employer for data rights requests.",
              ),
              _buildSection(
                theme,
                "9. CUSTOMER DATA",
                "We process customer data solely on behalf of the business. Customers wishing to access or delete their information must contact the business.",
              ),
              _buildSection(
                theme,
                "10. THIRD PARTY SERVICES",
                "We share data only with:\n– Stripe (payments)\n– GoCardless (Direct Debit)\n– Twilio (SMS)\n– Hosting providers\n– Accounting integrations (QuickBooks/Xero)\n– Analytics/security partners",
              ),
              _buildSection(
                theme,
                "11. THIRD PARTY OUTAGES",
                "DayDone is not responsible for downtime or issues caused by failures in hosting, SMS, email, or payment processors.",
              ),
              _buildSection(
                theme,
                "12. FILE STORAGE",
                "Uploaded photos and receipts remain stored with the job unless deleted by the account owner.",
              ),
              _buildSection(
                theme,
                "13. SECURITY",
                "We use encryption, secure hosting, access controls, and monitoring. No system is completely secure, and users must keep login credentials safe.",
              ),
              _buildSection(
                theme,
                "14. DATA RETENTION",
                "We retain data:\n– While an account is active\n– As needed for legal/financial purposes\n– To resolve disputes and prevent fraud\n\nUsers may request deletion at any time.",
              ),
              _buildSection(
                theme,
                "15. YOUR RIGHTS",
                "Under UK GDPR, you may:\n– Access your data\n– Request correction or deletion\n– Withdraw consent (marketing/GPS)\n– Object to processing\n– Request data portability",
              ),
              _buildSection(
                theme,
                "16. CHILDREN",
                "DayDone is not for use by anyone under 18.",
              ),
              _buildSection(
                theme,
                "17. TRANSFERS OUTSIDE THE UK",
                "If data is transferred internationally, safeguards such as Standard Contractual Clauses are used.",
              ),
              _buildSection(
                theme,
                "18. UPDATES",
                "We may update this Policy. Material updates will be communicated via email or notification.",
              ),
              _buildSection(
                theme,
                "19. CONTACT",
                "DayDone, Suite Ra01 195-197, Wood Street, London, E17 3NU",
                isContact: true,
              ),
              const SizedBox(height: 40),
              Center(
                child: Text(
                  "Last Updated: 12/08/2025",
                  style: AppStyle.tx14W4001111.copyWith(
                    color: theme.MsecondaryText,
                    fontSize: 12,
                  ),
                ),
              ),
              SizedBox(height: MediaQuery.of(context).padding.bottom + 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(ThemeConfig theme, String title, String content, {bool isContact = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppStyle.tx16W500White.copyWith(
            color: theme.MprimaryText,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        if (isContact)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () async {
              final Uri emailLaunchUri = Uri(
                scheme: 'mailto',
                path: 'admin@daydone.co.uk',
              );
              try {
                await launchUrl(emailLaunchUri, mode: LaunchMode.platformDefault);
              } catch (e) {
                AppSnackbar().show(
                  title: "Error",
                  message: "Could not open email app",
                  type: SnackType.error,
                );
              }
            },
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: Text(
                "admin@daydone.co.uk",
                style: AppStyle.tx14W4001111.copyWith(
                  color: Colors.blue,
                  height: 1.5,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        Text(
          content,
          style: AppStyle.tx14W4001111.copyWith(
            color: theme.MsecondaryText,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
