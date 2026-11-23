import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/employees_side/employee_certificate_controller.dart';
import 'package:day_done/controller/owner/settings/certificate_controller.dart';
import 'package:day_done/model/certificate_request_model.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Employee-side certificate detail screen.
/// Managed via GetView and Named Routes.
/// Hides summary/details sections if the data is missing.
class EmployeeCertificateDetailScreen
    extends GetView<EmployeeCertificateController> {
  const EmployeeCertificateDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final String? certId = Get.arguments as String?;

    if (certId == null) {
      return Scaffold(
        body: Center(
          child: Text(
            "Invalid Certificate ID",
            style: outfitMedium(fontSize: 16, color: theme.errorText),
          ),
        ),
      );
    }

    // Start listening to certificate updates if not already listening to this one
    if (controller.selectedCert.value?.id != certId) {
      controller.listenToCertificate(certId);
    }

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          controller.stopListeningToCertificate();
        }
      },
      child: Scaffold(
        backgroundColor: theme.McardBackground,
        body: SafeArea(
          child: Obx(() {
            if (controller.isDetailLoading.value &&
                controller.selectedCert.value == null) {
              return Center(
                child: CircularProgressIndicator(color: theme.activeColor),
              );
            }

            final cert = controller.selectedCert.value;
            if (cert == null) {
              return _buildErrorState(theme);
            }

            return Column(
              children: [
                _buildHeader(context, theme),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        _buildTitleAndStatus(cert, theme),
                        const SizedBox(height: 24),
                        _buildInfoSection(cert, theme),
                        const SizedBox(height: 24),

                        // CUSTOMER DETAILS
                        _buildSectionHeader('CUSTOMER DETAILS', theme),
                        const SizedBox(height: 12),
                        _buildCustomerCard(cert, theme),
                        const SizedBox(height: 24),

                        // SERVICE DETAILS - Hide if no relevant fields
                        if (_hasServiceDetails(cert)) ...[
                          _buildSectionHeader('SERVICE DETAILS', theme),
                          const SizedBox(height: 12),
                          _buildServiceDetailsCard(cert, theme),
                          const SizedBox(height: 24),
                        ],

                        // CP12 SPECIFIC - Hide if not cp12 type
                        if (cert.certificateType == 'cp12') ...[
                          if (_hasPropertyLandlord(cert)) ...[
                            _buildSectionHeader('PROPERTY & LANDLORD', theme),
                            const SizedBox(height: 12),
                            _buildPropertyLandlordCard(cert, theme),
                            const SizedBox(height: 24),
                          ],
                          if (_hasMeterPipework(cert)) ...[
                            _buildSectionHeader('METER & PIPEWORK', theme),
                            const SizedBox(height: 12),
                            _buildMeterPipeworkCard(cert, theme),
                            const SizedBox(height: 24),
                          ],
                        ],

                        // WASTE TRANSFER SPECIFIC
                        if (cert.certificateType == 'wasteTransfer') ...[
                          if (_hasWasteDescription(cert)) ...[
                            _buildSectionHeader('WASTE DESCRIPTION', theme),
                            const SizedBox(height: 12),
                            _buildWasteDescriptionCard(cert, theme),
                            const SizedBox(height: 24),
                          ],
                          if (_hasWasteCarrier(cert)) ...[
                            _buildSectionHeader('CARRIER & TRANSFER', theme),
                            const SizedBox(height: 12),
                            _buildWasteCarrierCard(cert, theme),
                            const SizedBox(height: 24),
                          ],
                        ],

                        // APPLIANCES - Hide if list is empty
                        if (cert.appliances.isNotEmpty) ...[
                          _buildSectionHeader(
                            'APPLIANCES (${cert.appliances.length})',
                            theme,
                          ),
                          const SizedBox(height: 12),
                          ...cert.appliances.asMap().entries.map(
                            (entry) => _buildApplianceCard(
                              entry.key,
                              entry.value,
                              theme,
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],

                        // HAZARDS - Hide if list is empty
                        if (cert.hazards.isNotEmpty) ...[
                          _buildSectionHeader(
                            'RISK ASSESSMENT (${cert.hazards.length})',
                            theme,
                          ),
                          const SizedBox(height: 12),
                          ...cert.hazards.asMap().entries.map(
                            (entry) =>
                                _buildHazardCard(entry.key, entry.value, theme),
                          ),
                          const SizedBox(height: 24),
                        ],

                        // FURTHER WORK - Hide if not required
                        if (cert.formData['furtherWorkRequired'] == true) ...[
                          _buildSectionHeader('FURTHER WORK', theme),
                          const SizedBox(height: 12),
                          _buildFurtherWorkCard(cert, theme),
                          const SizedBox(height: 24),
                        ],

                        // SIGNATURES
                        _buildSectionHeader('SIGNATURES', theme),
                        const SizedBox(height: 12),
                        _buildSignaturesCard(cert, theme),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
                _buildBottomActions(cert, theme, context),
              ],
            );
          }),
        ),
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context, ThemeConfig theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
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
          const SizedBox(width: 16),
          Text(
            'Certificate Details',
            style: outfitBold(fontSize: 18, color: theme.MprimaryText),
          ),
        ],
      ),
    );
  }

  // ── Error state ─────────────────────────────────────────────────────────────
  Widget _buildErrorState(ThemeConfig theme) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Get.back(),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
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
        ),
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 48,
                  color: theme.bodyColor.withOpacity(0.3),
                ),
                const SizedBox(height: 12),
                Text(
                  'Certificate not found',
                  style: outfitMedium(fontSize: 16, color: theme.bodyColor),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Title & Status ──────────────────────────────────────────────────────────
  Widget _buildTitleAndStatus(CertificateRequest cert, ThemeConfig theme) {
    Color statusBg;
    Color statusTextColor;
    String displayStatus;

    if (cert.status == CertificateStatus.draft) {
      statusBg = theme.warningBg;
      statusTextColor = theme.warningText;
      displayStatus = 'Draft';
    } else if (cert.status == CertificateStatus.awaitingCustomerSignature) {
      statusBg = const Color(0xFFFEF3C7);
      statusTextColor = const Color(0xFFF59E0B);
      displayStatus = 'Awaiting Signature';
    } else {
      statusBg = theme.successBg;
      statusTextColor = theme.successText;
      displayStatus = 'Completed';
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                cert.typeName,
                style: outfitBold(fontSize: 20, color: theme.MprimaryText),
              ),
              const SizedBox(height: 4),
              Text(
                cert.certificateNumber,
                style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            displayStatus,
            style: outfitMedium(fontSize: 12, color: statusTextColor),
          ),
        ),
      ],
    );
  }

  // ── Info Section ────────────────────────────────────────────────────────────
  Widget _buildInfoSection(CertificateRequest cert, ThemeConfig theme) {
    bool hasInspection = cert.inspectionDate.isNotEmpty;
    bool hasNextDue = cert.nextInspectionDate.isNotEmpty;

    // If both dates are missing, hide the whole section
    if (!hasInspection && !hasNextDue) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: theme.isDarkMode
              ? [const Color(0xFF162A4D), const Color(0xFF0A111F)]
              : [const Color(0xFFECF6FF), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          if (hasInspection)
            Expanded(
              child: _buildInfoItem(
                Icons.calendar_today,
                'Inspection',
                cert.inspectionDate,
                theme,
              ),
            ),
          if (hasInspection && hasNextDue)
            Container(
              width: 1,
              height: 40,
              color: theme.MstrokeColor.withOpacity(0.3),
            ),
          if (hasNextDue)
            Expanded(
              child: _buildInfoItem(
                Icons.event,
                'Next Due',
                cert.nextInspectionDate,
                theme,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(
    IconData icon,
    String label,
    String value,
    ThemeConfig theme,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: outfitRegular(
                    fontSize: 11,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: outfitMedium(fontSize: 13, color: theme.MprimaryText),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Section Header ──────────────────────────────────────────────────────────
  Widget _buildSectionHeader(String title, ThemeConfig theme) {
    return Text(
      title,
      style: outfitMedium(
        fontSize: 13,
        color: theme.MsecondaryText.withOpacity(0.6),
        letterSpacing: 0.5,
      ),
    );
  }

  // ── Customer Card ───────────────────────────────────────────────────────────
  Widget _buildCustomerCard(CertificateRequest cert, ThemeConfig theme) {
    return _buildCard(
      theme,
      children: [
        _buildDetailRow(
          Icons.person_outline,
          'Customer',
          cert.customerName,
          theme,
        ),
        if (cert.customerAddress.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildDetailRow(
            Icons.location_on_outlined,
            'Address',
            '${cert.customerAddress}${cert.customerPostcode.isNotEmpty ? ', ${cert.customerPostcode}' : ''}',
            theme,
          ),
        ],
        if (cert.customerPhone.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildDetailRow(
            Icons.phone_outlined,
            'Phone',
            cert.customerPhone,
            theme,
          ),
        ],
        if (cert.customerEmail.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildDetailRow(
            Icons.email_outlined,
            'Email',
            cert.customerEmail,
            theme,
          ),
        ],
        const SizedBox(height: 12),
        Divider(color: theme.MstrokeColor.withOpacity(0.5)),
        const SizedBox(height: 4),
        _buildDetailRow(
          Icons.engineering_outlined,
          'Engineer',
          cert.engineerName,
          theme,
        ),
        if (cert.gasSafeNumber.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildDetailRow(
            Icons.badge_outlined,
            'Gas Safe No.',
            cert.gasSafeNumber,
            theme,
          ),
        ],
      ],
    );
  }

  // ── Service Details Card ────────────────────────────────────────────────────
  Widget _buildServiceDetailsCard(CertificateRequest cert, ThemeConfig theme) {
    final formData = cert.formData;
    return _buildCard(
      theme,
      children: [
        if (formData['typeOfWork'] != null &&
            formData['typeOfWork'].toString().isNotEmpty)
          _buildDetailRow(
            Icons.build_outlined,
            'Type of Work',
            formData['typeOfWork'].toString(),
            theme,
          ),
        if (formData['gasTightnessTest'] != null) ...[
          const SizedBox(height: 12),
          _buildToggleRow(
            'Gas Tightness Test',
            formData['gasTightnessTest'] == true,
            theme,
          ),
        ],
        if (formData['remedialWorkRequired'] != null) ...[
          const SizedBox(height: 12),
          _buildToggleRow(
            'Remedial Work Required',
            formData['remedialWorkRequired'] == true,
            theme,
          ),
        ],
      ],
    );
  }

  // ── Property & Landlord Card (CP12) ─────────────────────────────────────────
  Widget _buildPropertyLandlordCard(
    CertificateRequest cert,
    ThemeConfig theme,
  ) {
    final formData = cert.formData;
    final hasLandlord = formData['hasLandlord'] == true;

    return _buildCard(
      theme,
      children: [
        _buildToggleRow('Has Landlord', hasLandlord, theme),
        if (hasLandlord) ...[
          if (formData['landlordName'] != null &&
              formData['landlordName'].toString().isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildDetailRow(
              Icons.person_outline,
              'Landlord',
              formData['landlordName'].toString(),
              theme,
            ),
          ],
          if (formData['landlordAddress'] != null &&
              formData['landlordAddress'].toString().isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildDetailRow(
              Icons.location_on_outlined,
              'Address',
              formData['landlordAddress'].toString(),
              theme,
            ),
          ],
        ],
      ],
    );
  }

  // ── Meter & Pipework Card (CP12) ────────────────────────────────────────────
  Widget _buildMeterPipeworkCard(CertificateRequest cert, ThemeConfig theme) {
    final formData = cert.formData;
    return _buildCard(
      theme,
      children: [
        if (formData['meterLocation'] != null &&
            formData['meterLocation'].toString().isNotEmpty)
          _buildDetailRow(
            Icons.location_on_outlined,
            'Meter Location',
            formData['meterLocation'].toString(),
            theme,
          ),
        if (formData['meterAccessibility'] != null) ...[
          const SizedBox(height: 12),
          _buildToggleRow(
            'Meter Accessible',
            formData['meterAccessibility'] == true,
            theme,
          ),
        ],
        if (formData['meterCaseSatisfactory'] != null) ...[
          const SizedBox(height: 8),
          _buildToggleRow(
            'Meter Case OK',
            formData['meterCaseSatisfactory'] == true,
            theme,
          ),
        ],
        if (formData['meterBondingSatisfactory'] != null) ...[
          const SizedBox(height: 8),
          _buildToggleRow(
            'Bonding OK',
            formData['meterBondingSatisfactory'] == true,
            theme,
          ),
        ],
        if (formData['pipeworkVisualSatisfactory'] != null ||
            formData['pipeworkJointsSatisfactory'] != null) ...[
          const SizedBox(height: 12),
          Divider(color: theme.MstrokeColor.withOpacity(0.5)),
          const SizedBox(height: 8),
          Text(
            'GAS INSTALLATION PIPEWORK',
            style: outfitMedium(
              fontSize: 11,
              color: theme.MsecondaryText.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 8),
          if (formData['pipeworkVisualSatisfactory'] != null)
            _buildToggleRow(
              'Visual Inspection OK',
              formData['pipeworkVisualSatisfactory'] == true,
              theme,
            ),
          if (formData['pipeworkJointsSatisfactory'] != null) ...[
            const SizedBox(height: 8),
            _buildToggleRow(
              'Joints OK',
              formData['pipeworkJointsSatisfactory'] == true,
              theme,
            ),
          ],
        ],
      ],
    );
  }

  // ── Appliance Card ──────────────────────────────────────────────────────────
  Widget _buildApplianceCard(
    int index,
    Map<String, dynamic> appliance,
    ThemeConfig theme,
  ) {
    final location = appliance['location'] ?? '';
    final type = appliance['equipmentType'] ??
        appliance['applianceType'] ??
        appliance['type'] ??
        '';
    final make = appliance['make'] ?? '';
    final model = appliance['model'] ?? '';
    final assetNumber = appliance['assetNumber']?.toString() ?? '';
    final testResult = appliance['testResult']?.toString() ?? '';
    final nextTestDue = appliance['nextTestDue']?.toString() ?? '';
    final isSafe = appliance['applianceSafeToUse'] == true ||
        testResult.toLowerCase() == 'pass';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.app_settings_alt,
                  color: primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Appliance #${index + 1}',
                  style: outfitBold(fontSize: 15, color: theme.MprimaryText),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isSafe ? theme.successBg : theme.errorBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isSafe ? 'Safe' : 'Unsafe',
                  style: outfitMedium(
                    fontSize: 11,
                    color: isSafe ? theme.successText : theme.errorText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (type.isNotEmpty)
            _buildDetailRow(Icons.category_outlined, 'Type', type, theme),
          if (location.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildDetailRow(
              Icons.location_on_outlined,
              'Location',
              location,
              theme,
            ),
          ],
          if (make.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildDetailRow(Icons.factory_outlined, 'Make', make, theme),
          ],
          if (model.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildDetailRow(Icons.devices_outlined, 'Model', model, theme),
          ],
          if (assetNumber.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildDetailRow(
              Icons.tag_outlined,
              'Asset/ID Number',
              assetNumber,
              theme,
            ),
          ],
          if (testResult.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildDetailRow(
              Icons.fact_check_outlined,
              'Test Result',
              testResult.capitalizeFirst ?? testResult,
              theme,
              valueColor: testResult.toLowerCase() == 'pass'
                  ? theme.successText
                  : theme.errorText,
            ),
          ],
          if (nextTestDue.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildDetailRow(
              Icons.event_outlined,
              'Next Test Due',
              nextTestDue,
              theme,
            ),
          ],
          // Combustion readings
          if (appliance['combustion1_co'] != null &&
              appliance['combustion1_co'].toString().isNotEmpty) ...[
            const SizedBox(height: 16),
            Divider(color: theme.MstrokeColor.withOpacity(0.5)),
            const SizedBox(height: 8),
            Text(
              'COMBUSTION READINGS',
              style: outfitMedium(
                fontSize: 11,
                color: theme.MsecondaryText.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 12),
            _buildReadingsTable(appliance, theme),
          ],
          // Defects
          if (appliance['defectsIdentified'] != null &&
              appliance['defectsIdentified'].toString().isNotEmpty) ...[
            const SizedBox(height: 16),
            Divider(color: theme.MstrokeColor.withOpacity(0.5)),
            const SizedBox(height: 8),
            _buildDetailRow(
              Icons.warning_amber_rounded,
              'Defects',
              appliance['defectsIdentified'].toString(),
              theme,
              valueColor: theme.errorText,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReadingsTable(
    Map<String, dynamic> appliance,
    ThemeConfig theme,
  ) {
    bool hasTest1 =
        appliance['combustion1_co'] != null ||
        appliance['combustion1_co2'] != null;
    bool hasTest2 =
        appliance['combustion2_co'] != null ||
        appliance['combustion2_co2'] != null;
    bool hasTest3 =
        appliance['combustion3_co'] != null ||
        appliance['combustion3_co2'] != null;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.MsecondaryBackground,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '',
                    style: outfitMedium(
                      fontSize: 11,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'CO',
                    style: outfitMedium(
                      fontSize: 11,
                      color: theme.MsecondaryText,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: Text(
                    'CO₂',
                    style: outfitMedium(
                      fontSize: 11,
                      color: theme.MsecondaryText,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: Text(
                    'Ratio',
                    style: outfitMedium(
                      fontSize: 11,
                      color: theme.MsecondaryText,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          // Rows - Only show if data exists
          if (hasTest1)
            _buildReadingRow(
              'Test 1',
              appliance['combustion1_co']?.toString() ?? '-',
              appliance['combustion1_co2']?.toString() ?? '-',
              appliance['combustion1_ratio']?.toString() ?? '-',
              theme,
              isLast: !hasTest2 && !hasTest3,
            ),
          if (hasTest2)
            _buildReadingRow(
              'Test 2',
              appliance['combustion2_co']?.toString() ?? '-',
              appliance['combustion2_co2']?.toString() ?? '-',
              appliance['combustion2_ratio']?.toString() ?? '-',
              theme,
              isLast: !hasTest3,
            ),
          if (hasTest3)
            _buildReadingRow(
              'Test 3',
              appliance['combustion3_co']?.toString() ?? '-',
              appliance['combustion3_co2']?.toString() ?? '-',
              appliance['combustion3_ratio']?.toString() ?? '-',
              theme,
              isLast: true,
            ),
        ],
      ),
    );
  }

  Widget _buildReadingRow(
    String label,
    String co,
    String co2,
    String ratio,
    ThemeConfig theme, {
    bool isLast = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(color: theme.MstrokeColor.withOpacity(0.3)),
              ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: outfitMedium(fontSize: 12, color: theme.MprimaryText),
            ),
          ),
          Expanded(
            child: Text(
              co,
              style: outfitRegular(fontSize: 12, color: theme.MprimaryText),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: Text(
              co2,
              style: outfitRegular(fontSize: 12, color: theme.MprimaryText),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: Text(
              ratio,
              style: outfitRegular(fontSize: 12, color: theme.MprimaryText),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  // ── Signatures Card ─────────────────────────────────────────────────────────
  Widget _buildSignaturesCard(CertificateRequest cert, ThemeConfig theme) {
    bool showEngineer = cert.isEngineerSigned || cert.engineerName.isNotEmpty;
    bool showCustomer = cert.isCustomerSigned || cert.customerName.isNotEmpty;

    if (!showEngineer && !showCustomer) return const SizedBox.shrink();

    return _buildCard(
      theme,
      children: [
        if (showEngineer)
          _buildSignatureStatus(
            'Engineer Signature',
            cert.isEngineerSigned,
            cert.engineerSignature?.name ?? cert.engineerName,
            cert.engineerSignature?.date,
            theme,
          ),
        if (showEngineer && showCustomer) ...[
          const SizedBox(height: 16),
          Divider(color: theme.MstrokeColor.withOpacity(0.5)),
          const SizedBox(height: 12),
        ],
        if (showCustomer)
          _buildSignatureStatus(
            'Customer Signature',
            cert.isCustomerSigned,
            cert.customerSignature?.name ?? cert.customerName,
            cert.customerSignature?.date,
            theme,
          ),
      ],
    );
  }

  Widget _buildSignatureStatus(
    String label,
    bool isSigned,
    String name,
    String? date,
    ThemeConfig theme,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isSigned ? theme.successBg : theme.warningBg,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isSigned ? Icons.check : Icons.pending_outlined,
            color: isSigned ? theme.successText : theme.warningText,
            size: 20,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
              ),
              const SizedBox(height: 2),
              Text(
                isSigned
                    ? 'Signed by $name${date != null && date.isNotEmpty ? ' on $date' : ''}'
                    : 'Pending - $name',
                style: outfitRegular(
                  fontSize: 12,
                  color: isSigned ? theme.successText : theme.warningText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Bottom Actions ──────────────────────────────────────────────────────────
  Widget _buildBottomActions(
    CertificateRequest cert,
    ThemeConfig theme,
    BuildContext context,
  ) {
    final isDraft = cert.status == CertificateStatus.draft;
    final isAwaiting =
        cert.status == CertificateStatus.awaitingCustomerSignature;

    if (!isDraft && !isAwaiting) {
      // Completed certificate - show PDF button if available
      if (cert.pdfUrl == null || cert.pdfUrl!.isEmpty)
        return const SizedBox.shrink();

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.MprimaryBackground,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              offset: const Offset(0, -4),
              blurRadius: 10,
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    // Open PDF
                  },
                  icon: const Icon(Icons.picture_as_pdf, size: 18),
                  label: const Text('View PDF'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Draft or Awaiting - show actions
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.MprimaryBackground,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -4),
            blurRadius: 10,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (isDraft) ...[
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    controller.viewCertificateDetails(cert.id);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: theme.isDarkMode
                          ? darkSecondaryBackground
                          : accent4,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Edit Draft',
                      style: outfitMedium(fontSize: 15, color: primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ] else
              Expanded(
                child: GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: theme.isDarkMode
                          ? darkSecondaryBackground
                          : accent4,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Back',
                      style: outfitMedium(fontSize: 15, color: primary),
                    ),
                  ),
                ),
              ),
            if (isDraft) const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: GestureDetector(
                onTap: () {
                  try {
                    // We can either find the controller or use the generic pattern
                    final certController = Get.find<CertificateController>();
                    certController.activeCertificateId.value = cert.id;
                    Get.toNamed(Routes.engineerSignature, arguments: cert.id);
                  } catch (e) {
                    Get.toNamed(Routes.engineerSignature, arguments: cert.id);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [gradientStart, gradientEnd],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.draw_outlined,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isDraft
                            ? 'Sign & Complete'
                            : 'Collect Customer Signature',
                        style: outfitMedium(fontSize: 14, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Reusable Helpers ────────────────────────────────────────────────────────
  Widget _buildCard(ThemeConfig theme, {required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String? value,
    ThemeConfig theme, {
    Color? valueColor,
  }) {
    if (value == null ||
        value.isEmpty ||
        value == '---' ||
        value.toLowerCase() == 'none' ||
        value == 'null') {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: theme.MsecondaryText),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: outfitRegular(
                    fontSize: 11,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: outfitMedium(
                    fontSize: 14,
                    color: valueColor ?? theme.MprimaryText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleRow(String label, bool value, ThemeConfig theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: outfitMedium(
              fontSize: 14,
              color: theme.MprimaryText.withOpacity(0.8),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: value ? theme.successBg : theme.errorBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            value ? 'Yes' : 'No',
            style: outfitMedium(
              fontSize: 12,
              color: value ? theme.successText : theme.errorText,
            ),
          ),
        ),
      ],
    );
  }

  // ── Waste Transfer Helpers ──────────────────────────────────────────────────
  Widget _buildWasteDescriptionCard(
    CertificateRequest cert,
    ThemeConfig theme,
  ) {
    final formData = cert.formData;
    return _buildCard(
      theme,
      children: [
        _buildDetailRow(
          Icons.description_outlined,
          'Description of Waste',
          formData['wasteDescription']?.toString() ?? '---',
          theme,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            if (_isValidValue(formData['ewcCode']))
              Expanded(
                child: _buildDetailRow(
                  Icons.inventory_2_outlined,
                  'EWC Code',
                  formData['ewcCode']?.toString(),
                  theme,
                ),
              ),
            if (_isValidValue(formData['wasteQuantity']))
              Expanded(
                child: _buildDetailRow(
                  Icons.scale_outlined,
                  'Quantity',
                  formData['wasteQuantity']?.toString(),
                  theme,
                ),
              ),
          ],
        ),
        if (formData['containment'] != null) ...[
          const SizedBox(height: 12),
          _buildDetailRow(
            Icons.shopping_bag_outlined,
            'Containment',
            formData['containment']?.toString().capitalizeFirst ?? '---',
            theme,
          ),
        ],
      ],
    );
  }

  Widget _buildWasteCarrierCard(CertificateRequest cert, ThemeConfig theme) {
    final formData = cert.formData;
    return _buildCard(
      theme,
      children: [
        _buildDetailRow(
          Icons.local_shipping_outlined,
          'Carrier',
          formData['carrierName']?.toString() ?? cert.engineerName,
          theme,
        ),
        const SizedBox(height: 12),
        _buildDetailRow(
          Icons.badge_outlined,
          'Registration No.',
          formData['carrierRegNo']?.toString() ?? '---',
          theme,
        ),
        if (formData['vehicleReg'] != null) ...[
          const SizedBox(height: 12),
          _buildDetailRow(
            Icons.minor_crash_outlined,
            'Vehicle Reg',
            formData['vehicleReg']?.toString() ?? '---',
            theme,
          ),
        ],
        const SizedBox(height: 12),
        Divider(color: theme.MstrokeColor.withOpacity(0.5)),
        const SizedBox(height: 12),
        _buildDetailRow(
          Icons.place_outlined,
          'Place of Transfer',
          formData['transferAddress']?.toString() ?? cert.customerAddress,
          theme,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            if (_isValidValue(formData['transferDate']))
              Expanded(
                child: _buildDetailRow(
                  Icons.calendar_today_outlined,
                  'Date',
                  formData['transferDate']?.toString(),
                  theme,
                ),
              ),
            if (_isValidValue(formData['transferTime']))
              Expanded(
                child: _buildDetailRow(
                  Icons.access_time_outlined,
                  'Time',
                  formData['transferTime']?.toString(),
                  theme,
                ),
              ),
          ],
        ),
      ],
    );
  }

  // ── Hazard Card (Risk Assessment) ──────────────────────────────────────────
  Widget _buildHazardCard(
    int index,
    Map<String, dynamic> hazard,
    ThemeConfig theme,
  ) {
    final description = hazard['hazardDescription'] ?? '';
    final location = hazard['location'] ?? '';
    final riskLevel = (hazard['riskLevel'] ?? 'medium').toString();
    final controls = hazard['controlMeasures'] ?? '';

    Color riskColor;
    switch (riskLevel.toLowerCase()) {
      case 'low':
        riskColor = Colors.green;
        break;
      case 'high':
        riskColor = theme.errorText;
        break;
      default:
        riskColor = Colors.orange;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: riskColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: riskColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Hazard #${index + 1}',
                  style: outfitBold(fontSize: 15, color: theme.MprimaryText),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: riskColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  riskLevel.toUpperCase(),
                  style: outfitMedium(fontSize: 11, color: riskColor),
                ),
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildDetailRow(
              Icons.description_outlined,
              'Description',
              description,
              theme,
            ),
          ],
          if (location.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildDetailRow(
              Icons.location_on_outlined,
              'Location',
              location,
              theme,
            ),
          ],
          if (controls.isNotEmpty) ...[
            const SizedBox(height: 16),
            Divider(color: theme.MstrokeColor.withOpacity(0.5)),
            const SizedBox(height: 8),
            Text(
              'CONTROL MEASURES',
              style: outfitMedium(
                fontSize: 11,
                color: theme.MsecondaryText.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              controls,
              style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
            ),
          ],
        ],
      ),
    );
  }

  // ── Further Work Card ───────────────────────────────────────────────────────
  Widget _buildFurtherWorkCard(CertificateRequest cert, ThemeConfig theme) {
    final details =
        cert.formData['furtherWorkDetails'] ?? 'No details provided';

    return _buildCard(
      theme,
      children: [
        _buildToggleRow('Remedial Work Required', true, theme),
        const SizedBox(height: 12),
        Divider(color: theme.MstrokeColor.withOpacity(0.5)),
        const SizedBox(height: 10),
        Text(
          'DETAILS',
          style: outfitMedium(
            fontSize: 11,
            color: theme.MsecondaryText.withOpacity(0.6),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          details,
          style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
        ),
      ],
    );
  }

  // ── Visibility Helpers ──────────────────────────────────────────────────────
  bool _isValidValue(dynamic value) {
    if (value == null) return false;
    final s = value.toString();
    return s.isNotEmpty &&
        s != '---' &&
        s.toLowerCase() != 'none' &&
        s != 'null';
  }

  bool _hasServiceDetails(CertificateRequest cert) {
    final fd = cert.formData;
    return _isValidValue(fd['typeOfWork']) ||
        fd['gasTightnessTest'] != null ||
        fd['remedialWorkRequired'] != null;
  }

  bool _hasWasteDescription(CertificateRequest cert) {
    final fd = cert.formData;
    return _isValidValue(fd['wasteDescription']) ||
        _isValidValue(fd['ewcCode']) ||
        _isValidValue(fd['wasteQuantity']);
  }

  bool _hasWasteCarrier(CertificateRequest cert) {
    final fd = cert.formData;
    return _isValidValue(fd['carrierName']) ||
        _isValidValue(fd['carrierRegNo']);
  }

  bool _hasPropertyLandlord(CertificateRequest cert) {
    final fd = cert.formData;
    // If hasLandlord is true, we always show it.
    // If it's false, we might want to hide it if user says "if no value then hide it".
    // But usually "Has Landlord: No" is valuable. Let's stick to true check.
    return fd['hasLandlord'] == true || _isValidValue(fd['landlordName']);
  }

  bool _hasMeterPipework(CertificateRequest cert) {
    final fd = cert.formData;
    return _isValidValue(fd['meterLocation']) ||
        fd['meterAccessibility'] != null ||
        fd['meterCaseSatisfactory'] != null ||
        fd['pipeworkVisualSatisfactory'] != null;
  }
}
