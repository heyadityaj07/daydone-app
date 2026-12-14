import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/model/xero_sync_report.dart';

export 'package:day_done/model/xero_sync_report.dart';

class XeroAccount {
  final String code;
  final String name;
  final String accountId;
  final String type;
  final String status;
  final bool enablePaymentsToAccount;
  final String currencyCode;

  XeroAccount({
    required this.code,
    required this.name,
    required this.accountId,
    required this.type,
    required this.status,
    this.enablePaymentsToAccount = false,
    this.currencyCode = 'GBP',
  });

  factory XeroAccount.fromMap(Map<String, dynamic> map) {
    return XeroAccount(
      code: map['code']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      accountId: (map['accountId'] ?? map['accountID'] ?? map['AccountID'] ?? map['id'])
              ?.toString() ??
          '',
      type: map['type']?.toString() ?? '',
      status: map['status']?.toString() ?? '',
      enablePaymentsToAccount: map['enablePaymentsToAccount'] == true,
      currencyCode: map['currencyCode']?.toString() ?? 'GBP',
    );
  }
}

class XeroPaymentAccountsResult {
  final List<XeroAccount> accounts;
  final List<XeroAccount> expenseAccounts;
  final String? selectedAccountCode;
  final String? selectedExpenseAccountCode;

  XeroPaymentAccountsResult({
    required this.accounts,
    required this.expenseAccounts,
    this.selectedAccountCode,
    this.selectedExpenseAccountCode,
  });

  factory XeroPaymentAccountsResult.fromMap(Map<String, dynamic> map) {
    List<XeroAccount> parseList(dynamic raw) {
      if (raw is List) {
        return raw
            .whereType<Map>()
            .map((m) => XeroAccount.fromMap(Map<String, dynamic>.from(m)))
            .toList();
      }
      return [];
    }

    return XeroPaymentAccountsResult(
      accounts: parseList(map['accounts']),
      expenseAccounts: parseList(map['expenseAccounts']),
      selectedAccountCode: map['selectedAccountCode']?.toString(),
      selectedExpenseAccountCode: map['selectedExpenseAccountCode']?.toString(),
    );
  }
}

/// The account in Xero matching the saved payment account, or null when it is
/// no longer there.
XeroAccount? findXeroAccount(
  List<XeroAccount> accounts, {
  required String savedId,
  required String savedCode,
}) {
  // The backend posts to the saved id when there is one, so it wins over a code.
  for (final account in accounts) {
    if (savedId.isNotEmpty && account.accountId == savedId) return account;
  }
  for (final account in accounts) {
    if (savedCode.isNotEmpty &&
        (account.code == savedCode || account.accountId == savedCode)) {
      return account;
    }
  }
  return null;
}

/// The value a fee (expense) account is saved and selected by.
String xeroExpenseKey(XeroAccount account) =>
    account.code.isNotEmpty ? account.code : account.accountId;

/// The saved fee account if Xero still offers it, the only one on offer
/// otherwise, or null.
String? resolveXeroExpenseCode(List<XeroAccount> accounts, String savedCode) {
  if (accounts.any((a) => xeroExpenseKey(a) == savedCode)) return savedCode;
  return accounts.length == 1 ? xeroExpenseKey(accounts.first) : null;
}

/// Why the account choices cannot be saved yet, or null. Follows the web's
/// accounting settings dialog.
String? xeroAccountSelectionError({
  required List<XeroAccount> paymentAccounts,
  required bool hasPaymentAccount,
  required bool feesEnabled,
  required List<XeroAccount> expenseAccounts,
  required String? expenseCode,
}) {
  if (paymentAccounts.isNotEmpty && !hasPaymentAccount) {
    return 'Choose a Xero payment account before saving.';
  }
  if (feesEnabled && expenseAccounts.isNotEmpty && (expenseCode ?? '').isEmpty) {
    return 'Choose a Stripe fee expense account before saving.';
  }
  return null;
}

/// Where the backend sends the owner after Xero sign-in: the app-link site of
/// the Firebase project the app is talking to, so staging and production never
/// cross. Null for any other project, which leaves the backend's own default.
String? xeroReturnUrl(String projectId) => switch (projectId) {
      'daydone-testing' => 'https://daydone-testing.web.app',
      'daydone-83ae0' => 'https://daydone-83ae0.web.app',
      _ => null,
    };

