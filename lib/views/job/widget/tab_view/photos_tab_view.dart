import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class PhotoTabView extends StatelessWidget {
  PhotoTabView({super.key});

  final RxString selectedPhotoTab = 'general'.obs;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<JobDetailsController>();
    final theme = ThemeConfig(context);

    return Obx(() {
      final isSiteVisit = c.jobData.value?.isSiteVisit == true;
      final photoPrimaryColor = isSiteVisit
          ? const Color(0xFF9333EA)
          : Colors.blue;

      return Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Action & Segmented Navigation in one row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: theme.isDarkMode
                              ? Colors.white.withOpacity(0.1)
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildTabButton('General Photos', 'general', theme),
                            _buildTabButton(
                              'Before & After',
                              'beforeAfter',
                              theme,
                            ),
                          ],
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => c.bulkDownloadPhotos(),
                      icon: const Icon(Icons.download_rounded, size: 16),
                      label: const Text(
                        'Download',
                        style: TextStyle(fontSize: 12),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.McardBackground,
                        foregroundColor: theme.MprimaryText,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: theme.MstrokeColor),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
                10.height,

                if (selectedPhotoTab.value == 'general') ...[
                  // ─── General Photos ──────────────────────────
                  _PhotoSection(
                    c: c,
                    theme: theme,
                    photoType: 'general',
                    label: 'General',
                    primaryColor: photoPrimaryColor,
                    borderColor: photoPrimaryColor.withValues(
                      alpha: theme.isDarkMode ? 0.4 : 0.3,
                    ),
                    bgColor: photoPrimaryColor.withValues(
                      alpha: theme.isDarkMode ? 0.15 : 0.05,
                    ),
                    photos: c.generalPhotos,
                  ),
                ] else ...[
                  // ─── Before Photos ───────────────────────────
                  _PhotoSection(
                    c: c,
                    theme: theme,
                    photoType: 'before',
                    label: 'Before Photos',
                    primaryColor: photoPrimaryColor,
                    borderColor: photoPrimaryColor.withValues(
                      alpha: theme.isDarkMode ? 0.4 : 0.3,
                    ),
                    bgColor: photoPrimaryColor.withValues(
                      alpha: theme.isDarkMode ? 0.15 : 0.05,
                    ),
                    photos: c.beforePhotos,
                  ),
                  24.height,

                  // ─── After Photos ────────────────────────────
                  _PhotoSection(
                    c: c,
                    theme: theme,
                    photoType: 'after',
                    label: 'After Photos',
                    primaryColor: Colors.green,
                    borderColor: Colors.green.withValues(
                      alpha: theme.isDarkMode ? 0.4 : 0.3,
                    ),
                    bgColor: Colors.green.withValues(
                      alpha: theme.isDarkMode ? 0.15 : 0.05,
                    ),
                    photos: c.afterPhotos,
                  ),
                ],
                80.height,
              ],
            ),
          ),

          // ─── Center Overlay Upload / Download indicator ────────────────────────
          if (c.isOperationInProgress.value)
            Container(
              color: Colors.black.withOpacity(0.2),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 30,
                  ),
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  decoration: BoxDecoration(
                    color: theme.McardBackground,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(
                        color: photoPrimaryColor,
                        strokeWidth: 3,
                      ),
                      16.height,
                      Text(
                        c.operationMessage.value,
                        style: outfitMedium(
                          fontSize: 15,
                          color: theme.MprimaryText,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      4.height,
                      Text(
                        'Please wait while we process your request',
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }

  Widget _buildTabButton(String title, String tabValue, ThemeConfig theme) {
    final isSelected = selectedPhotoTab.value == tabValue;
    return GestureDetector(
      onTap: () => selectedPhotoTab.value = tabValue,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? theme.McardBackground : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          title,
          style: outfitMedium(
            fontSize: 13,
            color: isSelected ? theme.MprimaryText : theme.MsecondaryText,
          ),
        ),
      ),
    );
  }
}

class _PhotoSection extends StatelessWidget {
  final JobDetailsController c;
  final ThemeConfig theme;
  final String photoType;
  final String label;
  final Color primaryColor;
  final Color borderColor;
  final Color bgColor;
  final RxList<Map<String, dynamic>> photos;

