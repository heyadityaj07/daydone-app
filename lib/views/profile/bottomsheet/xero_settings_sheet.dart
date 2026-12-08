import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/configure/widget/AppSwitch.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/services/xero_service.dart';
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
  late bool _paymentFeesEnabled;

  bool _isLoadingAccounts = false;
  bool _isSaving = false;
  String? _accountsError;
  List<XeroAccount> _paymentAccounts = [];
  List<XeroAccount> _expenseAccounts = [];
  String? _selectedPaymentAccountId;
  String? _selectedExpenseCode;

  @override
  void initState() {
    super.initState();
    _autoSync = _controller.accountingAutoSync.value;
    _paymentFeesEnabled = _controller.accountingPaymentFeesEnabled.value;
    _loadAccounts();
  }

  String _accountKey(XeroAccount acc) {
    if (acc.accountId.isNotEmpty) return acc.accountId;
    if (acc.code.isNotEmpty) return acc.code;
    return acc.name;
  }

  String _accountLabel(XeroAccount acc) {
    if (acc.code.isNotEmpty && acc.code != acc.accountId) {
      return '${acc.code} — ${acc.name}';
    }
    return acc.name;
  }

  Future<void> _loadAccounts() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    setState(() {
      _isLoadingAccounts = true;
      _accountsError = null;
    });

    try {
      final res = await XeroService.getPaymentAccounts(tenantId);
      final savedCode = res.selectedAccountCode ??
          _controller.accountingPaymentAccountCode.value;
      final savedId = _controller.accountingPaymentAccountId.value;

      XeroAccount? matched;
      if (savedCode.isNotEmpty) {
        matched = res.accounts.firstWhereOrNull(
          (a) =>
              (a.code.isNotEmpty && a.code == savedCode) ||
              a.accountId == savedCode,
        );
      }
      if (matched == null && savedId.isNotEmpty) {
        matched =
            res.accounts.firstWhereOrNull((a) => a.accountId == savedId);
      }
      if (matched == null && res.accounts.length == 1) {
        matched = res.accounts.first;
      }

      String? expenseCode = res.selectedExpenseAccountCode ??
          _controller.accountingExpenseAccountCode.value;
      if (expenseCode.isEmpty) expenseCode = null;
      if (expenseCode == null && res.expenseAccounts.length == 1) {
        final firstExp = res.expenseAccounts.first;
        expenseCode =
            firstExp.code.isNotEmpty ? firstExp.code : firstExp.accountId;
      }

      if (!mounted) return;
      setState(() {
        _paymentAccounts = res.accounts;
        _expenseAccounts = res.expenseAccounts;
        _selectedPaymentAccountId =
            matched != null ? _accountKey(matched) : null;
        _selectedExpenseCode = expenseCode;
        _isLoadingAccounts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingAccounts = false;
        _accountsError = e.toString();
      });
    }
  }

  Future<void> _saveSettings() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      if (_paymentAccounts.isNotEmpty &&
          _selectedPaymentAccountId != null &&
          _selectedPaymentAccountId!.isNotEmpty) {
        final selectedAcc = _paymentAccounts.firstWhereOrNull(
          (a) => _accountKey(a) == _selectedPaymentAccountId,
        );
        if (selectedAcc != null) {
          final paymentCode = selectedAcc.code.isNotEmpty
              ? selectedAcc.code
              : selectedAcc.accountId;
          await _controller.saveXeroAccountCodes(
            paymentAccountCode: paymentCode,
            expenseAccountCode: _selectedExpenseCode ??
                _controller.accountingExpenseAccountCode.value,
            paymentAccountId: selectedAcc.accountId,
            paymentAccountName: selectedAcc.name,
          );
        }
      }

      await _controller.updateAccountingSettings(
        autoSync: _autoSync,
        syncInvoicesOnly: _controller.accountingSyncInvoicesOnly.value,
        syncCustomers: _controller.accountingSyncCustomers.value,
        syncProducts: _controller.accountingSyncProducts.value,
        syncPayments: _controller.accountingSyncPayments.value,
        invoicePrefix: _controller.accountingInvoicePrefix.value,
        quotePrefix: _controller.accountingQuotePrefix.value,
        paymentFeesEnabled: _paymentFeesEnabled,
        paymentPercentageFee: _controller.accountingPaymentPercentageFee.value,
        paymentFixedFee: _controller.accountingPaymentFixedFee.value,
        expenseAccountCode: _selectedExpenseCode,
      );

      if (mounted) {
        Get.back();
        AppSnackbar().show(
          title: 'Success',
          message: 'Xero settings updated',
          position: SnackPosition.BOTTOM,
          type: SnackType.success,
        );
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to save Xero settings: $e',
        type: SnackType.error,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    const webPurple = Color(0xFF7C3AED);

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          constraints: const BoxConstraints(maxWidth: 500),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.MstrokeColor),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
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
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.MstrokeColor),
                        ),
                        child: Icon(
                          Icons.close,
                          size: 16,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 1. Auto-sync completed Jobs
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.MstrokeColor),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Auto-sync completed Jobs",
                              style: outfitMedium(
                                fontSize: 14,
                                color: theme.MprimaryText,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              "Automatically create invoices when jobs complete",
                              style: outfitRegular(
                                fontSize: 12,
                                color: theme.MsecondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      AppSwitch(
                        value: _autoSync,
                        onChanged: (val) => setState(() => _autoSync = val),
                        activeColor: white,
                        activeTrackColor: webPurple,
                        inactiveThumbColor: white,
                        inactiveTrackColor: theme.switchInactiveTrack,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 2. Payment Processing Fees
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.MstrokeColor),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Payment Processing Fees",
                        style: outfitMedium(
                          fontSize: 13,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      const SizedBox(height: 10),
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
                                const SizedBox(height: 3),
                                Text(
                                  "Automatically create expense for payment fees",
                                  style: outfitRegular(
                                    fontSize: 12,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          AppSwitch(
                            value: _paymentFeesEnabled,
                            onChanged: (val) =>
                                setState(() => _paymentFeesEnabled = val),
                            activeColor: white,
                            activeTrackColor: webPurple,
                            inactiveThumbColor: white,
                            inactiveTrackColor: theme.switchInactiveTrack,
                          ),
                        ],
                      ),
                      if (_paymentFeesEnabled) ...[
                        const SizedBox(height: 12),
                        Divider(color: theme.MstrokeColor, height: 1),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                "DayDone retrieves the actual Stripe fee for each Stripe payment and records it in Xero.",
                                style: outfitRegular(
                                  fontSize: 12,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: _isLoadingAccounts ? null : _loadAccounts,
                              child: Text(
                                _isLoadingAccounts ? "Refreshing..." : "Refresh",
                                style: outfitMedium(
                                  fontSize: 13,
                                  color: webPurple,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Stripe fee expense account",
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (_isLoadingAccounts && _expenseAccounts.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: LinearProgressIndicator(color: webPurple),
                          )
                        else if (_expenseAccounts.isEmpty)
                          Text(
                            "No active expense accounts found in Xero. Tap Refresh to reload.",
                            style: outfitRegular(
                              fontSize: 12,
                              color: Colors.orange,
                            ),
                          )
                        else
                          DropdownButtonFormField<String>(
                            key: ValueKey('exp_$_selectedExpenseCode'),
                            initialValue: _expenseAccounts.any(
                              (a) =>
                                  (a.code.isNotEmpty ? a.code : a.accountId) ==
                                  _selectedExpenseCode,
                            )
                                ? _selectedExpenseCode
                                : null,
                            isExpanded: true,
                            hint: Text(
                              "Select Stripe fee expense account...",
                              style: outfitRegular(
                                fontSize: 13,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(color: theme.MstrokeColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(color: theme.MstrokeColor),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: webPurple),
                              ),
                            ),
                            items: _expenseAccounts.map((acc) {
                              final val = acc.code.isNotEmpty
                                  ? acc.code
                                  : acc.accountId;
                              return DropdownMenuItem<String>(
                                value: val,
                                child: Text(
                                  _accountLabel(acc),
                                  style: outfitRegular(
                                    fontSize: 14,
                                    color: theme.MprimaryText,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (val) =>
                                setState(() => _selectedExpenseCode = val),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 3. Xero payment account
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.MstrokeColor),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Xero payment account",
                            style: outfitMedium(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                          GestureDetector(
                            onTap: _isLoadingAccounts ? null : _loadAccounts,
                            child: Text(
                              _isLoadingAccounts ? "Refreshing..." : "Refresh",
                              style: outfitMedium(
                                fontSize: 13,
                                color: webPurple,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        "Payments are posted to this active Xero bank/current account.",
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_isLoadingAccounts && _paymentAccounts.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: LinearProgressIndicator(color: webPurple),
                        )
                      else if (_accountsError != null &&
                          _paymentAccounts.isEmpty)
                        Text(
                          "Unable to load accounts. Tap Refresh to try again.",
                          style: outfitRegular(
                            fontSize: 12,
                            color: Colors.red,
                          ),
                        )
                      else if (_paymentAccounts.isEmpty)
                        Text(
                          "No eligible payment accounts found in Xero.",
                          style: outfitRegular(
                            fontSize: 12,
                            color: Colors.orange,
                          ),
                        )
                      else
                        DropdownButtonFormField<String>(
                          key: ValueKey('pay_$_selectedPaymentAccountId'),
                          initialValue: _paymentAccounts.any(
                            (a) => _accountKey(a) == _selectedPaymentAccountId,
                          )
                              ? _selectedPaymentAccountId
                              : null,
                          isExpanded: true,
                          hint: Text(
                            "Select Xero payment account...",
                            style: outfitRegular(
                              fontSize: 13,
                              color: theme.MsecondaryText,
                            ),
                          ),
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: webPurple),
                            ),
                          ),
                          items: _paymentAccounts.map((acc) {
                            return DropdownMenuItem<String>(
                              value: _accountKey(acc),
                              child: Text(
                                _accountLabel(acc),
                                style: outfitRegular(
                                  fontSize: 14,
                                  color: theme.MprimaryText,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            setState(() => _selectedPaymentAccountId = val);
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Footer: Cancel + Save
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _isSaving ? null : () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        side: BorderSide(color: theme.MstrokeColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        "Cancel",
                        style: outfitMedium(
                          fontSize: 14,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveSettings,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check, size: 16, color: Colors.white),
                      label: Text(
                        "Save",
                        style: outfitMedium(fontSize: 14, color: white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: webPurple,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
