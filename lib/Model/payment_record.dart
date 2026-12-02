import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentRecord {
  final String paymentRecordId;
  final double amount;
  final String currency;
  final String paymentMethod;
  final String status;
  final String type;
  final DateTime? createdAt;
  final DateTime? recordedAt;
  final String? recordedBy;
  final String? invoiceType;
  final String? invoiceDocumentId;
  final Map<String, dynamic>? invoiceAllocation;
  final Map<String, dynamic>? providerMetadata;
  final String? notes;
  final String? referenceNumber;

  PaymentRecord({
    required this.paymentRecordId,
    required this.amount,
    this.currency = 'GBP',
    required this.paymentMethod,
    this.status = 'succeeded',
    this.type = 'manual',
    this.createdAt,
    this.recordedAt,
    this.recordedBy,
    this.invoiceType,
    this.invoiceDocumentId,
    this.invoiceAllocation,
    this.providerMetadata,
    this.notes,
    this.referenceNumber,
  });

  /// Reads invoiceAllocation.invoiceType first, falling back to invoiceType (F11)
  String get effectiveInvoiceType {
    if (invoiceAllocation != null && invoiceAllocation!['invoiceType'] != null) {
      final allocType = invoiceAllocation!['invoiceType'].toString();
      if (allocType.isNotEmpty) return allocType;
    }
    return invoiceType ?? 'full';
  }

  /// Informational Xero sync status from providerMetadata
  String? get xeroSyncStatus =>
      providerMetadata?['xeroSyncStatus']?.toString();

  String? get xeroPaymentId =>
      providerMetadata?['xeroPaymentId']?.toString();

  String? get xeroSyncError =>
      providerMetadata?['xeroSyncError']?.toString();

  factory PaymentRecord.fromMap(Map<String, dynamic> map) {
    DateTime? parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String && val.isNotEmpty) return DateTime.tryParse(val);
      return null;
    }

    return PaymentRecord(
      paymentRecordId: map['paymentRecordId']?.toString() ?? '',
      amount: (map['amount'] as num? ?? 0.0).toDouble(),
      currency: map['currency']?.toString() ?? 'GBP',
      paymentMethod: map['paymentMethod']?.toString() ?? 'manual',
      status: map['status']?.toString() ?? 'succeeded',
      type: map['type']?.toString() ?? 'manual',
      createdAt: parseDate(map['createdAt']),
      recordedAt: parseDate(map['recordedAt']),
      recordedBy: map['recordedBy']?.toString(),
      invoiceType: map['invoiceType']?.toString(),
      invoiceDocumentId: map['invoiceDocumentId']?.toString(),
      invoiceAllocation: map['invoiceAllocation'] is Map
          ? Map<String, dynamic>.from(map['invoiceAllocation'])
          : null,
      providerMetadata: map['providerMetadata'] is Map
          ? Map<String, dynamic>.from(map['providerMetadata'])
          : null,
      notes: map['notes']?.toString(),
      referenceNumber: map['referenceNumber']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    'paymentRecordId': paymentRecordId,
    'amount': amount,
    'currency': currency,
    'paymentMethod': paymentMethod,
    'status': status,
    'type': type,
    if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
    if (recordedAt != null) 'recordedAt': Timestamp.fromDate(recordedAt!),
    if (recordedBy != null && recordedBy!.isNotEmpty) 'recordedBy': recordedBy,
    if (invoiceType != null && invoiceType!.isNotEmpty) 'invoiceType': invoiceType,
    if (invoiceDocumentId != null && invoiceDocumentId!.isNotEmpty)
      'invoiceDocumentId': invoiceDocumentId,
    if (invoiceAllocation != null) 'invoiceAllocation': invoiceAllocation,
    if (providerMetadata != null) 'providerMetadata': providerMetadata,
    if (notes != null && notes!.isNotEmpty) 'notes': notes,
    if (referenceNumber != null && referenceNumber!.isNotEmpty)
      'referenceNumber': referenceNumber,
  };
}
