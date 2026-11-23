import 'dart:io';

import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

class SkipJobBottomSheet extends StatefulWidget {
  final String jobId;
  final Future<void> Function(String reason, File photo) onSkip;

  const SkipJobBottomSheet({
    super.key,
    required this.jobId,
    required this.onSkip,
  });

  @override
  State<SkipJobBottomSheet> createState() => _SkipJobBottomSheetState();
}

class _SkipJobBottomSheetState extends State<SkipJobBottomSheet> {
  final TextEditingController _reasonController = TextEditingController();
  File? _selectedImage;
  bool _isSubmitting = false;

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source, imageQuality: 70);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  void _showImagePickerOptions() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: ThemeConfig(context).McardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () {
                Get.back();
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Get.back();
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: SizedBox(width: 40, child: Divider(thickness: 4)),
            ),
            const SizedBox(height: 16),
            Text(
              'Skip Job',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: theme.MprimaryText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please provide a reason and a photo to explain why this job is being skipped.',
              style: TextStyle(fontSize: 14, color: theme.MsecondaryText),
            ),
            const SizedBox(height: 24),

            // Reason field
            Text(
              'Reason',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.MprimaryText,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'e.g. Could not access the property',
                filled: true,
                fillColor: theme.MprimaryBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Photo picker
            Text(
              'Photo Proof',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.MprimaryText,
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _showImagePickerOptions,
              child: Container(
                width: double.infinity,
                height: 150,
                decoration: BoxDecoration(
                  color: theme.MprimaryBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.MstrokeColor),
                ),
                child: _selectedImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(_selectedImage!, fit: BoxFit.cover),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo,
                            size: 40,
                            color: theme.MsecondaryText,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Click to add photo',
                            style: TextStyle(color: theme.MsecondaryText),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 32),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Get.back(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Skip Job'),
                  ),
                ),
              ],
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 50),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please provide a reason',
        type: SnackType.error,
      );
      return;
    }

    if (_selectedImage == null) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please provide a photo',
        type: SnackType.error,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await widget.onSkip(reason, _selectedImage!);
      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to skip job: $e',
        type: SnackType.error,
      );
    } finally {
      setState(() => _isSubmitting = false);
    }
  }
}
