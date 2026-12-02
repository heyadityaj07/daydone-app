import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/model/invoice_model.dart';
import 'package:day_done/model/xero_sync_state.dart';

class PaymentIdentityService {
  static final Random _random = Random.secure();

  /// Canonical paymentRecordId format: pay_{epochMs}_{randomHex}
  static String createPaymentRecordId([String prefix = 'pay']) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomPart = _random.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return '${prefix}_${timestamp}_$randomPart';
  }

  /// Canonical invoiceAllocation builder mirroring paymentIdentity.js
  static Map<String, dynamic> buildInvoiceAllocation({
    String? invoiceDocumentId,
    required String invoiceType,
    String? reason,
  }) {
    final bool resolved =
        invoiceDocumentId != null && invoiceDocumentId.trim().isNotEmpty;
    return {
      'status': resolved ? 'resolved' : 'unresolved',
      'invoiceDocumentId': resolved ? invoiceDocumentId.trim() : null,
      'invoiceType': invoiceType,
      if (!resolved && reason != null) 'reason': reason,
    };
  }

  /// Canonical providerMetadata builder
  static Map<String, dynamic> buildProviderMetadata({
    String provider = 'daydone',
  }) {
    return {
      'provider': provider,
    };
  }

  /// Resolves the canonical invoice document for a job payment.
  /// Exactly one issued, syncable invoice of matching type must exist.
  /// If 0 or >1 match, returns null to ensure safe 'unresolved' allocation (F2).
  static Future<Map<String, dynamic>?> selectPaymentInvoice({
    required String jobId,
    required String tenantId,
    required String invoiceType,
  }) async {
    if (jobId.isEmpty || tenantId.isEmpty) return null;

    try {
      final snap = await FirebaseFirestore.instance
          .collection('invoices')
          .where('tenantId', isEqualTo: tenantId)
          .where('jobId', isEqualTo: jobId)
          .get();

      final matching = <InvoiceDocumentModel>[];
      for (var doc in snap.docs) {
        final inv = InvoiceDocumentModel.fromFirestore(doc);
        if (isInvoiceSyncable(inv) &&
            inv.invoiceType.toLowerCase() == invoiceType.toLowerCase()) {
          matching.add(inv);
        }
      }

      if (matching.length == 1) {
        return {
          'invoiceDocumentId': matching.first.id,
          'invoice': matching.first,
        };
      }

      // If no exact type match, check if there's exactly one general issued invoice for the job
      if (matching.isEmpty) {
        final allSyncable = snap.docs
            .map((d) => InvoiceDocumentModel.fromFirestore(d))
            .where(isInvoiceSyncable)
            .toList();
        if (allSyncable.length == 1) {
          return {
            'invoiceDocumentId': allSyncable.first.id,
            'invoice': allSyncable.first,
          };
        }
      }

      return null;
    } catch (e) {
      return null;
    }
  }
}
