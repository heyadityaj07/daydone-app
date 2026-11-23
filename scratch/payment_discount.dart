import 'dart:io';

void main() {
  var content = File('lib/views/job/widget/tab_view/payment_tab_view.dart').readAsStringSync();
  
  // 1. We need to add the discount display to _buildFinancialSummaryCard
  final startStr = '''          _summaryRow(
            theme,
            hasVat ? 'Subtotal (ex VAT)' : 'Subtotal',
            '£\${(vatCalc?['net'] ?? job.totalAmount).toStringAsFixed(2)}',
          ),''';

  final replacement = '''          _summaryRow(
            theme,
            hasVat ? 'Subtotal (ex VAT)' : 'Subtotal',
            '£\${(vatCalc?['net'] ?? job.totalAmount).toStringAsFixed(2)}',
          ),
          if ((job.discountValue ?? 0) > 0) ...[
            Divider(height: 1, color: theme.MstrokeColor),
            _summaryRow(
              theme,
              'Overall Discount (\${job.discountType == 'percentage' ? '\${job.discountValue?.toStringAsFixed(0)}%' : 'Fixed'})',
              '-£\${_calculateDiscount(job, vatCalc).toStringAsFixed(2)}',
              valueColor: Colors.red,
            ),
          ],''';
          
  content = content.replaceFirst(startStr, replacement);
  
  // Also we need to fix Total Amount calculation in payment tab view
  final oldTotal = '''          _summaryRow(
            theme,
            'Total Amount',
            '£\${job.totalAmount.toStringAsFixed(2)}',
          ),''';
          
  final newTotal = '''          _summaryRow(
            theme,
            'Total Amount',
            '£\${(job.totalAmount - _calculateDiscount(job, vatCalc)).toStringAsFixed(2)}',
          ),''';
          
  content = content.replaceFirst(oldTotal, newTotal);
  
  // We need to add the helper method _calculateDiscount
  final helperMethod = '''  double _calculateDiscount(dynamic job, Map<String, dynamic>? vatCalc) {
    double rawTotal = (vatCalc?['gross'] as num?)?.toDouble() ?? job.totalAmount;
    double discountValue = job.discountValue ?? 0.0;
    if (discountValue <= 0) return 0.0;
    if (job.discountType == 'percentage') {
      return rawTotal * (discountValue / 100);
    }
    return discountValue;
  }

  Widget _summaryRow(''';
  
  content = content.replaceFirst('  Widget _summaryRow(', helperMethod);

  File('lib/views/job/widget/tab_view/payment_tab_view.dart').writeAsStringSync(content);
  print("Updated payment_tab_view.dart");
}
