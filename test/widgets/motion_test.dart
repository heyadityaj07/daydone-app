import 'package:day_done/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('revealAll keeps Expanded layout and shows every child', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 400,
            child: Column(
              children: revealAll([
                const Text('header'),
                Expanded(child: Container(key: const Key('fill'))),
                const Text('tail'),
              ], keepTail: 1),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('header'), findsOneWidget);
    expect(find.text('tail'), findsOneWidget);
    // The Expanded child still takes the remaining height.
    expect(tester.getSize(find.byKey(const Key('fill'))).height, greaterThan(300));
  });

  testWidgets('Reveal ends fully visible and in place', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Reveal(index: 3, child: Text('hello'))),
    );
    await tester.pumpAndSettle();
    final opacity = tester.widget<Opacity>(find.byType(Opacity).first);
    expect(opacity.opacity, 1.0);
  });
}
