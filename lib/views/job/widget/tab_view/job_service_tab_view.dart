import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/controller/owner/settings/settings_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class JobServiceTabView extends StatefulWidget {
  const JobServiceTabView({super.key});

  @override
  State<JobServiceTabView> createState() => _JobServiceTabViewState();
}

class _JobServiceTabViewState extends State<JobServiceTabView> {
  final JobDetailsController controller = Get.find<JobDetailsController>();
  final SettingsController settingsController = Get.put(SettingsController());

  late TextEditingController _descCtrl;
  final FocusNode _descFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final job = controller.jobData.value;
    _descCtrl = TextEditingController(text: job?.description ?? '');

    ever(controller.jobData, (HomeJobModel? job) {
      if (job != null) {
        if (!_descFocus.hasFocus &&
            _descCtrl.text != job.description &&
            !controller.hasUnsavedChanges.value) {
          _descCtrl.text = job.description;
        }
      }
    });
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _descFocus.dispose();
    super.dispose();
  }

  void _toggleShowDescription(HomeJobModel job) {
    controller.updateJobFields({
      'showDescriptionToEmployees': !(job.showDescriptionToEmployees),
    });
  }

  void _toggleIncludeTerms(HomeJobModel job) {
    controller.updateJobFields({'includeTerms': !(job.includeTerms)});
  }

  void _updateTermsVersion(String versionId) {
    controller.updateJobFields({'termsVersionId': versionId});
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Unknown';
    DateTime? d;
    if (value is DateTime) {
      d = value;
    } else if (value.runtimeType.toString() == 'Timestamp') {
      try {
        d = (value as dynamic).toDate();
      } catch (_) {}
    } else if (value is int) {
      d = DateTime.fromMillisecondsSinceEpoch(value);
    }
    if (d != null) {
      final months = [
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
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    }
    return 'Unknown';
  }

  Widget _buildSectionCard({
    required ThemeConfig theme,
    required String title,
    IconData? icon,
    required Widget child,
    Widget? headerSuffix,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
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
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 22, color: theme.MprimaryText),
                      12.width,
                    ],
                    Expanded(
                      child: Text(
                        title,
                        style: AppStyle.tx14W4001111.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                          color: theme.MprimaryText,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              if (headerSuffix != null) headerSuffix,
            ],
          ),
          16.height,
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Obx(() {
      final job = controller.jobData.value;
      if (job == null) {
        return const Center(child: CircularProgressIndicator());
      }

      final bool isLocked =
          job.status.toLowerCase() == 'completed' ||
          job.status.toLowerCase() == 'cancelled';

      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _buildSectionCard(
              theme: theme,
              title: "Job Description",
              icon: Icons.assignment_outlined,
              headerSuffix: Row(
                children: [
                  Text(
                    job.showDescriptionToEmployees
                        ? 'Visible to Team'
                        : 'Hidden from Team',
                    style: AppStyle.tx14W4001111.copyWith(
                      fontSize: 12,
                      color: theme.MsecondaryText,
                    ),
                  ),
                  8.width,
                  Switch(
                    value: job.showDescriptionToEmployees,
                    onChanged: isLocked
                        ? null
                        : (_) => _toggleShowDescription(job),
                    activeThumbColor: primary,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _descCtrl,
                    focusNode: _descFocus,
                    maxLines: 8,
                    enabled: !isLocked,
                    style: TextStyle(color: theme.MprimaryText, fontSize: 14),
                    onChanged: (val) {
                      controller.markUnsavedChange('description', val);
                    },
                    decoration: InputDecoration(
                      hintText:
                          "Describe the job details, requirements, and general instructions...",
                      hintStyle: TextStyle(
                        color: theme.MsecondaryText,
                        fontSize: 14,
                      ),
                      filled: true,
                      fillColor: isLocked
                          ? theme.MprimaryBackground
                          : theme.McardBackground,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: theme.MstrokeColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: theme.MstrokeColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  8.height,
                  Text(
                    "This description is visible on the job card and acts as the main reference for the work to be done.",
                    style: TextStyle(color: theme.MsecondaryText, fontSize: 11),
                  ),
                ],
              ),
            ),
            if (settingsController.termsEnabled.value) ...[
              24.height,
              _buildTermsAndConditionsCard(theme, job, isLocked),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildTermsAndConditionsCard(
    ThemeConfig theme,
    HomeJobModel job,
    bool isLocked,
  ) {
    return _buildSectionCard(
      theme: theme,
      title: "Terms & Conditions",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.description_outlined,
                  color: primary,
                  size: 20,
                ),
              ),
              12.width,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Include Terms & Conditions",
                      style: AppStyle.tx14W4001111.copyWith(
                        color: theme.MprimaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      "Attach terms to documents for this job",
                      style: AppStyle.tx14W4001111.copyWith(
                        color: theme.MsecondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: job.includeTerms,
                onChanged: isLocked ? null : (_) => _toggleIncludeTerms(job),
                activeThumbColor: primary,
              ),
            ],
          ),
          if (job.includeTerms) ...[
            20.height,
            Text(
              "Version",
              style: AppStyle.tx14W4001111.copyWith(
                color: theme.MsecondaryText,
                fontSize: 12,
              ),
            ),
            8.height,
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: theme.isDarkMode
                    ? const Color(0xFF2C2C2E)
                    : const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: DropdownButtonHideUnderline(
                child: () {
                  final currentId =
                      settingsController.termsCurrentVersionId.value;
                  final versions = List<Map<String, dynamic>>.from(
                    settingsController.termsVersions,
                  );
                  versions.sort((a, b) {
                    int getTime(dynamic value) {
                      if (value == null) return 0;
                      if (value is DateTime)
                        return value.millisecondsSinceEpoch;
                      if (value.runtimeType.toString() == 'Timestamp') {
                        try {
                          return (value as dynamic).millisecondsSinceEpoch;
                        } catch (_) {
                          return 0;
                        }
                      }
                      if (value is int) return value;
                      return 0;
                    }

                    return getTime(
                      b['createdAt'],
                    ).compareTo(getTime(a['createdAt']));
                  });

                  List<DropdownMenuItem<String>> menuItems = [];
                  List<Widget> builders = [];

                  menuItems.add(
                    DropdownMenuItem<String>(
                      value: 'header_select',
                      enabled: false,
                      child: Text(
                        "Select a version",
                        style: AppStyle.tx14W4001111.copyWith(
                          color: theme.MprimaryText,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                  builders.add(const SizedBox.shrink());

                  final currentVersion = versions.firstWhereOrNull(
                    (v) => v['id'] == currentId,
                  );
                  if (currentVersion != null) {
                    menuItems.add(
                      DropdownMenuItem<String>(
                        value: 'header_current',
                        enabled: false,
                        child: Text(
                          "Current Version",
                          style: AppStyle.tx14W4001111.copyWith(
                            color: theme.MsecondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                    builders.add(const SizedBox.shrink());

                    final vIndex =
                        settingsController.termsVersions.indexWhere(
                          (v) => v['id'] == currentId,
                        ) +
                        1;
                    final dateStr = currentVersion['createdAt'] != null
                        ? _formatDate(currentVersion['createdAt'])
                        : 'Unknown';
                    final nameStr =
                        currentVersion['createdByName'] ?? 'Unknown';
                    final isSelected =
                        job.termsVersionId == currentId ||
                        (job.termsVersionId == null &&
                            settingsController.termsCurrentVersionId.value ==
                                currentId);
                    final titleStr = "Version $vIndex — $nameStr — $dateStr";

                    menuItems.add(
                      DropdownMenuItem<String>(
                        value: currentId.toString(),
                        child: Row(
                          children: [
                            if (isSelected)
                              const Icon(Icons.check, size: 16, color: primary)
                            else
                              16.width,
                            8.width,
                            Expanded(
                              child: Text(
                                titleStr,
                                style: AppStyle.tx14W4001111.copyWith(
                                  color: theme.MprimaryText,
                                  fontSize: 14,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                    builders.add(
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          titleStr,
                          style: AppStyle.tx14W4001111.copyWith(
                            color: theme.MprimaryText,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    );
                  }

                  final olderVersions = versions
                      .where((v) => v['id'] != currentId)
                      .toList();
                  if (olderVersions.isNotEmpty) {
                    menuItems.add(
                      DropdownMenuItem<String>(
                        value: 'header_older',
                        enabled: false,
                        child: Text(
                          "Older Versions",
                          style: AppStyle.tx14W4001111.copyWith(
                            color: theme.MsecondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                    builders.add(const SizedBox.shrink());

                    for (var v in olderVersions) {
                      final vIndex =
                          settingsController.termsVersions.indexWhere(
                            (ov) => ov['id'] == v['id'],
                          ) +
                          1;
                      final dateStr = v['createdAt'] != null
                          ? _formatDate(v['createdAt'])
                          : 'Unknown';
                      final nameStr = v['createdByName'] ?? 'Unknown';
                      final isSelected = job.termsVersionId == v['id'];
                      final titleStr = "Version $vIndex — $nameStr — $dateStr";

                      menuItems.add(
                        DropdownMenuItem<String>(
                          value: v['id'].toString(),
                          child: Row(
                            children: [
                              if (isSelected)
                                const Icon(
                                  Icons.check,
                                  size: 16,
                                  color: primary,
                                )
                              else
                                16.width,
                              8.width,
                              Expanded(
                                child: Text(
                                  titleStr,
                                  style: AppStyle.tx14W4001111.copyWith(
                                    color: theme.MprimaryText,
                                    fontSize: 14,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                      builders.add(
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            titleStr,
                            style: AppStyle.tx14W4001111.copyWith(
                              color: theme.MprimaryText,
                              fontSize: 14,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      );
                    }
                  }

                  return DropdownButton<String>(
                    isExpanded: true,
                    value:
                        job.termsVersionId ??
                        settingsController.termsCurrentVersionId.value,
                    dropdownColor: theme.McardBackground,
                    items: menuItems,
                    selectedItemBuilder: (BuildContext context) => builders,
                    onChanged: isLocked
                        ? null
                        : (val) {
                            if (val != null &&
                                val != 'header_select' &&
                                val != 'header_current' &&
                                val != 'header_older') {
                              _updateTermsVersion(val);
                            }
                          },
                  );
                }(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
