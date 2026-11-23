import 'dart:io';

void main() {
  var content = File('lib/controller/owner/job/job_details_controller.dart').readAsStringSync();
  
  final oldGetter = '''  double get totalAmount {
    final job = jobData.value;
    if (job == null) return 0.0;
    
    double rawTotal = job.totalAmount;
    final vatCalc = calculateJobVATBreakdown();
    if (vatCalc != null && vatCalc['gross'] != null) {
      rawTotal = (vatCalc['gross'] as num).toDouble();
    }
    
    double discountVal = job.discountValue ?? 0.0;''';
    
  final newGetter = '''  double get totalAmount {
    final job = jobData.value;
    if (job == null) return 0.0;
    
    double tasksSum = 0.0;
    final activeTasks = jobTasks.where((t) => t['status'] != 'deleted').toList();
    for (var t in activeTasks) {
      final price = (t['price'] as num? ?? 0).toDouble();
      final qty = (t['quantity'] as num? ?? 1).toDouble();
      tasksSum += (price * qty);
    }
    
    double rawTotal = activeTasks.isNotEmpty ? tasksSum : job.totalAmount;
    
    final vatCalc = calculateJobVATBreakdown();
    if (vatCalc != null && vatCalc['gross'] != null) {
      rawTotal = (vatCalc['gross'] as num).toDouble();
    }
    
    double discountVal = job.discountValue ?? 0.0;''';
    
  if (content.contains(oldGetter)) {
    content = content.replaceFirst(oldGetter, newGetter);
    File('lib/controller/owner/job/job_details_controller.dart').writeAsStringSync(content);
    print("Fixed JobDetailsController totalAmount successfully.");
  } else {
    print("Could not find totalAmount in controller");
  }
}
