import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen/app/app_config.dart';
import 'package:last_seen/app/pebble_app_id.dart';
import 'package:last_seen/main.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpApp(
  WidgetTester tester, {
  Size size = const Size(412, 915),
  double textScale = 1.0,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: const LastSeenApp(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('title screen shows display name and spoiler-safe chapters',
      (tester) async {
    await _pumpApp(tester);

    expect(find.text(AppConfig.appDisplayName), findsOneWidget);
    for (var i = 1; i <= 6; i++) {
      expect(find.text('Chapter $i'), findsOneWidget);
    }

    // Spoiler titles must not appear on the title screen.
    expect(find.text('Typing'), findsNothing);
    expect(find.text('Episode 40'), findsNothing);
    expect(find.text('41 Drafts'), findsNothing);

    // Tapping a locked chapter opens the bottom sheet.
    await tester.tap(find.text('Chapter 2'));
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('unlock flow opens Home with all six apps and back navigation',
      (tester) async {
    await _pumpApp(tester);

    // Enter Pebble OS -> Lock screen shows in-game clock & Thu, 12 Nov.
    await tester.tap(find.text('Pick up phone'));
    await tester.pumpAndSettle();
    expect(find.text('2:14 AM'), findsOneWidget);
    expect(find.text('Thu, 12 Nov'), findsOneWidget);

    // Unlock via button -> Home screen shows all six apps.
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    for (final appId in PebbleAppId.values) {
      expect(find.text(appId.label), findsOneWidget);
    }

    // Open every app and verify back navigation returns to Home.
    for (final appId in PebbleAppId.values) {
      await tester.tap(find.text(appId.label));
      await tester.pumpAndSettle();
      expect(find.text(appId.label), findsOneWidget);

      if (appId == PebbleAppId.loop) {
        // Explicit header back button works.
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      } else {
        // Android system back gesture / back button works.
        await tester.binding.handlePopRoute();
      }
      await tester.pumpAndSettle();
      expect(find.text('Loop'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
    }

    // Settings -> Chapters link returns to Title screen.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chapters'));
    await tester.pumpAndSettle();
    expect(find.text('Pick up phone'), findsOneWidget);
  });

  testWidgets('lock screen supports upward swipe unlock and back to title',
      (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Pick up phone'));
    await tester.pumpAndSettle();
    expect(find.text('Unlock'), findsOneWidget);

    await tester.drag(find.text('2:14 AM'), const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(find.text('Loop'), findsOneWidget);

    // System back from Home returns to Lock screen; back from Lock returns to Title.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Unlock'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Pick up phone'), findsOneWidget);
  });

  testWidgets('no layout overflow on small phone at large text scale',
      (tester) async {
    await _pumpApp(
      tester,
      size: const Size(360, 640),
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Pick up phone'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
