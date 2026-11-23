import 'dart:convert';

import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/configure/widget/AppSwitch.dart';
import 'package:day_done/controller/owner/settings/certificate_controller.dart';
import 'package:day_done/model/certificate_model.dart';
import 'package:day_done/model/certificate_schema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class CertificateFormScreen extends GetView<CertificateController> {
  CertificateFormScreen({super.key});

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Obx(() {
      final certType = controller.selectedTypeKey.value;
      final schema = CertificateSchemaProvider.getSchema(certType);

      return Scaffold(
        backgroundColor: theme.MprimaryBackground,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: SingleChildScrollView(
                  clipBehavior: Clip.antiAliasWithSaveLayer,

                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 24),
                        _buildTitleSection(context, schema.name),
                        _buildPdfActionBar(context),
                        const SizedBox(height: 24),
                        _buildInfoSummary(context),
                        const SizedBox(height: 16),

                        // Read-Only Warning Banner
                        if (controller.isReadOnly)
                          _buildReadOnlyBanner(context),

                        const SizedBox(height: 24),

                        // 1. Initial Sections (Property Details, etc.)
                        if (schema.sections != null)
                          ...schema.sections!.map(
                            (section) => _buildDynamicSection(section, context),
                          ),

                        // 2. Conditional Sections (triggered by toggle/dropdown fields)
                        if (schema.conditionalSections != null)
                          ...schema.conditionalSections!.map(
                            (cs) => _buildConditionalSection(cs, context),
                          ),

                        // 3. Repeaters (Appliances, Hazards, etc.)
                        if (schema.repeaters != null)
                          ...schema.repeaters!.map(
                            (repeater) => buildRepeater(repeater, context),
                          ),

                        // 4. Sections After Repeaters (Gas Safety Checks, General)
                        if (schema.sectionsAfterRepeaters != null)
                          ...schema.sectionsAfterRepeaters!.map(
                            (section) => _buildDynamicSection(section, context),
                          ),

                        // Signatures Section
                        buildSignaturesSection(context),

                        const SizedBox(
                          height: 100,
                        ), // Spacing for bottom buttons
                      ],
                    ),
                  ),
                ),
              ),
              buildBottomButtons(context),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildHeader(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16),
      decoration: BoxDecoration(
        color: theme.MprimaryBackground,
        border: Border(
          bottom: BorderSide(color: theme.MstrokeColor.withOpacity(0.5)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => Get.back(),
              child: Row(
                children: [
                  Icon(
                    Icons.arrow_back_ios_new,
                    color: theme.MsecondaryText,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      "Back to Certificates",
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.MsecondaryText,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          Obx(() {
            final activeCert = controller.certificateRequests.firstWhereOrNull(
              (c) => c.id == controller.activeCertificateId.value,
            );
            return _buildStatusBadge(activeCert?.status ?? 'draft');
          }),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color = warningColor;
    String text = 'Draft';

    if (status == 'completed') {
      color = successColor;
      text = 'Completed';
    } else if (status == 'awaiting_customer_signature') {
      color = Colors.orange;
      text = 'Awaiting Signature';
    } else if (status == 'sent') {
      color = primary;
      text = 'Sent';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: outfitMedium(fontSize: 12, color: color)),
    );
  }

  Widget _buildTitleSection(BuildContext context, String title) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final activeCert = controller.certificateRequests.firstWhereOrNull(
        (c) => c.id == controller.activeCertificateId.value,
      );
      final number = activeCert?.certificateNumber ?? '---';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: outfitBold(fontSize: 24, color: theme.MprimaryText),
          ),
          const SizedBox(height: 4),
          Text(
            "Certificate Number: $number",
            style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
          ),
        ],
      );
    });
  }

  Widget _buildPdfActionBar(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final cert = controller.certificateRequests.firstWhereOrNull(
        (c) => c.id == controller.activeCertificateId.value,
      );
      if (cert == null || cert.status == 'draft') {
        return const SizedBox.shrink();
      }

      final isGenerating = controller.generatingPdfIds.contains(cert.id);
      final isViewing = controller.viewingPdfIds.contains(cert.id);
      final isDownloading = controller.downloadingPdfIds.contains(cert.id);
      final isSending = controller.sendingEmailIds.contains(cert.id);

      return Container(
        margin: const EdgeInsets.only(top: 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: primary.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: primary.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.description_outlined,
                    color: primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cert.pdfUrl != null && cert.pdfUrl!.isNotEmpty
                            ? 'Certificate PDF Available'
                            : 'Certificate PDF',
                        style: outfitMedium(
                          fontSize: 14,
                          color: theme.MprimaryText,
                        ),
                      ),
                      Text(
                        cert.pdfUrl != null && cert.pdfUrl!.isNotEmpty
                            ? 'View, download, or resend the official certificate'
                            : 'View, download, or generate the official certificate',
                        style: outfitRegular(
                          fontSize: 12,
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
                _buildPdfButton(
                  icon: isViewing
                      ? Icons.hourglass_empty
                      : Icons.visibility_outlined,
                  label: isViewing ? 'Opening...' : 'View',
                  onTap: (isGenerating || isViewing || isDownloading)
                      ? () {}
                      : () {
                          if (cert.pdfUrl != null && cert.pdfUrl!.isNotEmpty) {
                            controller.openPdfUrl(cert.pdfUrl!);
                          } else {
                            controller.generateCertificatePDF(
                              cert.id,
                              forView: true,
                            );
                          }
                        },
                  theme: theme,
                ),
                const SizedBox(width: 8),
                _buildPdfButton(
                  icon: isDownloading
                      ? Icons.hourglass_empty
                      : Icons.download_outlined,
                  label: isDownloading ? 'Downloading...' : 'Download',
                  onTap: (isGenerating || isViewing || isDownloading)
                      ? () {}
                      : () {
                          if (cert.pdfUrl != null && cert.pdfUrl!.isNotEmpty) {
                            controller.downloadCertificatePdf(cert);
                          } else {
                            controller.generateCertificatePDF(
                              cert.id,
                              forDownload: true,
                            );
                          }
                        },
                  theme: theme,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: (isGenerating || isSending)
                        ? null
                        : () => controller.sendCertificateEmail(cert.id),
                    icon: isSending
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_outlined, size: 16),
                    label: Text(isSending ? 'Sending...' : 'Resend'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildPdfButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required ThemeConfig theme,
  }) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16),
        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        style: OutlinedButton.styleFrom(
          foregroundColor: theme.MprimaryText,
          side: BorderSide(color: theme.MstrokeColor),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          backgroundColor: theme.McardBackground,
        ),
      ),
    );
  }

  Widget _buildReadOnlyBanner(BuildContext context) {
    return Obx(() {
      final activeCert = controller.certificateRequests.firstWhereOrNull(
        (c) => c.id == controller.activeCertificateId.value,
      );
      final status = activeCert?.status ?? '';
      final msg = status == 'awaiting_customer_signature'
          ? 'This certificate is awaiting customer signature and cannot be edited.'
          : 'This certificate is cannot be edited.';

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEFCE8), // Yellow light bg
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFFEF08A)), // Yellow border
        ),
        child: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Color(0xFFA16207),
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                msg,
                style: outfitMedium(
                  fontSize: 14,
                  color: const Color(0xFFA16207),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildInfoSummary(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final cert = controller.certificateRequests.firstWhereOrNull(
        (c) => c.id == controller.activeCertificateId.value,
      );
      if (cert == null) return const SizedBox.shrink();

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.MstrokeColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildSummaryColumn(
                    'Customer',
                    cert.customerName,
                    theme,
                    subtitle: cert.customerAddress,
                    isCustomer: true,
                    onTap: controller.isReadOnly
                        ? null
                        : () => _showEditCustomerBottomSheet(context),
                  ),
                ),
                _buildSummaryDivider(theme),
                Expanded(
                  child: _buildSummaryColumn(
                    'Engineer',
                    cert.engineerName,
                    theme,
                  ),
                ),
                // _buildSummaryDivider(theme),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: _buildSummaryColumn(
                'Inspection Date',
                DateFormat(
                  'EEEE, dd MMMM yyyy',
                ).format(controller.inspectionDate.value),
                theme,
                isDate: true,
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSummaryColumn(
    String label,
    String value,
    ThemeConfig theme, {
    String? subtitle,
    bool isDate = false,
    bool isCustomer = false,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
        ),
        const SizedBox(height: 4),
        if (isDate)
          GestureDetector(
            onTap: controller.isReadOnly
                ? null
                : () async {
                    DateTime? picked = await showDatePicker(
                      context: Get.context!,
                      initialDate: controller.inspectionDate.value,
                      firstDate: DateTime(1900),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      controller.inspectionDate.value = picked;
                      controller.updateFormField(
                        'inspectionDate',
                        picked.toIso8601String().split('T')[0],
                      );
                    }
                  },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_month_outlined,
                    size: 16,
                    color: primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      value,
                      style: outfitMedium(
                        fontSize: 13,
                        color: theme.MprimaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (!controller.isReadOnly)
                    Icon(
                      Icons.expand_more,
                      size: 18,
                      color: theme.MsecondaryText,
                    ),
                ],
              ),
            ),
          )
        else if (isCustomer)
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          value,
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (subtitle != null && subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: outfitRegular(
                              fontSize: 11,
                              color: theme.MsecondaryText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.edit, size: 14, color: theme.MsecondaryText),
                  ],
                ],
              ),
            ),
          )
        else ...[
          Text(
            value,
            style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ],
    );
  }

  void _showEditCustomerBottomSheet(BuildContext context) {
    final theme = ThemeConfig(context);
    final nameEditController = TextEditingController(
      text: controller.nameController.text,
    );
    final addressEditController = TextEditingController(
      text: controller.addressController.text,
    );
    final postcodeEditController = TextEditingController(
      text: controller.postcodeController.text,
    );
    final phoneEditController = TextEditingController(
      text: controller.phoneController.text,
    );
    final emailEditController = TextEditingController(
      text: controller.emailController.text,
    );
    final formKey = GlobalKey<FormState>();

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(color: theme.MstrokeColor),
        ),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Edit Customer Details',
                      style: outfitBold(
                        fontSize: 18,
                        color: theme.MprimaryText,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: theme.MsecondaryText),
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Customer Name',
                  style: outfitMedium(
                    fontSize: 13,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: nameEditController,
                  decoration: inputDecoration('Name', context),
                  style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                Text(
                  'Address',
                  style: outfitMedium(
                    fontSize: 13,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: addressEditController,
                  decoration: inputDecoration('Address', context),
                  style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                Text(
                  'Postcode',
                  style: outfitMedium(
                    fontSize: 13,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: postcodeEditController,
                  decoration: inputDecoration('Postcode', context),
                  style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                Text(
                  'Phone Number',
                  style: outfitMedium(
                    fontSize: 13,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: phoneEditController,
                  decoration: inputDecoration('Phone', context),
                  style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                Text(
                  'Email Address',
                  style: outfitMedium(
                    fontSize: 13,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: emailEditController,
                  decoration: inputDecoration('Email', context),
                  style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (formKey.currentState?.validate() ?? false) {
                        Get.back();
                        await controller.updateCustomerDetails(
                          name: nameEditController.text.trim(),
                          address: addressEditController.text.trim(),
                          postcode: postcodeEditController.text.trim(),
                          phone: phoneEditController.text.trim(),
                          email: emailEditController.text.trim(),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Save Changes',
                      style: outfitMedium(fontSize: 16, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  Widget _buildSummaryDivider(ThemeConfig theme) {
    return Container(
      height: 40,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      color: theme.MstrokeColor,
    );
  }

  Widget _buildDynamicSection(
    CertificateSection section,
    BuildContext context,
  ) {
    return _buildSectionCard(
      title: section.title,
      icon: section.icon,
      context: context,
      // No outer Obx here — reactivity is handled per-field inside _buildFieldGrid
      child: _buildFieldGrid(
        fields: section.fields,
        context: context,
        buildField: (field) => buildField(field, context),
      ),
    );
  }

  // Generic 2-column grid for any list of fields.
  // Fields with showIf are individually wrapped in Obx for reactivity.
  // Fields without showIf are built statically (no Obx needed).
  //
  // [showIfResolver] — optional override for evaluating showIf conditions.
  // When omitted, falls back to _evaluateShowIf (reads controller.formData).
  // Pass a custom resolver for repeater item fields so showIf reads from the
  // item's own data (e.g. applianceType inside an appliance card).
  Widget _buildFieldGrid({
    required List<CertificateField> fields,
    required BuildContext context,
    required Widget Function(CertificateField) buildField,
    bool Function(dynamic showIf)? showIfResolver,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fullWidth = constraints.maxWidth;
        final halfWidth = (fullWidth - 16) / 2;

        return Obx(() {
          final visibleFields = fields.where((field) {
            if (field.showIf == null) return true;
            return showIfResolver != null
                ? showIfResolver(field.showIf)
                : _evaluateShowIf(field.showIf);
          }).toList();

          final widgets = <Widget>[];
          int i = 0;
          while (i < visibleFields.length) {
            final field = visibleFields[i];
            final isFullW =
                field.fullWidth ||
                field.type == FieldType.textarea ||
                field.type == FieldType.jobSelect ||
                (field.type == FieldType.toggle && field.id == 'hasLandlord');

            if (isFullW) {
              widgets.add(buildField(field));
              i++;
            } else {
              // Try to pair with the next non-full-width field
              if (i + 1 < visibleFields.length &&
                  !visibleFields[i + 1].fullWidth &&
                  visibleFields[i + 1].type != FieldType.textarea) {
                final next = visibleFields[i + 1];
                widgets.add(
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: halfWidth, child: buildField(field)),
                      const SizedBox(width: 16),
                      SizedBox(width: halfWidth, child: buildField(next)),
                    ],
                  ),
                );
                i += 2;
              } else {
                widgets.add(buildField(field));
                i++;
              }
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: widgets
                .map(
                  (w) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: w,
                  ),
                )
                .toList(),
          );
        });
      },
    );
  }

  /// Evaluates a showIf condition against current formData.
  /// Supports: simple equality, notIn list, nested AND/OR conditions.
  bool _evaluateShowIf(dynamic showIf) {
    if (showIf == null) return true;
    return _evaluateShowIfWithData(showIf, (key) => controller.formData[key]);
  }

  /// Evaluates a showIf condition against an ApplianceDetail item's values.
  bool _evaluateShowIfForAppliance(dynamic showIf, ApplianceDetail item) {
    if (showIf == null) return true;
    return _evaluateShowIfWithData(showIf, (key) => item.values[key]?.value);
  }

  /// Evaluates a showIf condition against a Map-based repeater item.
  bool _evaluateShowIfForMap(dynamic showIf, Map<String, dynamic> item) {
    if (showIf == null) return true;
    return _evaluateShowIfWithData(showIf, (key) => item[key]);
  }

  /// Core showIf evaluator — data is provided via [getValue] callback.
  bool _evaluateShowIfWithData(
    dynamic showIf,
    dynamic Function(String key) getValue,
  ) {
    if (showIf == null) return true;
    final map = showIf as Map<String, dynamic>;

    // Compound condition (AND / OR)
    if (map.containsKey('conditions')) {
      final conditions = map['conditions'] as List;
      final op = (map['operator']?.toString() ?? 'AND').toUpperCase();
      if (op == 'OR') {
        return conditions.any((c) => _evaluateShowIfWithData(c, getValue));
      } else {
        return conditions.every((c) => _evaluateShowIfWithData(c, getValue));
      }
    }

    // notIn: value must NOT be in the list
    if (map.containsKey('notIn')) {
      final fieldVal = getValue(map['field'] as String)?.toString();
      final notInList = (map['notIn'] as List)
          .map((e) => e.toString())
          .toList();
      return !notInList.contains(fieldVal);
    }

    // Simple equality
    if (map.containsKey('field') && map.containsKey('value')) {
      final raw = getValue(map['field'] as String);
      final expected = map['value'];
      if (expected is bool) {
        final rawBool =
            raw == true ||
            raw?.toString().toLowerCase() == 'true' ||
            raw?.toString().toLowerCase() == 'yes';
        return rawBool == expected;
      }
      return raw?.toString().toLowerCase() ==
          expected?.toString().toLowerCase();
    }

    return true;
  }

  /// Builds a ConditionalSection — shown only when triggerField matches triggerValue.
  Widget _buildConditionalSection(ConditionalSection cs, BuildContext context) {
    return Obx(() {
      final raw = controller.formData[cs.triggeredBy];
      final tv = cs.triggerValue;
      bool visible = tv is bool
          ? (raw == tv ||
                raw?.toString().toLowerCase() == tv.toString().toLowerCase() ||
                (tv == true && (raw?.toString().toLowerCase() == 'yes')))
          : (raw?.toString().toLowerCase() == tv?.toString().toLowerCase());

      // Fallback: If hasLandlord evaluates to false but landlord details exist, show them
      if (!visible && cs.id == 'landlordDetails' && tv == true && raw == null) {
        final landlordName = controller.formData['landlordName'];
        if (landlordName != null && landlordName.toString().trim().isNotEmpty) {
          visible = true;
        }
      }

      if (!visible) return const SizedBox.shrink();

      if (cs.id == 'landlordDetails') {
        return buildWarningSectionCard(
          context: context,
          child: _buildFieldGrid(
            fields: cs.fields,
            context: context,
            buildField: (field) => buildField(field, context),
          ),
        );
      }

      return _buildSectionCard(
        title: cs.title,
        icon: cs.icon,
        context: context,
        child: _buildFieldGrid(
          fields: cs.fields,
          context: context,
          buildField: (field) => buildField(field, context),
        ),
      );
    });
  }

  Widget _buildSectionCard({
    required String title,
    IconData? icon,
    required Widget child,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: theme.MprimaryText),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: outfitBold(fontSize: 16, color: theme.MprimaryText),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }

  Widget buildWarningSectionCard({
    required Widget child,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.warningBg.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.warningText.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: theme.warningText, size: 24),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget buildField(CertificateField field, BuildContext context) {
    if (field.type == FieldType.toggle &&
        !(field.disabled || controller.isReadOnly)) {
      return renderFieldInput(field, context);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildRequiredLabel(field.label, field.required, context),
        const SizedBox(height: 8),
        renderFieldInput(field, context),
      ],
    );
  }

  Widget renderFieldInput(CertificateField field, BuildContext context) {
    final theme = ThemeConfig(context);
    final value = controller.formData[field.id];
    final isReadOnly = controller.isReadOnly;

    if (field.disabled || isReadOnly) {
      // Show human-readable value
      String displayValue = value?.toString() ?? '---';
      if (field.type == FieldType.dropdown && field.options != null) {
        final match = field.options!.firstWhereOrNull(
          (o) => o['value'] == value?.toString(),
        );
        displayValue = match?['label'] ?? value?.toString() ?? '---';
      } else if (field.type == FieldType.toggle) {
        final valStr = value?.toString().toLowerCase();
        displayValue = (value == true || valStr == 'true' || valStr == 'yes')
            ? 'Yes'
            : 'No';

        // Fallback: If hasLandlord evaluates to No but landlord details exist, show Yes
        if (displayValue == 'No' &&
            field.id == 'hasLandlord' &&
            value == null) {
          final landlordName = controller.formData['landlordName'];
          if (landlordName != null &&
              landlordName.toString().trim().isNotEmpty) {
            displayValue = 'Yes';
          }
        }
      } else if (field.type == FieldType.date && value != null) {
        try {
          displayValue = DateFormat(
            'dd MMM yyyy',
          ).format(DateTime.parse(value.toString()));
        } catch (_) {}
      }
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.MstrokeColor.withOpacity(0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.MstrokeColor.withOpacity(0.3)),
        ),
        child: Text(
          displayValue.isEmpty ? '---' : displayValue,
          style: outfitMedium(
            fontSize: 13,
            color: theme.MprimaryText.withOpacity(0.6),
          ),
        ),
      );
    }

    switch (field.type) {
      case FieldType.toggle:
        return FormField<bool>(
          validator: (v) {
            final raw = controller.formData[field.id];
            if (field.required && raw == null) {
              return 'Required';
            }
            return null;
          },
          builder: (state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: buildRequiredLabel(
                        field.label,
                        field.required,
                        context,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (field.id == 'hasLandlord' && !isReadOnly)
                      TextButton(
                        onPressed: () => controller.copyLandlordFromJob(),
                        child: const Text(
                          'Copy From Job',
                          style: TextStyle(fontSize: 12, color: primary),
                        ),
                      ),
                    Obx(() {
                      final rawVal = controller.formData[field.id];
                      bool currentVal = false;
                      if (rawVal is bool) {
                        currentVal = rawVal;
                      } else if (rawVal != null) {
                        final str = rawVal.toString().toLowerCase().trim();
                        currentVal =
                            str == 'true' || str == 'yes' || str == '1';
                      } else if (field.id == 'hasLandlord') {
                        final landlordName =
                            controller.formData['landlordName'];
                        if (landlordName != null &&
                            landlordName.toString().trim().isNotEmpty) {
                          currentVal = true;
                        }
                      } else if (field.defaultValue != null) {
                        final defStr = field.defaultValue
                            .toString()
                            .toLowerCase()
                            .trim();
                        currentVal =
                            field.defaultValue == true ||
                            defStr == 'true' ||
                            defStr == 'yes' ||
                            defStr == '1';
                      }
                      return AppSwitch(
                        value: currentVal,
                        onChanged: (val) {
                          controller.updateFormField(field.id, val);
                          state.didChange(val);
                        },
                        activeColor: white,
                        activeTrackColor: theme.switchActiveTrack,
                        inactiveThumbColor: white,
                        inactiveTrackColor: theme.switchInactiveTrack,
                      );
                    }),
                  ],
                ),
                if (state.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      state.errorText!,
                      style: outfitRegular(fontSize: 12, color: Colors.red),
                    ),
                  ),
              ],
            );
          },
        );
      case FieldType.dropdown:
        return Obx(() {
          final currentValue = controller.formData[field.id]?.toString();
          final validValue =
              (field.options?.any((o) => o['value'] == currentValue) ?? false)
              ? currentValue
              : null;
          return DropdownButtonFormField<String>(
            initialValue: validValue,
            decoration: inputDecoration('Select...', context),
            isExpanded: true,
            items: field.options?.map((opt) {
              return DropdownMenuItem(
                value: opt['value'].toString(),
                child: Text(
                  opt['label'].toString(),
                  style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              );
            }).toList(),
            onChanged: (v) => controller.updateFormField(field.id, v),
            validator: (v) => (field.required && (v == null || v.isEmpty))
                ? 'Required'
                : null,
            dropdownColor: theme.McardBackground,
            style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
            icon: Icon(
              Icons.expand_more,
              color: theme.MsecondaryText,
              size: 20,
            ),
          );
        });
      case FieldType.businessTypeDropdown:
        return buildStaticDropdown(
          field,
          [
            {'label': 'Sole Trader', 'value': 'sole_trader'},
            {'label': 'Limited Company', 'value': 'ltd'},
            {'label': 'Partnership', 'value': 'partnership'},
            {'label': 'Public Authority', 'value': 'public_authority'},
            {'label': 'Charity', 'value': 'charity'},
          ],
          value,
          context,
        );
      case FieldType.sicDropdown:
        return buildStaticDropdown(
          field,
          [
            {'label': '43210 - Electrical installation', 'value': '43210'},
            {'label': '43220 - Plumbing, heat and air-con', 'value': '43220'},
            {'label': '43320 - Joinery installation', 'value': '43320'},
            {'label': '43330 - Floor and wall covering', 'value': '43330'},
            {'label': '43341 - Painting', 'value': '43341'},
            {'label': '43390 - Other building completion', 'value': '43390'},
          ],
          value,
          context,
        );
      case FieldType.date:
        return FormField<String>(
          validator: (v) =>
              (field.required &&
                  (controller.formData[field.id] == null ||
                      controller.formData[field.id].toString().isEmpty))
              ? 'Required'
              : null,
          builder: (state) {
            return GestureDetector(
              onTap: () async {
                final now = DateTime.now();
                final today = DateTime(now.year, now.month, now.day);
                final bool isNextInspection = field.id == 'nextInspectionDate';
                final firstDate = isNextInspection ? today : DateTime(1900);
                final lastDate = DateTime(2100);

                DateTime initDate = now;
                if (value != null && value.toString().isNotEmpty) {
                  final parsed = DateTime.tryParse(value.toString());
                  if (parsed != null) {
                    initDate = parsed;
                  }
                }
                if (initDate.isBefore(firstDate)) {
                  initDate = firstDate;
                }
                if (initDate.isAfter(lastDate)) {
                  initDate = lastDate;
                }

                DateTime? picked = await showDatePicker(
                  context: Get.context!,
                  initialDate: initDate,
                  firstDate: firstDate,
                  lastDate: lastDate,
                );
                if (picked != null) {
                  final dateStr = picked.toIso8601String().split('T')[0];
                  controller.updateFormField(field.id, dateStr);
                  state.didChange(dateStr);
                }
              },
              child: Obx(() {
                final dateVal = controller.formData[field.id];
                return InputDecorator(
                  decoration: inputDecoration(
                    field.placeholder ?? 'Select Date',
                    context,
                  ).copyWith(errorText: state.errorText),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        dateVal != null
                            ? DateFormat(
                                'dd MMM, yyyy',
                              ).format(DateTime.parse(dateVal))
                            : 'Select Date',
                        style: outfitRegular(
                          fontSize: 13,
                          color: dateVal != null
                              ? theme.MprimaryText
                              : theme.MsecondaryText,
                        ),
                      ),
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: theme.MsecondaryText,
                      ),
                    ],
                  ),
                );
              }),
            );
          },
        );
      case FieldType.textarea:
        return Obx(() {
          final version = controller.formDataVersion.value;
          return TextFormField(
            key: ValueKey('${field.id}_$version'),
            initialValue: controller.formData[field.id]?.toString() ?? '',
            maxLines: 3,
            onChanged: (v) => controller.updateFormField(field.id, v),
            validator: (v) =>
                (field.required && (v == null || v.trim().isEmpty))
                ? 'Required'
                : null,
            style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
            decoration: inputDecoration(
              field.placeholder ?? 'Enter details...',
              context,
            ),
          );
        });
      case FieldType.number:
        return Obx(() {
          final version = controller.formDataVersion.value;
          return TextFormField(
            key: ValueKey('${field.id}_num_$version'),
            initialValue: controller.formData[field.id]?.toString() ?? '',
            keyboardType: TextInputType.number,
            onChanged: (v) => controller.updateFormField(field.id, v),
            validator: (v) =>
                (field.required && (v == null || v.trim().isEmpty))
                ? 'Required'
                : null,
            style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
            decoration: inputDecoration(
              field.placeholder ?? '0.00',
              context,
            ).copyWith(suffixText: field.unitSuffix),
          );
        });
      case FieldType.checkboxGroup:
        return Obx(() {
          final rawList = controller.formData[field.id];
          final selected = (rawList is List)
              ? rawList.map((e) => e.toString()).toSet()
              : <String>{};
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: (field.options ?? []).map((opt) {
              final isChecked = selected.contains(opt['value'].toString());
              return FilterChip(
                label: Text(
                  opt['label'].toString(),
                  style: outfitRegular(fontSize: 12, color: theme.MprimaryText),
                ),
                selected: isChecked,
                onSelected: (bool val) {
                  final current = (controller.formData[field.id] is List)
                      ? (controller.formData[field.id] as List)
                            .map((e) => e.toString())
                            .toList()
                      : <String>[];
                  final updated = val
                      ? [...current, opt['value'].toString()]
                      : current
                            .where((e) => e != opt['value'].toString())
                            .toList();
                  controller.updateFormField(field.id, updated);
                },
                selectedColor: primary.withValues(alpha: 0.15),
                checkmarkColor: primary,
                backgroundColor: theme.McardBackground,
                side: BorderSide(
                  color: isChecked ? primary : theme.MstrokeColor,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6),
              );
            }).toList(),
          );
        });
      case FieldType.time:
        return FormField<String>(
          validator: (v) =>
              (field.required &&
                  (controller.formData[field.id] == null ||
                      controller.formData[field.id].toString().isEmpty))
              ? 'Required'
              : null,
          builder: (state) {
            return GestureDetector(
              onTap: () async {
                final picked = await showTimePicker(
                  context: Get.context!,
                  initialTime: TimeOfDay.now(),
                );
                if (picked != null) {
                  final formatted =
                      '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                  controller.updateFormField(field.id, formatted);
                  state.didChange(formatted);
                }
              },
              child: Obx(() {
                final timeVal = controller.formData[field.id]?.toString();
                return InputDecorator(
                  decoration: inputDecoration(
                    field.placeholder ?? 'Select Time',
                    context,
                  ).copyWith(errorText: state.errorText),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        timeVal ?? 'Select Time',
                        style: outfitRegular(
                          fontSize: 13,
                          color: timeVal != null
                              ? theme.MprimaryText
                              : theme.MsecondaryText,
                        ),
                      ),
                      Icon(
                        Icons.access_time_outlined,
                        size: 16,
                        color: theme.MsecondaryText,
                      ),
                    ],
                  ),
                );
              }),
            );
          },
        );
      default:
        final bool isNumber = field.type == FieldType.number;
        final bool isPostcode =
            field.id.toLowerCase().contains('postcode') ||
            field.label.toLowerCase().contains('postcode') ||
            field.label.toLowerCase().contains('postal code');
        return Obx(() {
          final version = controller.formDataVersion.value;
          return TextFormField(
            key: ValueKey('${field.id}_text_$version'),
            initialValue: controller.formData[field.id]?.toString() ?? '',
            onChanged: (v) => controller.updateFormField(field.id, v),
            validator: (v) =>
                (field.required && (v == null || v.trim().isEmpty))
                ? 'Required'
                : null,
            keyboardType: isNumber
                ? const TextInputType.numberWithOptions(decimal: true)
                : (isPostcode ? TextInputType.number : TextInputType.text),
            inputFormatters: [
              if (isNumber)
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              if (isPostcode) ...[
                FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
                LengthLimitingTextInputFormatter(6),
              ],
            ],
            style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
            decoration: inputDecoration(
              field.placeholder ?? 'Enter text...',
              context,
            ),
          );
        });
    }
  }

  InputDecoration inputDecoration(String hint, BuildContext context) {
    final theme = ThemeConfig(context);
    return InputDecoration(
      hintText: hint,
      hintStyle: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.MstrokeColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.MstrokeColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: primary),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: errorRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: errorRed, width: 2),
      ),
      errorStyle: outfitRegular(fontSize: 11, color: errorRed),
    );
  }

  Widget buildStaticDropdown(
    CertificateField field,
    List<Map<String, String>> staticOptions,
    dynamic value,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: inputDecoration('Select...', context),
      isExpanded: true,
      items: staticOptions.map((opt) {
        return DropdownMenuItem(
          value: opt['value'].toString(),
          child: Text(
            opt['label'].toString(),
            style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        );
      }).toList(),
      onChanged: (v) => controller.updateFormField(field.id, v),
      validator: (v) =>
          (field.required && (v == null || v.isEmpty)) ? 'Required' : null,
      dropdownColor: theme.McardBackground,
      style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
      icon: Icon(Icons.expand_more, color: theme.MsecondaryText, size: 20),
    );
  }

  Widget buildRepeater(CertificateRepeater repeater, BuildContext context) {
    final list = getRepeaterList(repeater.id);
    final theme = ThemeConfig(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  Icons.list_alt_rounded,
                  size: 20,
                  color: theme.MprimaryText,
                ),
                const SizedBox(width: 8),
                Text(
                  repeater.title,
                  style: outfitBold(fontSize: 18, color: theme.MprimaryText),
                ),
                if (repeater.minItems > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Text(
                      '*',
                      style: outfitBold(fontSize: 18, color: Colors.red),
                    ),
                  ),
              ],
            ),
            if (!controller.isReadOnly)
              TextButton.icon(
                onPressed: () => controller.addRepeaterItem(repeater.id),
                icon: const Icon(
                  Icons.add_circle_outline,
                  size: 18,
                  color: primary,
                ),
                label: const Text("Add New", style: TextStyle(color: primary)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Obx(() {
          if (list.isEmpty && repeater.minItems > 0 && !controller.isReadOnly) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.orange,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'At least ${repeater.minItems} ${repeater.title.toLowerCase()} must be added.',
                      style: outfitMedium(
                        fontSize: 13,
                        color: Colors.orange.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          return Column(
            children: list.asMap().entries.map((entry) {
              final int index = entry.key;
              final item = entry.value;
              return buildRepeaterCard(repeater, item, index, context);
            }).toList(),
          );
        }),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget buildRepeaterCard(
    CertificateRepeater repeater,
    dynamic item,
    int index,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: theme.MstrokeColor.withOpacity(0.05),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    "#${index + 1}",
                    style: outfitBold(fontSize: 12, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  "${repeater.title} Detail",
                  style: outfitBold(fontSize: 14, color: theme.MprimaryText),
                ),
                const Spacer(),
                if (!controller.isReadOnly)
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: errorRed,
                      size: 20,
                    ),
                    onPressed: () =>
                        controller.removeRepeaterItem(repeater.id, index),
                  ),
              ],
            ),
          ),

          // Card Body
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ApplianceDetail uses subsections; map-based repeaters use top-level fields
                if (item is ApplianceDetail) ...[
                  // Appliance top-level fields (when schema uses fields not subsections)
                  if (repeater.fields != null && repeater.subsections == null)
                    _buildFieldGrid(
                      fields: repeater.fields!,
                      context: context,
                      buildField: (field) => buildRepeaterField(
                        field,
                        item,
                        index,
                        repeater.id,
                        context,
                      ),
                    ),
                  // Appliance subsections
                  if (repeater.subsections != null)
                    ...repeater.subsections!.map(
                      (sub) => buildSubSection(
                        sub,
                        item,
                        index,
                        repeater.id,
                        context,
                      ),
                    ),
                ] else if (item is Map<String, dynamic>) ...[
                  // Generic map-based repeater (circuits, hazards, etc.)
                  if (repeater.subsections != null)
                    ...repeater.subsections!.map(
                      (sub) => buildMapSubSection(
                        sub,
                        item,
                        index,
                        repeater.id,
                        context,
                      ),
                    )
                  else if (repeater.fields != null)
                    _buildFieldGrid(
                      fields: repeater.fields!,
                      context: context,
                      buildField: (field) => buildMapField(
                        field,
                        item,
                        index,
                        repeater.id,
                        context,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSubSection(
    CertificateSection section,
    ApplianceDetail item,
    int itemIndex,
    String repeaterId,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    // Check if this subsection itself has a showIf (e.g. combustion analysis only when toggled)
    // For combustion_analysis, check item's showCombustionAnalysis value
    if (section.id == 'combustion_analysis') {
      final show = item.values['showCombustionAnalysis']?.value == 'true';
      if (!show) return const SizedBox.shrink();
    }

    final bool isFirstSection = section.id == 'basic_details';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isFirstSection) ...[
          const SizedBox(height: 8),
          Divider(color: theme.MstrokeColor),
          const SizedBox(height: 12),
          Text(
            section.title,
            style: outfitBold(
              fontSize: 14,
              color: theme.MprimaryText.withOpacity(0.85),
            ),
          ),
          const SizedBox(height: 12),
        ],
        _buildFieldGrid(
          fields: section.fields,
          context: context,
          // ✅ Use item-level showIf resolver so fields like flueType/flueFlowTest
          // correctly hide/show based on THIS appliance's applianceType value
          showIfResolver: (showIf) => _evaluateShowIfForAppliance(showIf, item),
          buildField: (field) =>
              buildRepeaterField(field, item, itemIndex, repeaterId, context),
        ),
      ],
    );
  }

  // Generic map-based subsection (for serviceChecks, safetyChecks, etc.)
  Widget buildMapSubSection(
    CertificateSection section,
    Map<String, dynamic> item,
    int itemIndex,
    String repeaterId,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    // For combustion_analysis, check item's showCombustionAnalysis value
    if (section.id == 'combustion_analysis') {
      final show =
          item['showCombustionAnalysis'] == true ||
          item['showCombustionAnalysis'] == 'true';
      if (!show) return const SizedBox.shrink();
    }

    final bool isFirstSection = section.id == 'basic_details';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isFirstSection) ...[
          const SizedBox(height: 8),
          Divider(color: theme.MstrokeColor),
          const SizedBox(height: 12),
          Text(
            section.title,
            style: outfitBold(
              fontSize: 14,
              color: theme.MprimaryText.withOpacity(0.85),
            ),
          ),
          const SizedBox(height: 12),
        ],
        _buildFieldGrid(
          fields: section.fields,
          context: context,
          // ✅ Use item-level showIf resolver so map-based repeater fields
          // correctly hide/show based on THIS item's own field values
          showIfResolver: (showIf) => _evaluateShowIfForMap(showIf, item),
          buildField: (field) =>
              buildMapField(field, item, itemIndex, repeaterId, context),
        ),
      ],
    );
  }

  Widget buildRepeaterField(
    CertificateField field,
    ApplianceDetail item,
    int itemIndex,
    String repeaterId,
    BuildContext context,
  ) {
    if (field.type == FieldType.toggle &&
        !(field.disabled || controller.isReadOnly)) {
      return renderApplianceFieldInput(
        field,
        item,
        itemIndex,
        repeaterId,
        context,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildRequiredLabel(field.label, field.required, context),
        const SizedBox(height: 8),
        renderApplianceFieldInput(field, item, itemIndex, repeaterId, context),
      ],
    );
  }

  // Build field widget for map-based repeater items
  Widget buildMapField(
    CertificateField field,
    Map<String, dynamic> item,
    int itemIndex,
    String repeaterId,
    BuildContext context,
  ) {
    if (field.type == FieldType.toggle &&
        !(field.disabled || controller.isReadOnly)) {
      return renderMapFieldInput(field, item, itemIndex, repeaterId, context);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildRequiredLabel(field.label, field.required, context),
        const SizedBox(height: 8),
        renderMapFieldInput(field, item, itemIndex, repeaterId, context),
      ],
    );
  }

  /// Renders input for ApplianceDetail (has typed value storage)
  Widget renderApplianceFieldInput(
    CertificateField field,
    ApplianceDetail item,
    int itemIndex,
    String repeaterId,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    final value = item.values[field.id]?.value;
    final isReadOnly = controller.isReadOnly;

    if (isReadOnly) {
      // Show label for dropdowns, raw value for others
      String displayValue = value ?? '---';
      if (field.type == FieldType.dropdown && field.options != null) {
        final match = field.options!.firstWhereOrNull(
          (o) => o['value'] == value,
        );
        displayValue = match?['label'] ?? value ?? '---';
      }
      return buildReadonlyText(displayValue, theme);
    }

    switch (field.type) {
      case FieldType.toggle:
        return FormField<bool>(
          validator: (v) {
            final list = getRepeaterList(repeaterId);
            final currentItem = (list.length > itemIndex)
                ? list[itemIndex] as ApplianceDetail
                : item;
            if (field.required && !currentItem.values.containsKey(field.id)) {
              return 'Required';
            }
            return null;
          },
          builder: (state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: buildRequiredLabel(
                        field.label,
                        field.required,
                        context,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Obx(() {
                      final list = getRepeaterList(repeaterId);
                      final currentItem = (list.length > itemIndex)
                          ? list[itemIndex] as ApplianceDetail
                          : item;
                      final bool def =
                          field.defaultValue == true ||
                          field.defaultValue?.toString().toLowerCase() ==
                              'true';
                      final val = currentItem.getBool(field.id, def);
                      return AppSwitch(
                        value: val,
                        onChanged: (newVal) {
                          currentItem.setBool(field.id, newVal);
                          controller.applianceDetails.refresh();
                          state.didChange(newVal);
                        },
                        activeColor: Colors.white,
                        activeTrackColor: theme.switchActiveTrack,
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: theme.switchInactiveTrack,
                      );
                    }),
                  ],
                ),
                if (state.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      state.errorText!,
                      style: outfitRegular(fontSize: 12, color: Colors.red),
                    ),
                  ),
              ],
            );
          },
        );
      case FieldType.dropdown:
        return DropdownButtonFormField<String>(
          initialValue:
              (field.options?.any(
                    (o) => o['value'] == item.values[field.id]?.value,
                  ) ??
                  false)
              ? item.values[field.id]?.value
              : null,
          decoration: inputDecoration('Select...', context),
          isExpanded: true,
          items: field.options?.map((opt) {
            return DropdownMenuItem(
              value: opt['value'].toString(),
              child: Text(
                opt['label'].toString(),
                style: TextStyle(fontSize: 13, color: theme.MprimaryText),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            );
          }).toList(),
          onChanged: (v) {
            if (v != null) {
              if (item.values[field.id] == null) {
                item.values[field.id] = v.obs;
              } else {
                item.values[field.id]!.value = v;
              }
              if (field.id == 'equipmentType') {
                item.values['applianceType'] = v.obs;
                item.applianceType.value = v;
              } else if (field.id == 'applianceType') {
                item.values['equipmentType'] = v.obs;
              }
              controller.formData.refresh();
            }
          },
          validator: (v) =>
              (field.required && (v == null || v.isEmpty)) ? 'Required' : null,
          dropdownColor: theme.McardBackground,
          style: TextStyle(fontSize: 13, color: theme.MprimaryText),
          icon: Icon(Icons.expand_more, color: theme.MsecondaryText, size: 20),
        );
      default:
        final bool isNumber = field.type == FieldType.number;
        final bool isPostcode =
            field.id.toLowerCase().contains('postcode') ||
            field.label.toLowerCase().contains('postcode') ||
            field.label.toLowerCase().contains('postal code');

        return Obx(
          () => TextFormField(
            initialValue: item.values[field.id]?.value,
            keyboardType: isNumber
                ? const TextInputType.numberWithOptions(decimal: true)
                : (isPostcode ? TextInputType.number : TextInputType.text),
            inputFormatters: [
              if (isNumber)
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              if (isPostcode) ...[
                FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
                LengthLimitingTextInputFormatter(6),
              ],
              // Prevent just spaces
              FilteringTextInputFormatter.deny(RegExp(r'^\s+$')),
            ],
            onChanged: (v) {
              // Trim the value to prevent purely blank spaces from being stored as meaningful data
              final trimmed = v.trim();
              final newVal = (trimmed.isEmpty && v.isNotEmpty) ? "" : v;
              if (item.values[field.id] == null) {
                item.values[field.id] = newVal.obs;
              } else {
                item.values[field.id]!.value = newVal;
              }
              if (field.id == 'equipmentType') {
                if (item.values['applianceType'] == null) {
                  item.values['applianceType'] = newVal.obs;
                } else {
                  item.values['applianceType']!.value = newVal;
                }
                item.applianceType.value = newVal;
              } else if (field.id == 'applianceType') {
                if (item.values['equipmentType'] == null) {
                  item.values['equipmentType'] = newVal.obs;
                } else {
                  item.values['equipmentType']!.value = newVal;
                }
              }
            },
            validator: (v) =>
                (field.required && (v == null || v.trim().isEmpty))
                ? 'Required'
                : null,
            style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
            decoration: inputDecoration(field.placeholder ?? '...', context),
          ),
        );
    }
  }

  /// Renders input for map-based repeater items (serviceChecks, safetyChecks, hazards, etc.)
  Widget renderMapFieldInput(
    CertificateField field,
    Map<String, dynamic> item,
    int itemIndex,
    String repeaterId,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    final value = item[field.id];
    final isReadOnly = controller.isReadOnly;

    if (isReadOnly) {
      String displayValue = value?.toString() ?? '---';
      if (field.type == FieldType.dropdown && field.options != null) {
        final match = field.options!.firstWhereOrNull(
          (o) => o['value'] == value?.toString(),
        );
        displayValue = match?['label'] ?? value?.toString() ?? '---';
      } else if (field.type == FieldType.toggle) {
        final valStr = value?.toString().toLowerCase();
        displayValue = (value == true || valStr == 'true' || valStr == 'yes')
            ? 'Yes'
            : 'No';

        if (displayValue == 'No' &&
            field.id == 'hasLandlord' &&
            value == null) {
          final landlordName = controller.formData['landlordName'];
          if (landlordName != null &&
              landlordName.toString().trim().isNotEmpty) {
            displayValue = 'Yes';
          }
        }
      }
      return buildReadonlyText(displayValue, theme);
    }

    switch (field.type) {
      case FieldType.toggle:
        return FormField<bool>(
          validator: (v) {
            final list = getRepeaterList(repeaterId);
            final currentItem = (list.length > itemIndex)
                ? list[itemIndex] as Map<String, dynamic>
                : item;
            if (field.required && currentItem[field.id] == null) {
              return 'Required';
            }
            return null;
          },
          builder: (state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: buildRequiredLabel(
                        field.label,
                        field.required,
                        context,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Obx(() {
                      final list = getRepeaterList(repeaterId);
                      final currentItem = (list.length > itemIndex)
                          ? list[itemIndex] as Map<String, dynamic>
                          : item;
                      final rawVal = currentItem[field.id];
                      bool v = false;
                      if (rawVal is bool) {
                        v = rawVal;
                      } else if (rawVal != null) {
                        final valStr = rawVal.toString().toLowerCase().trim();
                        v =
                            valStr == 'true' ||
                            valStr == 'yes' ||
                            valStr == '1';
                      } else if (field.id == 'hasLandlord') {
                        final landlordName =
                            controller.formData['landlordName'];
                        if (landlordName != null &&
                            landlordName.toString().trim().isNotEmpty) {
                          v = true;
                        }
                      } else if (field.defaultValue != null) {
                        final defStr = field.defaultValue
                            .toString()
                            .toLowerCase()
                            .trim();
                        v =
                            field.defaultValue == true ||
                            defStr == 'true' ||
                            defStr == 'yes' ||
                            defStr == '1';
                      }

                      return AppSwitch(
                        value: v,
                        onChanged: (val) {
                          controller.updateRepeaterField(
                            repeaterId,
                            itemIndex,
                            field.id,
                            val,
                          );
                          state.didChange(val);
                        },
                        activeColor: Colors.white,
                        activeTrackColor: theme.switchActiveTrack,
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: theme.switchInactiveTrack,
                      );
                    }),
                  ],
                ),
                if (state.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      state.errorText!,
                      style: outfitRegular(fontSize: 12, color: Colors.red),
                    ),
                  ),
              ],
            );
          },
        );
      case FieldType.dropdown:
        return Obx(() {
          final list = getRepeaterList(repeaterId);
          final currentItem = (list.length > itemIndex)
              ? list[itemIndex] as Map<String, dynamic>
              : item;
          final currentValue = currentItem[field.id]?.toString();
          final validValue =
              (field.options?.any((o) => o['value'] == currentValue) ?? false)
              ? currentValue
              : null;
          return DropdownButtonFormField<String>(
            initialValue: validValue,
            decoration: inputDecoration('Select...', context),
            isExpanded: true,
            items: field.options?.map((opt) {
              return DropdownMenuItem(
                value: opt['value'].toString(),
                child: Text(
                  opt['label'].toString(),
                  style: TextStyle(fontSize: 13, color: theme.MprimaryText),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              );
            }).toList(),
            onChanged: (v) {
              if (v != null) {
                controller.updateRepeaterField(
                  repeaterId,
                  itemIndex,
                  field.id,
                  v,
                );
              }
            },
            validator: (v) => (field.required && (v == null || v.isEmpty))
                ? 'Required'
                : null,
            dropdownColor: theme.McardBackground,
            style: TextStyle(fontSize: 13, color: theme.MprimaryText),
            icon: Icon(
              Icons.expand_more,
              color: theme.MsecondaryText,
              size: 20,
            ),
          );
        });
      default:
        final bool isNumber = field.type == FieldType.number;
        final bool isPostcode =
            field.id.toLowerCase().contains('postcode') ||
            field.label.toLowerCase().contains('postcode') ||
            field.label.toLowerCase().contains('postal code');

        return Obx(() {
          final list = getRepeaterList(repeaterId);
          final currentItem = (list.length > itemIndex)
              ? list[itemIndex] as Map<String, dynamic>
              : item;
          return TextFormField(
            initialValue: currentItem[field.id]?.toString() ?? '',
            keyboardType: isNumber
                ? const TextInputType.numberWithOptions(decimal: true)
                : (isPostcode ? TextInputType.number : TextInputType.text),
            inputFormatters: [
              if (isNumber)
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              if (isPostcode) ...[
                FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
                LengthLimitingTextInputFormatter(6),
              ],
              // Prevent just spaces
              FilteringTextInputFormatter.deny(RegExp(r'^\s+$')),
            ],
            onChanged: (v) {
              // Trim the value to prevent purely blank spaces from being stored as meaningful data
              final trimmed = v.trim();
              final finalValue = (trimmed.isEmpty && v.isNotEmpty) ? "" : v;
              controller.updateRepeaterField(
                repeaterId,
                itemIndex,
                field.id,
                finalValue,
              );
            },
            validator: (v) =>
                (field.required && (v == null || v.trim().isEmpty))
                ? 'Required'
                : null,
            style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
            decoration: inputDecoration(field.placeholder ?? '...', context),
          );
        });
    }
  }

  Widget buildReadonlyText(String text, ThemeConfig theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.MstrokeColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.MstrokeColor.withOpacity(0.3)),
      ),
      child: Text(
        text.isEmpty ? '---' : text,
        style: outfitMedium(
          fontSize: 13,
          color: theme.MprimaryText.withOpacity(0.6),
        ),
      ),
    );
  }

  List getRepeaterList(String id) {
    switch (id) {
      case 'appliances':
        return controller.applianceDetails;
      case 'hazards':
        return controller.hazardDetails;
      case 'circuits':
        return controller.circuitDetails;
      case 'serviceChecks':
        return controller.serviceCheckDetails;
      case 'safetyChecks':
        return controller.safetyCheckDetails;
      case 'distributionBoards':
        return controller.distributionBoardDetails;
      default:
        return [];
    }
  }

  Widget buildRequiredLabel(String text, bool required, BuildContext context) {
    final theme = ThemeConfig(context);
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: text,
            style: outfitMedium(
              fontSize: 13,
              color: theme.MprimaryText.withOpacity(0.8),
            ),
          ),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: errorRed),
            ),
        ],
      ),
    );
  }

  Widget buildSignaturesSection(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final cert = controller.certificateRequests.firstWhereOrNull(
        (c) => c.id == controller.activeCertificateId.value,
      );
      if (cert == null) return const SizedBox.shrink();

      final engSig = cert.engineerSignature;
      final custSig = cert.customerSignature;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "SIGNATURES",
            style: outfitBold(
              fontSize: 14,
              color: theme.MprimaryText.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              buildSignatureCard(
                label: "Engineer",
                signature: engSig?.signature,
                name: engSig?.name ?? cert.engineerName,
                date: engSig?.date ?? cert.inspectionDate,
                theme: theme,
              ),
              const SizedBox(width: 16),
              buildSignatureCard(
                label: "Customer",
                signature: custSig?.signature,
                name: custSig?.name ?? cert.customerName,
                date: custSig?.date ?? cert.inspectionDate,
                theme: theme,
              ),
            ],
          ),
        ],
      );
    });
  }

  Widget buildSignatureCard({
    required String label,
    required String? signature,
    required String name,
    required String date,
    required ThemeConfig theme,
  }) {
    return Expanded(
      child: Container(
        height: 160,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.MstrokeColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: outfitMedium(fontSize: 12, color: theme.MsecondaryText),
            ),
            const Spacer(),
            if (signature != null && signature.isNotEmpty)
              Center(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: signature.startsWith('data:image')
                      ? Image.memory(
                          base64Decode(signature.split(',').last),
                          height: 60,
                          fit: BoxFit.contain,
                          errorBuilder: (c, e, s) =>
                              const Icon(Icons.error_outline),
                        )
                      : Image.network(
                          signature,
                          height: 60,
                          fit: BoxFit.contain,
                          errorBuilder: (c, e, s) =>
                              const Icon(Icons.error_outline),
                        ),
                ),
              )
            else
              Center(
                child: Container(
                  height: 60,
                  alignment: Alignment.center,
                  child: Text(
                    "No signature",
                    style: outfitRegular(
                      fontSize: 12,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ),
              ),
            const Spacer(),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Text(
              name,
              style: outfitMedium(fontSize: 13, color: theme.MprimaryText),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              date,
              style: outfitRegular(fontSize: 11, color: theme.MsecondaryText),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildBottomButtons(BuildContext context) {
    final theme = ThemeConfig(context);
    final isReadOnly = controller.isReadOnly;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.MprimaryBackground,
        border: Border(
          top: BorderSide(color: theme.MstrokeColor.withOpacity(0.5)),
        ),
      ),
      child: Row(
        children: [
          if (isReadOnly)
            Expanded(
              child: ElevatedButton(
                onPressed: () => Get.back(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.isDarkMode
                      ? darkSecondaryBackground
                      : accent4,
                  foregroundColor: primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Close Details',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          if (!isReadOnly) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  final certId = controller.activeCertificateId.value;
                  if (certId != null) {
                    controller.saveCertificateDraft(certId);
                  } else {
                    Get.back();
                  }
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(color: theme.MstrokeColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Save Draft',
                  style: TextStyle(color: theme.MprimaryText),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: Obx(
                () => ElevatedButton(
                  onPressed: controller.isLoading.value
                      ? null
                      : () async {
                          if (!(_formKey.currentState?.validate() ?? false)) {
                            AppSnackbar().show(
                              title: 'Error',
                              message: 'Please fill all required fields.',
                              type: SnackType.error,
                            );
                            return;
                          }

                          // Web-mirrored comprehensive validation (toggle-false-is-valid)
                          final validation = controller
                              .validateCertificateForm();
                          if (!validation.isValid) {
                            AppSnackbar().show(
                              title: 'Missing Details',
                              message:
                                  validation.errorMessage ??
                                  'Please fill all required fields.',
                              type: SnackType.error,
                            );
                            return;
                          }

                          final certId = controller.activeCertificateId.value;
                          if (certId != null) {
                            try {
                              controller.isLoading.value = true;
                              await controller.saveCertificateData(certId);
                            } catch (e) {
                              AppSnackbar().show(
                                title: 'Error',
                                message: 'Failed to save certificate: $e',
                                type: SnackType.error,
                              );
                              return;
                            } finally {
                              controller.isLoading.value = false;
                            }

                            controller.showSignatureSheet(certId);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: successColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    controller.isLoading.value
                        ? 'Processing...'
                        : 'Complete & Sign',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
