import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/views/job/screen/document_viewer_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class DocumentsTabView extends StatelessWidget {
  const DocumentsTabView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<JobDetailsController>();
    final theme = ThemeConfig(context);

    return Obx(() {
      final isSiteVisit = c.jobData.value?.isSiteVisit == true;
      final isDark = theme.isDarkMode;
      final docPrimaryColor = isSiteVisit
          ? const Color(0xFF9333EA)
          : Colors.blue.shade600;

      return Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Header Section ────────────────────────────────
                Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      size: 22,
                      color: isSiteVisit
                          ? (isDark
                                ? const Color(0xFFC084FC)
                                : const Color(0xFF9333EA))
                          : theme.MsecondaryText,
                    ),
                    8.width,
                    Expanded(
                      child: Text(
                        'Documents (${c.documents.length})',
                        style: outfitBold(
                          fontSize: 20,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ),
                    if (!c.isJobLocked)
                      ElevatedButton.icon(
                        onPressed: c.uploadDocument,
                        icon: const Icon(Icons.upload_rounded, size: 16),
                        label: const Text('Upload Document'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: docPrimaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                  ],
                ),
                16.height,
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSiteVisit
                        ? (isDark
                              ? const Color(0xFF2E1065)
                              : const Color(0xFFFAF5FF))
                        : (isDark
                              ? Colors.blue.withValues(alpha: 0.15)
                              : Colors.blue.withValues(alpha: 0.1)),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSiteVisit
                          ? (isDark
                                ? const Color(0xFF581C87)
                                : const Color(0xFFE9D5FF))
                          : (isDark
                                ? Colors.blue.withValues(alpha: 0.3)
                                : Colors.blue.withValues(alpha: 0.2)),
                    ),
                  ),
                  child: Text(
                    'Supported formats: PDF, DOC, DOCX, XLS, XLSX, CSV, TXT, JPG, PNG, WEBP (max 10MB per file)',
                    style: outfitMedium(
                      fontSize: 13,
                      color: isSiteVisit
                          ? (isDark
                                ? const Color(0xFFD8B4FE)
                                : const Color(0xFF7E22CE))
                          : (isDark
                                ? Colors.blue.shade300
                                : Colors.blue.shade700),
                    ),
                  ),
                ),
                24.height,

                // ─── Grid / Empty State ───────────────────────
                if (c.documents.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Column(
                        children: [
                          Icon(
                            Icons.insert_drive_file_outlined,
                            size: 64,
                            color: theme.MsecondaryText.withValues(alpha: 0.4),
                          ),
                          16.height,
                          Text(
                            'No documents yet',
                            style: outfitMedium(
                              fontSize: 18,
                              color: theme.MprimaryText,
                            ),
                          ),
                          8.height,
                          Text(
                            'Upload documents to keep records for this job',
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
                  GridView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: c.documents.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.75, // Adjust for image + info
                        ),
                    itemBuilder: (context, index) {
                      final doc = c.documents[index];
                      final url = doc['url'] ?? '';
                      final fileName = doc['fileName'] ?? 'document';
                      return _DocumentCard(
                        document: doc,
                        isSiteVisit: isSiteVisit,
                        onDelete: c.isJobFullyPaidAndCompleted
                            ? null
                            : () => c.deleteDocument(doc),
                        onView: () {
                          Get.to(
                            () => DocumentViewerScreen(
                              url: url,
                              fileName: fileName,
                              fileType: doc['fileType'] as String? ?? '',
                            ),
                          );
                        },
                        onDownload: () => c.downloadFile(url, fileName),
                      );
                    },
                  ),
                80.height,
              ],
            ),
          ),

          // Overlay Loader
          if (c.isOperationInProgress.value)
            Container(
              color: Colors.black.withValues(alpha: 0.4),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 30,
                  ),
                  decoration: BoxDecoration(
                    color: theme.McardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF2E2E2E)
                          : theme.MstrokeColor,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(
                        color: docPrimaryColor,
                        strokeWidth: 3,
                      ),
                      16.height,
                      Text(
                        c.operationMessage.value,
                        style: outfitMedium(
                          fontSize: 15,
                          color: theme.MprimaryText,
                        ),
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
}

class _DocumentCard extends StatelessWidget {
  final Map<String, dynamic> document;
  final VoidCallback? onDelete;
  final VoidCallback onView;
  final VoidCallback onDownload;
  final bool isSiteVisit;

