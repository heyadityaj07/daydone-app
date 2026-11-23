import 'package:day_done/model/job_model.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/views/job/bottom_sheet/job_details_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/routes/routes.dart';


class JobCard extends StatelessWidget {
  final JobModel job;

  const JobCard({super.key, required this.job});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// Title + Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                job.jobReference.isNotEmpty ? job.jobReference : job.title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: theme.MprimaryText,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: job.statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  job.status,
                  style: TextStyle(color: job.statusColor, fontSize: 12),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          Text(
            job.jobReference.isNotEmpty ? job.title : "#${job.id.length >= 7 ? job.id.substring(0, 7) : job.id}",
            style: TextStyle(fontSize: 12, color: theme.MsecondaryText),
          ),

          const SizedBox(height: 10),

          /// Client
          Row(
            children: [
              const Icon(Icons.person_outline, size: 16, color: primary),
              const SizedBox(width: 8),
              Text(job.client, style: TextStyle(color: theme.MsecondaryText)),
            ],
          ),

          const SizedBox(height: 6),

          /// Date
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: primary,
              ),
              const SizedBox(width: 8),
              Text(job.date, style: TextStyle(color: theme.MsecondaryText)),
            ],
          ),

          const SizedBox(height: 12),

          /// Progress
          Text(
            "Progress",
            style: TextStyle(fontSize: 12, color: theme.MsecondaryText),
          ),
          const SizedBox(height: 6),

          Stack(
            children: [
              Container(
                height: 6,
                decoration: BoxDecoration(
                  color: theme.isDarkMode ? darkStrokeColor : accent4,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              FractionallySizedBox(
                widthFactor: job.progress,
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: primary,
                    // color: const Color(0xFF2F6FFF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          /// View Details Button
          GestureDetector(
            onTap: () async {
              final status = job.status.toLowerCase();
              if (status == 'created' || status == 'draft') {
                // Initialize AddJobController with job data
                Get.delete<AddJobController>();
                final addJobCtrl = Get.put(AddJobController());

                final jobDoc = await FirebaseFirestore.instance
                    .collection('jobs')
                    .doc(job.id)
                    .get();

                if (jobDoc.exists) {
                  addJobCtrl.loadFromDraft(jobDoc.data()!, job.id);
                  Get.toNamed(Routes.addJob);
                }
              } else {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => JobDetailsBottomSheet(job: job),
                );
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: theme.isDarkMode ? darkSecondaryBackground : accent4,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  (job.status.toLowerCase() == 'created' || job.status.toLowerCase() == 'draft')
                      ? "Edit Job"
                      : "View Details",
                  style: TextStyle(
                    color: theme.MprimaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
