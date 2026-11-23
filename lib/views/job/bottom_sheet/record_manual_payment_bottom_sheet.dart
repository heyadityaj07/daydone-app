import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/widget/custom_button.dart';

class RecordManualPaymentBottomSheet extends StatefulWidget {
  const RecordManualPaymentBottomSheet({super.key});

  @override
  State<RecordManualPaymentBottomSheet> createState() =>
      _RecordManualPaymentBottomSheetState();
}

class _RecordManualPaymentBottomSheetState
    extends State<RecordManualPaymentBottomSheet> {
  String selectedMethod = "Bank Transfer";

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Record Manual Payment",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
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

            20.height,

            Text(
              "A payment will be automatically sent to the customer via email when you submit this payment.",
              style: TextStyle(
                fontSize: 12,
                color: theme.MsecondaryText,
                fontWeight: FontWeight.w400,
              ),
              textAlign: TextAlign.center,
            ),

            20.height,

            Center(
              child: Text(
                "Remaining Balance: £205.00",
                style: TextStyle(fontSize: 13, color: theme.MsecondaryText),
              ),
            ),

            20.height,

            /// PAYMENT AMOUNT
            const Text(
              "Payment Amount",
              style: TextStyle(fontWeight: FontWeight.w500),
            ),

            8.height,

            Container(
              width: MediaQuery.of(context).size.width,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Text(
                "£205.00",
                style: TextStyle(fontSize: 15, color: theme.MsecondaryText),
              ),
            ),

            4.height,
            Text(
              "Maximum: £205.00",
              style: TextStyle(fontSize: 11, color: theme.MsecondaryText),
            ),

            20.height,

            /// PAYMENT METHOD
            Text(
              "Payment Method",
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: theme.MprimaryText,
              ),
            ),

            12.height,

            Row(
              children: [
                _methodButton("Cash Payment"),
                12.width,
                _methodButton("Bank Transfer"),
              ],
            ),

            20.height,

            /// PAYMENT DATE
            const Text(
              "Payment Date",
              style: TextStyle(fontWeight: FontWeight.w500),
            ),

            8.height,

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("07-06-2026"),
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: theme.MsecondaryText,
                  ),
                ],
              ),
            ),

            20.height,

            /// NOTES
            Text(
              "Notes (Optional)",
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: theme.MprimaryText,
              ),
            ),

            8.height,

            Container(
              height: 100,
              width: MediaQuery.of(context).size.width,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Text(
                "Add any additional notes...",
                style: TextStyle(color: theme.MsecondaryText),
              ),
            ),

            20.height,

            /// SUMMARY BOX
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Column(
                children: [
                  _summaryRow("Job Total", "£250.00", black),
                  8.height,
                  _summaryRow("Amount Paid", "£45.00", successColor),
                  8.height,
                  _summaryRow("This Payment", "£205.00", primary),
                  const Divider(height: 20),
                  _summaryRow("New Balance", "£0.00", black),
                ],
              ),
            ),

            24.height,

            /// SUBMIT BUTTON
            CustomButton(
              borderRadius: BorderRadius.circular(18),
              text: "Submit Payment",
              onTap: () => Navigator.pop(context),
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
      ),
    );
  }

  /////////////////////////////////////////////////////

  Widget _methodButton(String title) {
    final bool isSelected = selectedMethod == title;

    final theme = ThemeConfig(context);
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedMethod = title;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? primary : theme.MstrokeColor,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(title),
              const SizedBox(width: 6),
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                size: 18,
                color: isSelected ? primary : theme.MsecondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String title, String value, Color color) {
    final theme = ThemeConfig(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 13, color: theme.MsecondaryText),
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
    );
  }
}
