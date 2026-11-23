// -------------------- Bottom Sheet Widget --------------------
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/employees_side/empJob.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

class UploadOptionsBottomSheet extends StatelessWidget {
  final String uploadType; // 'before' or 'after'

  const UploadOptionsBottomSheet({super.key, required this.uploadType});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.find<EmpJobController>();

    String displayTitle = uploadType == 'before'
        ? 'Upload Before Photo'
        : 'Upload After Photo';

    return Container(
      color: theme.McardBackground,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header (dynamic title)
          Text(
            displayTitle,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.MprimaryText,
            ),
          ),
          const SizedBox(height: 8),

          Text(
            'Add photos to document job progress, site condition, or completed work.',
            style: TextStyle(color: theme.MsecondaryText),
          ),

          const SizedBox(height: 24),

          // Upload Options title
          Text(
            'Upload Options',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: theme.MprimaryText,
            ),
          ),
          const SizedBox(height: 16),

          // Camera option
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildOptionTile(
                  context: context,
                  icon: Icons.camera_alt,
                  label: 'Capture a photo using your camera',
                  onTap: () {
                    Get.back(); // Close bottom sheet
                    controller.pickAndUploadImage(
                      ImageSource.camera,
                      uploadType,
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),

              // Gallery option
              Expanded(
                child: _buildOptionTile(
                  context: context,
                  icon: Icons.photo_library,
                  label: 'Upload an existing photo from your device',
                  onTap: () {
                    Get.back();
                    controller.pickAndUploadImage(
                      ImageSource.gallery,
                      uploadType,
                    );
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Supported formats & size
          Align(
            alignment: Alignment.center,
            child: Text(
              'Supported formats: JPG, PNG\nMaximum size: 10 MB per photo',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ),
          const SizedBox(height: 24),

          // Upload Photo button (Optional: could be used to trigger default action or just as a label)
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: () {
                Get.back();
                controller.pickAndUploadImage(ImageSource.gallery, uploadType);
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
                    "Upload Photo",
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

          // Cancel button
          SizedBox(
            width: double.infinity,
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: theme.isDarkMode ? darkSecondaryBackground : accent4,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextButton(
                onPressed: () => Get.back(),
                style: TextButton.styleFrom(
                  foregroundColor: theme.MsecondaryText,
                ),
                child: const Text('Cancel'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Column(
          children: [
            Container(
              height: 78,
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.McardBackground,
                border: Border.all(color: theme.MstrokeColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: theme.MsecondaryText, size: 24),
            ),
            const SizedBox(height: 16),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: theme.MsecondaryText),
            ),
          ],
        ),
      ),
    );
  }
}
