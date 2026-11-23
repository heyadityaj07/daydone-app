import 'dart:io';

void main() {
  var content = File('lib/controller/owner/job/job_details_controller.dart').readAsStringSync();
  
  final oldMethod = '''  Future<void> updateOverallDiscount(String? type, double? value) async {
    final job = jobData.value;
    if (job == null) return;
    try {
      isLoading.value = true;
      await _db.collection('jobs').doc(job.id).update({
        'discountType': type,
        'discountValue': value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      jobData.value = job.copyWith(discountType: type, discountValue: value);
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update discount",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }''';

  final newMethod = '''  void updateOverallDiscount(String? type, double? value) {
    if (type != null) {
      markUnsavedChange('discountType', type);
    }
    if (value != null) {
      markUnsavedChange('discountValue', value);
    }
  }''';

  content = content.replaceFirst(oldMethod, newMethod);
  File('lib/controller/owner/job/job_details_controller.dart').writeAsStringSync(content);
  print("Updated job_details_controller.dart");
}