  const _DocumentCard({
    required this.document,
    required this.onDelete,
    required this.onView,
    required this.onDownload,
    this.isSiteVisit = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;
    final fileName = document['fileName'] as String? ?? 'Unknown';
    final url = document['url'] as String? ?? '';
    final uploadedByName = document['uploadedByName'] as String? ?? 'Unknown';
    final ts = document['uploadedAt'] as Timestamp?;
    final dateStr = ts != null
        ? DateFormat('d MMM yyyy').format(ts.toDate())
        : '';
    final fileType = (document['fileType'] as String? ?? '').toLowerCase();
    final cleanUrl = url.split('?').first.toLowerCase();

    final isImage =
        fileType.startsWith('image/') ||
        fileName.toLowerCase().endsWith('.jpg') ||
        fileName.toLowerCase().endsWith('.jpeg') ||
        fileName.toLowerCase().endsWith('.png') ||
        fileName.toLowerCase().endsWith('.webp') ||
        fileName.toLowerCase().endsWith('.gif') ||
        cleanUrl.endsWith('.jpg') ||
        cleanUrl.endsWith('.jpeg') ||
        cleanUrl.endsWith('.png') ||
        cleanUrl.endsWith('.webp') ||
        cleanUrl.endsWith('.gif');

    final isPdf =
        fileType == 'application/pdf' ||
        fileName.toLowerCase().endsWith('.pdf') ||
        cleanUrl.endsWith('.pdf');

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : theme.McardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0xFF2E2E2E) : theme.MstrokeColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF141414)
                    : theme.MsecondaryBackground,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
              ),
              child: isImage
                  ? ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(8),
                      ),
                      child: Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.broken_image,
                          size: 48,
                          color: isDark ? Colors.grey.shade600 : Colors.grey,
                        ),
                      ),
                    )
                  : Center(
                      child: Icon(
                        isPdf ? Icons.picture_as_pdf : Icons.insert_drive_file,
                        size: 48,
                        color: isPdf
                            ? Colors.red.shade400
                            : (isSiteVisit
                                  ? const Color(0xFFA855F7)
                                  : Colors.blue.shade400),
                      ),
                    ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                4.height,
                Text(
                  '$dateStr • $uploadedByName',
                  style: outfitRegular(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                12.height,
                Row(
                  children: [
                    // View primary action — opens file in viewer
                    Expanded(
                      child: GestureDetector(
                        onTap: onView,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF2A2A2A)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(6),
                            border: isDark
                                ? Border.all(
                                    color: const Color(0xFF3D3D3D),
                                    width: 0.8,
                                  )
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.visibility_outlined,
                                size: 14,
                                color: isDark
                                    ? Colors.grey.shade200
                                    : Colors.grey.shade700,
                              ),
                              3.width,
                              Text(
                                'View',
                                style: outfitMedium(
                                  fontSize: 11,
                                  color: isDark
                                      ? Colors.grey.shade200
                                      : Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    6.width,
                    // Download icon button
                    GestureDetector(
                      onTap: onDownload,
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: isDark
                              ? (isSiteVisit
                                    ? const Color(0xFF3B1E54)
                                    : const Color(0xFF1E293B))
                              : (isSiteVisit
                                    ? const Color(0xFFFAF5FF)
                                    : Colors.blue.shade50),
                          borderRadius: BorderRadius.circular(6),
                          border: isDark
                              ? Border.all(
                                  color: isSiteVisit
                                      ? const Color(
                                          0xFF7E22CE,
                                        ).withValues(alpha: 0.5)
                                      : Colors.blue.shade800.withValues(
                                          alpha: 0.5,
                                        ),
                                  width: 0.8,
                                )
                              : null,
                        ),
                        child: Icon(
                          Icons.download_rounded,
                          size: 14,
                          color: isSiteVisit
                              ? (isDark
                                    ? const Color(0xFFC084FC)
                                    : const Color(0xFF9333EA))
                              : (isDark
                                    ? Colors.blue.shade300
                                    : Colors.blue.shade600),
                        ),
                      ),
                    ),
                    if (onDelete != null) ...[
                      6.width,
                      // Delete icon button
                      GestureDetector(
                        onTap: onDelete,
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF381A1A)
                                : Colors.red.shade50,
                            borderRadius: BorderRadius.circular(6),
                            border: isDark
                                ? Border.all(
                                    color: Colors.red.shade900.withValues(
                                      alpha: 0.5,
                                    ),
                                    width: 0.8,
                                  )
                                : null,
                          ),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 14,
                            color: isDark
                                ? Colors.red.shade300
                                : Colors.red.shade600,
                          ),
                        ),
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
