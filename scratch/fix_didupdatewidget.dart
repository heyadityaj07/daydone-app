import 'dart:io';

void main() {
  var content = File('lib/views/job/widget/tab_view/quote_tab_view.dart').readAsStringSync();
  
  final oldCode = '''         WidgetsBinding.instance.addPostFrameCallback((_) {
            final text = widget.maxLimit.toStringAsFixed(2).replaceAll(RegExp(r'\\.00\$'), '');
            _controller.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
         });
         widget.onChanged(widget.maxLimit);''';
         
  final newCode = '''         WidgetsBinding.instance.addPostFrameCallback((_) {
            final text = widget.maxLimit.toStringAsFixed(2).replaceAll(RegExp(r'\\.00\$'), '');
            _controller.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
            widget.onChanged(widget.maxLimit);
         });''';
         
  if (content.contains(oldCode)) {
    content = content.replaceFirst(oldCode, newCode);
    File('lib/views/job/widget/tab_view/quote_tab_view.dart').writeAsStringSync(content);
    print("Fixed didUpdateWidget successfully.");
  } else {
    print("Could not find old didUpdateWidget code.");
  }
}
