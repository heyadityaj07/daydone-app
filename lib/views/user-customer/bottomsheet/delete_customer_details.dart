import 'package:day_done/model/customer_model.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../controller/owner/customer/customerscontroller.dart';

class DeleteCustomerDialog extends GetView<CustomersController> {
  final Customer customer;

  const DeleteCustomerDialog({super.key, required this.customer});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            offset: const Offset(0, -9),
            blurRadius: 20,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -37),
            blurRadius: 37,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // small close button at top-right
              Align(
                alignment: Alignment.topRight,
                child: GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: theme.MprimaryText,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.close,
                        color: theme.McardBackground,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Illustration / icon
              Center(
                child: Image.asset(
                  'assets/images/dustbin.png',
                  width: 120,
                  height: 120,
                ),
              ),
              const SizedBox(height: 18),

              Text(
                'Delete customer?',
                style: outfitMedium(fontSize: 18, color: theme.MprimaryText),
              ),
              const SizedBox(height: 8),
              Text(
                'This customer will be permanently removed from your account.\nAll related jobs, invoices, and records will no longer be accessible.',
                textAlign: TextAlign.center,
                style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              ),
              const SizedBox(height: 20),

              // Delete button (red)
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    controller.deleteCustomer(customer);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: errorColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Delete customer',
                    style: outfitMedium(fontSize: 16, color: white),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Cancel button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () => Get.back(),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: theme.isDarkMode
                        ? darkSecondaryBackground
                        : accent4,
                    side: BorderSide(color: theme.MstrokeColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Cancel',
                    style: outfitMedium(fontSize: 16, color: colorPrimary),
                  ),
                ),
              ),
              SizedBox(height: MediaQuery.of(context).padding.bottom + 50),
            ],
          ),
        ),
      ),
    );
  }
}
