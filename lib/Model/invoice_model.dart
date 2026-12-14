import 'package:cloud_firestore/cloud_firestore.dart';

class InvoiceTracking {
  final String? status;
  final String? messageId;

  InvoiceTracking({this.status, this.messageId});

  factory InvoiceTracking.fromMap(Map<String, dynamic> map) {
    return InvoiceTracking(
      status: map['status']?.toString(),
      messageId: map['messageId']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    if (status != null) 'status': status,
    if (messageId != null) 'messageId': messageId,
  };
}

class InvoiceFinancials {
  final double totalNet;
  final double totalVAT;
  final double amountPaid;
  final double amountDue;
  final String currency;

  InvoiceFinancials({
    this.totalNet = 0.0,
    this.totalVAT = 0.0,
    this.amountPaid = 0.0,
    this.amountDue = 0.0,
    this.currency = 'GBP',
  });

  factory InvoiceFinancials.fromMap(Map<String, dynamic> map) {
    return InvoiceFinancials(
      totalNet: (map['totalNet'] as num? ?? 0.0).toDouble(),
      totalVAT: (map['totalVAT'] as num? ?? 0.0).toDouble(),
      amountPaid: (map['amountPaid'] as num? ?? 0.0).toDouble(),
      amountDue: (map['amountDue'] as num? ?? 0.0).toDouble(),
      currency: map['currency']?.toString() ?? 'GBP',
    );
  }

  Map<String, dynamic> toMap() => {
    'totalNet': totalNet,
    'totalVAT': totalVAT,
    'amountPaid': amountPaid,
    'amountDue': amountDue,
    'currency': currency,
  };
}

class InvoiceAccountingSync {
  final String? provider;
  final String? status;
  final bool synced;
  final String? xeroInvoiceId;
  final String? xeroOrganisationId;
  final String? xeroInvoiceNumber;
  final String? xeroContactId;
  final String? invoiceStatus;
  final DateTime? syncedAt;
  final String? xeroUpdatedAt;
  final DateTime? lastXeroPaymentReconciledAt;
  final String? lastError;
  final Map<String, dynamic>? lastErrorDiagnostics;
  final DateTime? lastAttemptAt;
  final int attemptCount;
  final bool retryable;
  final DateTime? nextAttemptAt;
  final String? claimId;
  final DateTime? claimedAt;
  final String? lastKnownXeroInvoiceId;
  final String? lastKnownXeroOrganisationId;

  InvoiceAccountingSync({
    this.provider,
    this.status,
    this.synced = false,
    this.xeroInvoiceId,
    this.xeroOrganisationId,
    this.xeroInvoiceNumber,
    this.xeroContactId,
    this.invoiceStatus,
    this.syncedAt,
    this.xeroUpdatedAt,
    this.lastXeroPaymentReconciledAt,
    this.lastError,
    this.lastErrorDiagnostics,
    this.lastAttemptAt,
    this.attemptCount = 0,
    this.retryable = false,
    this.nextAttemptAt,
    this.claimId,
    this.claimedAt,
    this.lastKnownXeroInvoiceId,
    this.lastKnownXeroOrganisationId,
  });

  factory InvoiceAccountingSync.fromMap(Map<String, dynamic> map) {
    DateTime? parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String && val.isNotEmpty) return DateTime.tryParse(val);
      return null;
    }

    return InvoiceAccountingSync(
      provider: map['provider']?.toString(),
      status: map['status']?.toString(),
      synced: map['synced'] == true,
      xeroInvoiceId: map['xeroInvoiceId']?.toString(),
      xeroOrganisationId: map['xeroOrganisationId']?.toString(),
      xeroInvoiceNumber: map['xeroInvoiceNumber']?.toString(),
      xeroContactId: map['xeroContactId']?.toString(),
      invoiceStatus: map['invoiceStatus']?.toString(),
      syncedAt: parseDate(map['syncedAt']),
      xeroUpdatedAt: map['xeroUpdatedAt']?.toString(),
      lastXeroPaymentReconciledAt: parseDate(map['lastXeroPaymentReconciledAt']),
      lastError: map['lastError']?.toString(),
      lastErrorDiagnostics: map['lastErrorDiagnostics'] is Map
          ? Map<String, dynamic>.from(map['lastErrorDiagnostics'])
          : null,
      lastAttemptAt: parseDate(map['lastAttemptAt']),
      attemptCount: (map['attemptCount'] as num? ?? 0).toInt(),
      retryable: map['retryable'] == true,
      nextAttemptAt: parseDate(map['nextAttemptAt']),
      claimId: map['claimId']?.toString(),
      claimedAt: parseDate(map['claimedAt']),
      lastKnownXeroInvoiceId: map['lastKnownXeroInvoiceId']?.toString(),
      lastKnownXeroOrganisationId: map['lastKnownXeroOrganisationId']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    if (provider != null) 'provider': provider,
    if (status != null) 'status': status,
    'synced': synced,
    if (xeroInvoiceId != null) 'xeroInvoiceId': xeroInvoiceId,
    if (xeroOrganisationId != null) 'xeroOrganisationId': xeroOrganisationId,
    if (xeroInvoiceNumber != null) 'xeroInvoiceNumber': xeroInvoiceNumber,
    if (xeroContactId != null) 'xeroContactId': xeroContactId,
    if (invoiceStatus != null) 'invoiceStatus': invoiceStatus,
    if (syncedAt != null) 'syncedAt': Timestamp.fromDate(syncedAt!),
    if (xeroUpdatedAt != null) 'xeroUpdatedAt': xeroUpdatedAt,
    if (lastXeroPaymentReconciledAt != null)
      'lastXeroPaymentReconciledAt': Timestamp.fromDate(lastXeroPaymentReconciledAt!),
    if (lastError != null) 'lastError': lastError,
    if (lastErrorDiagnostics != null) 'lastErrorDiagnostics': lastErrorDiagnostics,
    if (lastAttemptAt != null) 'lastAttemptAt': Timestamp.fromDate(lastAttemptAt!),
    'attemptCount': attemptCount,
    'retryable': retryable,
    if (nextAttemptAt != null) 'nextAttemptAt': Timestamp.fromDate(nextAttemptAt!),
    if (claimId != null) 'claimId': claimId,
    if (claimedAt != null) 'claimedAt': Timestamp.fromDate(claimedAt!),
  };
}

