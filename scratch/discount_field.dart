import 'dart:io';

void main() {
  var content = File('lib/views/job/widget/tab_view/quote_tab_view.dart').readAsStringSync();
  
  // Replace the inline TextFormField with a custom stateful widget
  final oldField = '''                  child: TextFormField(
                    initialValue: (job.discountValue ?? 0.0) == 0
                        ? ''
                        : (job.discountValue ?? 0.0).toStringAsFixed(2),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: TextStyle(color: theme.MprimaryText, fontSize: 14),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      hintText: '0.00',
                      hintStyle: TextStyle(color: theme.MsecondaryText),
                    ),
                    onFieldSubmitted: (val) {
                      final parsed = double.tryParse(val) ?? 0.0;
                      c.updateOverallDiscount(
                        job.discountType ?? 'percentage',
                        parsed,
                      );
                    },
                  ),''';
                  
  final newField = '''                  child: _DiscountAmountField(
                    initialValue: job.discountValue ?? 0.0,
                    theme: theme,
                    onChanged: (val) {
                      c.updateOverallDiscount(
                        job.discountType ?? 'percentage',
                        val,
                      );
                    },
                  ),''';
                  
  content = content.replaceFirst(oldField, newField);
  
  // Append the stateful widget at the end of the file
  final statefulWidget = '''

class _DiscountAmountField extends StatefulWidget {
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
}

class _DiscountAmountFieldState extends State<_DiscountAmountField> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialValue == 0 ? '' : widget.initialValue.toStringAsFixed(2),
    );
  }

  @override
  void didUpdateWidget(covariant _DiscountAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only update if it's vastly different to prevent jumping cursor
    if (widget.initialValue == 0 && _controller.text.isNotEmpty) {
      _controller.text = '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(color: widget.theme.MprimaryText, fontSize: 14),
      decoration: InputDecoration(
        border: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        hintText: '0.00',
        hintStyle: TextStyle(color: widget.theme.MsecondaryText),
      ),
      onChanged: (val) {
        final parsed = double.tryParse(val) ?? 0.0;
        widget.onChanged(parsed);
      },
    );
  }
}
''';
  
  content += statefulWidget;
  
  File('lib/views/job/widget/tab_view/quote_tab_view.dart').writeAsStringSync(content);
  print("Updated quote_tab_view.dart");
}
