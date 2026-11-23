import 'package:cached_network_image/cached_network_image.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class DocumentViewerScreen extends StatefulWidget {
  final String url;
  final String fileName;
  final String fileType;

  const DocumentViewerScreen({
    super.key,
    required this.url,
    required this.fileName,
    required this.fileType,
  });

  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  late final WebViewController _webViewController;
  int _loadingPercent = 0;
  bool _isLoading = true;
  bool _hasError = false;

  bool get _isPdf {
    final ft = widget.fileType.toLowerCase();
    final fn = widget.fileName.toLowerCase();
    final cleanUrl = widget.url.split('?').first.toLowerCase();
    return ft == 'application/pdf' ||
        fn.endsWith('.pdf') ||
        cleanUrl.endsWith('.pdf');
  }

  bool get _isImage {
    final ft = widget.fileType.toLowerCase();
    final fn = widget.fileName.toLowerCase();
    final cleanUrl = widget.url.split('?').first.toLowerCase();
    return ft.startsWith('image/') ||
        fn.endsWith('.jpg') ||
        fn.endsWith('.jpeg') ||
        fn.endsWith('.png') ||
        fn.endsWith('.webp') ||
        fn.endsWith('.gif') ||
        cleanUrl.endsWith('.jpg') ||
        cleanUrl.endsWith('.jpeg') ||
        cleanUrl.endsWith('.png') ||
        cleanUrl.endsWith('.webp') ||
        cleanUrl.endsWith('.gif');
  }

  String get _viewerUrl {
    // Android Chromium WebView does not render PDFs directly; use Google Docs Viewer.
    if (defaultTargetPlatform == TargetPlatform.android && _isPdf) {
      return 'https://docs.google.com/gview?embedded=true&url=${Uri.encodeComponent(widget.url)}';
    }
    // iOS WKWebView renders PDFs natively.
    return widget.url;
  }

  @override
  void initState() {
    super.initState();
    if (!_isImage) {
      _webViewController = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.transparent)
        ..enableZoom(true)
        ..setNavigationDelegate(
          NavigationDelegate(
            onProgress: (progress) {
              if (!mounted) return;
              setState(() {
                _loadingPercent = progress;
                _isLoading = progress < 100;
              });
            },
            onPageStarted: (_) {
              if (!mounted) return;
              setState(() {
                _isLoading = true;
                _hasError = false;
              });
            },
            onPageFinished: (_) {
              if (!mounted) return;
              setState(() => _isLoading = false);
            },
            onWebResourceError: (_) {
              if (!mounted) return;
              setState(() {
                _isLoading = false;
                _hasError = true;
              });
            },
          ),
        )
        ..loadRequest(Uri.parse(_viewerUrl));
    }
  }

  Future<void> _openExternal() async {
    final uri = Uri.tryParse(widget.url);
    if (uri != null) {
      try {
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
          await launchUrl(uri, mode: LaunchMode.platformDefault);
        }
      } catch (_) {}
    }
  }

  Future<void> _download() async {
    final controller = Get.isRegistered<JobDetailsController>()
        ? Get.find<JobDetailsController>()
        : null;
    if (controller != null) {
      await controller.downloadFile(widget.url, widget.fileName);
    } else {
      await _openExternal();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : theme.McardBackground,
      appBar: AppBar(
        backgroundColor:
            isDark ? const Color(0xFF1E1E1E) : theme.McardBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: theme.MprimaryText,
            size: 20,
          ),
          onPressed: () => Get.back(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.fileName,
              style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              widget.fileType.isNotEmpty
                  ? widget.fileType.split('/').last.toUpperCase()
                  : (_isPdf ? 'PDF' : (_isImage ? 'IMAGE' : 'DOCUMENT')),
              style: outfitRegular(fontSize: 11, color: theme.MsecondaryText),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.open_in_new_rounded,
              color: theme.MprimaryText,
              size: 20,
            ),
            tooltip: 'Open in Browser / External App',
            onPressed: _openExternal,
          ),
          IconButton(
            icon: Icon(
              Icons.download_rounded,
              color: theme.MprimaryText,
              size: 20,
            ),
            tooltip: 'Download file',
            onPressed: _download,
          ),
          const SizedBox(width: 4),
        ],
        bottom: _isLoading
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: _loadingPercent > 0 ? _loadingPercent / 100 : null,
                  backgroundColor: Colors.transparent,
                  color: const Color(0xFF9333EA),
                  minHeight: 3,
                ),
              )
            : null,
      ),
      body: _isImage ? _buildImageViewer(theme) : _buildWebViewer(theme),
    );
  }

  Widget _buildImageViewer(ThemeConfig theme) {
    final isDark = theme.isDarkMode;
    return Center(
      child: InteractiveViewer(
        minScale: 0.5,
        maxScale: 5.0,
        child: CachedNetworkImage(
          imageUrl: widget.url,
          fit: BoxFit.contain,
          placeholder: (_, __) => const Center(
            child: CircularProgressIndicator(color: Color(0xFF9333EA)),
          ),
          errorWidget: (_, __, ___) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.broken_image_outlined,
                size: 64,
                color: isDark ? Colors.grey.shade600 : Colors.grey.shade400,
              ),
              const SizedBox(height: 12),
              Text(
                'Unable to load image',
                style: outfitMedium(fontSize: 14, color: theme.MsecondaryText),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _openExternal,
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Open External'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.MprimaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWebViewer(ThemeConfig theme) {
    final isDark = theme.isDarkMode;

    if (_hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 64,
                color: Colors.red.shade300,
              ),
              const SizedBox(height: 16),
              Text(
                'Unable to load document preview',
                style: outfitMedium(fontSize: 16, color: theme.MprimaryText),
              ),
              const SizedBox(height: 8),
              Text(
                'You can retry or open the document directly in your device\'s PDF viewer or browser.',
                textAlign: TextAlign.center,
                style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _isLoading = true;
                        _hasError = false;
                      });
                      _webViewController.loadRequest(Uri.parse(_viewerUrl));
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.MprimaryText,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _openExternal,
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Open External'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF9333EA),
                      foregroundColor: Colors.white,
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
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              WebViewWidget(controller: _webViewController),
              if (_isLoading)
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            color: Color(0xFF9333EA),
                            strokeWidth: 2.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Loading document preview...',
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Bottom helper bar for quick external open
        Container(
          width: double.infinity,
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 10,
            bottom: 10 + MediaQuery.of(context).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1A1A) : Colors.grey.shade50,
            border: Border(
              top: BorderSide(
                color: isDark ? const Color(0xFF2E2E2E) : Colors.grey.shade200,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 16,
                color: theme.MsecondaryText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Want full view or print?',
                  style:
                      outfitRegular(fontSize: 12, color: theme.MsecondaryText),
                ),
              ),
              TextButton.icon(
                onPressed: _openExternal,
                icon: const Icon(Icons.open_in_new_rounded, size: 14),
                label: const Text('Open External'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF9333EA),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
