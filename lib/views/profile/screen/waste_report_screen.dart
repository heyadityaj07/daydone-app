import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/waste_report_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class WasteReportScreen extends GetView<WasteReportController> {
  const WasteReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.currentBgColor,
      appBar: AppBar(
        backgroundColor: theme.currentBgColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.titleColor),
          onPressed: () {
            if (controller.selectedCustomer.value != null) {
              controller.selectedCustomer.value = null;
            } else {
              Get.back();
            }
          },
        ),
        title: Obx(
          () => Text(
            controller.selectedCustomer.value == null
                ? 'Waste Reports'
                : 'Customer Reports',
            style: outfitBold(fontSize: 20, color: theme.titleColor),
          ),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: gradientEnd),
          );
        }

        if (controller.selectedCustomer.value == null) {
          return _buildCustomerList(theme);
        } else {
          return _buildCustomerDetail(theme);
        }
      }),
    );
  }

  Widget _buildCustomerList(ThemeConfig theme) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            onChanged: (value) => controller.searchTerm.value = value,
            style: outfitRegular(fontSize: 16, color: theme.titleColor),
            decoration: InputDecoration(
              hintText: 'Search customers...',
              hintStyle: outfitRegular(
                fontSize: 14,
                color: theme.subtitleColor,
              ),
              prefixIcon: const Icon(Icons.search, color: textGray),
              filled: true,
              fillColor: theme.isDarkMode ? darkCardBackground : white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: gradientEnd),
              ),
            ),
          ),
        ),
        Expanded(
          child: controller.filteredCustomers.isEmpty
              ? _buildEmptyState(
                  theme,
                  'No waste reports found',
                  'Try adjusting your search terms',
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: controller.filteredCustomers.length,
                  itemBuilder: (context, index) {
                    final customer = controller.filteredCustomers[index];
                    return _buildCustomerCard(theme, customer);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCustomerCard(ThemeConfig theme, Map<String, dynamic> customer) {
    final jobsList = (customer['jobs'] as List?) ?? [];
    final int count = jobsList.length;
    final String countLabel =
        '$count completed waste form${count == 1 ? '' : 's'}';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.isDarkMode ? darkCardBackground : white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => controller.selectCustomer(customer),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer['customerName'] ?? 'Unknown',
                  style: outfitBold(
                    fontSize: 18,
                    color: theme.titleColor,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: textGray,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        customer['customerAddress'] ?? 'No address',
                        style: outfitRegular(
                          fontSize: 14,
                          color: theme.subtitleColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (customer['customerPostcode'].toString().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.only(left: 24),
                    child: Text(
                      customer['customerPostcode'],
                      style: outfitRegular(
                        fontSize: 14,
                        color: theme.subtitleColor,
                      ),
                    ),
                  ),
                ],
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      countLabel,
                      style: outfitRegular(
                        fontSize: 13,
                        color: theme.subtitleColor,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => controller.selectCustomer(customer),
                      icon: const Icon(
                        Icons.visibility_outlined,
                        size: 16,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'View Reports',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomerDetail(ThemeConfig theme) {
    final customer = controller.selectedCustomer.value!;
    return Column(
      children: [
        // Customer Header Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.isDarkMode ? darkCardBackground : white,
            border: Border(bottom: BorderSide(color: theme.dividerColor)),
          ),
          child: Column(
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
                          customer['customerName'] ?? 'Unknown',
                          style: outfitBold(
                            fontSize: 22,
                            color: theme.titleColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: textGray,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                customer['customerAddress'] ?? 'No address',
                                style: outfitRegular(
                                  fontSize: 14,
                                  color: theme.subtitleColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (customer['customerEmail']
                            .toString()
                            .isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.email_outlined,
                                size: 16,
                                color: textGray,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                customer['customerEmail'],
                                style: outfitRegular(
                                  fontSize: 14,
                                  color: theme.subtitleColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${controller.customerJobs.length}',
                        style: outfitBold(
                          fontSize: 26,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                      Text(
                        'Total Waste Jobs',
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.subtitleColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => controller.downloadPDF(),
                  icon: const Icon(Icons.download, size: 20, color: white),
                  label: const Text(
                    'Download PDF',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Jobs List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: controller.customerJobs.length,
            itemBuilder: (context, index) {
              final job = controller.customerJobs[index];
              return _buildJobCard(theme, job);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildJobCard(ThemeConfig theme, Map<String, dynamic> job) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.isDarkMode ? darkCardBackground : white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  job['jobReference'] ?? 'No Reference',
                  style: outfitBold(fontSize: 16, color: theme.titleColor),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (job['status'] == 'completed')
                      ? Colors.green.withOpacity(0.1)
                      : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  job['status'].toString().toUpperCase(),
                  style: outfitMedium(
                    fontSize: 10,
                    color: (job['status'] == 'completed')
                        ? Colors.green
                        : Colors.orange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: textGray,
              ),
              const SizedBox(width: 8),
              Text(
                controller.formatDate(job['jobDate'], job['jobTime']),
                style: outfitRegular(fontSize: 14, color: theme.subtitleColor),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Waste Details Section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.isDarkMode ? Colors.black26 : Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Waste Management Details',
                  style: outfitMedium(fontSize: 14, color: theme.titleColor),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildDetailItem(
                      'Quantity',
                      job['wasteManagement']?['quantity'] ?? 'N/A',
                      theme,
                    ),
                    _buildDetailItem(
                      'Weight',
                      job['wasteManagement']?['weight'] ?? 'N/A',
                      theme,
                    ),
                    _buildDetailItem(
                      'Skip Ticket',
                      job['wasteManagement']?['skipNumber'] ?? 'N/A',
                      theme,
                    ),
                  ],
                ),
                if (job['wasteManagement']?['notes'] != null &&
                    (job['wasteManagement']?['notes'].toString().isNotEmpty ??
                        false)) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Notes:',
                    style: outfitMedium(
                      fontSize: 12,
                      color: theme.subtitleColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    job['wasteManagement']['notes'],
                    style: outfitRegular(fontSize: 13, color: theme.titleColor),
                  ),
                ],
                if (job['assignedEmployeeNames'] != null &&
                    (job['assignedEmployeeNames'] as List).isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Operator / Engineer Name:',
                    style: outfitMedium(
                      fontSize: 12,
                      color: theme.subtitleColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    (job['assignedEmployeeNames'] as List).join(', '),
                    style: outfitRegular(fontSize: 13, color: theme.titleColor),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value, ThemeConfig theme) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: outfitRegular(fontSize: 10, color: theme.subtitleColor),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: outfitBold(fontSize: 13, color: theme.titleColor),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeConfig theme, String title, String subtitle) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.description_outlined, size: 80, color: theme.dividerColor),
          const SizedBox(height: 16),
          Text(title, style: outfitBold(fontSize: 18, color: theme.titleColor)),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: outfitRegular(fontSize: 14, color: theme.subtitleColor),
          ),
        ],
      ),
    );
  }
}
