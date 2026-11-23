import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

enum JobStatus { pending, waiting, scheduled, skipped }

class JobStatusItem {
  final JobStatus status;
  final String title;
  final String subtitle;

  JobStatusItem(this.status, this.title, this.subtitle);
}

Future<void> showChangeJobStatusSheet({
  required BuildContext context,
  required JobStatus currentStatus,
  required ValueChanged<JobStatus> onUpdate,
}) async {
  final items = <JobStatusItem>[
    JobStatusItem(
      JobStatus.pending,
      "Pending",
      "Job is created but not ready to be scheduled yet.",
    ),
    JobStatusItem(
      JobStatus.waiting,
      "Waiting",
      "Job is paused and waiting for approval, payment,\nor materials.",
    ),
    JobStatusItem(
      JobStatus.scheduled,
      "Scheduled",
      "Job is planned and scheduled for a specific date\nand time.",
    ),
    JobStatusItem(
      JobStatus.skipped,
      "Skipped",
      "Job will not be completed or moved forward.",
    ),
  ];

  JobStatus selected = currentStatus;

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return StatefulBuilder(
        builder: (context, setState) {
          final theme = ThemeConfig(context);
          return SafeArea(
            child: Container(
              margin: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // drag handle
                    Container(
                      height: 4,
                      width: 44,
                      decoration: BoxDecoration(
                        color: theme.isDarkMode ? Colors.white : Colors.black,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // header
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "Change Job Status",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(12),
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(Icons.close, size: 20),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    Text(
                      "Update the current status of this job to reflect it's progress.\n"
                      "This helps keep your team and client informed.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.MsecondaryText,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // current status pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF151c28),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "Current status: ${_statusLabel(currentStatus)}",
                        style: const TextStyle(
                          color: primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // list
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final it = items[i];
                          final isSelected = selected == it.status;

                          return InkWell(
                            onTap: () => setState(() => selected = it.status),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: theme.McardBackground,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: theme.MstrokeColor),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          it.title,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w400,
                                            color: theme.MprimaryText,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          it.subtitle,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: theme.MsecondaryText,
                                            height: 1.25,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  _RadioDot(isSelected: isSelected),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    // update button
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          onUpdate(selected);
                        },
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF58ACFE), Color(0xFF1E5DE7)],
                            ),
                          ),
                          child: const Center(
                            child: Text(
                              "Update Status",
                              style: TextStyle(
                                color: inverseText,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // cancel button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: theme.isDarkMode
                              ? darkSecondaryBackground
                              : accent4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          "Cancel",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

String _statusLabel(JobStatus s) {
  switch (s) {
    case JobStatus.pending:
      return "Pending";
    case JobStatus.waiting:
      return "Waiting";
    case JobStatus.scheduled:
      return "Scheduled";
    case JobStatus.skipped:
      return "Skipped";
  }
}

class _RadioDot extends StatelessWidget {
  final bool isSelected;
  const _RadioDot({required this.isSelected});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? const Color(0xFF2F6FFF) : Colors.black26,
          width: 2,
        ),
      ),
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: isSelected ? 10 : 0,
          height: isSelected ? 10 : 0,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF2F6FFF),
          ),
        ),
      ),
    );
  }
}
