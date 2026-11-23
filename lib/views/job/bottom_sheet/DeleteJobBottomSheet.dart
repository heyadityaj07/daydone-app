import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

class DeleteJobBottomSheet extends StatelessWidget {
  final String jobName;
  final bool isRecurring;
  final bool isSiteVisit;
  final VoidCallback onConfirm;
  final VoidCallback? onConfirmSeries;

  const DeleteJobBottomSheet({
    super.key,
    required this.jobName,
    required this.onConfirm,
    this.isRecurring = false,
    this.isSiteVisit = false,
    this.onConfirmSeries,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).padding.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// TITLE
          Text(
            isSiteVisit ? "Delete Site Visit" : "Delete Job",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.MprimaryText,
            ),
          ),
          const SizedBox(height: 16),

          /// DESCRIPTION
          Text(
            isRecurring
                ? "Are you sure you want to delete $jobName? This job is part of a recurring series. Would you like to delete only this job or delete all jobs part of this recurring series?"
                : isSiteVisit
                    ? "Are you sure you want to delete this site visit? This will remove the site visit record and its linked card."
                    : "Are you sure you want to delete $jobName? This will no longer be in your job list.",
            style: TextStyle(
              color: theme.MsecondaryText,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),

          /// BUTTONS
          /// 1. DELETE SINGLE JOB (Bright Red Button)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                onConfirm();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD50000),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Text(
                isRecurring
                    ? "Delete this job only"
                    : (isSiteVisit ? "Delete Site Visit" : "Confirm Delete"),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          /// 2. DELETE ALL JOBS (Dark Red Button)
          if (isRecurring && onConfirmSeries != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  onConfirmSeries!();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B0000),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  "Delete all jobs, part of this job",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          /// 3. CANCEL (Outlined Button)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.MprimaryText,
                side: BorderSide(color: theme.MstrokeColor),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Text(
                "Cancel",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: theme.MprimaryText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
