import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/interactive_tour_controller.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/views/job/widget/details_tabbar.dart';
import 'package:day_done/widget/key_board_disable.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class JobDetailsScreen extends StatefulWidget {
  final String? jobId;
  const JobDetailsScreen({super.key, this.jobId});

  @override
  State<JobDetailsScreen> createState() => _JobDetailsScreenState();
}

class _JobDetailsScreenState extends State<JobDetailsScreen> {
  late final JobDetailsController controller;
  Worker? _tourWorker;

  @override
  void dispose() {
    _tourWorker?.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<InteractiveTourController>()) {
      _tourWorker = ever(InteractiveTourController.to.currentStep, (step) {
        if (!mounted || !InteractiveTourController.to.isActive.value) return;

        if (step == InteractiveTourStep.detailsTab) {
          InteractiveTourController.to.showTutorial(
            context: context,
            targets: [
              InteractiveTourController.to.buildTarget(
                identify: "detailsTab",
                key: InteractiveTourController.to.detailsTabKey,
                title: "Job Details",
                description:
                    "Next, let's head over to the Details tab to assign this job to an employee.",
              ),
            ],
            onClickTarget: (target) {
              if (target.identify == "detailsTab") {
                InteractiveTourController.to.advanceTo(
                  InteractiveTourStep.ownerSelection,
                );
              }
            },
          );
        } else if (step == InteractiveTourStep.ownerSelection) {
          InteractiveTourController.to.showTutorial(
            context: context,
            targets: [
              InteractiveTourController.to.buildTarget(
                identify: "ownerSelection",
                key: InteractiveTourController.to.ownerSelectionKey,
                title: "Assign Employees",
                description:
                    "Assign this job to yourself or your team members.",
              ),
              InteractiveTourController.to.buildTarget(
                identify: "dateSelection",
                key: InteractiveTourController.to.dateSelectionKey,
                title: "Schedule the Job",
                description:
                    "Set a date and time for when the job should happen.",
              ),
            ],
            onFinish: () {
              InteractiveTourController.to.advanceTo(
                InteractiveTourStep.jobActions,
              );
            },
          );
        } else if (step == InteractiveTourStep.jobActions) {
          InteractiveTourController.to.showTutorial(
            context: context,
            targets: [
              InteractiveTourController.to.buildTarget(
                identify: "jobActions",
                key: InteractiveTourController.to.jobActionsKey,
                title: "Almost Done!",
                description:
                    "Click the Actions button to send your newly created quote to the customer.",
              ),
            ],
            onClickTarget: (target) {
              if (target.identify == "jobActions") {
                InteractiveTourController.to.advanceTo(
                  InteractiveTourStep.sendQuoteAction,
                );
              }
            },
          );
        } else if (step == InteractiveTourStep.sendQuoteAction) {
          InteractiveTourController.to.showTutorial(
            context: context,
            targets: [
              InteractiveTourController.to.buildTarget(
                identify: "sendQuoteAction",
                key: InteractiveTourController.to.sendQuoteActionKey,
                title: "Send Quote",
                description:
                    "Tap here to email the quote. Once sent, the tour will be complete!",
              ),
            ],
            onFinish: () {
              AppPreferences.setOnBoardingCompleted(true);
              InteractiveTourController.to.endTour();
            },
          );
        }
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<InteractiveTourController>() &&
          InteractiveTourController.to.isActive.value == true &&
          InteractiveTourController.to.currentStep.value ==
              InteractiveTourStep.quoteTab) {
        InteractiveTourController.to.showTutorial(
          context: context,
          targets: [
            InteractiveTourController.to.buildTarget(
              identify: "quoteTab",
              key: InteractiveTourController.to.quoteTabKey,
              title: "Next Step",
              description:
                  "Head over to the Pricing (Quote) tab to add your first service line item.",
            ),
          ],
          onClickTarget: (target) {
            if (target.identify == "quoteTab") {
              // When they click it, move to next step
              InteractiveTourController.to.advanceTo(
                InteractiveTourStep.addLineItem,
              );
            }
          },
        );
      }
    });
    controller = Get.find<JobDetailsController>();

    String? id = widget.jobId;
    if (id == null && Get.arguments != null) {
      if (Get.arguments is Map && Get.arguments['jobId'] != null) {
        id = Get.arguments['jobId'].toString();
      } else if (Get.arguments is String) {
        id = Get.arguments;
      } else {
        id = Get.arguments.toString();
      }
    }

