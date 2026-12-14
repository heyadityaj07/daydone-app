import 'package:day_done/widget/expandable_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, String text) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 200,
          child: ExpandableText(text, style: const TextStyle(fontSize: 12)),
        ),
      ),
    ),
  );

  testWidgets('a short reason has no toggle', (tester) async {
    await pump(tester, 'Too dear');
    expect(find.text('Show more'), findsNothing);
  });

  testWidgets('a long reason expands and collapses', (tester) async {
    await pump(tester, 'Too dear for us at the moment. ' * 10);
    await tester.tap(find.text('Show more'));
    await tester.pump();
    expect(find.text('Show less'), findsOneWidget);
    await tester.tap(find.text('Show less'));
    await tester.pump();
    expect(find.text('Show more'), findsOneWidget);
  });
}
