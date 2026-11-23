import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AddJobPhotosTab extends GetView<AddJobController> {
  const AddJobPhotosTab({super.key});

  Widget _buildGeneralPhotosSection(BuildContext context, ThemeConfig theme) {
    final photos = controller.generalPhotos;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.camera_alt_outlined,
                    size: 20,
                    color: theme.MprimaryText,
                  ),
                  8.width,
                  Text(
                    "General (${photos.length})",
                    style: AppStyle.tx14W4001111.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: theme.MprimaryText,
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => controller.pickPhoto('general'),
                icon: const Icon(
                  Icons.upload_outlined,
                  color: Colors.white,
                  size: 16,
                ),
                label: const Text(
                  "Upload General",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E5DE7),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          ),
          20.height,
          if (photos.isEmpty)
            _buildEmptyPlaceholder(
              theme,
              "No general photos yet",
              "Upload general photos related to this job",
            )
          else
            _buildPhotosGrid(photos, 'general'),
        ],
      ),
    );
  }

  Widget _buildBeforeAfterPhotosSection(
    BuildContext context,
    ThemeConfig theme,
  ) {
    final beforePhotos = controller.beforePhotos;
    final afterPhotos = controller.afterPhotos;
    return Column(
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blue.withOpacity(0.3), width: 2),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.camera_alt_rounded,
                        size: 20,
                        color: Colors.blue,
                      ),
                      8.width,
                      Text(
                        "Before Photos (${beforePhotos.length})",
                        style: AppStyle.tx14W4001111.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () => controller.pickPhoto('before'),
                    icon: const Icon(
                      Icons.add_a_photo_outlined,
                      color: Colors.white,
                      size: 16,
                    ),
                    label: const Text(
                      "Add Before Photo",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ],
              ),
              20.height,
              if (beforePhotos.isEmpty)
                _buildEmptyPlaceholder(
                  theme,
                  "No before photos yet",
                  "Upload photos taken before work started",
                )
              else
                _buildPhotosGrid(beforePhotos, 'before'),
            ],
          ),
        ),
        24.height,
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.green.withOpacity(0.3), width: 2),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.camera_alt_rounded,
                        size: 20,
                        color: Colors.green,
                      ),
                      8.width,
                      Text(
                        "After Photos (${afterPhotos.length})",
                        style: AppStyle.tx14W4001111.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () => controller.pickPhoto('after'),
                    icon: const Icon(
                      Icons.add_a_photo_outlined,
                      color: Colors.white,
                      size: 16,
                    ),
                    label: const Text(
                      "Add After Photo",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ],
              ),
              20.height,
              if (afterPhotos.isEmpty)
                _buildEmptyPlaceholder(
                  theme,
                  "No after photos yet",
                  "Upload photos taken after work completed",
                )
              else
                _buildPhotosGrid(afterPhotos, 'after'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyPlaceholder(
    ThemeConfig theme,
    String title,
    String subtitle,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40),
      decoration: BoxDecoration(
        color: theme.isDarkMode
            ? const Color(0xFF2C2C2E)
            : const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_outlined,
            size: 48,
            color: theme.MsecondaryText.withOpacity(0.5),
          ),
          16.height,
          Text(
            title,
            style: AppStyle.tx14W4001111.copyWith(
              color: theme.MprimaryText,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          4.height,
          Text(
            subtitle,
            style: AppStyle.tx14W4001111.copyWith(
              color: theme.MsecondaryText,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotosGrid(RxList<Map<String, dynamic>> photos, String type) {
    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: photos.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemBuilder: (ctx, index) {
        final photo = photos[index];
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildPhotoThumbnail(photo),
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: () => controller.removePhoto(index, type),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                      size: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPhotoThumbnail(Map<String, dynamic> photo) {
    final bytes = photo['bytes'];
    final path = photo['path'] as String?;
    final url = photo['url'] as String?;
    if (bytes != null) {
      return Image.memory(bytes, fit: BoxFit.cover);
    } else if (url != null && url.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (context, url) =>
            const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        errorWidget: (context, url, error) => const Icon(Icons.error),
      );
    } else if (path != null && path.isNotEmpty) {
      return Image.file(File(path), fit: BoxFit.cover);
    } else {
      return const Icon(Icons.broken_image);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(() {
            final isGeneral =
                controller.selectedPhotosTab.value == 'General Photos';
            return Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.isDarkMode
                    ? const Color(0xFF2C2C2E)
                    : const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () =>
                        controller.selectedPhotosTab.value = 'General Photos',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isGeneral
                            ? theme.McardBackground
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: isGeneral
                            ? [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        "General Photos",
                        style: AppStyle.tx14W4001111.copyWith(
                          color: isGeneral
                              ? theme.MprimaryText
                              : theme.MsecondaryText,
                          fontWeight: isGeneral
                              ? FontWeight.bold
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () =>
                        controller.selectedPhotosTab.value = 'Before & After',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: !isGeneral
                            ? theme.McardBackground
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: !isGeneral
                            ? [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        "Before & After",
                        style: AppStyle.tx14W4001111.copyWith(
                          color: !isGeneral
                              ? theme.MprimaryText
                              : theme.MsecondaryText,
                          fontWeight: !isGeneral
                              ? FontWeight.bold
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          24.height,
          Obx(() {
            final isGeneral =
                controller.selectedPhotosTab.value == 'General Photos';
            if (isGeneral) {
              return _buildGeneralPhotosSection(context, theme);
            } else {
              return _buildBeforeAfterPhotosSection(context, theme);
            }
          }),
        ],
      ),
    );
  }
}
