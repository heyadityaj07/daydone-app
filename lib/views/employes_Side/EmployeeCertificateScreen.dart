import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/employees_side/employee_certificate_controller.dart';
import 'package:day_done/controller/owner/settings/certificate_controller.dart';
import 'package:day_done/model/certificate_request_model.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/widget/certificate_guard.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class EmployeeCertificateScreen extends GetView<EmployeeCertificateController> {
  final bool value;
  const EmployeeCertificateScreen({super.key, this.value = false});

  @override
  Widget build(BuildContext context) {
    // Ensuring our specific controller is available
    Get.put(EmployeeCertificateController());
    final theme = ThemeConfig(context);

    return CertificateGuard(
      child: Scaffold(
        backgroundColor: theme.currentBgColor,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "My Certificates",
                            style: outfitBold(
                              fontSize: 20,
                              color: theme.titleColor,
                            ),
                          ),
                          Text(
                            "Certificates assigned to you",
                            style: outfitRegular(
                              fontSize: 13,
                              color: theme.bodyColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        final certCtrl = Get.put(CertificateController());
                        certCtrl.startNewCertificateFlow();
                        Get.toNamed(Routes.createCertStep1);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: theme.activeColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.add,
                              color: Colors.white,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "New Certificate",
                              style: outfitMedium(
                                fontSize: 13,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Statistics Row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildStatItem(
                        "Total",
                        () => controller.totalCount.toString(),
                        theme,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStatItem(
                        "Pending Action",
                        () => controller.pendingCount.toString(),
                        theme,
                        isWarning: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStatItem(
                        "Completed",
                        () => controller.completedCount.toString(),
                        theme,
                        isSuccess: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Search and Filters
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    TextField(
                      onChanged: (v) => controller.updateSearchQuery(v),
                      decoration: InputDecoration(
                        hintText: "Search certificates...",
                        hintStyle: outfitRegular(
                          fontSize: 14,
                          color: theme.bodyColor,
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          color: theme.bodyColor,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: theme.cardBg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildFilterChip("All", 0, theme),
                        const SizedBox(width: 8),
                        _buildFilterChip("Pending", 1, theme),
                        const SizedBox(width: 8),
                        _buildFilterChip("Completed", 2, theme),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Certificate List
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
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.file_copy_outlined,
                            size: 48,
                            color: theme.bodyColor.withOpacity(0.3),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            "No certificates found",
                            style: outfitMedium(
                              fontSize: 16,
                              color: theme.bodyColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    itemCount: certs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _EmployeeCertificateCard(
                      cert: certs[index],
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

  Widget _buildStatItem(
    String label,
    String Function() value,
    ThemeConfig theme, {
    bool isWarning = false,
    bool isSuccess = false,
  }) {
    Color valueColor = theme.titleColor;
    if (isWarning) valueColor = theme.warningText;
    if (isSuccess) valueColor = theme.successText;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: theme.isDarkMode
              ? [const Color(0xFF162A4D), const Color(0xFF0A111F)]
              : [const Color(0xFFECF6FF), Colors.white],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          Obx(
            () => Text(
              value(),
              style: outfitBold(fontSize: 22, color: valueColor),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: outfitRegular(fontSize: 12, color: theme.bodyColor),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int index, ThemeConfig theme) {
    return Obx(() {
      final isSelected = controller.selectedFilter.value == index;
      return GestureDetector(
        onTap: () => controller.selectedFilter.value = index,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? theme.activeColor : theme.cardBg,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isSelected ? theme.activeColor : theme.dividerColor,
            ),
          ),
          child: Text(
            label,
            style: outfitMedium(
              fontSize: 13,
              color: isSelected ? Colors.white : theme.bodyColor,
            ),
          ),
        ),
      );
    });
  }
}

class _EmployeeCertificateCard extends StatelessWidget {
  final CertificateRequest cert;
  final ThemeConfig theme;

  const _EmployeeCertificateCard({required this.cert, required this.theme});

  @override
  Widget build(BuildContext context) {
    bool isPending =
        cert.status == "draft" || cert.status == "awaiting_customer_signature";

    Color statusBg;
    Color statusText;
    String displayStatus = cert.status
        .split('_')
        .map((w) => w.capitalizeFirst)
        .join(' ');

    if (cert.status == "draft") {
      statusBg = theme.isDarkMode
          ? const Color(0xFF334155).withOpacity(0.5)
          : const Color(0xFFF1F5F9);
      statusText = theme.isDarkMode ? Colors.white70 : Colors.black87;
    } else if (cert.status == "awaiting_customer_signature") {
      statusBg = theme.warningBg;
      statusText = theme.warningText;
      displayStatus = "Awaiting Signature";
    } else {
      statusBg = theme.successBg;
      statusText = theme.successText;
    }

    return Container(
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  cert.certificateNumber,
                  style: outfitBold(fontSize: 16, color: theme.MprimaryText),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  displayStatus,
                  style: outfitMedium(fontSize: 11, color: statusText),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            cert.typeName,
            style: outfitRegular(fontSize: 14, color: theme.bodyColor),
          ),
          const SizedBox(height: 16),
          _buildInfoRow(
            Icons.calendar_today,
            "Inspection: ${cert.inspectionDate}",
            theme,
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            Icons.person_outline,
            "Customer: ${cert.customerName}",
            theme,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Get.find<EmployeeCertificateController>()
                  .viewCertificateDetails(cert.id),
              style: ElevatedButton.styleFrom(
                backgroundColor: isPending
                    ? theme.activeColor
                    : theme.MsecondaryBackground,
                foregroundColor: isPending ? Colors.white : theme.MprimaryText,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isPending ? Icons.edit : Icons.visibility_outlined,
                    color: isPending ? Colors.white : theme.MprimaryText,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isPending ? "Complete Certificate" : "View Certificate",
                    style: outfitMedium(
                      fontSize: 14,
                      color: isPending ? Colors.white : theme.MprimaryText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text, ThemeConfig theme) {
    return Row(
      children: [
        Icon(icon, size: 16, color: theme.MsecondaryText),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