  const _PhotoSection({
    required this.c,
    required this.theme,
    required this.photoType,
    required this.label,
    required this.primaryColor,
    required this.borderColor,
    required this.bgColor,
    required this.photos,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.camera_alt_rounded, size: 18, color: primaryColor),
              8.width,
              Expanded(
                child: Obx(
                  () => Text(
                    '$label (${photos.length})',
                    style: outfitBold(fontSize: 15, color: theme.MprimaryText),
                  ),
                ),
              ),
            ],
          ),
          if (!c.isJobLocked) ...[
            8.height,
            ElevatedButton.icon(
              onPressed: () => _showPicker(context),
              icon: const Icon(Icons.add_a_photo_outlined, size: 15),
              label: Text(
                'Add $photoType Photo',
                style: outfitMedium(fontSize: 12, color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 8),
                minimumSize: const Size(double.infinity, 38),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
          10.height,

          // Photo grid
          Obx(() {
            if (photos.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      Icon(
                        Icons.image_outlined,
                        size: 48,
                        color: primaryColor.withOpacity(0.3),
                      ),
                      12.height,
                      Text(
                        'No $photoType photos yet',
                        style: outfitMedium(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      4.height,
                      Text(
                        photoType == 'before'
                            ? 'Upload photos taken before work started'
                            : photoType == 'general'
                            ? 'Upload general photos related to this job'
                            : 'Upload photos taken after work completed',
                        style: outfitRegular(
                          fontSize: 11,
                          color: theme.MsecondaryText,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            return GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: photos.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1,
              ),
              itemBuilder: (ctx, i) {
                final photo = photos[i];
                return _PhotoCard(
                  photo: photo,
                  primaryColor: primaryColor,
                  onTap: () => _showPhotoViewer(context, photo),
                  onDelete: c.isJobFullyPaidAndCompleted
                      ? null
                      : () => c.deletePhoto(photo, photoType),
                  c: c,
                  theme: theme,
                );
              },
            );
          }),
        ],
      ),
    );
  }

  void _showPicker(BuildContext context) {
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
              'Upload $photoType Photo',
              style: outfitBold(fontSize: 20, color: theme.MprimaryText),
            ),
            8.height,
            Text(
              'Select a source to upload your photo',
              style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
            ),
            24.height,
            Row(
              children: [
                _pickerItem(
                  context,
                  Icons.camera_alt_rounded,
                  'Take Photo',
                  () {
                    Get.back();
                    c.uploadPhoto(photoType, useCamera: true);
                  },
                ),
                16.width,
                _pickerItem(context, Icons.image_rounded, 'From Gallery', () {
                  Get.back();
                  c.uploadPhoto(photoType, useCamera: false);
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
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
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
              Icon(icon, size: 32, color: primaryColor),
              12.height,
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

  void _showPhotoViewer(BuildContext context, Map<String, dynamic> photo) {
    final url = photo['url'] as String? ?? '';
    final fileName = photo['fileName'] as String? ?? 'Photo';
    final uploadedBy = photo['uploadedByName'] ?? 'System';
    final uploadedAt = photo['uploadedAt'];
    String dateStr = '';
    if (uploadedAt is Timestamp) {
      dateStr = DateFormat('MMM dd, yyyy HH:mm').format(uploadedAt.toDate());
    }

    showDialog(
      context: context,
      useSafeArea: false,
      builder: (_) => Scaffold(
        backgroundColor: Colors.black.withOpacity(0.95),
        body: Stack(
          children: [
            // Top Bar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10, right: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.download_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                        onPressed: () => c.downloadFile(url, fileName),
                      ),
                      10.width,
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                        onPressed: () => Get.back(),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Image
            Center(
              child: Hero(
                tag: url,
                child: InteractiveViewer(
                  child: CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.contain,
                    placeholder: (_, __) =>
                        const CircularProgressIndicator(color: Colors.white),
                    errorWidget: (_, __, ___) => const Icon(
                      Icons.broken_image,
                      color: Colors.white,
                      size: 50,
                    ),
                  ),
                ),
              ),
            ),

            // Info Bottom
            Positioned(
              bottom: MediaQuery.of(context).padding.bottom + 20,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      fileName,
                      style: outfitBold(fontSize: 16, color: Colors.white),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    4.height,
                    Text(
                      'Uploaded by $uploadedBy on $dateStr',
                      style: outfitRegular(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.8),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  final Map<String, dynamic> photo;
  final Color primaryColor;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final JobDetailsController c;
  final ThemeConfig theme;

  const _PhotoCard({
    required this.photo,
    required this.primaryColor,
    required this.onTap,
    required this.onDelete,
    required this.c,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final url = photo['url'] as String? ?? '';
    final filename = photo['fileName'] as String? ?? 'image.jpg';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: primaryColor.withOpacity(0.3), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(10),
                    ),
                    child: Hero(
                      tag: url,
                      child: CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          color: Colors.grey.shade100,
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: primaryColor,
                              ),
                            ),
                          ),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          color: Colors.grey.shade100,
                          child: const Icon(Icons.broken_image),
                        ),
                      ),
                    ),
                  ),
                  // Bottom Gradient label
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withOpacity(0.6),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: Text(
                        filename,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Actions Row
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(10),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _circleAction(
                    Icons.visibility_outlined,
                    theme.MsecondaryText,
                    onTap,
                  ),
                  Row(
                    children: [
                      _circleAction(Icons.download_rounded, primaryColor, () {
                        c.downloadFile(url, filename);
                      }),
                      8.width,
                      _circleAction(
                        Icons.delete_outline_rounded,
                        Colors.red,
                        onDelete,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleAction(IconData icon, Color color, VoidCallback? action) {
    if (action == null) return const SizedBox.shrink();
    return GestureDetector(
      onTap: action,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }
}

// Extension for capitalizing first letter
extension StringExtension on String {
  String get capitalizeFirst =>
      isEmpty ? '' : '${this[0].toUpperCase()}${substring(1)}';
}
