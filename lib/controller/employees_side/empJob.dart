import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/views/employes_Side/bottemsheets/jobComplateBottemsheet.dart';
import 'package:day_done/views/employes_Side/bottemsheets/skip_job_bottom_sheet.dart';
import 'package:day_done/views/employes_Side/bottemsheets/upload_photos.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

class EmpJobController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  // Reactive state
  final jobId = ''.obs;
  final notes = 'No notes added yet.'.obs;
  final beforePhotos = <String>[].obs;
  final afterPhotos = <String>[].obs;
  final isLoading = false.obs;

  // Task checkboxes (for job details bullet list)
  final taskStatus = [false, false, false].obs;

  @override
  void onInit() {
    super.onInit();
    if (jobId.value.isEmpty) {
      jobId.value = 'dummy_job_id';
    }
    _loadJobPhotos();
  }

  void _loadJobPhotos() async {
    if (jobId.value.isEmpty) return;
    try {
      final doc = await _db.collection('jobs').doc(jobId.value).get();
      if (doc.exists) {
        final data = doc.data();
        if (data != null) {
          beforePhotos.assignAll(List<String>.from(data['beforePhotos'] ?? []));
          afterPhotos.assignAll(List<String>.from(data['afterPhotos'] ?? []));
        }
      }
    } catch (e) {
      debugPrint("Error loading job photos: $e");
    }
  }

  void toggleTask(int index) => taskStatus[index] = !taskStatus[index];

  // Pick and Upload Image
  Future<void> pickAndUploadImage(ImageSource source, String type) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 70, // Compress to save bandwidth
      );

      if (image == null) return;

      isLoading.value = true;
      File file = File(image.path);

      // Upload to Firebase Storage
      String fileName = "${DateTime.now().millisecondsSinceEpoch}.jpg";
      String path = "jobs/${jobId.value}/$type/$fileName";

      TaskSnapshot uploadTask = await _storage.ref().child(path).putFile(file);
      String downloadUrl = await uploadTask.ref.getDownloadURL();

      // Update Firestore
      String field = type == 'before' ? 'beforePhotos' : 'afterPhotos';
      await _db.collection('jobs').doc(jobId.value).set({
        field: FieldValue.arrayUnion([downloadUrl]),
      }, SetOptions(merge: true));

      // Update local state
      if (type == 'before') {
        beforePhotos.add(downloadUrl);
      } else {
        afterPhotos.add(downloadUrl);
      }

      AppSnackbar().show(
        title: 'Success',
        message: 'Photo uploaded successfully',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Upload Error',
        message: e.toString(),
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Show bottom sheet with appropriate title
  void showUploadOptions(String uploadType) {
    Get.bottomSheet(
      UploadOptionsBottomSheet(uploadType: uploadType),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    );
  }

  // Show completion confirmation bottom sheet
  void showCompletionConfirmation() {
    Get.bottomSheet(
      const CompletionConfirmationBottomSheet(),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    );
  }

  void uploadBeforePhotos() => showUploadOptions('before');
  void uploadAfterPhotos() => showUploadOptions('after');

  void addNote() => _showMessage('Add Note tapped');
  void changeStatus() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Get.theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Change Status',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            _statusOption('In Progress', 'in progress', Colors.orange),
            _statusOption('Skipped', 'skipped', Colors.red),
            _statusOption('Waiting', 'waiting', Colors.purple),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _statusOption(String label, String status, Color color) {
    return ListTile(
      leading: Icon(Icons.circle, color: color, size: 16),
      title: Text(label),
      onTap: () {
        Get.back();
        if (status == 'skipped') {
          showSkipPrompt();
        } else {
          updateJobStatus(status);
        }
      },
    );
  }

  void showSkipPrompt() {
    Get.bottomSheet(
      SkipJobBottomSheet(
        jobId: jobId.value,
        onSkip: (reason, photo) => skipJob(reason, photo),
      ),
      isScrollControlled: true,
    );
  }

  Future<void> updateJobStatus(String status) async {
    if (jobId.value.isEmpty) return;
    try {
      isLoading.value = true;
      await _db.collection('jobs').doc(jobId.value).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      AppSnackbar().show(
        title: 'Success',
        message: 'Status updated to $status',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update status: $e',
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> skipJob(String reason, File photo) async {
    if (jobId.value.isEmpty) return;
    try {
      isLoading.value = true;

      // 1. Upload photo
      String fileName = "skipped_${DateTime.now().millisecondsSinceEpoch}.jpg";
      String path = "jobs/${jobId.value}/skipped/$fileName";
      TaskSnapshot uploadTask = await _storage.ref().child(path).putFile(photo);
      String downloadUrl = await uploadTask.ref.getDownloadURL();

      // 2. Update Firestore
      await _db.collection('jobs').doc(jobId.value).update({
        'status': 'skipped',
        'skippedReason': reason,
        'skippedPhotoUrl': downloadUrl,
        'skippedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      AppSnackbar().show(
        title: 'Success',
        message: 'Job skipped successfully',
        type: SnackType.success,
      );
    } catch (e) {
      rethrow; // Rethrow to let bottom sheet handle it
    } finally {
      isLoading.value = false;
    }
  }

  void markCompleted() => showCompletionConfirmation();

  void _showMessage(String msg) {
    AppSnackbar().show(
      title: 'Action',
      message: msg,
      position: SnackPosition.BOTTOM,
      type: SnackType.info,
    );
  }
}