/// What to tell the owner when the Xero connect flow returns an error, or null
/// when [params] is not such a return. Follows the web's profile page.
String? accountingRedirectError(Map<String, String> params) {
  if (params['accounting'] != 'error') return null;
  if (params['code'] == 'xero_org_already_connected') {
    return 'This Xero organisation is already connected to another DayDone account. '
        'Each Xero organisation can only be connected to one DayDone account. '
        'If you believe this is a mistake, please contact DayDone support.';
  }
  final provider = switch (params['provider']) {
    'quickbooks' => 'QuickBooks',
    'xero' => 'Xero',
    _ => 'accounting software',
  };
  final message = params['message'];
  return message == null || message.isEmpty
      ? 'Failed to connect $provider'
      : 'Failed to connect $provider: $message';
}

class XeroCallFailure implements Exception {
  final String code;
  final String message;
  final bool isRetryable;

  XeroCallFailure({
    required this.code,
    required this.message,
    this.isRetryable = false,
  });

  @override
  String toString() => message;
}

class XeroService {
  static FirebaseFunctions get _functions =>
      FirebaseFunctions.instanceFor(region: 'us-central1');

  static XeroCallFailure _mapException(Object error) {
    if (error is FirebaseFunctionsException) {
      final code = error.code;
      final msg = error.message ?? error.toString();
      final bool retryable = code == 'unavailable' || code == 'deadline-exceeded';
      return XeroCallFailure(code: code, message: msg, isRetryable: retryable);
    }
    return XeroCallFailure(
      code: 'unknown',
      message: error.toString(),
      isRetryable: false,
    );
  }

  /// Fetches eligible payment and expense accounts from Xero
  static Future<XeroPaymentAccountsResult> getPaymentAccounts(String tenantId) async {
    try {
      final callable = _functions.httpsCallable('getXeroPaymentAccounts');
      final result = await callable.call({'tenantId': tenantId});
      final data = Map<String, dynamic>.from(result.data as Map);
      return XeroPaymentAccountsResult.fromMap(data);
    } catch (e) {
      throw _mapException(e);
    }
  }

  /// Initiates Xero OAuth and returns the authUrl
  static Future<String> initiateAuth(String tenantId, {String? frontendUrl}) async {
    try {
      final callable = _functions.httpsCallable('initiateXeroAuth');
      final result = await callable.call({
        'tenantId': tenantId,
        if (frontendUrl != null && frontendUrl.isNotEmpty) 'frontendUrl': frontendUrl,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      return data['authUrl']?.toString() ?? '';
    } catch (e) {
      throw _mapException(e);
    }
  }

  /// Disconnects Xero integration for the tenant
  static Future<void> disconnect(String tenantId) async {
    try {
      final callable = _functions.httpsCallable('disconnectXero');
      await callable.call({'tenantId': tenantId});
    } catch (e) {
      throw _mapException(e);
    }
  }

  /// Re-queues payment fee sync after settings change
  static Future<int> retryFeeSync(String tenantId) async {
    try {
      final callable = _functions.httpsCallable('retryXeroFeeSync');
      final result = await callable.call({'tenantId': tenantId});
      final data = Map<String, dynamic>.from(result.data as Map);
      return (data['requeued'] as num? ?? 0).toInt();
    } catch (e) {
      return 0;
    }
  }

  /// Legacy manual job-level sync
  static Future<XeroSyncResult> syncJob({
    required String tenantId,
    required String jobId,
  }) async {
    try {
      final callable = _functions.httpsCallable('syncJobToXero');
      final result = await callable.call({
        'tenantId': tenantId,
        'jobId': jobId,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      return XeroSyncResult.fromMap(data);
    } catch (e) {
      throw _mapException(e);
    }
  }

  /// Modern invoice-scoped manual sync or recovery
  static Future<XeroSyncResult> syncInvoice({
    required String tenantId,
    required String jobId,
    required String invoiceId,
    bool recovery = false,
  }) async {
    try {
      final callable = _functions.httpsCallable('syncJobToXero');
      final result = await callable.call({
        'tenantId': tenantId,
        'jobId': jobId,
        'invoiceId': invoiceId,
        if (recovery) 'recovery': true,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      return XeroSyncResult.fromMap(data);
    } catch (e) {
      throw _mapException(e);
    }
  }
}
