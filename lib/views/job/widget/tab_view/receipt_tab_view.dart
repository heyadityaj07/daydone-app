import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class ReceiptTabView extends StatelessWidget {
  const ReceiptTabView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<JobDetailsController>();
    final theme = ThemeConfig(context);

    return Obx(() {
      final receipts = c.receipts;

      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.receipt_long_rounded,
                      color: theme.MprimaryText,
                      size: 22,
                    ),
                    8.width,
                    Text(
                      'Upload Receipts (${receipts.length})',
                      style: outfitBold(
                        fontSize: 18,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: c.isJobFullyPaidAndCompleted
                      ? null
                      : () => _showUploadPicker(context),
                  icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                  label: Text(
                    'Upload Receipt',
                    style: outfitTextStyle(fontSize: 12, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
            16.height,

            // Supported Formats Hint Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.isDarkMode
                    ? const Color(0xFF1E3A8A).withValues(alpha: 0.15)
                    : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.isDarkMode
                      ? const Color(0xFF1E3A8A).withValues(alpha: 0.4)
                      : const Color(0xFFDBEAFE),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: theme.isDarkMode
                        ? const Color(0xFF60A5FA)
                        : const Color(0xFF1E40AF),
                  ),
                  10.width,
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: outfitRegular(
                          fontSize: 13,
                          color: theme.isDarkMode
                              ? const Color(0xFF93C5FD)
                              : const Color(0xFF1E40AF),
                        ),
                        children: const [
                          TextSpan(
                            text: 'Supported formats: ',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(
                            text: 'JPG, PNG, GIF, PDF (max 10MB per file)',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            24.height,

            // Upload Indicator
            if (c.uploadingReceipt.value)
              Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.McardBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.MstrokeColor),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                    12.width,
                    Text(
                      'Uploading receipts...',
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ],
                ),
              ),

            // Empty State
            if (receipts.isEmpty && !c.uploadingReceipt.value)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: Column(
                    children: [
                      Icon(
                        Icons.receipt_rounded,
                        size: 80,
                        color: Colors.grey.withValues(alpha: 0.3),
                      ),
                      20.height,
                      Text(
                        'No receipts yet',
                        style: outfitBold(
                          fontSize: 18,
                          color: theme.MprimaryText,
                        ),
                      ),
                      8.height,
                      Text(
                        'Upload receipts to keep records for this job',
                        style: outfitRegular(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              // Receipt Grid
              GridView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: receipts.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount:
                      1, // Full width on mobile for better visibility
                  mainAxisExtent: 260,
                  mainAxisSpacing: 16,
                ),
                itemBuilder: (ctx, i) {
                  final receipt = receipts[i];
                  return _ReceiptCard(
                    receipt: receipt,
                    theme: theme,
                    onDelete: () => c.deleteReceipt(receipt),
                    onView: () => _viewReceipt(ctx, receipt),
                  );
                },
              ),
            40.height,
          ],
        ),
      );
    });
  }

  void _viewReceipt(BuildContext context, Map<String, dynamic> receipt) async {
    final url = receipt['url'] as String? ?? '';
    final isPdf = (receipt['fileType'] ?? '').toString().contains('pdf');

    if (isPdf) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } else {
      _showLightbox(context, receipt);
    }
  }

  void _showLightbox(BuildContext context, Map<String, dynamic> receipt) {
    final c = Get.find<JobDetailsController>();
    final url = receipt['url'] as String? ?? '';
    final fileName = receipt['fileName'] ?? 'Receipt';

    showDialog(
      context: context,
      useSafeArea: false,
      builder: (_) => Scaffold(
        backgroundColor: Colors.black.withValues(alpha: 0.95),
        body: Stack(
          children: [
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              right: 20,
              child: Row(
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
            Positioned(
              bottom: MediaQuery.of(context).padding.bottom + 30,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  fileName,
                  style: outfitMedium(fontSize: 14, color: Colors.white),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showUploadPicker(BuildContext context) {
    final c = Get.find<JobDetailsController>();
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
              'Upload Receipt',
              style: outfitBold(fontSize: 20, color: theme.MprimaryText),
            ),
            8.height,
            Text(
              'Select a source to upload your receipt',
              style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
            ),
            24.height,
            Row(
              children: [
                _pickerItem(
                  context,
                  theme,
                  Icons.camera_alt_rounded,
                  'Take Photo',
                  () {
                    Get.back();
                    c.uploadReceipt(useCamera: true);
                  },
                ),
                16.width,
                _pickerItem(
                  context,
                  theme,
                  Icons.folder_open_rounded,
                  'Files / Gallery',
                  () {
                    Get.back();
                    c.uploadReceipt(useCamera: false);
                  },
                ),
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
    ThemeConfig theme,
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
            color: theme.MstrokeColor.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.MstrokeColor.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 32, color: const Color(0xFF2563EB)),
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
}

class _ReceiptCard extends StatelessWidget {
  final Map<String, dynamic> receipt;
  final ThemeConfig theme;
  final VoidCallback onDelete;
  final VoidCallback onView;

  const _ReceiptCard({
    required this.receipt,
    required this.theme,
    required this.onDelete,
    required this.onView,
  });

  @override
  Widget build(BuildContext context) {
    final url = receipt['url'] as String? ?? '';
    final fileName = receipt['fileName'] ?? 'Receipt';
    final isPdf = (receipt['fileType'] ?? '').toString().contains('pdf');
    final rawDate = receipt['uploadedAt'];
    String dateStr = '';
    if (rawDate is Timestamp) {
      dateStr = DateFormat('dd MMM yyyy').format(rawDate.toDate());
    }
    final isLocked =
        Get.find<JobDetailsController>().isJobFullyPaidAndCompleted;

    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: theme.isDarkMode ? 0.2 : 0.04,
            ),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Preview Area
          Expanded(
            child: GestureDetector(
              onTap: onView,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (isPdf)
                    Container(
                      color: theme.MsecondaryBackground,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.picture_as_pdf_rounded,
                            size: 48,
                            color: Colors.red,
                          ),
                          8.height,
                          Text(
                            'PDF Document',
                            style: outfitMedium(
                              fontSize: 14,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Hero(
                      tag: url,
                      child: CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          color: theme.MsecondaryBackground,
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (_, __, ___) =>
                            const Icon(Icons.broken_image),
                      ),
                    ),
                  // Hover Effect Indicator
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withValues(alpha: 0),
                      child: Center(
                        child: Icon(
                          Icons.visibility_rounded,
                          color: Colors.white.withValues(alpha: 0.4),
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Info & Actions
          Container(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: outfitBold(fontSize: 14, color: theme.MprimaryText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                4.height,
                Text(
                  dateStr,
                  style: outfitRegular(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                ),
                12.height,
                Row(
                  children: [
                    // View Button
                    Expanded(
                      flex: 2,
                      child: _ActionBtn(
                        icon: Icons.remove_red_eye_outlined,
                        label: 'View',
                        color: theme.isDarkMode
                            ? Colors.white.withValues(alpha: 0.9)
                            : Colors.grey.shade700,
                        bgColor: theme.isDarkMode
                            ? const Color(0xFF262626)
                            : Colors.grey.shade100,
                        onTap: onView,
                      ),
                    ),
                    8.width,
                    // Download Button
                    _IconButton(
                      icon: Icons.download_rounded,
                      color: const Color(0xFF2563EB),
                      bgColor: theme.isDarkMode
                          ? const Color(0xFF1E3A8A).withValues(alpha: 0.3)
                          : const Color(0xFFEFF6FF),
                      onTap: () => Get.find<JobDetailsController>()
                          .downloadFile(url, fileName),
                    ),
                    if (!isLocked) ...[
                      8.width,
                      // Delete Button
                      _IconButton(
                        icon: Icons.delete_outline_rounded,
                        color: Colors.red,
                        bgColor: theme.isDarkMode
                            ? const Color(0xFF7F1D1D).withValues(alpha: 0.3)
                            : const Color(0xFFFEF2F2),
                        onTap: onDelete,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            6.width,
            Text(label, style: outfitMedium(fontSize: 13, color: color)),
          ],
        ),
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _IconButton({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 38,
        width: 38,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}
