import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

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

  /// The one invoice of this job, tenant and type among [docs], or null. As on
  /// the web, it never falls back to an invoice of another type.
  static String? matchPaymentInvoice(
    Map<String, Map<String, dynamic>> docs, {
    required String jobId,
    required String tenantId,
    required String invoiceType,
  }) {
    final matches = docs.entries
        .where(
          (d) =>
              d.value['jobId'] == jobId &&
              d.value['tenantId'] == tenantId &&
              d.value['invoiceType'] == invoiceType,
        )
        .toList();
    return matches.length == 1 ? matches.first.key : null;
  }

  /// Resolves the invoice document for a job payment. Null leaves the
  /// allocation 'unresolved'.
  static Future<String?> selectPaymentInvoice({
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
      return matchPaymentInvoice(
        {for (final d in snap.docs) d.id: d.data()},
        jobId: jobId,
        tenantId: tenantId,
        invoiceType: invoiceType,
      );
    } catch (e) {
      return null;
    }
  }
}
