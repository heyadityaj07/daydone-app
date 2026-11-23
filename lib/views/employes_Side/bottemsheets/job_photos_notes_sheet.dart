import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/myjobs_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class JobPhotosNotesSheet extends StatefulWidget {
  final HomeJobModel job;
  const JobPhotosNotesSheet({super.key, required this.job});

  @override
  State<JobPhotosNotesSheet> createState() => _JobPhotosNotesSheetState();
}

class _JobPhotosNotesSheetState extends State<JobPhotosNotesSheet> {
  late final MyJobsController controller;

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<MyJobsController>()) {
      controller = Get.put(MyJobsController());
    } else {
      controller = Get.find<MyJobsController>();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final job = widget.job;

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: theme.MstrokeColor)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: primaryTheme.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.camera_alt, color: primaryTheme),
                    ),
                    const SizedBox(width: 15),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Photos & Notes",
                          style: outfitBold(
                            fontSize: 18,
                            color: theme.MprimaryText,
                          ),
                        ),
                        Text(
                          job.title,
                          style: outfitMedium(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Get.back(),
                  icon: Icon(Icons.close, color: theme.MsecondaryText),
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Internal Notes Section
                  _sectionHeader("Internal Notes", Icons.notes, theme),
                  const SizedBox(height: 12),
                  _buildNotesField(theme),
                  const SizedBox(height: 24),

                  // Before Photos
                  _photoSection(
                    title: "Before Photos",
                    type: "before",
                    color: Colors.blue,
                    theme: theme,
                  ),
                  const SizedBox(height: 24),

                  // After Photos
                  _photoSection(
                    title: "After Photos",
                    type: "after",
                    color: Colors.green,
                    theme: theme,
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          // Footer
          Container(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: 50 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: theme.MstrokeColor)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.back(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.MstrokeColor.withValues(alpha: 0.1),
                  foregroundColor: theme.MprimaryText,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: const Text("Close"),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon, ThemeConfig theme) {
    return Row(
      children: [
        Icon(icon, size: 18, color: primaryTheme),
        const SizedBox(width: 8),
        Text(title, style: outfitBold(fontSize: 16, color: theme.MprimaryText)),
      ],
    );
  }

  Widget _buildNotesField(ThemeConfig theme) {
    final noteController = controller.getNoteController(
      widget.job.id,
      widget.job.internalNotes,
    );

    return Container(
      decoration: BoxDecoration(
        color: theme.MprimaryBackground.withOpacity(0.5),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        children: [
          TextField(
            controller: noteController,
            maxLines: 4,
            style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
            decoration: InputDecoration(
              hintText: "Add employee notes here...",
              hintStyle: outfitRegular(
                fontSize: 14,
                color: theme.MsecondaryText,
              ),
              contentPadding: const EdgeInsets.all(15),
              border: InputBorder.none,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Obx(
                  () => ElevatedButton(
                    onPressed: controller.savingNotes[widget.job.id] == true
                        ? null
                        : () => controller.updateInternalNotes(
                            widget.job.id,
                            noteController.text,
                          ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryTheme,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: controller.savingNotes[widget.job.id] == true
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text("Save Notes"),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoSection({
    required String title,
    required String type,
    required Color color,
    required ThemeConfig theme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sectionHeader(title, Icons.photo_library, theme),
            Obx(() {
              final isUploading =
                  controller.uploadingPhotos["${widget.job.id}-$type"] == true;
              return isUploading
                  ? Padding(
                      padding: const EdgeInsets.only(right: 15),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: color,
                        ),
                      ),
                    )
                  : TextButton.icon(
                      onPressed: () => _showPhotoPicker(type, color),
                      icon: Icon(Icons.add_a_photo, size: 16, color: color),
                      label: Text("Add",
                          style: outfitBold(fontSize: 14, color: color)),
                    );
            }),
          ],
        ),
        const SizedBox(height: 10),
        Obx(() {
          final isUploading =
              controller.uploadingPhotos["${widget.job.id}-$type"] == true;
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('jobs')
                .doc(widget.job.id)
                .collection('${type}Photos')
                .orderBy('uploadedAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData ||
                  (snapshot.data!.docs.isEmpty && !isUploading)) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !isUploading) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: color.withOpacity(0.2),
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.image_outlined,
                        color: color.withOpacity(0.3),
                        size: 40,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "No $type photos yet",
                        style: outfitMedium(
                          fontSize: 13,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                );
              }

              final photos = snapshot.data!.docs;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: photos.length + (isUploading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (isUploading && index == 0) {
                    return _buildLoadingPhotoCard(theme);
                  }
                  final photoIndex = isUploading ? index - 1 : index;
                  final photo = photos[photoIndex].data() as Map<String, dynamic>;
                  return _buildPhotoCard(photo, type, theme);
                },
              );
            },
          );
        }),
      ],
    );
  }

  Widget _buildPhotoCard(
    Map<String, dynamic> photo,
    String type,
    ThemeConfig theme,
  ) {
    final url = photo['url'] as String;
    return GestureDetector(
      onTap: () => _showFullScreenPhoto(url, photo['fileName'] ?? 'Photo'),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              placeholder: (context, url) =>
                  Container(color: theme.MstrokeColor.withOpacity(0.2)),
              errorWidget: (context, url, error) => const Icon(Icons.error),
            ),
          ),
          Positioned(
            top: 5,
            right: 5,
            child: GestureDetector(
              onTap: () => _deletePhoto(photo, type),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingPhotoCard(ThemeConfig theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.MstrokeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor.withOpacity(0.3)),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(height: 8),
            Text(
              "Uploading...",
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  void _showPhotoPicker(String type, Color color) {
    final context = Get.context!;
    final theme = ThemeConfig(context);

    Get.bottomSheet(
      Container(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: 48 + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.MstrokeColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            24.height,
            Text(
              'Upload ${type.capitalizeFirst} Photo',
              style: outfitBold(fontSize: 20, color: theme.MprimaryText),
            ),
            8.height,
            Text(
              'Select a source for your $type photo',
              style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
            ),
            24.height,
            Row(
              children: [
                _pickerItem(Icons.camera_alt, 'Take Photo', color, () {
                  Get.back();
                  controller.uploadPhoto(widget.job.id, type, useCamera: true);
                }),
                const SizedBox(width: 16),
                _pickerItem(Icons.image, 'From Gallery', color, () {
                  Get.back();
                  controller.uploadPhoto(widget.job.id, type, useCamera: false);
                }),
              ],
            ),
            16.height,
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _pickerItem(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    final theme = ThemeConfig(Get.context!);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: theme.MstrokeColor.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.MstrokeColor.withOpacity(0.5)),
          ),
          child: Column(
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 12),
              Text(
                label,
                style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFullScreenPhoto(String url, String title) {
    Get.to(
      () => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Text(title, style: const TextStyle(color: Colors.white)),
        ),
        body: Center(
          child: InteractiveViewer(
            child: CachedNetworkImage(
              imageUrl: url,
              placeholder: (context, url) => const CircularProgressIndicator(),
              errorWidget: (context, url, error) => const Icon(Icons.error),
            ),
          ),
        ),
      ),
    );
  }

  void _deletePhoto(Map<String, dynamic> photo, String type) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text("Delete Photo?"),
        content: const Text("Are you sure you want to remove this photo?"),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      // Logic to delete from subcollection and storage if needed
      // For now, just removing the doc
      try {
        final querySnap = await FirebaseFirestore.instance
            .collection('jobs')
            .doc(widget.job.id)
            .collection('${type}Photos')
            .where('url', isEqualTo: photo['url'])
            .get();

        for (var doc in querySnap.docs) {
          await doc.reference.delete();
        }
      } catch (e) {
        debugPrint("Error deleting photo: $e");
      }
    }
  }
}
