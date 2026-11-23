import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/views/job/widget/add_job_tab_view/add_job_placeholder_tab.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AddJobPaymentTab extends GetView<AddJobController> {
  const AddJobPaymentTab({super.key});

  Widget _buildPaymentMethodToggle({
    required String label,
    required String method,
    required IconData icon,
    required bool isSelected,
    required ThemeConfig theme,
  }) {
    return InkWell(
      onTap: () => controller.togglePaymentMethod(method),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.green.withOpacity(0.05)
              : theme.MsecondaryBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? Colors.green.withOpacity(0.3)
                : theme.MstrokeColor,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.green : theme.MsecondaryText,
            ),
            8.width,
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: isSelected ? Colors.green : theme.MprimaryText,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(
    ThemeConfig theme,
    String label,
    String value, {
    Color? valueColor,
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: theme.MsecondaryText),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: valueColor ?? theme.MprimaryText,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  String _getPaymentTermLabel(String val) {
    switch (val) {
      case 'due_on_completion':
        return 'Due on Completion';
      case 'due_on_receipt':
        return 'Due on Receipt';
      case 'net_7':
        return 'Net 7 Days';
      case 'net_14':
        return 'Net 14 Days';
      case 'net_30':
        return 'Net 30 Days';
      default:
        return val.replaceAll('_', ' ').capitalizeFirst ?? val;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Obx(() {
      if (!controller.hasQuote.value) {
        return const AddJobPlaceholderTab(tabName: 'Payment');
      }

      return LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 768;

          final smsCreditsBanner = Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: theme.isDarkMode
                  ? Colors.white.withOpacity(0.02)
                  : const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.MstrokeColor),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: primary,
                  size: 20,
                ),
                12.width,
                Text(
                  "SMS Credits Available: ",
                  style: AppStyle.tx14W4001111.copyWith(
                    color: theme.MprimaryText,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  "${controller.smsCredits.value}",
                  style: AppStyle.tx14W4001111.copyWith(
                    color: primary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );

          final invoiceStatusCard = Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.McardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.MstrokeColor),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.MsecondaryBackground,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.receipt_long_outlined,
                    color: theme.MprimaryText,
                    size: 20,
                  ),
                ),
                16.width,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Invoice Status',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.MsecondaryText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      4.height,
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.amber.withOpacity(0.3),
                          ),
                        ),
                        child: const Text(
                          'Pending',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.amber,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    AppSnackbar().show(
                      title: "Info",
                      message:
                          "Invoice Hub is available after the job is published.",
                      type: SnackType.info,
                    );
                  },
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Open Invoice Hub'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.MprimaryText,
                    side: BorderSide(color: theme.MstrokeColor),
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
          );

          final paymentActionsCard = Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.McardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.MstrokeColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 18,
                      color: theme.MsecondaryText,
                    ),
                    8.width,
                    Text(
                      'Payment Actions',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.MprimaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                16.height,
                InkWell(
                  onTap: () {
                    final status = controller.jobStatus.value.toLowerCase();
                    if (status.isEmpty || status == 'draft') {
                      AppSnackbar().show(
                        title: "Info",
                        message:
                            "Payment status can be updated after publishing the job.",
                        type: SnackType.info,
                      );
                    } else {
                      AppSnackbar().show(
                        title: "Info",
                        message:
                            "To update payments, please use the Payment tab on the Job Details screen.",
                        type: SnackType.info,
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_outlined,
                            color: Colors.green,
                            size: 20,
                          ),
                        ),
                        8.height,
                        Text(
                          'Change\nPayment\nStatus',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                16.height,
                Text(
                  '*Connect Stripe to include payment links in Invoice and reminders.',
                  style: TextStyle(
                    color: Colors.orange.shade900,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          );

          final allowedPaymentMethodsCard = Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.McardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.MstrokeColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.credit_card_outlined,
                      size: 18,
                      color: theme.MsecondaryText,
                    ),
                    8.width,
                    Text(
                      'Allowed Payment Methods',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.MprimaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                16.height,
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _buildPaymentMethodToggle(
                      label: 'Cash Payment',
                      method: 'cash',
                      icon: Icons.payments_outlined,
                      isSelected: controller.allowedPaymentMethods.contains(
                        'cash',
                      ),
                      theme: theme,
                    ),
                    _buildPaymentMethodToggle(
                      label: 'Bank Transfer',
                      method: 'bank_transfer',
                      icon: Icons.account_balance_outlined,
                      isSelected: controller.allowedPaymentMethods.contains(
                        'bank_transfer',
                      ),
                      theme: theme,
                    ),
                    _buildPaymentMethodToggle(
                      label: 'Online Payment',
                      method: 'online_payment',
                      icon: Icons.credit_card_outlined,
                      isSelected: controller.allowedPaymentMethods.contains(
                        'online_payment',
                      ),
                      theme: theme,
                    ),
                  ],
                ),
              ],
            ),
          );

          final financialSummaryCard = Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.McardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.MstrokeColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.analytics_outlined,
                      size: 18,
                      color: theme.MsecondaryText,
                    ),
                    8.width,
                    Text(
                      'Financial Summary',
                      style: TextStyle(
                        fontSize: 15,
                        color: theme.MprimaryText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                16.height,
                Container(
                  decoration: BoxDecoration(
                    color: theme.McardBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  child: Column(
                    children: [
                      _summaryRow(
                        theme,
                        'Payment Terms',
                        _getPaymentTermLabel(
                          controller.selectedPaymentTerm.value,
                        ),
                      ),
                      const Divider(height: 1),
                      _summaryRow(
                        theme,
                        'Total Amount',
                        '£${controller.totalAmount.value.toStringAsFixed(2)}',
                        valueColor: theme.MprimaryText,
                        isBold: true,
                      ),
                      const Divider(height: 1),
                      _summaryRow(
                        theme,
                        'Amount Paid',
                        '£0.00',
                        valueColor: Colors.green,
                      ),
                      const Divider(height: 1),
                      _summaryRow(
                        theme,
                        'Outstanding Balance',
                        '£${controller.totalAmount.value.toStringAsFixed(2)}',
                        valueColor: Colors.red,
                        isBold: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );

          return Padding(
            padding: const EdgeInsets.only(top: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                smsCreditsBanner,
                24.height,
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          children: [
                            invoiceStatusCard,
                            24.height,
                            allowedPaymentMethodsCard,
                            24.height,
                            financialSummaryCard,
                          ],
                        ),
                      ),
                      24.width,
                      SizedBox(width: 320, child: paymentActionsCard),
                    ],
                  )
                else
                  Column(
                    children: [
                      invoiceStatusCard,
                      24.height,
                      paymentActionsCard,
                      24.height,
                      allowedPaymentMethodsCard,
                      24.height,
                      financialSummaryCard,
                    ],
                  ),
              ],
            ),
          );
        },
      );
    });
  }
}
