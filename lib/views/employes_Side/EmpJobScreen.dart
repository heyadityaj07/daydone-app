import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/employees_side/empJob.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class EmpJobScreen extends GetView<EmpJobController> {
  const EmpJobScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Get.put(EmpJobController());
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- Job Title & ID / Date row ---
                    Text(
                      'Kitchen Renovation',
                      style: TextStyle(
                        color: theme.MprimaryText,
                        fontWeight: FontWeight.w500,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 4),

                    Text(
                      '#PRAS-651',
                      style: TextStyle(
                        fontWeight: FontWeight.w400,
                        color: theme.MsecondaryText,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '9 Feb 2026 - 09:00 AM',
                      style: TextStyle(
                        fontWeight: FontWeight.w400,
                        color: theme.MsecondaryText,
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // --- PHOTOS section (first occurrence) ---
                    _buildSectionTitle('PHOTOS', theme.MsecondaryText),
                    const SizedBox(height: 8),
                    _buildPhotoUploadCard(
                      onBefore: controller.uploadBeforePhotos,
                      onAfter: controller.uploadAfterPhotos,
                      buttonLabelBefore: 'Upload Before Photos',
                      buttonLabelAfter: 'Upload After Photos',
                      context: context,
                    ),
                    const SizedBox(height: 24),

                    // --- CUSTOMER INFORMATION ---
                    _buildSectionTitle(
                      'CUSTOMER INFORMATION',
                      theme.MsecondaryText,
                    ),
                    const SizedBox(height: 8),
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: theme.MsecondaryText),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _infoRow('Name', 'John Smith'),
                            const Divider(height: 16),
                            _infoRow('Phone Number', '+449895659989'),
                            const Divider(height: 16),
                            _infoRow('Address', '221 Baker Street, London'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- JOB DETAILS (description) ---
                    _buildSectionTitle('JOB DETAILS', theme.MsecondaryText),
                    const SizedBox(height: 8),
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: theme.MsecondaryText),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Install new kitchen cabinets and replace existing sink fittings.',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // --- JOB DETAILS (bullet list with checkboxes) ---
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Column(
                        children: [
                          _buildTaskCheckbox(0, 'Install cabinets', context),
                          _buildTaskCheckbox(
                            1,
                            'Replace sink fittings',
                            context,
                          ),
                          _buildTaskCheckbox(2, 'Final inspection', context),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- ASSIGNED TO (redesigned with avatars) ---
                    _buildSectionTitle('ASSIGNED TO', theme.MsecondaryText),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Column(
                        children: [
                          _buildAssignedTile(
                            'Akhil Gupta',
                            isYou: true,
                            context,
                          ),
                          _buildAssignedTile('Emily Johnson', context),
                          _buildAssignedTile('Sophia Brown', context),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- PHOTOS section (second occurrence, singular button labels) ---
                    _buildSectionTitle('PHOTOS', theme.MsecondaryText),
                    const SizedBox(height: 8),
                    _buildPhotoUploadCard(
                      onBefore: controller.uploadBeforePhotos,
                      onAfter: controller.uploadAfterPhotos,
                      buttonLabelBefore: 'Upload Before Photo',
                      buttonLabelAfter: 'Upload After Photo',
                      context: context,
                    ),
                    const SizedBox(height: 24),

                    // --- JOB NOTES ---
                    _buildSectionTitle('JOB NOTES', theme.MsecondaryText),
                    const SizedBox(height: 8),
                    Container(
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
                          Obx(
                            () => Text(
                              controller.notes.value,
                              style: TextStyle(color: theme.MsecondaryText),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: controller.addNote,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Note'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Add another or expand current observations about this job.',
                            style: TextStyle(
                              color: theme.MsecondaryText,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // --- Action Buttons ---
                    SizedBox(
                      width: double.infinity,
                      child: GestureDetector(
                        onTap: () {
                          controller.markCompleted;
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF58ACFE), Color(0xFF1E5DE7)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text(
                              "Mark as Completed",
                              style: TextStyle(
                                color: inverseText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: controller.changeStatus,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue,
                          backgroundColor: theme.isDarkMode
                              ? darkSecondaryBackground
                              : accent4,
                          side: BorderSide(
                            color: theme.isDarkMode
                                ? darkSecondaryBackground
                                : accent4,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Change Status'),
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper: section title
  Widget _buildSectionTitle(String title, Color color) {
    return Text(
      title,
      style: TextStyle(
        fontWeight: FontWeight.w400,
        fontSize: 12,
        letterSpacing: 0.5,
        color: color,
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.MstrokeColor),
                color: theme.McardBackground,
              ),
              child: Icon(
                Icons.arrow_back,
                color: theme.MprimaryText,
                size: 20,
              ),
            ),
          ),
          Text(
            'Job Deatils',
            style: outfitBold(fontSize: 20, color: theme.MprimaryText),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  // Helper: customer info row
  Widget _infoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  // Helper: photo upload card (reused for both occurrences)
  Widget _buildPhotoUploadCard({
    required VoidCallback onBefore,
    required VoidCallback onAfter,
    required String buttonLabelBefore,
    required String buttonLabelAfter,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        children: [
          Obx(() {
            if (controller.beforePhotos.isEmpty && controller.afterPhotos.isEmpty) {
              return Text(
                'No photos uploaded yet',
                style: TextStyle(color: theme.MsecondaryText),
              );
            }
            return Column(
              children: [
                if (controller.beforePhotos.isNotEmpty) ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Before Photos", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 80,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: controller.beforePhotos.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(controller.beforePhotos[index], width: 80, height: 80, fit: BoxFit.cover),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (controller.afterPhotos.isNotEmpty) ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text("After Photos", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 80,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: controller.afterPhotos.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(controller.afterPhotos[index], width: 80, height: 80, fit: BoxFit.cover),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            );
          }),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onBefore,
                  label: Text(
                    buttonLabelBefore,
                    style: TextStyle(color: primary, fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    backgroundColor: theme.isDarkMode
                        ? darkSecondaryBackground
                        : accent4,
                    side: BorderSide(
                      color: theme.isDarkMode
                          ? darkSecondaryBackground
                          : accent4,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onAfter,
                  label: Text(
                    buttonLabelAfter,
                    style: TextStyle(color: primary, fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    backgroundColor: theme.isDarkMode
                        ? darkSecondaryBackground
                        : accent4,
                    side: BorderSide(
                      color: theme.isDarkMode
                          ? darkSecondaryBackground
                          : accent4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper: task row with checkbox
  Widget _buildTaskCheckbox(int index, String title, BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(
      () => InkWell(
        onTap: () => controller.toggleTask(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              Checkbox(
                value: controller.taskStatus[index],
                onChanged: (_) => controller.toggleTask(index),
                activeColor: primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 16, color: theme.MprimaryText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper: assigned person tile with avatar and optional "You" badge
  Widget _buildAssignedTile(
    String name,
    BuildContext context, {
    bool isYou = false,
  }) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: theme.McardBackground,
            child: Text(
              name[0],
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.MprimaryText,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(name, style: const TextStyle(fontSize: 16))),
          if (isYou)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: const Text(
                'You',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.blue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