class InvoiceDocumentModel {
  final String id;
  final String? tenantId;
  final String? jobId;
  final String? customerId;
  final String invoiceType; // 'full' | 'deposit' | 'final'
  final String invoiceNumber;
  final DateTime? issuedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? invoiceTitle;
  final List<String>? jobIds;
  final InvoiceTracking? tracking;
  final InvoiceFinancials? financials;
  final InvoiceAccountingSync? accountingSync;

  /// A deposit revenue-attribution record (`type: 'deposit'`, no
  /// `invoiceType`). It shares the collection but is never an invoice.
  final bool isRevenueStub;

  /// False for older documents that never stored `invoiceType`, which then
  /// reads as 'full'.
  final bool hasStoredType;

  InvoiceDocumentModel({
    required this.id,
    this.tenantId,
    this.jobId,
    this.customerId,
    this.invoiceType = 'full',
    this.invoiceNumber = '',
    this.issuedAt,
    this.createdAt,
    this.updatedAt,
    this.invoiceTitle,
    this.jobIds,
    this.tracking,
    this.financials,
    this.accountingSync,
    this.isRevenueStub = false,
    this.hasStoredType = true,
  });

  factory InvoiceDocumentModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return InvoiceDocumentModel.fromMap(data, id: doc.id);
  }

  factory InvoiceDocumentModel.fromMap(Map<String, dynamic> data, {String? id}) {
    DateTime? parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String && val.isNotEmpty) return DateTime.tryParse(val);
      return null;
    }

    return InvoiceDocumentModel(
      id: id ?? data['id']?.toString() ?? '',
      tenantId: data['tenantId']?.toString(),
      jobId: data['jobId']?.toString(),
      customerId: data['customerId']?.toString(),
      isRevenueStub: data['type'] == 'deposit' && data['invoiceType'] == null,
      hasStoredType: data['invoiceType'] != null,
      invoiceType: data['invoiceType']?.toString() ?? 'full',
      invoiceNumber: data['invoiceNumber']?.toString() ?? '',
      issuedAt: parseDate(data['issuedAt']),
      createdAt: parseDate(data['createdAt']),
      updatedAt: parseDate(data['updatedAt']),
      invoiceTitle: data['invoiceTitle']?.toString(),
      jobIds: data['jobIds'] is List
          ? List<String>.from((data['jobIds'] as List).map((e) => e.toString()))
          : null,
      tracking: data['tracking'] is Map
          ? InvoiceTracking.fromMap(Map<String, dynamic>.from(data['tracking']))
          : null,
      financials: data['financials'] is Map
          ? InvoiceFinancials.fromMap(Map<String, dynamic>.from(data['financials']))
          : null,
      accountingSync: data['accountingSync'] is Map
          ? InvoiceAccountingSync.fromMap(Map<String, dynamic>.from(data['accountingSync']))
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
    if (tenantId != null) 'tenantId': tenantId,
    if (jobId != null) 'jobId': jobId,
    if (customerId != null) 'customerId': customerId,
    'invoiceType': invoiceType,
    'invoiceNumber': invoiceNumber,
    if (issuedAt != null) 'issuedAt': Timestamp.fromDate(issuedAt!),
    if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
    if (updatedAt != null) 'updatedAt': Timestamp.fromDate(updatedAt!),
    if (invoiceTitle != null) 'invoiceTitle': invoiceTitle,
    if (jobIds != null) 'jobIds': jobIds,
    if (tracking != null) 'tracking': tracking!.toMap(),
    if (financials != null) 'financials': financials!.toMap(),
    if (accountingSync != null) 'accountingSync': accountingSync!.toMap(),
  };
}
