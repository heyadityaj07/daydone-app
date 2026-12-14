import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/model/payment_update.dart';

/// Reads the job and writes its payment fields in one transaction.
Future<Map<String, dynamic>> updateJobPayments(
  FirebaseFirestore db,
  String jobId,
  Map<String, dynamic> Function(Map<String, dynamic> job) change, {
  String tenantId = '',
}) {
  final ref = db.collection('jobs').doc(jobId);
  Future<Map<String, dynamic>> attempt() => db.runTransaction((transaction) async {
    final job = (await transaction.get(ref)).data();
    if (job == null) throw PaymentUpdateException('Job not found');
    if (tenantId.isNotEmpty && job['tenantId'] != tenantId) {
      throw PaymentUpdateException('This job belongs to a different business.');
    }
    final fields = change(job);
    transaction.update(ref, {
      ...fields,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return fields;
  });
  return _retryWhenUnavailable(attempt);
}

/// A network switch can drop the connection mid-transaction, which fails it
/// with `unavailable`. Try again before reporting that to the user.
Future<T> _retryWhenUnavailable<T>(Future<T> Function() run) async {
  for (var tries = 1; ; tries++) {
    try {
      return await run();
    } on FirebaseException catch (e) {
      if (e.code != 'unavailable' || tries == 3) rethrow;
      await Future<void>.delayed(Duration(seconds: tries));
    }
  }
}
