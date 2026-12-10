import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Shown under the payment methods while bank transfer or online payment still
/// needs setting up.
class PaymentSetupNote extends StatelessWidget {
  /// Runs when the user comes back, so the screen can reload the business.
  final Future<void> Function() onReturn;

  const PaymentSetupNote({super.key, required this.onReturn});

  Future<void> _openPaymentSettings() async {
    if (Get.isRegistered<EditProfileController>()) {
      Get.find<EditProfileController>().selectedTab.value = 1;
    }
    await Get.toNamed(Routes.profiledetailsscreen, arguments: {'tab': 1});
    await onReturn();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final style = TextStyle(color: theme.subtitleColor, fontSize: 12);

    return Wrap(
      children: [
        Text('Bank transfer and online payments require setup. ', style: style),
        GestureDetector(
          onTap: _openPaymentSettings,
          child: Text(
            'Open payment settings',
            style: style.copyWith(
              color: theme.linkColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
