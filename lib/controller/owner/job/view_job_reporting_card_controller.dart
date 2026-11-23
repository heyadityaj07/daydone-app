import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class ViewJobReportingCardController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final String? cardId;

  ViewJobReportingCardController({this.cardId});

  final RxMap<String, dynamic> cardData = <String, dynamic>{}.obs;
  final RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    if (cardId != null) {
      _loadCard(cardId!);
    } else {
      isLoading.value = false;
      AppSnackbar().show(
        title: 'Error',
        message: 'No Card ID provided',
        type: SnackType.error,
      );
    }
  }

  Future<void> _loadCard(String id) async {
    try {
      final doc = await _db.collection('jobReportingCards').doc(id).get();
      if (doc.exists && doc.data() != null) {
        cardData.value = {'id': doc.id, ...doc.data()!};
      } else {
        AppSnackbar().show(
          title: 'Not Found',
          message: 'The requested job reporting card does not exist.',
          type: SnackType.error,
        );
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to load card: $e',
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  String formatDate(dynamic dateObj) {
    if (dateObj == null) return '—';
    DateTime? d;
    if (dateObj is Timestamp) {
      d = dateObj.toDate();
    } else if (dateObj is DateTime) {
      d = dateObj;
    } else if (dateObj is String) {
      d = DateTime.tryParse(dateObj);
    }
    if (d == null) return '—';
    return DateFormat('dd MMM yyyy').format(d);
  }

  String formatCurrency(dynamic amount) {
    if (amount == null || amount.toString().isEmpty) return '—';
    final parsed = double.tryParse(amount.toString());
    if (parsed == null) return amount.toString();
    return NumberFormat.currency(symbol: '£', decimalDigits: 2).format(parsed);
  }
}
