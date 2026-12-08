import 'package:cloud_functions/cloud_functions.dart';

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

class XeroSyncResult {
  final bool success;
  final String? invoiceId;
  final String? customerId;
  final String? status;
  final String? reason;
  final String? message;

  XeroSyncResult({
    required this.success,
    this.invoiceId,
    this.customerId,
    this.status,
    this.reason,
    this.message,
  });

  factory XeroSyncResult.fromMap(Map<String, dynamic> map) {
    return XeroSyncResult(
      success: map['success'] == true,
      invoiceId: map['invoiceId']?.toString(),
      customerId: map['customerId']?.toString(),
      status: map['status']?.toString(),
      reason: map['reason']?.toString(),
      message: map['message']?.toString(),
    );
  }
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
