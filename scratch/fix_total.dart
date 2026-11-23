import 'dart:io';

void main() {
  var content = File('lib/controller/owner/job/job_details_controller.dart').readAsStringSync();
  
  final oldGetter = '  double get totalAmount => jobData.value?.totalAmount ?? 0;';

  final newGetter = '''  double get totalAmount {
    final job = jobData.value;
    if (job == null) return 0.0;
    
    double rawTotal = job.totalAmount;
    final vatCalc = calculateJobVATBreakdown();
    if (vatCalc != null && vatCalc['gross'] != null) {
      rawTotal = (vatCalc['gross'] as num).toDouble();
    }
    
    double discountVal = job.discountValue ?? 0.0;
    if (discountVal <= 0) return rawTotal;
    
    double discountAmount = 0.0;
    if (job.discountType == 'percentage') {
      discountAmount = rawTotal * (discountVal / 100);
    } else {
      discountAmount = discountVal;
    }
    
    return rawTotal - discountAmount;
  }''';

  if (content.contains(oldGetter)) {
    content = content.replaceFirst(oldGetter, newGetter);
    File('lib/controller/owner/job/job_details_controller.dart').writeAsStringSync(content);
    print("Fixed totalAmount getter.");
  } else {
    print("Could not find old totalAmount getter");
  }
}
