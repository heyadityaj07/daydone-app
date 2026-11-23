import 'package:day_done/model/customer_model.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/customer/CustomerDetailsController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CustomerDetailsScreen extends GetView<CustomerDetailsController> {
  const CustomerDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(left: 20.0, top: 20),
                child: _buildHeader(context),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Obx(() => _statColumn(
                          'Total Jobs',
                          controller.totalJobsCount.value.toString(),
                          context,
                        )),
                        Obx(() => _statColumn(
                          'Completed',
                          controller.completedJobsCount.value.toString(),
                          context,
                        )),
                        Obx(() => _statColumn(
                          'Upcoming',
                          controller.upcomingJobsCount.value.toString(),
                          context,
                        )),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Customer info card
                    Card(
                      elevation: 0,
                      color: theme.McardBackground,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: theme.MstrokeColor),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              controller.customer.name,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: theme.MprimaryText,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              controller.customer.email,
                              style: TextStyle(color: theme.MsecondaryText),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(
                                  Icons.phone,
                                  size: 16,
                                  color: theme.MsecondaryText,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  controller.customer.phone,
                                  style: TextStyle(color: theme.MprimaryText),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on,
                                  size: 16,
                                  color: theme.MsecondaryText,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  controller.customer.location,
                                  style: TextStyle(color: theme.MprimaryText),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Notes section
                    Text(
                      'Notes',
                      style: outfitRegular(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Obx(() {
                      final note = controller.notes.value;
                      return Text(
                        note.isNotEmpty ? note : 'No notes added',
                        style: outfitRegular(
                          fontSize: 14,
                          color: note.isNotEmpty
                              ? theme.MprimaryText
                              : theme.MsecondaryText,
                        ),
                      );
                    }),
                    const SizedBox(height: 24),

                    // Job History section
                    Text(
                      'JOB HISTORY',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        color: theme.MprimaryText,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: Obx(() {
                if (controller.isLoadingJobs.value) {
                  return const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  );
                }
                final jobs = controller.recentJobs;
                if (jobs.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'No recent jobs',
                        style: outfitRegular(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ),
                  );
                }
                return SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final job = jobs[index];
                    return _buildJobHistoryItem(job, context);
                  }, childCount: jobs.length),
                );
              }),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = ThemeConfig(context);
    return Row(
      children: [
        GestureDetector(
          onTap: () => Get.back(),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.dividerColor),
              color: theme.cardBg,
            ),
            child: Icon(Icons.arrow_back, color: theme.titleColor, size: 20),
          ),
        ),
        37.width,
        Text(
          'Customer Details',
          style: outfitBold(fontSize: 20, color: theme.MprimaryText),
        ),
      ],
    );
  }

  Widget _statColumn(String label, String value, BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: theme.isDarkMode
              ? [Color(0xFF162A4D), Color(0xFF0A111F)]
              : [Color(0xFFECF6FF), Colors.white],

          stops: [0.1, 1.0],
          // colors: [white, brandsoftaccent.withOpacity(0.3)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.MprimaryText,
            ),
          ),
          Text(label, style: TextStyle(color: theme.MsecondaryText)),
        ],
      ),
    );
  }

  Widget _buildJobHistoryItem(JobHistoryItem job, BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
        color: theme.McardBackground,
      ),
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        title: Text(job.title, style: TextStyle(color: theme.MprimaryText)),
        subtitle: Text(
          '${job.dateTime.day} ${_getMonth(job.dateTime.month)} ${job.dateTime.year}, ${job.dateTime.hour}:${job.dateTime.minute.toString().padLeft(2, '0')} ${job.dateTime.hour >= 12 ? 'PM' : 'AM'}',
          style: TextStyle(color: theme.MprimaryText),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: successColor.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(job.status, style: TextStyle(color: successColor)),
        ),
      ),
    );
  }

  String _getMonth(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }
}