    final args = Get.arguments;
    if (args is Map && args['tab'] is String) {
      controller.selectedTab.value = args['tab'] as String;
    }

    if (id != null) {
      controller.fetchJobDetails(id);
    }
  }

  Future<bool> _onWillPop() async {
    if (controller.hasUnsavedChanges.value) {
      final theme = ThemeConfig(context);
      final shouldLeave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: theme.McardBackground,
          title: Text(
            "Unsaved Changes",
            style: TextStyle(
              color: theme.MprimaryText,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            "You have unsaved changes. Are you sure you want to leave? Any changes you made will be lost.",
            style: TextStyle(color: theme.MsecondaryText),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
              ),
              onPressed: () {
                controller.clearUnsavedChanges();
                Navigator.pop(context, true);
              },
              child: const Text("Leave", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      return shouldLeave ?? false;
    }
    return true;
  }

  Color _paymentColor(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
      case 'verified':
      case 'succeeded':
        return const Color(0xFF16A34A);
      case 'partial':
        return Colors.orange;
      case 'overdue':
      case 'rejected':
        return Colors.red.shade700;
      case 'refunded':
        return Colors.purple;
      case 'pending':
      case 'unpaid':
      default:
        return Colors.red;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'complete':
        return const Color(0xFF16A34A);
      case 'in progress':
      case 'in_progress':
        return Colors.orange;
      case 'scheduled':
        return const Color(0xFF1D4ED8);
      case 'waiting':
        return Colors.amber.shade800;
      case 'rejected':
      case 'cancelled':
        return Colors.red;
      case 'created':
        return const Color(0xFF8200DB);
      default:
        return const Color(0xFF1D4ED8);
    }
  }

  String _cap(String s) {
    if (s.isEmpty) return s;
    return s
        .split(' ')
        .map(
          (w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '',
        )
        .join(' ');
  }

  Widget _pill(
    String label,
    Color color, {
    IconData? icon,
    IconData? trailingIcon,
    Color? backgroundColor,
    Color? borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor ?? color.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 3),
            Icon(trailingIcon, size: 13, color: color),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return KeyBoardDisable(
      child: Obx(() {
        return PopScope(
          canPop: !controller.hasUnsavedChanges.value,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;
            final shouldLeave = await _onWillPop();
            if (shouldLeave) {
              Get.back();
            }
          },
          child: Scaffold(
            backgroundColor: theme.MprimaryBackground,
            body: Column(
              children: [
                // ── Website-style sticky header ─────────────────────────────
                Material(
                  color: theme.McardBackground,
                  elevation: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Obx(() {
                      final job = controller.jobData.value;
                      final isWide = MediaQuery.of(context).size.width >= 720;
                      return Container(
                        padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
                        decoration: BoxDecoration(
                          color: theme.McardBackground,
                          border: Border(
                            bottom: BorderSide(
                              color: theme.MstrokeColor,
                              width: 1,
                            ),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // ← Back button
                                IconButton(
                                  onPressed: () async {
                                    final shouldLeave = await _onWillPop();
                                    if (shouldLeave) {
                                      Get.back();
                                    }
                                  },
                                  icon: Icon(
                                    Icons.arrow_back_ios,
                                    size: 20,
                                    color: theme.MprimaryText,
                                  ),
                                  padding: EdgeInsets.zero,
                                  visualDensity: VisualDensity.compact,
                                ),

                                const SizedBox(width: 4),

                                // Title block (left-aligned, matches website)
                                Expanded(
                                  child: job == null
                                      ? Text(
                                          'Job Details',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: theme.MprimaryText,
                                          ),
                                        )
                                      : Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            // Row 1: Large title + status + payment badges
                                            Wrap(
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: [
                                                Container(
                                                  margin: const EdgeInsets.only(
                                                    right: 2,
                                                  ),
                                                  padding: const EdgeInsets.all(
                                                    4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: job.isSiteVisit
                                                        ? (theme.isDarkMode
                                                              ? const Color(
                                                                  0xFF8200DB,
                                                                ).withValues(
                                                                  alpha: 0.2,
                                                                )
                                                              : const Color(
                                                                  0xFFF3E8FF,
                                                                ))
                                                        : (theme.isDarkMode
                                                              ? const Color(
                                                                  0xFF1D4ED8,
                                                                ).withValues(
                                                                  alpha: 0.2,
                                                                )
                                                              : const Color(
                                                                  0xFFEFF6FF,
                                                                )),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          6,
                                                        ),
                                                  ),
                                                  child: Icon(
                                                    Icons.description_outlined,
                                                    color: job.isSiteVisit
                                                        ? (theme.isDarkMode
                                                              ? const Color(
                                                                  0xFFD8B4FE,
                                                                )
                                                              : const Color(
                                                                  0xFF8200DB,
                                                                ))
                                                        : (theme.isDarkMode
                                                              ? const Color(
                                                                  0xFF93C5FD,
                                                                )
                                                              : const Color(
                                                                  0xFF1D4ED8,
                                                                )),
                                                    size: 16,
                                                  ),
                                                ),
                                                Text(
                                                  job.jobReference.isNotEmpty
                                                      ? job.jobReference
                                                      : job.title,
                                                  style: TextStyle(
                                                    fontSize: 20,
                                                    fontWeight: FontWeight.bold,
                                                    color: theme.MprimaryText,
                                                  ),
                                                ),
                                                if (job.isSiteVisit) ...[
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 3,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: theme.isDarkMode
                                                          ? const Color(
                                                              0xFF8200DB,
                                                            ).withValues(
                                                              alpha: 0.2,
                                                            )
                                                          : const Color(
                                                              0xFFF3E8FF,
                                                            ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            16,
                                                          ),
                                                      border: Border.all(
                                                        color: theme.isDarkMode
                                                            ? const Color(
                                                                0xFF8200DB,
                                                              ).withValues(
                                                                alpha: 0.5,
                                                              )
                                                            : const Color(
                                                                0xFFD8B4FE,
                                                              ),
                                                      ),
                                                    ),
                                                    child: Text(
                                                      'Site Visit',
                                                      style: TextStyle(
                                                        color: theme.isDarkMode
                                                            ? const Color(
                                                                0xFFD8B4FE,
                                                              )
                                                            : const Color(
                                                                0xFF8200DB,
                                                              ),
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                  Builder(
                                                    builder: (context) {
                                                      final isSkipped =
                                                          job.status
                                                              .toLowerCase() ==
                                                          'skipped';
                                                      if (isSkipped) {
                                                        return Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            // [Skipped] status badge
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets.symmetric(
                                                                    horizontal:
                                                                        10,
                                                                    vertical: 3,
                                                                  ),
                                                              decoration: BoxDecoration(
                                                                color:
                                                                    theme
                                                                        .isDarkMode
                                                                    ? const Color(
                                                                        0xFF262626,
                                                                      )
                                                                    : const Color(
                                                                        0xFFF3F4F6,
                                                                      ),
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      16,
                                                                    ),
                                                              ),
                                                              child: Text(
                                                                'Skipped',
                                                                style: TextStyle(
                                                                  color:
                                                                      theme
                                                                          .isDarkMode
                                                                      ? const Color(
                                                                          0xFFD1D5DB,
                                                                        )
                                                                      : const Color(
                                                                          0xFF374151,
                                                                        ),
                                                                  fontSize: 11,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                ),
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              width: 8,
                                                            ),
                                                            // [Unskip] button
                                                            InkWell(
                                                              onTap: () => controller
                                                                  .updateStatus(
                                                                    'scheduled',
                                                                  ),
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    16,
                                                                  ),
                                                              child: Container(
                                                                padding:
                                                                    const EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          10,
                                                                      vertical:
                                                                          3,
                                                                    ),
                                                                decoration: BoxDecoration(
                                                                  color:
                                                                      theme
                                                                          .isDarkMode
                                                                      ? const Color(
                                                                          0xFF1E1E1E,
                                                                        )
                                                                      : Colors
                                                                            .white,
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        16,
                                                                      ),
                                                                  border: Border.all(
                                                                    color:
                                                                        theme
                                                                            .isDarkMode
                                                                        ? const Color(
                                                                            0xFF3F3F46,
                                                                          )
                                                                        : const Color(
                                                                            0xFFE5E7EB,
                                                                          ),
                                                                  ),
                                                                ),
                                                                child: Text(
                                                                  'Unskip',
                                                                  style: TextStyle(
                                                                    color:
                                                                        theme
                                                                            .isDarkMode
                                                                        ? const Color(
                                                                            0xFFD1D5DB,
                                                                          )
                                                                        : const Color(
                                                                            0xFF4B5563,
                                                                          ),
                                                                    fontSize:
                                                                        11,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w500,
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        );
                                                      }

                                                      // [Skip] button
                                                      return InkWell(
                                                        onTap: () =>
                                                            _confirmSkipSiteVisit(
                                                              context,
                                                              theme,
                                                              controller,
                                                            ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              16,
                                                            ),
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 10,
                                                                vertical: 3,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color:
                                                                theme.isDarkMode
                                                                ? const Color(
                                                                    0xFF1E1E1E,
                                                                  )
                                                                : Colors.white,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  16,
                                                                ),
                                                            border: Border.all(
                                                              color:
                                                                  theme
                                                                      .isDarkMode
                                                                  ? const Color(
                                                                      0xFF3F3F46,
                                                                    )
                                                                  : const Color(
                                                                      0xFFE5E7EB,
                                                                    ),
                                                            ),
                                                          ),
                                                          child: Text(
                                                            'Skip',
                                                            style: TextStyle(
                                                              color:
                                                                  theme
                                                                      .isDarkMode
                                                                  ? const Color(
                                                                      0xFFD1D5DB,
                                                                    )
                                                                  : const Color(
                                                                      0xFF4B5563,
                                                                    ),
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w500,
                                                            ),
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ] else if (job
                                                    .status
                                                    .isNotEmpty)
                                                  // PopupMenuButton<String>(
                                                  //   tooltip: "Change Status",
                                                  //   onSelected: (val) async {
                                                  //     try {
                                                  //       if (val ==
                                                  //           'Scheduled') {
                                                  //         final missingFields =
                                                  //             <String>[];
                                                  //         if (job.assignedEmployees ==
                                                  //                 null ||
                                                  //             job
                                                  //                 .assignedEmployees!
                                                  //                 .isEmpty) {
                                                  //           missingFields.add(
                                                  //             "Assignee (Employee)",
                                                  //           );
                                                  //         }
                                                  //         if (job.scheduledAt ==
                                                  //             null) {
                                                  //           missingFields.add(
                                                  //             "Scheduled Date",
                                                  //           );
                                                  //         }
                                                  //         if (missingFields
                                                  //             .isNotEmpty) {
                                                  //           showDialog(
                                                  //             context: context,
                                                  //             builder: (ctx) => AlertDialog(
                                                  //               backgroundColor:
                                                  //                   theme
                                                  //                       .McardBackground,
                                                  //               title: Text(
                                                  //                 "Scheduling Required",
                                                  //                 style: TextStyle(
                                                  //                   color: theme
                                                  //                       .MprimaryText,
                                                  //                 ),
                                                  //               ),
                                                  //               content: Text(
                                                  //                 "Please assign: ${missingFields.join(', ')} before changing status to Scheduled.",
                                                  //                 style: TextStyle(
                                                  //                   color: theme
                                                  //                       .MsecondaryText,
                                                  //                 ),
                                                  //               ),
                                                  //               actions: [
                                                  //                 TextButton(
                                                  //                   onPressed: () =>
                                                  //                       Navigator.pop(
                                                  //                         ctx,
                                                  //                       ),
                                                  //                   child:
                                                  //                       const Text(
                                                  //                         "OK",
                                                  //                       ),
                                                  //                 ),
                                                  //               ],
                                                  //             ),
                                                  //           );
                                                  //           return;
                                                  //         }
                                                  //         await controller
                                                  //             .onScheduleJobTapped(
                                                  //               context,
                                                  //             );
                                                  //       } else if (val ==
                                                  //           'Completed') {
                                                  //         await controller
                                                  //             .completeJobWithProgress(
                                                  //               context:
                                                  //                   context,
                                                  //             );
                                                  //       } else {
                                                  //         await controller
                                                  //             .updateStatus(
                                                  //               val.toLowerCase(),
                                                  //             );
                                                  //       }
                                                  //     } catch (e) {
                                                  //       debugPrint(
                                                  //         "Error changing job status: $e",
                                                  //       );
                                                  //     }
                                                  //   },
                                                  //   itemBuilder: (context) {
                                                  //     final currentStatus = job
                                                  //         .status
                                                  //         .toLowerCase();
                                                  //     PopupMenuItem<String>
                                                  //     buildItem(
                                                  //       String value,
                                                  //       IconData icon,
                                                  //     ) {
                                                  //       return PopupMenuItem<
                                                  //         String
                                                  //       >(
                                                  //         value: value,
                                                  //         child: Row(
                                                  //           children: [
                                                  //             Icon(
                                                  //               icon,
                                                  //               size: 16,
                                                  //               color: theme
                                                  //                   .MsecondaryText,
                                                  //             ),
                                                  //             const SizedBox(
                                                  //               width: 8,
                                                  //             ),
                                                  //             Text(
                                                  //               value,
                                                  //               style: TextStyle(
                                                  //                 color: theme
                                                  //                     .MprimaryText,
                                                  //                 fontSize: 13,
                                                  //               ),
                                                  //             ),
                                                  //           ],
                                                  //         ),
                                                  //       );
                                                  //     }
                                                  //     final items =
                                                  //         <
                                                  //           PopupMenuItem<
                                                  //             String
                                                  //           >
                                                  //         >[];
                                                  //     if (currentStatus ==
                                                  //         'skipped') {
                                                  //       items.add(
                                                  //         buildItem(
                                                  //           'Scheduled',
                                                  //           Icons
                                                  //               .calendar_today_outlined,
                                                  //         ),
                                                  //       );
                                                  //     } else if (currentStatus ==
                                                  //         'waiting') {
                                                  //       items.add(
                                                  //         buildItem(
                                                  //           'Scheduled',
                                                  //           Icons
                                                  //               .calendar_today_outlined,
                                                  //         ),
                                                  //       );
                                                  //       items.add(
                                                  //         buildItem(
                                                  //           'Completed',
                                                  //           Icons
                                                  //               .check_circle_outline,
                                                  //         ),
                                                  //       );
                                                  //       items.add(
                                                  //         buildItem(
                                                  //           'Skipped',
                                                  //           Icons
                                                  //               .block_outlined,
                                                  //         ),
                                                  //       );
                                                  //     } else if (currentStatus ==
                                                  //         'scheduled') {
                                                  //       items.add(
                                                  //         buildItem(
                                                  //           'Completed',
                                                  //           Icons
                                                  //               .check_circle_outline,
                                                  //         ),
                                                  //       );
                                                  //       items.add(
                                                  //         buildItem(
                                                  //           'Skipped',
                                                  //           Icons
                                                  //               .block_outlined,
                                                  //         ),
                                                  //       );
                                                  //       items.add(
                                                  //         buildItem(
                                                  //           'Waiting',
                                                  //           Icons
                                                  //               .hourglass_empty_outlined,
                                                  //         ),
                                                  //       );
                                                  //     } else {
                                                  //       items.add(
                                                  //         buildItem(
                                                  //           'Scheduled',
                                                  //           Icons
                                                  //               .calendar_today_outlined,
                                                  //         ),
                                                  //       );
                                                  //       items.add(
                                                  //         buildItem(
                                                  //           'Waiting',
                                                  //           Icons
                                                  //               .hourglass_empty_outlined,
                                                  //         ),
                                                  //       );
                                                  //       items.add(
                                                  //         buildItem(
                                                  //           'Skipped',
                                                  //           Icons
                                                  //               .block_outlined,
                                                  //         ),
                                                  //       );
                                                  //     }
                                                  //     return items;
                                                  //   },
                                                  //   child: _pill(
                                                  //     _cap(job.status),
                                                  //     _statusColor(job.status),
                                                  //     trailingIcon: Icons
                                                  //         .keyboard_arrow_down,
                                                  //   ),
                                                  // ),
                                                  if (!job.isSiteVisit &&
                                                      job
                                                          .paymentStatus
                                                          .isNotEmpty &&
                                                      job.paymentStatus
                                                              .toLowerCase() !=
                                                          'unpaid' &&
                                                      job.paymentStatus
                                                              .toLowerCase() !=
                                                          'pending')
                                                    _pill(
                                                      _cap(job.paymentStatus),
                                                      _paymentColor(
                                                        job.paymentStatus,
                                                      ),
                                                      icon: Icons
                                                          .receipt_long_outlined,
                                                    ),
                                              ],
                                            ),

                                            // Row 2: Customer name
                                            if (job
                                                .customerName
                                                .isNotEmpty) ...[
                                              const SizedBox(height: 3),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.person_outline,
                                                    size: 13,
                                                    color: theme.MsecondaryText,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Flexible(
                                                    child: Text(
                                                      '${job.customerName} • #${job.id.length >= 7 ? job.id.substring(0, 7) : job.id}',
                                                      style: AppStyle
                                                          .tx14W4001111
                                                          .copyWith(
                                                            fontSize: 13,
                                                            color: theme
                                                                .MsecondaryText,
                                                          ),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ],
                                        ),
                                ),
                                if (isWide && job != null) ...[
                                  const SizedBox(width: 16),
                                  if (job.isSiteVisit) ...[
                                    ElevatedButton.icon(
                                      onPressed: () =>
                                          controller.convertSiteVisitToJobCard(
                                            context: context,
                                          ),
                                      icon: const Icon(
                                        Icons.check_circle_outline,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      label: const Text(
                                        'Convert to Job Card',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF8200DB,
                                        ),
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () => controller.deleteSiteVisit(
                                        context: context,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.isDarkMode
                                              ? const Color(
                                                  0xFF7F1D1D,
                                                ).withValues(alpha: 0.25)
                                              : const Color(0xFFFEF2F2),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: theme.isDarkMode
                                                ? const Color(
                                                    0xFF991B1B,
                                                  ).withValues(alpha: 0.6)
                                                : const Color(0xFFFCA5A5),
                                          ),
                                        ),
                                        child: Text(
                                          "Delete Site Visit",
                                          style: TextStyle(
                                            color: theme.isDarkMode
                                                ? const Color(0xFFFCA5A5)
                                                : const Color(0xFFDC2626),
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ] else ...[
                                    if (job.status.toLowerCase() !=
                                            'completed' &&
                                        job.status.toLowerCase() !=
                                            'complete' &&
                                        job.status.toLowerCase() !=
                                            'cancelled') ...[
                                      ElevatedButton.icon(
                                        key:
                                            (Get.isRegistered<
                                              InteractiveTourController
                                            >())
                                            ? InteractiveTourController
                                                  .to
                                                  .jobActionsKey
                                            : null,
                                        onPressed: () => _showJobActionsModal(
                                          context,
                                          theme,
                                          controller,
                                        ),
                                        icon: const Icon(
                                          Icons.calendar_today_outlined,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                        label: const Text('Job Actions'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFF1D4ED8,
                                          ),
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 10,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    if (AppPreferences.getRole() == 'owner')
                                      InkWell(
                                        onTap: () => controller.deleteJob(job),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.isDarkMode
                                                ? const Color(
                                                    0xFF7F1D1D,
                                                  ).withValues(alpha: 0.25)
                                                : const Color(0xFFFEF2F2),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: theme.isDarkMode
                                                  ? const Color(
                                                      0xFF991B1B,
                                                    ).withValues(alpha: 0.6)
                                                  : const Color(0xFFFCA5A5),
                                            ),
                                          ),
                                          child: Text(
                                            "Delete Job Card",
                                            style: TextStyle(
                                              color: theme.isDarkMode
                                                  ? const Color(0xFFFCA5A5)
                                                  : const Color(0xFFDC2626),
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ],
                              ],
                            ),

                            // ── 1. Buttons Row/Column (moved below the title block on mobile) ──
                            if (!isWide && job != null) ...[
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 6.0,
                                  left: 4.0,
                                  right: 4.0,
                                ),
                                child: Row(
                                  children: [
                                    if (job.isSiteVisit) ...[
                                      Expanded(
                                        child: SizedBox(
                                          height: 38,
                                          child: ElevatedButton.icon(
                                            onPressed: () => controller
                                                .convertSiteVisitToJobCard(
                                                  context: context,
                                                ),
                                            icon: const Icon(
                                              Icons.check_circle_outline,
                                              size: 15,
                                              color: Colors.white,
                                            ),
                                            label: const Text(
                                              'Convert to Job Card',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.white,
                                              ),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: const Color(
                                                0xFF8200DB,
                                              ),
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 0,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        onTap: () => controller.deleteSiteVisit(
                                          context: context,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          height: 38,
                                          alignment: Alignment.center,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 0,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.isDarkMode
                                                ? const Color(
                                                    0xFF7F1D1D,
                                                  ).withValues(alpha: 0.25)
                                                : const Color(0xFFFEF2F2),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: theme.isDarkMode
                                                  ? const Color(
                                                      0xFF991B1B,
                                                    ).withValues(alpha: 0.6)
                                                  : const Color(0xFFFCA5A5),
                                            ),
                                          ),
                                          child: Text(
                                            "Delete Site Visit",
                                            style: TextStyle(
                                              color: theme.isDarkMode
                                                  ? const Color(0xFFFCA5A5)
                                                  : const Color(0xFFDC2626),
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ] else ...[
                                      if (job.status.toLowerCase() !=
                                              'completed' &&
                                          job.status.toLowerCase() !=
                                              'complete' &&
                                          job.status.toLowerCase() !=
                                              'cancelled') ...[
                                        Expanded(
                                          child: SizedBox(
                                            height: 38,
                                            child: ElevatedButton.icon(
                                              key:
                                                  (Get.isRegistered<
                                                    InteractiveTourController
                                                  >())
                                                  ? InteractiveTourController
                                                        .to
                                                        .jobActionsKey
                                                  : null,
                                              onPressed: () =>
                                                  _showJobActionsModal(
                                                    context,
                                                    theme,
                                                    controller,
                                                  ),
                                              icon: const Icon(
                                                Icons.calendar_today_outlined,
                                                size: 14,
                                                color: Colors.white,
                                              ),
                                              label: const Text(
                                                'Job Actions',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(
                                                  0xFF1D4ED8,
                                                ),
                                                foregroundColor: Colors.white,
                                                elevation: 0,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 0,
                                                    ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (AppPreferences.getRole() == 'owner')
                                          const SizedBox(width: 8),
                                      ] else if (AppPreferences.getRole() ==
                                          'owner') ...[
                                        const Spacer(),
                                      ],
                                      if (AppPreferences.getRole() == 'owner')
                                        InkWell(
                                          onTap: () {
                                            controller.deleteJob(job);
                                          },
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: Container(
                                            height: 38,
                                            alignment: Alignment.center,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 0,
                                            ),
                                            decoration: BoxDecoration(
                                              color: theme.isDarkMode
                                                  ? const Color(
                                                      0xFF7F1D1D,
                                                    ).withValues(alpha: 0.25)
                                                  : const Color(0xFFFEF2F2),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: theme.isDarkMode
                                                    ? const Color(
                                                        0xFF991B1B,
                                                      ).withValues(alpha: 0.6)
                                                    : const Color(0xFFFCA5A5),
                                              ),
                                            ),
                                            child: Text(
                                              "Delete Job Card",
                                              style: TextStyle(
                                                color: theme.isDarkMode
                                                    ? const Color(0xFFFCA5A5)
                                                    : const Color(0xFFDC2626),
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                  ),
                ),

                // ── Body ────────────────────────────────────────────────────
                Expanded(
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      final isSiteVisit =
                          controller.jobData.value?.isSiteVisit == true;
                      return Center(
                        child: CircularProgressIndicator(
                          color: isSiteVisit
                              ? const Color(0xFF8200DB)
                              : theme.activeColor,
                        ),
                      );
                    }

                    final job = controller.jobData.value;
                    if (job == null) {
                      return const Center(child: Text('No job data found'));
                    }

                    return const DetailsTabBar();
                  }),
                ),
              ],
            ),
            bottomNavigationBar: Obx(() {
              if (!controller.hasUnsavedChanges.value) {
                return const SizedBox.shrink();
              }

              return Container(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 12,
                  bottom: 12 + MediaQuery.of(context).padding.bottom,
                ),
                decoration: BoxDecoration(
                  color: theme.McardBackground,
                  border: Border(top: BorderSide(color: theme.MstrokeColor)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: controller.isSavingChanges.value
                          ? null
                          : () {
                              if (controller.hasStatusChangeToCompleted) {
                                controller.completeJobWithProgress(
                                  context: context,
                                );
                              } else {
                                controller.saveUnsavedChanges(context: context);
                              }
                            },
                      icon: controller.isSavingChanges.value
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF92400E),
                              ),
                            )
                          : const Icon(
                              Icons.save_outlined,
                              size: 20,
                              color: Color(0xFF92400E),
                            ),
                      label: const Text(
                        'Save Changes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF92400E),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFEF3C7),
                        foregroundColor: const Color(0xFF92400E),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: Color(0xFFFCD34D)),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }

  Future<void> _confirmSkipSiteVisit(
    BuildContext context,
    ThemeConfig theme,
    JobDetailsController controller,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.McardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: theme.isDarkMode
                        ? const Color(0xFF8200DB).withValues(alpha: 0.2)
                        : const Color(0xFFF3E8FF),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFF8200DB),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Skip Site Visit?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.MprimaryText,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  icon: Icon(
                    Icons.close,
                    size: 20,
                    color: theme.MsecondaryText,
                  ),
                  tooltip: 'Close',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'This Site Visit will be marked as skipped. You can unskip it later to continue working on it.',
              style: TextStyle(
                fontSize: 14,
                color: theme.MsecondaryText,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      side: BorderSide(color: theme.MstrokeColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8200DB),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(44),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Skip Site Visit',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await controller.updateStatus('skipped');
    }
  }

  void _showJobActionsModal(
    BuildContext context,
    ThemeConfig theme,
    JobDetailsController controller,
  ) {
    final jobDetailsContext = context;
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return Obx(() {
          final status = (controller.jobData.value?.status ?? 'created')
              .toLowerCase();
          // hasQuote only means a quotation exists, not that it was sent.
          final bool isQuoteAlreadySent =
              status == 'waiting' || controller.quotationSent.value;
          final bool isQuoteSendDisabled =
              status == 'scheduled' ||
              status == 'completed' ||
              status == 'complete' ||
              status == 'cancelled' ||
              (controller.jobTasks.isEmpty &&
                  (controller.jobData.value?.effectiveTasks.isEmpty ?? true));

          return Dialog(
            backgroundColor: theme.McardBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Job Actions',
                        style: TextStyle(
                          fontSize: 18,
                          color: theme.MprimaryText,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: theme.MsecondaryText),
                        onPressed: () => Get.back(),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Schedule Job / Site Visit Option
                  Builder(
                    builder: (context) {
                      final isSiteVisit =
                          controller.jobData.value?.isSiteVisit == true;
                      final actionColor = isSiteVisit
                          ? const Color(0xFF8200DB)
                          : colorPrimary;
                      return InkWell(
                        onTap: () {
                          Get.back();
                          controller.onScheduleJobTapped(jobDetailsContext);
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: theme.MstrokeColor),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: actionColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.calendar_month_outlined,
                                  color: actionColor,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isSiteVisit
                                          ? 'Schedule Site Visit'
                                          : 'Schedule Job',
                                      style: TextStyle(
                                        color: theme.MprimaryText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      controller
                                                  .jobData
                                                  .value
                                                  ?.noDateRequired ==
                                              true
                                          ? 'Assign team members to schedule.'
                                          : 'Assign date, time and team members.',
                                      style: TextStyle(
                                        color: theme.MsecondaryText,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),

                  // Send Quotation Option
                  Container(
                    key: Get.isRegistered<InteractiveTourController>()
                        ? InteractiveTourController.to.sendQuoteActionKey
                        : null,
                    child: InkWell(
                      onTap: isQuoteSendDisabled
                          ? null
                          : () {
                              Get.back();
                              controller.sendQuotation();
                            },
                      borderRadius: BorderRadius.circular(12),
                      child: Opacity(
                        opacity: isQuoteSendDisabled ? 0.5 : 1.0,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: theme.MstrokeColor),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isQuoteSendDisabled
                                      ? Colors.grey.withValues(alpha: 0.1)
                                      : Colors.green.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.send_outlined,
                                  color: isQuoteSendDisabled
                                      ? Colors.grey
                                      : Colors.green,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isQuoteAlreadySent
                                          ? 'Resend Quotation'
                                          : 'Send Quotation',
                                      style: TextStyle(
                                        color: isQuoteSendDisabled
                                            ? theme.MsecondaryText
                                            : theme.MprimaryText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isQuoteSendDisabled
                                          ? ((controller.jobTasks.isEmpty &&
                                                  (controller.jobData.value?.effectiveTasks.isEmpty ?? true))
                                              ? 'Quotation cannot be sent with no line items added.'
                                              : 'Quotation cannot be sent in ${controller.jobData.value?.status ?? status} status.')
                                          : (isQuoteAlreadySent
                                              ? 'Resend quotation to your customer.'
                                              : 'Send quotation to your customer.'),
                                      style: TextStyle(
                                        color: theme.MsecondaryText,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }
}
