import 'dart:async';
import 'dart:developer';

import 'package:app_links/app_links.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:day_done/routes/routes.dart';
import 'package:get/get.dart';

class DeepLinkService {
  static final DeepLinkService _instance = DeepLinkService._internal();
  static DeepLinkService get instance => _instance;

  DeepLinkService._internal();

  late AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  Future<void> initialize() async {
    _appLinks = AppLinks();

    // Check for initial link when app is cold started
    final initialUri = await _appLinks.getInitialLink();
    if (initialUri != null) {
      log("Initial link received: $initialUri");
      _handleUri(initialUri);
    }

    // Listen to incoming links while app is running
    _linkSubscription = _appLinks.uriLinkStream.listen((uri) {
      log("On-link received: $uri");
      _handleUri(uri);
    });
  }

  void _handleUri(Uri uri) {
    final params = uri.queryParameters;
    log("Handling URI: $uri with params: $params");

    if (params.containsKey('stripe')) {
      _processStripeRedirect(params);
    }

    // Add logic for other providers (QuickBooks, Xero) if needed
  }

  void _processStripeRedirect(Map<String, String> params) {
    log("Processing Stripe redirect: $params");

    // Always navigate to profile details screen to ensure the user sees the result
    if (Get.currentRoute != Routes.profiledetailsscreen) {
      Get.toNamed(Routes.profiledetailsscreen);
    }

    // If EditProfileController is already in memory, use it to refresh data
    if (Get.isRegistered<EditProfileController>()) {
      final controller = Get.find<EditProfileController>();

      if (params['stripe'] == 'success') {
        AppSnackbar().show(
          title: "Stripe Connected",
          message: "Your Stripe account has been successfully connected.",
          type: SnackType.success,
        );
        controller.fetchTenantData();
      } else if (params['stripe'] == 'error') {
        final message =
            params['message'] ?? "An error occurred during Stripe setup.";
        AppSnackbar().show(
          title: "Stripe Error",
          message: Uri.decodeComponent(message),
          type: SnackType.error,
        );
      }
    }
  }

  void dispose() {
    _linkSubscription?.cancel();
  }
}
