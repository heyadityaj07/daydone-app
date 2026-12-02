import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/configure/widget/AppSwitch.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:day_done/views/profile/bottomsheet/xero_payment_accounts_sheet.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';

class XeroSettingsSheet extends StatefulWidget {
  const XeroSettingsSheet({super.key});

  @override
  State<XeroSettingsSheet> createState() => _XeroSettingsSheetState();
}

class _XeroSettingsSheetState extends State<XeroSettingsSheet> {
  final EditProfileController _controller = Get.find<EditProfileController>();

  late bool _autoSync;
  late bool _syncInvoicesOnly;
  late bool _syncCustomers;
  late bool _syncProducts;
  late bool _syncPayments;

  late bool _paymentFeesEnabled;

  late final TextEditingController _invoicePrefixController;
  late final TextEditingController _quotePrefixController;
  late final TextEditingController _percentageFeeController;
  late final TextEditingController _fixedFeeController;

  @override
  void initState() {
    super.initState();
    _autoSync = _controller.accountingAutoSync.value;
    _syncInvoicesOnly = _controller.accountingSyncInvoicesOnly.value;
    _syncCustomers = _controller.accountingSyncCustomers.value;
    _syncProducts = _controller.accountingSyncProducts.value;
    _syncPayments = _controller.accountingSyncPayments.value;

    _invoicePrefixController = TextEditingController(
      text: _controller.accountingInvoicePrefix.value,
    );
    _quotePrefixController = TextEditingController(
      text: _controller.accountingQuotePrefix.value,
    );
    _paymentFeesEnabled = _controller.accountingPaymentFeesEnabled.value;
    _percentageFeeController = TextEditingController(
      text: _controller.accountingPaymentPercentageFee.value.toString(),
    );
    _fixedFeeController = TextEditingController(
      text: _controller.accountingPaymentFixedFee.value.toString(),
    );
  }

