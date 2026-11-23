import 'dart:io';

void main() {
  var content = File('lib/views/job/widget/tab_view/quote_tab_view.dart').readAsStringSync();
  
  // 1. Update _DiscountAmountField constructor and state
  final oldFieldClass = '''class _DiscountAmountField extends StatefulWidget {
  final double initialValue;
  final ThemeConfig theme;
  final ValueChanged<double> onChanged;

  const _DiscountAmountField({
    required this.initialValue,
    required this.theme,
    required this.onChanged,
  });

  @override
  State<_DiscountAmountField> createState() => _DiscountAmountFieldState();
}''';
  final newFieldClass = '''class _DiscountAmountField extends StatefulWidget {
  final double initialValue;
  final ThemeConfig theme;
  final ValueChanged<double> onChanged;
  final double maxLimit;

  const _DiscountAmountField({
    required this.initialValue,
    required this.theme,
    required this.onChanged,
    required this.maxLimit,
  });

  @override
  State<_DiscountAmountField> createState() => _DiscountAmountFieldState();
}''';
  
  if (content.contains(oldFieldClass)) {
    content = content.replaceFirst(oldFieldClass, newFieldClass);
  }

  // 2. Update _DiscountAmountFieldState onChanged
  final oldOnChanged = '''      onChanged: (val) {
        final parsed = double.tryParse(val) ?? 0.0;
        widget.onChanged(parsed);
      },''';
  final newOnChanged = '''      onChanged: (val) {
        double parsed = double.tryParse(val) ?? 0.0;
        if (parsed > widget.maxLimit) {
          parsed = widget.maxLimit;
          // Defer state update so cursor does not jump wildly while typing
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final text = parsed.toStringAsFixed(2).replaceAll(RegExp(r'\\.00\$'), '');
            _controller.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
          });
        }
        widget.onChanged(parsed);
      },''';
  
  if (content.contains(oldOnChanged)) {
    content = content.replaceFirst(oldOnChanged, newOnChanged);
  }

  // 3. Update _buildOverallDiscountSection to calculate rawTotal and pass maxLimit
  final oldSection = '''  Widget _buildOverallDiscountSection(
    BuildContext context,
    JobDetailsController c,
  ) {
    final theme = ThemeConfig(context);
    final job = c.jobData.value!;''';
  final newSection = '''  Widget _buildOverallDiscountSection(
    BuildContext context,
    JobDetailsController c,
  ) {
    final theme = ThemeConfig(context);
    final job = c.jobData.value!;

    final vatData = c.calculateJobVATBreakdown();
    double tasksSum = 0.0;
    final activeTasks = c.jobTasks.where((t) => t['status'] != 'deleted').toList();
    for (var t in activeTasks) {
      final price = (t['price'] as num? ?? 0).toDouble();
      final qty = (t['quantity'] as num? ?? 1).toDouble();
      tasksSum += (price * qty);
    }
    double rawTotal = (vatData?['gross'] as num?)?.toDouble() ??
        (activeTasks.isNotEmpty ? tasksSum : (job.totalAmount > 0 ? job.totalAmount : tasksSum));

    String currentType = ['percentage', 'fixed'].contains(job.discountType)
        ? job.discountType!
        : (job.discountType == 'percent' ? 'percentage' : 'percentage');
    
    double maxLimit = currentType == 'percentage' ? 100.0 : rawTotal;
''';

  if (content.contains(oldSection)) {
    content = content.replaceFirst(oldSection, newSection);
  }

  // 4. Update the _DiscountAmountField instantiation to pass maxLimit
  final oldInstantiation = '''                  child: _DiscountAmountField(
                    initialValue: job.discountValue ?? 0.0,
                    theme: theme,
                    onChanged: (val) {''';
  final newInstantiation = '''                  child: _DiscountAmountField(
                    initialValue: job.discountValue ?? 0.0,
                    theme: theme,
                    maxLimit: maxLimit,
                    onChanged: (val) {''';
  
  if (content.contains(oldInstantiation)) {
    content = content.replaceFirst(oldInstantiation, newInstantiation);
  }

  File('lib/views/job/widget/tab_view/quote_tab_view.dart').writeAsStringSync(content);
  print("Updated quote_tab_view.dart successfully.");
}
