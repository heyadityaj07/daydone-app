import 'package:day_done/configure/frontfamily.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:webview_flutter/webview_flutter.dart';

class StripeWebViewScreen extends StatefulWidget {
  final String url;
  const StripeWebViewScreen({super.key, required this.url});

  @override
  State<StripeWebViewScreen> createState() => _StripeWebViewScreenState();
}

class _StripeWebViewScreenState extends State<StripeWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            // Update loading bar.
          },
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
            });
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
            });
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint("WebView Resource Error: ${error.description}, url: ${error.url}");
            if (error.url != null && error.url!.startsWith('daydone://')) {
              final uri = Uri.parse(error.url!);
              Get.back(result: uri);
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            debugPrint("WebView Navigation Request: ${request.url}");
            // Intercept custom scheme or stripe return parameters
            if (request.url.startsWith('daydone://') ||
                request.url.contains('stripe=success') ||
                request.url.contains('stripe=refresh') ||
                request.url.contains('stripe=error')) {
              // Parse the URL to get parameters
              final uri = Uri.parse(request.url);

              // Close the webview and return the result
              Get.back(result: uri);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Stripe Connect',
          style: outfitBold(fontSize: 18, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF635BFF),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Get.back(),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: Color(0xFF635BFF)),
            ),
        ],
      ),
    );
  }
}