  @override
  void dispose() {
    _invoicePrefixController.dispose();
    _quotePrefixController.dispose();
    _percentageFeeController.dispose();
    _fixedFeeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      child: Container(
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Xero Settings",
                    style: outfitBold(fontSize: 18, color: theme.MprimaryText),
                  ),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: theme.MprimaryText,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close,
                        size: 16,
                        color: theme.McardBackground,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Auto-sync Toggle
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.MstrokeColor),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Auto-sync completed jobs",
                            style: outfitMedium(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Automatically create invoices when jobs complete",
                            style: outfitRegular(
                              fontSize: 12,
                              color: theme.MsecondaryText.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSwitch(
                      value: _autoSync,
                      onChanged: (val) => setState(() => _autoSync = val),
                      activeColor: white,
                      activeTrackColor: theme.switchActiveTrack,
                      inactiveThumbColor: white,
                      inactiveTrackColor: theme.switchInactiveTrack,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Sync Invoices Only Toggle
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.MstrokeColor),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Sync invoices only",
                            style: outfitMedium(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Skip quotes, sync invoices only",
                            style: outfitRegular(
                              fontSize: 12,
                              color: theme.MsecondaryText.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSwitch(
                      value: _syncInvoicesOnly,
                      onChanged: (val) =>
                          setState(() => _syncInvoicesOnly = val),
                      activeColor: white,
                      activeTrackColor: theme.switchActiveTrack,
                      inactiveThumbColor: white,
                      inactiveTrackColor: theme.switchInactiveTrack,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Options
              Text(
                "Options",
                style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.MstrokeColor),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _buildCheckboxOption(
                      "Sync customers",
                      _syncCustomers,
                      (v) => setState(() => _syncCustomers = v!),
                    ),
                    const SizedBox(height: 12),
                    _buildCheckboxOption(
                      "Sync products/services",
                      _syncProducts,
                      (v) => setState(() => _syncProducts = v!),
                    ),
                    const SizedBox(height: 12),
                    _buildCheckboxOption(
                      "Sync payments",
                      _syncPayments,
                      (v) => setState(() => _syncPayments = v!),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Payment Accounts Configuration
              Text(
                "Payment Account",
                style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              ),
              const SizedBox(height: 12),
              Obx(() {
                final paymentAcc = _controller.accountingPaymentAccountCode.value;
                final expenseAcc = _controller.accountingExpenseAccountCode.value;
                final isConfigured = paymentAcc.isNotEmpty;

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isConfigured ? theme.MstrokeColor : Colors.orange.withValues(alpha: 0.5),
                    ),
                    borderRadius: BorderRadius.circular(16),
                    color: isConfigured ? null : Colors.orange.withValues(alpha: 0.05),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isConfigured ? Icons.account_balance : Icons.warning_amber_rounded,
                        color: isConfigured ? colorPrimary : Colors.orange,
                        size: 24,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isConfigured ? "Account: $paymentAcc" : "Payment Account Not Configured",
                              style: outfitMedium(
                                fontSize: 14,
                                color: theme.MprimaryText,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isConfigured
                                  ? (expenseAcc.isNotEmpty ? "Fee Expense: $expenseAcc" : "Payments will sync to this account")
                                  : "Required for pushing DayDone payments to Xero",
                              style: outfitRegular(
                                fontSize: 12,
                                color: isConfigured
                                    ? theme.MsecondaryText
                                    : Colors.orange.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Get.bottomSheet(
                            const XeroPaymentAccountsSheet(),
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                          );
                        },
                        child: Text(
                          isConfigured ? "Change" : "Configure",
                          style: outfitMedium(fontSize: 13, color: colorPrimary),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 24),

              // Payment Processing Fees
              Text(
                "Payment Processing Fees",
                style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.MstrokeColor),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Enable Fee Deduction",
                                style: outfitMedium(
                                  fontSize: 14,
                                  color: theme.MprimaryText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Automatically records Xero expense for actual Stripe processing fees",
                                style: outfitRegular(
                                  fontSize: 12,
                                  color: theme.MsecondaryText.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        AppSwitch(
                          value: _paymentFeesEnabled,
                          onChanged: (val) =>
                              setState(() => _paymentFeesEnabled = val),
                          activeColor: white,
                          activeTrackColor: theme.switchActiveTrack,
                          inactiveThumbColor: white,
                          inactiveTrackColor: theme.switchInactiveTrack,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Prefixes
              Text(
                "Prefixes",
                style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.MstrokeColor),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Invoice",
                            style: outfitMedium(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildPrefixField(_invoicePrefixController),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Quote",
                            style: outfitMedium(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildPrefixField(_quotePrefixController),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Save Changes Button
              GestureDetector(
                onTap: () {
                  _controller.updateAccountingSettings(
                    autoSync: _autoSync,
                    syncInvoicesOnly: _syncInvoicesOnly,
                    syncCustomers: _syncCustomers,
                    syncProducts: _syncProducts,
                    syncPayments: _syncPayments,
                    invoicePrefix: _invoicePrefixController.text,
                    quotePrefix: _quotePrefixController.text,
                    paymentFeesEnabled: _paymentFeesEnabled,
                    paymentPercentageFee:
                        double.tryParse(_percentageFeeController.text) ?? 0.0,
                    paymentFixedFee:
                        double.tryParse(_fixedFeeController.text) ?? 0.0,
                  );
                  Get.back();
                  AppSnackbar().show(
                    title: 'Success',
                    message: 'Xero settings updated',
                    position: SnackPosition.BOTTOM,
                    type: SnackType.success,
                  );
                },
                child: Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [gradientStart, gradientEnd],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    "Save Changes",
                    style: outfitMedium(fontSize: 16, color: white),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Cancel Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: () => Get.back(),
                  style: TextButton.styleFrom(
                    backgroundColor: theme.isDarkMode
                        ? darkSecondaryBackground
                        : accent4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    "Cancel",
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

  Widget _buildCheckboxOption(
    String title,
    bool val,
    Function(bool?) onChanged,
  ) {
    final theme = ThemeConfig(context);
    return Row(
      children: [
        SizedBox(
          height: 24,
          width: 24,
          child: Checkbox(
            value: val,
            onChanged: onChanged,
            activeColor: colorPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            side: BorderSide(color: theme.MstrokeColor, width: 1.5),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
        ),
      ],
    );
  }

  Widget _buildPrefixField(
    TextEditingController controller, {
    bool isNumber = false,
  }) {
    final theme = ThemeConfig(context);
    return TextField(
      controller: controller,
      keyboardType: isNumber
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.MstrokeColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.MstrokeColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: colorPrimary),
        ),
      ),
      style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
    );
  }
}
