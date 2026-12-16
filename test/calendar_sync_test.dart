import 'package:day_done/controller/owner/settings/calendar_sync_controller.dart';
import 'package:day_done/views/profile/screen/calendar_sync_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// No Firebase: the screen's states are driven directly.
class _FakeController extends CalendarSyncController {
  int created = 0;
  int resets = 0;

  @override
  void onInit() {
    isLoading.value = false;
  }

  @override
  Future<void> resetLink() async {
    resets++;
    feedUrl.value = 'https://example.test/calendarFeed?token=abc.new';
  }

  @override
  Future<void> createLink() async {
    created++;
    feedUrl.value = 'https://example.test/calendarFeed?token=abc.def';
  }
}

Future<_FakeController> _pump(WidgetTester tester, {String? url, ThemeMode mode = ThemeMode.light}) async {
  Get.reset();
  final c = _FakeController();
  Get.put<CalendarSyncController>(c);
  c.feedUrl.value = url;
  await tester.pumpWidget(
    GetMaterialApp(
      themeMode: mode,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      home: const CalendarSyncScreen(),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  test('webcal link keeps the address and only changes the scheme', () {
    expect(
      calendarFeedWebcalUrl('https://us-central1-p.cloudfunctions.net/calendarFeed?token=a.b'),
      'webcal://us-central1-p.cloudfunctions.net/calendarFeed?token=a.b',
    );
    expect(calendarFeedWebcalUrl('http://x.test/f'), 'webcal://x.test/f');
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('no link yet: offers to create one ($mode)', (tester) async {
      final c = await _pump(tester, mode: mode);
      expect(find.text('Create calendar link'), findsOneWidget);
      expect(find.text('Your calendar link'), findsNothing);
      expect(find.textContaining('view only'), findsOneWidget);

      await tester.tap(find.text('Create calendar link'));
      await tester.pumpAndSettle();
      expect(c.created, 1);
      expect(find.text('Your calendar link'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('with a link: shows actions and never the full secret ($mode)', (tester) async {
      await _pump(
        tester,
        mode: mode,
        url: 'https://us-central1-project.cloudfunctions.net/calendarFeed?token=owner123.SECRETSECRETSECRETSECRETSECRET1234',
      );
      expect(find.text('Copy link'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);
      expect(find.text('Create new link'), findsOneWidget);
      expect(find.text('Turn off'), findsOneWidget);
      expect(find.textContaining('SECRETSECRETSECRETSECRETSECRET1234'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('replacing the link asks first', (tester) async {
    final c = await _pump(tester, url: 'https://example.test/calendarFeed?token=a.bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb');
    await tester.ensureVisible(find.text('Create new link'));
    await tester.tap(find.text('Create new link'));
    await tester.pumpAndSettle();
    expect(find.text('Create a new link?'), findsOneWidget);
    expect(c.resets, 0);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(c.resets, 0);

    await tester.ensureVisible(find.text('Create new link'));
    await tester.tap(find.text('Create new link'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Create new link').last);
    await tester.pumpAndSettle();
    expect(c.resets, 1);
    expect(c.created, 0);
  });
}
