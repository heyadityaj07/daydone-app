import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/widget/custom_button.dart';
import 'package:flutter/material.dart';

class PaymentReminderBottomSheet extends StatelessWidget {
  final String jobTitle;
  final String reference;
  final String customer;
  final String email;
  final String totalAmount;
  final String amountPaid;
  final String amountDue;

  const PaymentReminderBottomSheet({
    super.key,
    required this.jobTitle,
    required this.reference,
    required this.customer,
    required this.email,
    required this.totalAmount,
    required this.amountPaid,
    required this.amountDue,
  });

  @override
  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// HEADER
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Send Payment Reminder",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: theme.MprimaryText,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  height: 28,
                  width: 28,
                  decoration: BoxDecoration(
                    color: theme.isDarkMode ? Colors.white : Colors.black,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: theme.isDarkMode ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ],
          ),

          6.height,

          Center(
            child: Text(
              "Reminder will be sent via Email",
              style: TextStyle(fontSize: 12, color: theme.MsecondaryText),
            ),
          ),

          20.height,

          //////////////////////////////////////////////////////
          /// JOB DETAILS CARD (WITH BORDER)
          //////////////////////////////////////////////////////
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.MstrokeColor, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Job Details",
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                16.height,
                _infoRow(context, "Job Title", jobTitle),
                _infoRow(context, "Reference", reference),
                _infoRow(context, "Customer", customer),
                _infoRow(context, "Email", email),
              ],
            ),
          ),

          18.height,

          //////////////////////////////////////////////////////
          /// PAYMENT DETAILS CARD (WITH BORDER)
          //////////////////////////////////////////////////////
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.MstrokeColor, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Payment Details",
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),

                16.height,

                _amountRow(
                  context,
                  "Total Amount",
                  totalAmount,
                  theme.MprimaryText,
                ),
                _amountRow(context, "Amount Paid", amountPaid, successColor),

                8.height,
                Divider(height: 1, color: theme.MstrokeColor),
                8.height,

                _amountRow(context, "Amount Due", amountDue, errorColor),
              ],
            ),
          ),

          24.height,

          /// SEND BUTTON
          CustomButton(
            borderRadius: BorderRadius.circular(18),
            text: "Send Reminder",
            onTap: () {
              Navigator.pop(context);
            },
            height: 48,
            colors: const [Color(0xFF58ACFE), Color(0xFF1E5DE7)],
          ),

          12.height,

          /// CANCEL
          CustomButton(
            borderRadius: BorderRadius.circular(18),
            text: "Cancel",
            onTap: () => Navigator.pop(context),
            textColor: primary,
            boxColor: theme.isDarkMode ? darkSecondaryBackground : accent4,
            height: 48,
          ),
        ],
      ),
    );
  }

  ///////////////////////////////////////////////////

  Widget _infoRow(BuildContext context, String title, String value) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: theme.MsecondaryText,
              fontWeight: FontWeight.w400,
            ),
          ),
          Text(
            value,
            style: TextStyle(fontSize: 14, color: theme.MprimaryText),
          ),
        ],
      ),
    );
  }

  Widget _amountRow(
    BuildContext context,
    String title,
    String value,
    Color color,
  ) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 13, color: theme.MprimaryText),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
