import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/controller/owner/settings/settings_controller.dart';

class AddJobServiceTab extends GetView<AddJobController> {
  const AddJobServiceTab({super.key});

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
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    }
    return 'Unknown';
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final SettingsController settingsController = Get.put(SettingsController());

    // Initialize defaults if not set
    if (settingsController.termsDefaultEnabled.value && controller.termsVersionId.value == null) {
      Future.microtask(() {
        controller.includeTerms.value = true;
        controller.termsVersionId.value = settingsController.termsCurrentVersionId.value;
      });
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Service Description Card ──────────────────────────────────
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.McardBackground,
              borderRadius: BorderRadius.circular(12),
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
                          Icon(
                            Icons.assignment_outlined,
                            size: 20,
                            color: theme.MprimaryText,
                          ),
                          8.width,
                          Expanded(
                            child: Text(
                              "Job Description",
                              style: AppStyle.tx14W4001111.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: theme.MprimaryText,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    16.width,
                    Row(
                      children: [
                        Text(
                          "Visible to Team",
                          style: AppStyle.tx14W4001111.copyWith(
                            color: theme.MsecondaryText,
                            fontSize: 12,
                          ),
                        ),
                        8.width,
                        Obx(
                          () => Switch(
                            value: controller.visibleToTeam.value,
                            onChanged: (val) {
                              controller.visibleToTeam.value = val;
                            },
                            activeThumbColor: primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                16.height,
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: theme.isDarkMode
                        ? const Color(0xFF2C2C2E)
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  child: TextFormField(
                    controller: controller.descriptionController,
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MprimaryText,
                      fontSize: 14,
                    ),
                    maxLines: 5,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.all(12),
                      border: InputBorder.none,
                      hintText:
                          "Describe the job details, requirements, and general instructions...",
                      hintStyle: AppStyle.tx14W4001111.copyWith(
                        color: theme.MsecondaryText,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                8.height,
                Text(
                  "This description is visible on the job card and acts as the main reference for the work to be done.",
                  style: AppStyle.tx14W4001111.copyWith(
                    color: theme.MsecondaryText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Obx(() {
            if (!settingsController.termsEnabled.value) return const SizedBox.shrink();
            
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Terms & Conditions",
                    style: AppStyle.tx14W4001111.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: theme.MprimaryText,
                    ),
                  ),
                  16.height,
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.description_outlined, color: primary, size: 20),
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
                        value: controller.includeTerms.value,
                        onChanged: (val) {
                          controller.includeTerms.value = val;
                          if (val && controller.termsVersionId.value == null) {
                            controller.termsVersionId.value = settingsController.termsCurrentVersionId.value;
                          }
                        },
                        activeThumbColor: primary,
                      ),
                    ],
                  ),
                  if (controller.includeTerms.value) ...[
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
                        color: theme.isDarkMode ? const Color(0xFF2C2C2E) : const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: () {
                          final currentId = settingsController.termsCurrentVersionId.value;
                          final versions = List<Map<String, dynamic>>.from(settingsController.termsVersions);
                          versions.sort((a, b) {
                            int getTime(dynamic value) {
                              if (value == null) return 0;
                              if (value is DateTime) return value.millisecondsSinceEpoch;
                              if (value.runtimeType.toString() == 'Timestamp') {
                                try { return (value as dynamic).millisecondsSinceEpoch; } catch (_) { return 0; }
                              }
                              if (value is int) return value;
                              return 0;
                            }
                            return getTime(b['createdAt']).compareTo(getTime(a['createdAt']));
                          });

                          List<DropdownMenuItem<String>> menuItems = [];
                          List<Widget> builders = [];

                          menuItems.add(
                            DropdownMenuItem<String>(
                              value: 'header_select',
                              enabled: false,
                              child: Text("Select a version", style: AppStyle.tx14W4001111.copyWith(color: theme.MprimaryText, fontWeight: FontWeight.bold)),
                            ),
                          );
                          builders.add(const SizedBox.shrink());

                          final currentVersion = versions.firstWhereOrNull((v) => v['id'] == currentId);
                          if (currentVersion != null) {
                            menuItems.add(
                              DropdownMenuItem<String>(
                                value: 'header_current',
                                enabled: false,
                                child: Text("Current Version", style: AppStyle.tx14W4001111.copyWith(color: theme.MsecondaryText, fontSize: 12)),
                              ),
                            );
                            builders.add(const SizedBox.shrink());
                            
                            final vIndex = settingsController.termsVersions.indexWhere((v) => v['id'] == currentId) + 1;
                            final dateStr = currentVersion['createdAt'] != null ? _formatDate(currentVersion['createdAt']) : 'Unknown';
                            final nameStr = currentVersion['createdByName'] ?? 'Unknown';
                            final isSelected = controller.termsVersionId.value == currentId || (controller.termsVersionId.value == null && settingsController.termsCurrentVersionId.value == currentId);
                            final titleStr = "Version $vIndex — $nameStr — $dateStr";
                            
                            menuItems.add(
                              DropdownMenuItem<String>(
                                value: currentId.toString(),
                                child: Row(
                                  children: [
                                    if (isSelected) const Icon(Icons.check, size: 16, color: primary) else 16.width,
                                    8.width,
                                    Expanded(
                                      child: Text(
                                        titleStr, 
                                        style: AppStyle.tx14W4001111.copyWith(color: theme.MprimaryText, fontSize: 14),
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                            builders.add(Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                titleStr, 
                                style: AppStyle.tx14W4001111.copyWith(color: theme.MprimaryText, fontSize: 14),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ));
                          }

                          final olderVersions = versions.where((v) => v['id'] != currentId).toList();
                          if (olderVersions.isNotEmpty) {
                            menuItems.add(
                              DropdownMenuItem<String>(
                                value: 'header_older',
                                enabled: false,
                                child: Text("Older Versions", style: AppStyle.tx14W4001111.copyWith(color: theme.MsecondaryText, fontSize: 12)),
                              ),
                            );
                            builders.add(const SizedBox.shrink());

                            for (var v in olderVersions) {
                              final vIndex = settingsController.termsVersions.indexWhere((ov) => ov['id'] == v['id']) + 1;
                              final dateStr = v['createdAt'] != null ? _formatDate(v['createdAt']) : 'Unknown';
                              final nameStr = v['createdByName'] ?? 'Unknown';
                              final isSelected = controller.termsVersionId.value == v['id'];
                              final titleStr = "Version $vIndex — $nameStr — $dateStr";
                              
                              menuItems.add(
                                DropdownMenuItem<String>(
                                  value: v['id'].toString(),
                                  child: Row(
                                    children: [
                                      if (isSelected) const Icon(Icons.check, size: 16, color: primary) else 16.width,
                                      8.width,
                                      Expanded(
                                        child: Text(
                                          titleStr, 
                                          style: AppStyle.tx14W4001111.copyWith(color: theme.MprimaryText, fontSize: 14),
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                              builders.add(Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  titleStr, 
                                  style: AppStyle.tx14W4001111.copyWith(color: theme.MprimaryText, fontSize: 14),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ));
                            }
                          }

                          return DropdownButton<String>(
                            isExpanded: true,
                            value: controller.termsVersionId.value ?? settingsController.termsCurrentVersionId.value,
                            dropdownColor: theme.McardBackground,
                            items: menuItems,
                            selectedItemBuilder: (BuildContext context) => builders,
                            onChanged: (val) {
                              if (val != null && val != 'header_select' && val != 'header_current' && val != 'header_older') {
                                controller.termsVersionId.value = val;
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
          }),
        ],
      ),
    );
  }
}
