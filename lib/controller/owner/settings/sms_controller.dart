import 'package:get/get.dart';

class SmsController extends GetxController {
  var credits = 0.obs;

  void purchaseCredits(int amount) {
    credits.value += amount;
  }

  bool get isLowCredits => credits.value <= 10;
}
