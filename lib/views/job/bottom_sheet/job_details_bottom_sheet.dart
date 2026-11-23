import 'package:day_done/model/job_model.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

class JobDetailsBottomSheet extends StatelessWidget {
  final JobModel job;

  const JobDetailsBottomSheet({super.key, required this.job});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      decoration: BoxDecoration(
        color: theme.McardBackground,

        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// HEADER
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Job Details",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: theme.MprimaryText,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  height: 28,
                  width: 28,
                  decoration: BoxDecoration(
                    color: theme.isDarkMode ? Colors.white : Colors.black,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: theme.isDarkMode ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          /// JOB CARD CONTAINER
          Container(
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
                      job.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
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
                  "#PRAS-${job.id}",
                  style: TextStyle(fontSize: 12, color: theme.MsecondaryText),
                ),

                const SizedBox(height: 12),

                /// Client
                Row(
                  children: [
                    const Icon(Icons.person_outline, size: 16, color: primary),
                    const SizedBox(width: 8),
                    Text(
                      job.client,
                      style: TextStyle(color: theme.MsecondaryText),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                /// Date
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      job.date,
                      style: TextStyle(color: theme.MsecondaryText),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                /// Progress Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Progress",
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.MsecondaryText,
                      ),
                    ),
                    Text(
                      "${job.completedTasks}/${job.totalTasks}",
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                /// Progress Bar
                Stack(
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: theme.MstrokeColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: job.progress,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: primary,
                          //color: const Color(0xFF2F6FFF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          /// TASK TITLE
          Text(
            "TASKS",
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: theme.MsecondaryText,
            ),
          ),

          const SizedBox(height: 12),

          /// TASK LIST
          _taskItem(
            context: context,
            title: "Victoria Dodson",
            amount: "£5.00",
            completed: true,
          ),

          const SizedBox(height: 12),

          _taskItem(
            context: context,
            title: "Victoria Dodson",
            amount: "£5.00",
            completed: false,
          ),
        ],
      ),
    );
  }

  //////////////////////////////////////////////////////////
  /// TASK ITEM
  //////////////////////////////////////////////////////////
  Widget _taskItem({
    required BuildContext context,
    required String title,
    required String amount,
    required bool completed,
  }) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    decoration: completed ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  amount,
                  style: TextStyle(fontSize: 12, color: theme.MsecondaryText),
                ),
              ],
            ),
          ),

          /// RIGHT BUTTON
          if (completed)
            Row(
              children: [
                Icon(Icons.undo, size: 16, color: theme.MsecondaryText),
                SizedBox(width: 6),
                Text("Undo", style: TextStyle(color: theme.MsecondaryText)),
              ],
            )
          else
            Row(
              children: const [
                Icon(Icons.check_circle, size: 18, color: primary),
                SizedBox(width: 6),
                Text("Complete", style: TextStyle(color: primary)),
              ],
            ),
        ],
      ),
    );
  }
}
