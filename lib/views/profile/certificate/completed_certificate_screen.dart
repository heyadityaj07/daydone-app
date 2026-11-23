import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/configure/widget/AppSwitch.dart';
import 'package:day_done/controller/owner/settings/certificate_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CompletedCertificateScreen extends GetView<CertificateController> {
  const CompletedCertificateScreen({super.key});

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
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    _buildTitleAndStatus(context),
                    const SizedBox(height: 24),
                    _buildPdfBanner(context),
                    const SizedBox(height: 24),
                    _buildInfoSection(context),
                    const SizedBox(height: 16),
                    _buildEditRestriction(),
                    const SizedBox(height: 32),
                    _buildSectionHeader('CALL-OUT DETAILS', context),
                    const SizedBox(height: 16),
                    _buildCallOutDetails(context),
                    const SizedBox(height: 32),
                    _buildSectionHeader('APPLIANCE DETAILS', context),
                    const SizedBox(height: 16),
                    _buildApplianceDetails(context),
                    const SizedBox(height: 32),
                    _buildSectionHeader('WORK CARRIED OUT', context),
                    const SizedBox(height: 16),
                    _buildWorkCarriedOut(context),
                    const SizedBox(height: 32),
                    _buildToggleItem(
                      'Appliance Safe to Leave Operational',
                      false,
                      context,
                    ),
                    const SizedBox(height: 16),
                    _buildToggleItem('Remedial work required', true, context),
                    const SizedBox(height: 32),
                    _buildSectionHeader('SIGNATURES', context),
                    const SizedBox(height: 16),
                    _buildSignatureCard(
                      'Engineer',
                      'Second Employee',
                      '23/01/2026',
                      context,
                    ),
                    const SizedBox(height: 16),
                    _buildSignatureCard(
                      'Customer',
                      'Darryl Mccarthy',
                      '23/01/2026',
                      context,
                    ),
                    const SizedBox(height: 32),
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
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
      child: Row(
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
        ],
      ),
    );
  }

  Widget _buildTitleAndStatus(BuildContext context) {
    final theme = ThemeConfig(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Gas Service / Maintenance Record',
                style: outfitMedium(fontSize: 18, color: theme.MprimaryText),
              ),
              const SizedBox(height: 4),
              Text(
                'GH-SERVICE-2026-00022',
                style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: primary.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'Sent',
            style: outfitMedium(fontSize: 12, color: primary),
          ),
        ),
      ],
    );
  }

  Widget _buildPdfBanner(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.isDarkMode ? darkSecondaryBackground : Color(0xFFECF6FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.description_outlined, color: primary, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Certificate PDF Available',
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                    ),
                    Text(
                      'View, download, or resend the official certificate',
                      style: outfitRegular(
                        fontSize: 11,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    final certId = controller.activeCertificateId.value;
                    if (certId != null) {
                      controller.sendCertificateEmail(certId);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.McardBackground,
                    foregroundColor: primary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: theme.MstrokeColor),
                    ),
                  ),
                  child: Text(
                    'Resend',
                    style: outfitMedium(fontSize: 14, color: primary),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _buildSimpleIconButton(Icons.file_download_outlined, context),
              const SizedBox(width: 12),
              _buildSimpleIconButton(Icons.settings_outlined, context),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleIconButton(IconData icon, BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Icon(icon, color: primary, size: 20),
    );
  }

  Widget _buildInfoSection(BuildContext context) {
    final theme = ThemeConfig(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoItem('Customer', 'Akhileshwar Prasad', context),
              const SizedBox(height: 16),
              _buildInfoItem('Engineer', 'Anurag', context),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'Inspection Date',
              style: outfitMedium(fontSize: 12, color: primary),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.MstrokeColor),
                color: theme.McardBackground,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '17 Aug, 2026',
                    style: outfitRegular(
                      fontSize: 14,
                      color: theme.MsecondaryText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.expand_more,
                    color: theme.MsecondaryText,
                    size: 20,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoItem(String label, String value, BuildContext context) {
    final theme = ThemeConfig(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Container(
              height: 4,
              width: 4,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.MsecondaryText,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: outfitMedium(fontSize: 14, color: theme.MsecondaryText),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEditRestriction() {
    return Text(
      'This certificate cannot be edited.',
      style: outfitMedium(fontSize: 12, color: warningColor),
    );
  }

  Widget _buildSectionHeader(String title, BuildContext context) {
    final theme = ThemeConfig(context);
    return Text(
      title,
      style: outfitMedium(fontSize: 14, color: theme.MsecondaryText),
    );
  }

  Widget _buildCallOutDetails(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildReadOnlyLabel('Customer Reported Issue', context),
          const SizedBox(height: 8),
          _buildReadOnlyBox('Nulla ex repellendus', context),
          const SizedBox(height: 24),
          _buildReadOnlyLabel('Fault Identified', context),
          const SizedBox(height: 8),
          _buildReadOnlyBox('Nemo omnis maxime ut', context),
          const SizedBox(height: 24),
          _buildReadOnlyLabel('Cause of Fault', context),
          const SizedBox(height: 8),
          _buildReadOnlyDropdown('Poor Maintenance', context),
        ],
      ),
    );
  }

  Widget _buildApplianceDetails(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.MstrokeColor.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildReadOnlyLabel('Appliance Type', context),
          const SizedBox(height: 8),
          _buildReadOnlyBox('Pariatur Ipsa Illu', context),
          const SizedBox(height: 16),
          _buildReadOnlyLabel('Manufacturer', context),
          const SizedBox(height: 8),
          _buildReadOnlyBox('Pariatur Ea consequ', context),
          const SizedBox(height: 16),
          _buildReadOnlyLabel('Model', context),
          const SizedBox(height: 8),
          _buildReadOnlyBox('Aut dolor praesentiu', context),
          const SizedBox(height: 16),
          _buildReadOnlyLabel('Serial Number', context),
          const SizedBox(height: 8),
          _buildReadOnlyBox('Nam nulla culpa labo', context),
          const SizedBox(height: 16),
          _buildReadOnlyLabel('Location', context),
          const SizedBox(height: 8),
          _buildReadOnlyBox('Incidunt ad maxime', context),
        ],
      ),
    );
  }

  Widget _buildWorkCarriedOut(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.MstrokeColor.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildReadOnlyLabel('Diagnostic Work Performed', context),
          const SizedBox(height: 8),
          _buildReadOnlyBox('Culpa quod inventore', context),
          const SizedBox(height: 24),
          _buildReadOnlyLabel('Parts Required / Fitted', context),
          const SizedBox(height: 8),
          _buildReadOnlyBox('Ea pariatur Volupta', context),
          const SizedBox(height: 24),
          _buildToggleItem('Repairs Completed', true, context),
        ],
      ),
    );
  }

  Widget _buildReadOnlyLabel(String text, BuildContext context) {
    final theme = ThemeConfig(context);
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: text,
            style: outfitMedium(
              fontSize: 14,
              color: theme.MprimaryText.withOpacity(0.8),
            ),
          ),
          const TextSpan(
            text: ' *',
            style: TextStyle(color: errorRed),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyBox(String text, BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Text(
        text,
        style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
      ),
    );
  }

  Widget _buildReadOnlyDropdown(String text, BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            text,
            style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
          ),
          Icon(Icons.expand_more, color: theme.MsecondaryText),
        ],
      ),
    );
  }

  Widget _buildToggleItem(String label, bool value, BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: _buildReadOnlyLabel(label, context)),
          AppSwitch(
            value: value,
            onChanged: (v) {
              value = v;
            },
            activeColor: white,
            activeTrackColor: theme.switchActiveTrack,
            inactiveThumbColor: white,
            inactiveTrackColor: theme.switchInactiveTrack,
          ),
        ],
      ),
    );
  }

  Widget _buildSignatureCard(
    String type,
    String name,
    String date,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.MstrokeColor.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            type,
            style: outfitMedium(fontSize: 16, color: theme.MprimaryText),
          ),
          const SizedBox(height: 12),
          // Signature Placeholder
          SizedBox(
            height: 60,
            child: CustomPaint(
              painter: SignaturePainter(strokeColor: theme.MprimaryText),
              size: const Size(100, 60),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            name,
            style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
          ),
          Text(
            date,
            style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
          ),
        ],
      ),
    );
  }
}

class SignaturePainter extends CustomPainter {
  final Color strokeColor;

  SignaturePainter({required this.strokeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(0, size.height * 0.7);
    path.quadraticBezierTo(
      size.width * 0.2,
      size.height * 0.2,
      size.width * 0.4,
      size.height * 0.6,
    );
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.8,
      size.width * 0.6,
      size.height * 0.3,
    );
    path.quadraticBezierTo(
      size.width * 0.8,
      size.height * 0.1,
      size.width,
      size.height * 0.5,
    );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
