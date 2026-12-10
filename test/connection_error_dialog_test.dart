import 'package:day_done/widget/connection_error_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  testWidgets('stays until dismissed and is not stacked', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));

    ConnectionErrorDialog.show('Already connected');
    ConnectionErrorDialog.show('Already connected');
    await tester.pumpAndSettle();
    expect(find.text('Already connected'), findsOneWidget);

    await tester.pump(const Duration(seconds: 30));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Already connected'), findsOneWidget);

    await tester.tap(find.text('I Understand'));
    await tester.pumpAndSettle();
    expect(find.text('Already connected'), findsNothing);

    // It can be shown again afterwards.
    ConnectionErrorDialog.show('Failed again');
    await tester.pumpAndSettle();
    expect(find.text('Failed again'), findsOneWidget);
  });
}
