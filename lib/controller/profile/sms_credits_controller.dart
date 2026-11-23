import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

class SmsCreditsController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  var credits = 0.obs;
  var isLoading = true.obs;
  var isPurchasing = false.obs;
  var purchasingAmount = RxnInt();

  @override
  void onInit() {
    super.onInit();
    _listenToCredits();
  }

  void _listenToCredits() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      isLoading.value = false;
      return;
    }

    _db
        .collection('tenants')
        .doc(tenantId)
        .snapshots()
        .listen(
          (doc) {
            if (doc.exists) {
              final data = doc.data() as Map<String, dynamic>;
              credits.value = data['credits'] ?? 0;
            }
            isLoading.value = false;
          },
          onError: (error) {
            isLoading.value = false;
            AppSnackbar().show(
              title: "Error",
              message: "Failed to load credits: $error",
              type: SnackType.error,
            );
          },
        );
  }

  Future<void> handlePurchase(int amount, double price) async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: "Log In Required",
        message: "Please log in to purchase credits",
        type: SnackType.error,
      );
      return;
    }

    isPurchasing.value = true;
    purchasingAmount.value = amount;
    try {
      final callable = FirebaseFunctions.instance
          .httpsCallable('createSMSCheckoutSession');
      final result = await callable.call({
        'tenantId': tenantId,
        'credits': amount,
        'price': price,
        'frontendUrl': 'https://daydone-83ae0.web.app/sms',
      });

      final data = result.data;

      if (data['success'] == true && data['url'] != null) {
        final url = Uri.parse(data['url']);
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        } else {
          throw 'Could not launch payment page';
        }
      } else {
        throw data['message'] ?? "Failed to create checkout session";
      }
    } catch (error) {
      AppSnackbar().show(
        title: "Purchase Error",
        message: error.toString(),
        type: SnackType.error,
      );
    } finally {
      isPurchasing.value = false;
      purchasingAmount.value = null;
    }
  }

  bool get isLowCredits => credits.value < 10;
}
