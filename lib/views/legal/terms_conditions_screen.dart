import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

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
          "Terms & Conditions",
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
                "These Terms of Service (“Terms”) govern your use of the DayDone platform, website, and related services (“Service”). By accessing or using DayDone, you agree to these Terms. If you do not agree, you must stop using the Service.\n\nDayDone\nSuite Ra01 195-197, Wood Street, London, United Kingdom, E17 3NU\n\nYou must be at least 18 to use DayDone.",
                isContact: true,
              ),
              _buildSection(
                theme,
                "2. THE SERVICE",
                "DayDone provides job scheduling, customer management, work tracking, time logs, invoicing, team management, and related tools used by trade and service businesses.\n\nWe may update or improve the Service at any time.",
              ),
              _buildSection(
                theme,
                "3. ACCOUNT REGISTRATION",
                "You must provide accurate information when creating an account. You are responsible for safeguarding your password and for any activity on your account.\n\nIf you create an account on behalf of a business, you confirm you have authority to bind that business to these Terms.",
              ),
              _buildSection(
                theme,
                "4. USER ROLES & ACCESS",
                "Business owners may create team/employee accounts. You are responsible for:\n– Managing your users\n– Ensuring they follow these Terms\n– Revoking access when staff leave",
              ),
              _buildSection(
                theme,
                "5. CUSTOMER DATA & GDPR",
                "You may store customer names, addresses, communications, job notes, and other data within DayDone. You are responsible for ensuring you have a lawful basis (e.g., legitimate interest) to store and process that customer data.\n\nDayDone acts as a Data Processor for customer data you upload. You must comply with UK GDPR.",
              ),
              _buildSection(
                theme,
                "6. PAYMENTS & BILLING",
                "Paid plans renew automatically unless cancelled. Fees are billed monthly or annually in advance.\n\nPayment processing is handled by:\n– Stripe (card payments)\n– GoCardless (Direct Debit payments)\n\nWe do not store payment card or bank details.\n\nFees are non-refundable unless required by law.",
              ),
              _buildSection(
                theme,
                "7. FREE TRIALS",
                "If you receive a free trial, DayDone may limit features during the trial. Your account will convert to a paid subscription unless cancelled before the trial ends.",
              ),
              _buildSection(
                theme,
                "8. THIRD-PARTY SERVICES & OUTAGES",
                "DayDone relies on third-party partners, including hosting providers, email gateways, map/location services, Stripe, and GoCardless.\n\nThese services may experience outages outside our control.\n\nDayDone is not responsible for downtime, delays, data loss, or performance issues caused by third-party systems.\n\nWe will make reasonable efforts to resolve issues quickly.",
              ),
              _buildSection(
                theme,
                "9. ACCEPTABLE USE",
                "You may not:\n– Upload harmful, illegal, or infringing content\n– Use DayDone to harass, abuse, or threaten others\n– Attempt to access or disrupt DayDone systems\n– Reverse-engineer or copy the platform\n– Upload malware or automated scripts\n– Use DayDone for unlawful activities\n– Access DayDone to build a competing product\n\nWe may suspend accounts that violate these rules.",
              ),
              _buildSection(
                theme,
                "10. USER CONTENT",
                "You retain ownership of all data you upload.\n\nYou grant DayDone a licence to store, process, and display the content solely for the purpose of providing the Service.\n\nWe do not sell user data.",
              ),
              _buildSection(
                theme,
                "11. DATA STORAGE & SECURITY",
                "We use secure UK/EU-based hosting. Data is encrypted at rest and in transit.\n\nNo system is 100% secure. You are responsible for maintaining strong passwords and internal access control.",
              ),
              _buildSection(
                theme,
                "12. SERVICE AVAILABILITY",
                "We aim for high uptime but cannot guarantee the Service will be uninterrupted.\n\nScheduled maintenance may occur.",
              ),
              _buildSection(
                theme,
                "13. TERMINATION",
                "You may cancel your subscription at any time.\n\nWe may suspend or terminate accounts for:\n– Non-payment\n– Abuse of the Service\n– Legal compliance reasons\n– Security risks\n– Breach of these Terms\n\nUpon termination, your access will cease. You may request a data export before closure.",
              ),
              _buildSection(
                theme,
                "14. LIMITATION OF LIABILITY",
                "To the maximum extent permitted under UK law:\n– DayDone is not liable for lost profits, lost business, data loss, or indirect damages.\n– Our total liability is limited to the amount paid by you in the last 12 months.\n\nNothing excludes liability for fraud or death/personal injury caused by negligence.",
              ),
              _buildSection(
                theme,
                "15. INDEMNITY",
                "You agree to indemnify DayDone against claims arising from:\n– Your misuse of the Service\n– Your uploaded data\n– Your violation of laws or regulations",
              ),
              _buildSection(
                theme,
                "16. CONFIDENTIALITY",
                "Both parties must keep confidential any non-public information disclosed during use of the Service.",
              ),
              _buildSection(
                theme,
                "17. GOVERNING LAW",
                "These Terms are governed by the laws of England and Wales.\n\nAny disputes will be resolved exclusively in the courts of England and Wales.",
              ),
              _buildSection(
                theme,
                "18. CHANGES TO THESE TERMS",
                "We may update these Terms. Material changes will be communicated via email or notification.\n\nContinuing to use the Service means you accept the updated Terms.",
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
              padding: const EdgeInsets.only(bottom: 8.0),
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
