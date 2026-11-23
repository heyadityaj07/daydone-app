import 'dart:io';

void main() {
  var content = File('lib/views/job/widget/tab_view/payment_tab_view.dart').readAsStringSync();
  
  // 1. We need to calculate rawTotal based on tasks if vat is null
  final oldCalculateDiscount = '''  double _calculateDiscount(dynamic job, Map<String, dynamic>? vatCalc) {
    double rawTotal = (vatCalc?['gross'] as num?)?.toDouble() ?? job.totalAmount;''';
    
  final newCalculateDiscount = '''  double _calculateDiscount(dynamic job, Map<String, dynamic>? vatCalc) {
    final c = Get.find<JobDetailsController>();
    double tasksSum = 0.0;
    final activeTasks = c.jobTasks.where((t) => t['status'] != 'deleted').toList();
    for (var t in activeTasks) {
      final price = (t['price'] as num? ?? 0).toDouble();
      final qty = (t['quantity'] as num? ?? 1).toDouble();
      tasksSum += (price * qty);
    }
    double rawTotal = (vatCalc?['gross'] as num?)?.toDouble() ??
        (activeTasks.isNotEmpty ? tasksSum : (job.totalAmount > 0 ? job.totalAmount : tasksSum));''';
        
  if (content.contains(oldCalculateDiscount)) {
    content = content.replaceFirst(oldCalculateDiscount, newCalculateDiscount);
  }

  // 2. We need to update the Subtotal and Total Amount row to use the correct rawTotal
  final oldSubtotalRow = '''          _summaryRow(
            theme,
            hasVat ? 'Subtotal (ex VAT)' : 'Subtotal',
            '£\${(vatCalc?['net'] ?? job.totalAmount).toStringAsFixed(2)}',
          ),''';
          
  final newSubtotalRow = '''          _summaryRow(
            theme,
            hasVat ? 'Subtotal (ex VAT)' : 'Subtotal',
            '£\${(vatCalc?['net'] ?? (c.jobTasks.where((t) => t['status'] != 'deleted').isNotEmpty ? c.jobTasks.where((t) => t['status'] != 'deleted').fold(0.0, (sum, t) => sum + ((t['price'] as num? ?? 0).toDouble() * (t['quantity'] as num? ?? 1).toDouble())) : job.totalAmount)).toStringAsFixed(2)}',
          ),''';
          
  if (content.contains(oldSubtotalRow)) {
    content = content.replaceFirst(oldSubtotalRow, newSubtotalRow);
  }

  // 3. Update Total Amount row
  final oldTotalRow = '''          _summaryRow(
            theme,
            'Total Amount',
            '£\${(job.totalAmount - _calculateDiscount(job, vatCalc)).toStringAsFixed(2)}',
          ),''';
          
  final newTotalRow = '''          _summaryRow(
            theme,
            'Total Amount',
            '£\${((vatCalc?['gross'] as num?)?.toDouble() ?? (c.jobTasks.where((t) => t['status'] != 'deleted').isNotEmpty ? c.jobTasks.where((t) => t['status'] != 'deleted').fold(0.0, (sum, t) => sum + ((t['price'] as num? ?? 0).toDouble() * (t['quantity'] as num? ?? 1).toDouble())) : job.totalAmount)) - _calculateDiscount(job, vatCalc)).toStringAsFixed(2)}',
          ),''';

  if (content.contains(oldTotalRow)) {
    content = content.replaceFirst(oldTotalRow, newTotalRow);
  }

  File('lib/views/job/widget/tab_view/payment_tab_view.dart').writeAsStringSync(content);
  print("Updated payment_tab_view rawTotal successfully.");
}
