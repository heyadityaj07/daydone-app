import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/main_nav_controller.dart';
import 'package:day_done/controller/owner/settings/certificate_controller.dart';
import 'package:day_done/model/certificate_request_model.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/profile/certificate/certificate_settings_screen.dart';
import 'package:day_done/widget/certificate_guard.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class CertificateScreen extends GetView<CertificateController> {
  const CertificateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    if (!Get.isRegistered<CertificateController>()) {
      Get.put(CertificateController());
    }

    return CertificateGuard(
      child: Scaffold(
        backgroundColor: theme.currentBgColor,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(theme),
              const SizedBox(height: 20),
              _buildStatisticsRow(theme),
              const SizedBox(height: 20),
              _buildFilterAndSearchRow(theme, context),
              const SizedBox(height: 10),
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return Center(
                      child: CircularProgressIndicator(
                        color: theme.activeColor,
                      ),
                    );
                  }

                  final certs = controller.filteredCertificates;

                  if (certs.isEmpty) {
                    return Center(
                      child: Text(
                        'No certificates found',
                        style: outfitRegular(
                          fontSize: 16,
                          color: theme.bodyColor,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    itemCount: certs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (_, index) => _CertificateCard(
                      cert: certs[index],
                      controller: controller,
                      theme: theme,
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeConfig theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () {
              if (Get.isRegistered<MainNavController>()) {
                Get.find<MainNavController>().changeIndex(4);
                Get.back();
              } else {
                Get.offAllNamed(Routes.mainNav);
              }
            },
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: theme.dividerColor),
                color: theme.cardBg,
              ),
              child: Icon(Icons.arrow_back, color: theme.titleColor, size: 20),
            ),
          ),
          Text(
            'Certificates',
            style: outfitMedium(fontSize: 20, color: theme.titleColor),
          ),
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  Get.to(() => const CertificateSettingsScreen());
                },
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: theme.dividerColor),
                    color: theme.cardBg,
                  ),
                  child: Icon(
                    Icons.settings_outlined,
                    color: theme.titleColor,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  controller.startNewCertificateFlow();
                  Get.toNamed(Routes.createCertStep1);
                },
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: theme.dividerColor),
                    color: theme.cardBg,
                  ),
                  child: Icon(Icons.add, color: theme.titleColor, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsRow(ThemeConfig theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Obx(
        () => Row(
          children: [
            Expanded(
              child: _buildStatItem(
                'Total',
                controller.totalCertificates.toString(),
                theme,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildStatItem(
                'Completed',
                controller.completedCertificates.toString(),
                theme,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildStatItem(
                'Drafts',
                controller.draftCertificates.toString(),
                theme,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildStatItem(
                'This Month',
                controller.thisMonthCertificates.toString(),
                theme,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, ThemeConfig theme) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: theme.statsCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.statsCardBorder),
        boxShadow: [
          BoxShadow(
            color: black.withOpacity(theme.isDarkMode ? 0.2 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            value,
            style: outfitMedium(fontSize: 22, color: theme.titleColor),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: outfitRegular(fontSize: 10, color: theme.bodyColor),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterAndSearchRow(ThemeConfig theme, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.statsCardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: TextField(
                      onChanged: (val) => controller.searchQuery.value = val,
                      style: outfitRegular(
                        fontSize: 14,
                        color: theme.titleColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search certificates...',
                        hintStyle: outfitRegular(
                          fontSize: 14,
                          color: theme.bodyColor,
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          color: theme.bodyColor,
                          size: 20,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Obx(
                  () => GestureDetector(
                    onTap: () => controller.showFilters.value =
                        !controller.showFilters.value,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: controller.showFilters.value
                            ? theme.activeColor.withOpacity(0.1)
                            : theme.statsCardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: controller.showFilters.value
                              ? theme.activeColor
                              : theme.dividerColor,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.filter_list,
                            color: controller.showFilters.value
                                ? theme.activeColor
                                : theme.titleColor,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Filters',
                            style: outfitMedium(
                              fontSize: 14,
                              color: controller.showFilters.value
                                  ? theme.activeColor
                                  : theme.titleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Obx(() {
              if (!controller.showFilters.value) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  Divider(color: theme.dividerColor, height: 1),
                  const SizedBox(height: 16),

                  // Row 1: Certificate Type & Status
                  Row(
                    children: [
                      Expanded(
                        child: _buildFilterColumn(
                          theme,
                          'Certificate Type',
                          _buildDropdownFilter(
                            theme: theme,
                            value: controller.filterType.value.isEmpty
                                ? ''
                                : controller.filterType.value,
                            items: [
                              const DropdownMenuItem(
                                value: '',
                                child: Text('All Types'),
                              ),
                              ...controller.availableCertificateTypes.map(
                                (type) => DropdownMenuItem(
                                  value: type['key'],
                                  child: Text(type['label']!),
                                ),
                              ),
                            ],
                            onChanged: (val) =>
                                controller.filterType.value = val ?? '',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildFilterColumn(
                          theme,
                          'Status',
                          _buildDropdownFilter(
                            theme: theme,
                            value: controller.filterStatus.value.isEmpty
                                ? ''
                                : controller.filterStatus.value,
                            items: const [
                              DropdownMenuItem(
                                value: '',
                                child: Text('All Statuses'),
                              ),
                              DropdownMenuItem(
                                value: 'draft',
                                child: Text('Draft'),
                              ),
                              DropdownMenuItem(
                                value: 'completed',
                                child: Text('Completed'),
                              ),
                              DropdownMenuItem(
                                value: 'sent',
                                child: Text('Sent'),
                              ),
                              DropdownMenuItem(
                                value: 'awaiting_customer_signature',
                                child: Text('Awaiting Signature'),
                              ),
                            ],
                            onChanged: (val) =>
                                controller.filterStatus.value = val ?? '',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Row 2: Date From & To
                  Row(
                    children: [
                      Expanded(
                        child: _buildFilterColumn(
                          theme,
                          'Date From',
                          _buildDatePicker(
                            theme: theme,
                            value: controller.filterDateFrom.value,
                            onTap: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate:
                                    controller.filterDateFrom.value ??
                                    DateTime.now(),
                                firstDate: DateTime(2020),
                                lastDate:
                                    controller.filterDateTo.value ??
                                    DateTime(2100),
                              );
                              if (date != null) {
                                controller.filterDateFrom.value = date;
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildFilterColumn(
                          theme,
                          'Date To',
                          _buildDatePicker(
                            theme: theme,
                            value: controller.filterDateTo.value,
                            onTap: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate:
                                    controller.filterDateTo.value ??
                                    DateTime.now(),
                                firstDate:
                                    controller.filterDateFrom.value ??
                                    DateTime(2020),
                                lastDate: DateTime(2100),
                              );
                              if (date != null)
                                controller.filterDateTo.value = date;
                            },
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Row 3: Clear All Filters
                  if (controller.filterType.value.isNotEmpty ||
                      controller.filterStatus.value.isNotEmpty ||
                      controller.filterDateFrom.value != null ||
                      controller.filterDateTo.value != null) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: controller.clearFilters,
                        child: Text(
                          'Clear all filters',
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.activeColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterColumn(ThemeConfig theme, String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: outfitMedium(fontSize: 12, color: theme.bodyColor)),
        const SizedBox(height: 6),
        child,
      ],
    );
  }

  Widget _buildDropdownFilter({
    required ThemeConfig theme,
    required String value,
    required List<DropdownMenuItem<String>> items,
    required Function(String?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.statsCardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.dividerColor),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: Icon(Icons.arrow_drop_down, color: theme.bodyColor),
          onChanged: onChanged,
          items: items,
          dropdownColor: theme.cardBg,
          style: outfitRegular(fontSize: 13, color: theme.titleColor),
        ),
      ),
    );
  }

  Widget _buildDatePicker({
    required ThemeConfig theme,
    required DateTime? value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: theme.statsCardBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value != null
                    ? DateFormat('dd MMM yyyy').format(value)
                    : 'Select date',
                style: outfitRegular(
                  fontSize: 13,
                  color: value != null ? theme.titleColor : theme.bodyColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(Icons.calendar_today, size: 16, color: theme.bodyColor),
          ],
        ),
      ),
    );
  }
}

class _CertificateCard extends StatelessWidget {
  final CertificateRequest cert;
  final CertificateController controller;
  final ThemeConfig theme;

  const _CertificateCard({
    required this.cert,
    required this.controller,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final isSent =
        cert.status == CertificateStatus.completed || cert.status == 'sent';
    final isAwaiting =
        cert.status == CertificateStatus.awaitingCustomerSignature;

    Color statusBg;
    Color statusTextColor;
    String statusLabel;

    if (isSent) {
      statusBg = theme.successBg;
      statusTextColor = theme.successText;
      statusLabel = 'Completed';
    } else if (isAwaiting) {
      statusBg = theme.warningBg;
      statusTextColor = theme.warningText;
      statusLabel = 'Awaiting Signature';
    } else {
      statusBg = theme.warningBg;
      statusTextColor = theme.warningText;
      statusLabel = 'Draft';
    }

    final formattedDate = DateFormat('dd MMM yyyy').format(cert.createdAt);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: black.withOpacity(theme.isDarkMode ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  cert.certificateNumber,
                  style: outfitMedium(fontSize: 15, color: theme.titleColor),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: outfitMedium(fontSize: 11, color: statusTextColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            cert.typeName,
            style: outfitRegular(fontSize: 13, color: theme.bodyColor),
          ),
          const SizedBox(height: 16),
          Divider(color: theme.dividerColor, height: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildDetailItem('Customer', cert.customerName),
              _buildDetailItem('Engineer', cert.engineerName),
              _buildDetailItem('Created', formattedDate),
            ],
          ),
          const SizedBox(height: 20),
          // ── Action Row ───────────────────────────────────────────────────────
          Obx(() {
            final isGenerating = controller.generatingPdfIds.contains(cert.id);
            final isDownloading = controller.downloadingPdfIds.contains(cert.id);
            final isPdfActionLoading = isGenerating || isDownloading;
            final isSending = controller.sendingEmailIds.contains(cert.id);
            final hasPdf = cert.pdfUrl != null && cert.pdfUrl!.isNotEmpty;

            return Row(
              children: [
                // View Details
                Expanded(
                  child: GestureDetector(
                    onTap: () => controller.viewDetails(cert.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: theme.secondaryActionBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'View Details',
                        style: outfitMedium(
                          fontSize: 15,
                          color: theme.secondaryActionText,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // PDF: Generate (no pdf) / Download (has pdf)
                _ActionIconButton(
                  tooltip: hasPdf ? 'Download PDF' : 'Generate PDF',
                  isLoading: isPdfActionLoading,
                  bgColor: hasPdf
                      ? theme.activeColor.withOpacity(0.12)
                      : theme.iconActionBg,
                  borderColor: hasPdf
                      ? theme.activeColor.withOpacity(0.4)
                      : Colors.transparent,
                  loaderColor: theme.activeColor,
                  onTap: isPdfActionLoading
                      ? null
                      : () {
                          if (hasPdf) {
                            controller.downloadCertificatePdf(cert);
                          } else {
                            controller.generateCertificatePDF(
                              cert.id,
                              forDownload: true,
                            );
                          }
                        },
                  child: Icon(
                    hasPdf
                        ? Icons.file_download_outlined
                        : Icons.picture_as_pdf_outlined,
                    size: 20,
                    color: hasPdf ? theme.activeColor : theme.bodyColor,
                  ),
                ),

                const SizedBox(width: 10),

                // Send Email — always visible; controller guards if no PDF
                _ActionIconButton(
                  tooltip: hasPdf ? 'Send to customer' : 'Generate PDF first',
                  isLoading: isSending,
                  bgColor: hasPdf
                      ? theme.activeColor.withOpacity(0.10)
                      : theme.iconActionBg,
                  borderColor: Colors.transparent,
                  loaderColor: theme.activeColor,
                  onTap: isSending
                      ? null
                      : () => controller.sendCertificateEmail(cert.id),
                  child: Icon(
                    Icons.send_outlined,
                    size: 20,
                    color: hasPdf ? theme.activeColor : theme.bodyColor,
                  ),
                ),

                const SizedBox(width: 10),

                // Delete
                _ActionIconButton(
                  tooltip: 'Delete',
                  isLoading: false,
                  bgColor: theme.errorBg,
                  borderColor: Colors.transparent,
                  loaderColor: theme.errorText,
                  onTap: () => controller.deleteCertificate(cert.id),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: theme.errorText,
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: outfitRegular(fontSize: 12, color: theme.bodyColor)),
        const SizedBox(height: 4),
        Text(value, style: outfitMedium(fontSize: 13, color: theme.titleColor)),
      ],
    );
  }
}

// ── Reusable icon action button ───────────────────────────────────────────────
class _ActionIconButton extends StatelessWidget {
  final String tooltip;
  final bool isLoading;
  final Color bgColor;
  final Color borderColor;
  final Color loaderColor;
  final VoidCallback? onTap;
  final Widget child;

  const _ActionIconButton({
    required this.tooltip,
    required this.isLoading,
    required this.bgColor,
    required this.borderColor,
    required this.loaderColor,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor == Colors.transparent
                  ? Colors.transparent
                  : borderColor,
            ),
          ),
          child: isLoading
              ? SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: loaderColor,
                  ),
                )
              : child,
        ),
      ),
    );
  }
}
