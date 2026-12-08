import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/services/xero_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class XeroPaymentAccountsSheet extends StatefulWidget {
  const XeroPaymentAccountsSheet({super.key});

  @override
  State<XeroPaymentAccountsSheet> createState() =>
      _XeroPaymentAccountsSheetState();
}

class _XeroPaymentAccountsSheetState extends State<XeroPaymentAccountsSheet> {
  final EditProfileController _profileController =
      Get.find<EditProfileController>();

  bool _isLoading = true;
  String? _errorMessage;
  List<XeroAccount> _paymentAccounts = [];
  List<XeroAccount> _expenseAccounts = [];

  String? _selectedPaymentAccountId;
  String? _selectedExpenseCode;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Tenant not found';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await XeroService.getPaymentAccounts(tenantId);
      setState(() {
        _paymentAccounts = res.accounts;
        _expenseAccounts = res.expenseAccounts;

        final savedCode = res.selectedAccountCode ??
            _profileController.accountingPaymentAccountCode.value;
        final savedId = _profileController.accountingPaymentAccountId.value;

        XeroAccount? matched;
        if (savedCode.isNotEmpty) {
          matched = _paymentAccounts.firstWhereOrNull(
            (a) =>
                (a.code.isNotEmpty && a.code == savedCode) ||
                a.accountId == savedCode,
          );
        }
        if (matched == null && savedId.isNotEmpty) {
          matched =
              _paymentAccounts.firstWhereOrNull((a) => a.accountId == savedId);
        }
        if (matched == null && _paymentAccounts.length == 1) {
          matched = _paymentAccounts.first;
        }

        _selectedPaymentAccountId = matched != null
            ? (matched.accountId.isNotEmpty
                ? matched.accountId
                : (matched.code.isNotEmpty ? matched.code : matched.name))
            : null;

        _selectedExpenseCode = res.selectedExpenseAccountCode ??
            _profileController.accountingExpenseAccountCode.value;
        if (_selectedExpenseCode != null && _selectedExpenseCode!.isEmpty) {
          _selectedExpenseCode = null;
        }
        if (_selectedExpenseCode == null && _expenseAccounts.length == 1) {
          _selectedExpenseCode = _expenseAccounts.first.code.isNotEmpty
              ? _expenseAccounts.first.code
              : _expenseAccounts.first.accountId;
        }

        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _saveSelection() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    if (_paymentAccounts.isNotEmpty &&
        (_selectedPaymentAccountId == null || _selectedPaymentAccountId!.isEmpty)) {
      AppSnackbar().show(
        title: 'Selection Required',
        message: 'Please select a payment account for Xero sync.',
        type: SnackType.warning,
      );
      return;
    }

    final selectedAcc = _paymentAccounts.firstWhereOrNull(
      (a) =>
          (a.accountId.isNotEmpty
              ? a.accountId
              : (a.code.isNotEmpty ? a.code : a.name)) ==
          _selectedPaymentAccountId,
    );
    final paymentCode = (selectedAcc != null && selectedAcc.code.isNotEmpty)
        ? selectedAcc.code
        : (selectedAcc?.accountId ?? '');
    final paymentAccountId = selectedAcc?.accountId ?? '';
    final paymentAccountName = selectedAcc?.name ?? '';

    setState(() => _isSaving = true);
    try {
      await _profileController.saveXeroAccountCodes(
        paymentAccountCode: paymentCode,
        expenseAccountCode: _selectedExpenseCode ?? '',
        paymentAccountId: paymentAccountId,
        paymentAccountName: paymentAccountName,
      );

      // Best-effort fee sync re-queue if fees enabled
      try {
        await XeroService.retryFeeSync(tenantId);
      } catch (_) {}

      if (mounted) {
        Get.back();
        AppSnackbar().show(
          title: 'Success',
          message: 'Xero payment account updated successfully',
          type: SnackType.success,
        );
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to save account selection: $e',
        type: SnackType.error,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final bool feesEnabled =
        _profileController.accountingPaymentFeesEnabled.value;

    return Container(
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      child: Container(
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Xero Payment Accounts',
                      style: outfitBold(fontSize: 18, color: theme.MprimaryText),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.refresh, color: theme.MsecondaryText),
                    onPressed: _isLoading ? null : _loadAccounts,
                  ),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: theme.MsecondaryBackground,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.close,
                          size: 20, color: theme.MsecondaryText),
                    ),
                  ),
                ],
              ),
              8.height,
              Text(
                'Select the Xero account where payments taken in DayDone will be recorded.',
                style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
              ),
              20.height,

              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: CircularProgressIndicator(color: primary),
                  ),
                )
              else if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.error_outline,
                              color: Colors.red, size: 18),
                          8.width,
                          Expanded(
                            child: Text(
                              'Unable to load Xero accounts',
                              style: outfitMedium(
                                  fontSize: 14, color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                      6.height,
                      Text(
                        _errorMessage!,
                        style: outfitRegular(fontSize: 12, color: theme.MprimaryText),
                      ),
                      12.height,
                      ElevatedButton(
                        onPressed: _loadAccounts,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Try Again',
                            style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                )
              else if (_paymentAccounts.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline,
                          color: Colors.orange, size: 20),
                      12.width,
                      Expanded(
                        child: Text(
                          'No eligible payment account found in your Xero organization.\n\nIn Xero, please ensure an active Bank account exists, or open Accounting > Chart of Accounts, select your account, and enable "Enable payments to this account".',
                          style: outfitRegular(
                              fontSize: 13, color: theme.MprimaryText),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                Text(
                  'PAYMENT ACCOUNT (BANK / ASSET)',
                  style: outfitBold(fontSize: 12, color: theme.MsecondaryText),
                ),
                8.height,
                ..._paymentAccounts.map((acc) {
                  final String radioValue = acc.accountId.isNotEmpty
                      ? acc.accountId
                      : (acc.code.isNotEmpty ? acc.code : acc.name);
                  final bool isSelected =
                      _selectedPaymentAccountId == radioValue;
                  final String displayName = acc.code.isNotEmpty
                      ? '${acc.code} — ${acc.name}'
                      : acc.name;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? primary.withValues(alpha: 0.06)
                          : theme.McardBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? primary : theme.MstrokeColor,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: RadioListTile<String>(
                      value: radioValue,
                      groupValue: _selectedPaymentAccountId,
                      activeColor: primary,
                      onChanged: (val) {
                        setState(() => _selectedPaymentAccountId = val);
                      },
                      title: Text(
                        displayName,
                        style: outfitMedium(
                          fontSize: 14,
                          color: theme.MprimaryText,
                        ),
                      ),
                      subtitle: Text(
                        'Type: ${acc.type} • Currency: ${acc.currencyCode}',
                        style: outfitRegular(
                          fontSize: 11,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ),
                  );
                }),
                if (feesEnabled) ...[
                  20.height,
                  Text(
                    'EXPENSE ACCOUNT FOR FEES',
                    style: outfitBold(fontSize: 12, color: theme.MsecondaryText),
                  ),
                  8.height,
                  DropdownButtonFormField<String>(
                    key: ValueKey(_selectedExpenseCode),
                    initialValue: _selectedExpenseCode,
                    decoration: InputDecoration(
                      hintText: 'Select Expense Account...',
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
                        borderSide: const BorderSide(color: primary),
                      ),
                    ),
                    items: _expenseAccounts.map((acc) {
                      final val =
                          acc.code.isNotEmpty ? acc.code : acc.accountId;
                      final String displayName = acc.code.isNotEmpty
                          ? '${acc.code} — ${acc.name}'
                          : acc.name;
                      return DropdownMenuItem<String>(
                        value: val,
                        child: Text(
                          displayName,
                          style: outfitRegular(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() => _selectedExpenseCode = val);
                    },
                  ),
                ],
                24.height,
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveSelection,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSaving
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            'Save Account Selection',
                            style: outfitMedium(fontSize: 15, color: Colors.white),
                          ),
                  ),
                ),
              ],
              SizedBox(height: MediaQuery.of(context).padding.bottom + 12),
            ],
          ),
        ),
      ),
    );
  }
}
