import 'dart:io';

void main() {
  var content = File('lib/controller/owner/job/job_details_controller.dart').readAsStringSync();
  
  final oldGetter = '''  double get remainingAmount {
    if (jobData.value == null) return 0.0;
    return jobData.value!.totalAmount - amountPaid;
  }''';

  final newGetter = '''  double get remainingAmount {
    final job = jobData.value;
    if (job == null) return 0.0;
    
    double rawTotal = job.totalAmount;
    final breakdown = calculateJobVATBreakdown();
    if (breakdown != null && breakdown['gross'] != null) {
      rawTotal = breakdown['gross'];
    }
    
    double discountVal = job.discountValue ?? 0.0;
    double discountAmount = 0.0;
    if (discountVal > 0) {
      if (job.discountType == 'percentage') {
        discountAmount = rawTotal * (discountVal / 100);
      } else {
        discountAmount = discountVal;
      }
    }
    
    double finalTotal = rawTotal - discountAmount;
    return finalTotal - amountPaid;
  }''';

  if (content.contains(oldGetter)) {
    content = content.replaceFirst(oldGetter, newGetter);
    File('lib/controller/owner/job/job_details_controller.dart').writeAsStringSync(content);
    print("Fixed remainingAmount getter.");
  } else {
    print("Could not find the old getter.");
  }
}
