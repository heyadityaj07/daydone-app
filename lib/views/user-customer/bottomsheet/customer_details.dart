import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/model/customer_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/views/user-customer/bottomsheet/delete_customer_details.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../controller/owner/customer/customerscontroller.dart';
import '../../../controller/owner/customer/edit_customer_controller.dart';
import 'edit_customer.dart';

class CustomerDetailsDialog extends StatefulWidget {
  final Customer customer;

  const CustomerDetailsDialog({super.key, required this.customer});

  @override
  State<CustomerDetailsDialog> createState() => _CustomerDetailsDialogState();
}

class _CustomerDetailsDialogState extends State<CustomerDetailsDialog> {
  late Future<List<JobHistoryItem>> _recentJobsFuture;
  final CustomersController customersController =
      Get.find<CustomersController>();

  @override
  void initState() {
    super.initState();
    _recentJobsFuture = _fetchRecentJobs();
  }

  Future<List<JobHistoryItem>> _fetchRecentJobs() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return [];
    try {
      final snap = await FirebaseFirestore.instance
          .collection('jobs')
          .where('tenantId', isEqualTo: tenantId)
          .where('customerId', isEqualTo: widget.customer.id)
          .orderBy('scheduledAt', descending: true)
          .limit(5)
          .get();
      return snap.docs.map((doc) {
        final data = doc.data();
        final ts = data['scheduledAt'];
        final dt = ts is Timestamp ? ts.toDate() : DateTime.now();
        return JobHistoryItem(
          title: data['title'] ?? data['description'] ?? 'Untitled Job',
          dateTime: dt,
          status: data['status'] ?? 'pending',
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final customer = customersController.customers.firstWhere(
        (c) => c.id == widget.customer.id,
        orElse: () => widget.customer,
      );
      return Container(
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Customer Details',
                      style: outfitMedium(
                        fontSize: 18,
                        color: theme.MprimaryText,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Get.back(),
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: theme.MprimaryText,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.close,
                            color: theme.McardBackground,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  customer.name,
                  style: outfitRegular(fontSize: 16, color: theme.MprimaryText),
                ),
                const SizedBox(height: 6),
                Text(
                  customer.email,
                  style: outfitTextStyle(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Joined on 14/02/2023',
                  style: outfitTextStyle(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 8),

                // contact rows
                Row(
                  children: [
                    Image.asset(
                      'assets/images/phone.png',
                      width: 16,
                      height: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      customer.phone,
                      style: outfitTextStyle(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Image.asset(
                      'assets/images/location.png',
                      width: 16,
                      height: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        customer.location.isNotEmpty
                            ? customer.location
                            : 'N/A',
                        style: outfitTextStyle(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // stats box (three columns)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: theme.McardBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Status',
                              style: outfitRegular(
                                fontSize: 12,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: customer.status == 'Active'
                                    ? statusActive.withOpacity(0.12)
                                    : colorPrimary.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                customer.status,
                                style: outfitMedium(
                                  fontSize: 12,
                                  color: customer.status == 'Active'
                                      ? statusActive
                                      : colorPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Active Jobs',
                              style: outfitRegular(
                                fontSize: 12,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${customer.activeJobs}',
                              style: outfitBold(
                                fontSize: 16,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'VAT Exempt',
                              style: outfitRegular(
                                fontSize: 12,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              customer.vatExempt ? 'Yes' : 'No',
                              style: outfitRegular(
                                fontSize: 12,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Notes
                Text(
                  'Notes',
                  style: outfitRegular(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  customer.notes.isNotEmpty ? customer.notes : 'No notes added',
                  style: outfitRegular(
                    fontSize: 14,
                    color: customer.notes.isNotEmpty
                        ? theme.MprimaryText
                        : theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 12),

                // Recent Jobs
                Text(
                  'Recent Jobs',
                  style: outfitRegular(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 6),
                FutureBuilder<List<JobHistoryItem>>(
                  future: _recentJobsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      );
                    }
                    final jobs = snapshot.data ?? [];
                    if (jobs.isEmpty) {
                      return Text(
                        'No recent jobs',
                        style: outfitRegular(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ),
                      );
                    }
                    return Column(
                      children: jobs.map((job) {
                        final dt = job.dateTime;
                        final hour = dt.hour;
                        final isPm = hour >= 12;
                        final displayHour = hour > 12
                            ? hour - 12
                            : (hour == 0 ? 12 : hour);
                        final timeStr =
                            '$displayHour:${dt.minute.toString().padLeft(2, '0')} ${isPm ? 'PM' : 'AM'}';
                        final isCompleted =
                            job.status.toLowerCase() == 'completed';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: theme.McardBackground,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: theme.MstrokeColor),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      job.title,
                                      style: outfitMedium(
                                        fontSize: 13,
                                        color: theme.MprimaryText,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${dt.day}/${dt.month}/${dt.year}  $timeStr',
                                      style: outfitTextStyle(
                                        fontSize: 11,
                                        color: theme.MsecondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isCompleted
                                      ? statusActive.withOpacity(0.12)
                                      : colorPrimary.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  job.status[0].toUpperCase() +
                                      job.status.substring(1),
                                  style: outfitMedium(
                                    fontSize: 11,
                                    color: isCompleted
                                        ? statusActive
                                        : colorPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 20),

                // Edit button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [gradientStart, colorPrimary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: black.withOpacity(0.06),
                          offset: const Offset(0, -9),
                          blurRadius: 20,
                        ),
                        BoxShadow(
                          color: black.withOpacity(0.05),
                          offset: const Offset(0, -37),
                          blurRadius: 37,
                        ),
                        BoxShadow(
                          color: colorPrimary.withOpacity(0.12),
                          offset: const Offset(0, 4),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        if (Get.isRegistered<EditCustomerController>()) {
                          Get.delete<EditCustomerController>();
                        }
                        Get.put(EditCustomerController(customer: customer));
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => FractionallySizedBox(
                            heightFactor: 0.8,
                            child: EditCustomerDialog(
                              customer: customer,
                              isnavigation: true,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Edit Details',
                        style: outfitMedium(fontSize: 16, color: white),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Delete (red) button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      // Get.back();
                      // controller.deleteCustomer(customer);

                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (BuildContext context) =>
                            DeleteCustomerDialog(customer: customer),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.isDarkMode
                          ? darkSecondaryBackground
                          : accent4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Delete Customer',
                      style: outfitMedium(fontSize: 16, color: errorColor),
                    ),
                  ),
                ),
                SizedBox(height: MediaQuery.of(context).padding.bottom + 50),
              ],
            ),
          ),
        ),
      );
    });
  }
}
