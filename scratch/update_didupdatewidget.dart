import 'dart:io';

void main() {
  var content = File('lib/views/job/widget/tab_view/quote_tab_view.dart').readAsStringSync();
  
  final oldDidUpdate = '''  @override
  void didUpdateWidget(covariant _DiscountAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only update if it's vastly different to prevent jumping cursor
    if (widget.initialValue == 0 && _controller.text.isNotEmpty) {
      _controller.text = '';
    }
  }''';
  
  final newDidUpdate = '''  @override
  void didUpdateWidget(covariant _DiscountAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only update if it's vastly different to prevent jumping cursor
    if (widget.initialValue == 0 && _controller.text.isNotEmpty) {
      _controller.text = '';
    } else {
      final currentParsed = double.tryParse(_controller.text) ?? 0.0;
      if (currentParsed > widget.maxLimit) {
         WidgetsBinding.instance.addPostFrameCallback((_) {
            final text = widget.maxLimit.toStringAsFixed(2).replaceAll(RegExp(r'\\.00\$'), '');
            _controller.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
         });
         widget.onChanged(widget.maxLimit);
      }
    }
  }''';
  
  if (content.contains(oldDidUpdate)) {
    content = content.replaceFirst(oldDidUpdate, newDidUpdate);
    File('lib/views/job/widget/tab_view/quote_tab_view.dart').writeAsStringSync(content);
    print("Updated didUpdateWidget successfully.");
  } else {
    print("Could not find old didUpdateWidget");
  }
}
