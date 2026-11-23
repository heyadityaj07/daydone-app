import 'package:day_done/model/job_model.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get_utils/src/extensions/export.dart';
import 'package:intl/intl.dart';

class JobTile extends StatelessWidget {
  final double width;
  final JobModel job;

  const JobTile({super.key, required this.width, required this.job});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final String formattedDate = job.scheduledAt != null
        ? DateFormat('d MMM').format(job.scheduledAt!)
        : "";

    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.isDarkMode
            ? const Color(0xFF1A1A1A)
            : theme.McardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.MstrokeColor.withOpacity(0.4),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  job.title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: theme.MprimaryText,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              _buildStatusBadge(job),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            job.customer,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: theme.MsecondaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Text(
            "£${job.totalAmount.toStringAsFixed(2)}",
            style: const TextStyle(
              color: Colors.blueAccent, // Vibrant blue as seen in screenshots
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            formattedDate,
            style: TextStyle(
              fontSize: 10,
              color: theme.MsecondaryText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(JobModel job) {
    if (job.status == 'all') return const SizedBox.shrink();

    // Determine badge colors based on status
    Color color = Colors.grey;
    if (job.status == 'completed') {
      color = Colors.green;
    } else if (job.status == 'scheduled' || job.status == 'in_progress') {
      color = Colors.blue;
    } else if (job.status == 'waiting') {
      color = Colors.orange;
    } else if (job.status == 'cancelled') {
      color = Colors.red;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3), width: 0.8),
      ),
      child: Text(
        job.status.replaceAll('_', ' ').capitalizeFirst ?? job.status,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
