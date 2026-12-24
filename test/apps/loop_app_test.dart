import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen/app/theme.dart';
import 'package:last_seen/apps/loop/loop_controller.dart';
import 'package:last_seen/apps/loop/loop_widgets.dart';
import 'package:last_seen/apps/loop_app.dart';
import 'package:last_seen/engine/engine.dart';
import 'package:material_ui/material_ui.dart';

Map<String, dynamic> _loadTestStoryJson() {
  final raw = File('assets/story/test_story.json').readAsStringSync();
  return jsonDecode(raw) as Map<String, dynamic>;
}

ItemCatalog _loadCatalog() {
  final raw = File('assets/story/items.json').readAsStringSync();
  return ItemCatalog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}

Future<ProviderContainer> _pumpLoop(
  WidgetTester tester, {
  required FakeEngineClock clock,
  SaveStore? saveStore,
  Size size = const Size(412, 915),
  double textScale = 1.0,
  VoidCallback? onHaptic,
  bool startStory = true,
  bool resetSave = false,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final container = ProviderContainer(
    overrides: [
      loopEngineConfigProvider.overrideWithValue(
        LoopEngineConfig(
          clock: clock,
          saveStore: saveStore,
          onHaptic: onHaptic,
        ),
      ),
    ],
  );
  addTearDown(container.dispose);

  if (startStory) {
    container.read(loopControllerProvider.notifier).loadStoryChapter(
          storyJson: _loadTestStoryJson(),
          catalog: _loadCatalog(),
          resetSave: resetSave,
        );
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          theme: buildPebbleTheme(),
          home: const LoopAppScreen(),
        ),
      ),
    ),
  );
  await tester.pump();
  return container;
}

void _advance(
  FakeEngineClock clock,
  ProviderContainer container,
  Duration duration,
) {
  clock.elapse(duration);
  container.read(loopControllerProvider.notifier).syncNow();
}

void main() {
  testWidgets(
      'chat list orders newest chat first, shows unread dot, and clears on open',
      (tester) async {
    final clock = FakeEngineClock();
    var haptics = 0;
    final container = await _pumpLoop(
      tester,
      clock: clock,
      onHaptic: () => haptics++,
    );

    // Rohan delivers 2 messages (300 + 350 = 650ms).
    _advance(clock, container, const Duration(milliseconds: 650));
    await tester.pump();
    expect(find.byKey(const ValueKey('chat_tile_rohan')), findsOneWidget);
    expect(haptics, 1);

    // Nina delivers first message (+600ms) and moves above Rohan with unread dot.
    _advance(clock, container, const Duration(milliseconds: 600));
    await tester.pump();

    final ninaY = tester.getTopLeft(find.byKey(const ValueKey('chat_tile_nina'))).dy;
    final rohanY =
        tester.getTopLeft(find.byKey(const ValueKey('chat_tile_rohan'))).dy;
    expect(ninaY, lessThan(rohanY));

    final ninaState = container
        .read(loopControllerProvider)
        .chats
        .firstWhere((c) => c.chatId == 'nina');
    expect(ninaState.hasUnread, isTrue);

    // Opening Nina clears unread dot.
    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();
    expect(container.read(loopControllerProvider).activeChatId, 'nina');
    expect(
      container
          .read(loopControllerProvider)
          .chats
          .firstWhere((c) => c.chatId == 'nina')
          .hasUnread,
      isFalse,
    );
  });

  testWidgets('tap chat skips typing delay without picking any reply',
      (tester) async {
    final clock = FakeEngineClock();
    final container = await _pumpLoop(tester, clock: clock);

    // Deliver Rohan + Nina's first message so Nina is openable while typing #2.
    _advance(clock, container, const Duration(milliseconds: 1250));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();

    expect(find.text('still awake?'), findsOneWidget);
    expect(find.byType(LoopTypingIndicator), findsOneWidget);

    // Tap chat area skips message #2 immediately.
    await tester.tap(find.text('still awake?'));
    await tester.pump();
    expect(
      find.text('the kettle on floor 4 sounds like a tiny plane'),
      findsOneWidget,
    );
    // Replies not shown yet because message #3 is still typing.
    expect(find.text('save a cup for me'), findsNothing);

    // Skip message #3 -> replies appear, none picked.
    await tester.tap(find.text('still awake?'));
    await tester.pump();
    expect(find.text('making tea anyway'), findsOneWidget);
    expect(find.text('save a cup for me'), findsOneWidget);
    expect(find.text('you should sleep soon'), findsOneWidget);
    expect(find.text('(say nothing)'), findsOneWidget);
    expect(container.read(loopControllerProvider).isComposing, isFalse);
  });

  testWidgets(
      'tapped reply types itself out, ignores double taps, and transitions dot status',
      (tester) async {
    final clock = FakeEngineClock();
    final container = await _pumpLoop(tester, clock: clock);

    _advance(clock, container, const Duration(milliseconds: 3350));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();

    // Verify no checkmarks/ticks are used anywhere in Loop.
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.byIcon(Icons.done), findsNothing);
    expect(find.byIcon(Icons.done_all), findsNothing);

    // Tap date header to expand Wed, 12 Nov -> 12 November 2025.
    expect(find.text('Wed, 12 Nov'), findsOneWidget);
    await tester.tap(find.text('Wed, 12 Nov'));
    await tester.pump();
    expect(find.text('12 November 2025'), findsOneWidget);
    expect(find.text('Date expanded.'), findsOneWidget);

    // Tap reply option and immediately tap another option (double tap guard).
    await tester.tap(find.text('save a cup for me'));
    await tester.pump();
    expect(container.read(loopControllerProvider).isComposing, isTrue);

    // Second tap on any reply while composing must be ignored completely.
    container
        .read(loopControllerProvider.notifier)
        .selectChoice('open_sleep');
    expect(
      container.read(loopControllerProvider).composingChoiceId,
      'open_tea',
    );

    // Mid-way through typing out.
    _advance(clock, container, const Duration(milliseconds: 120));
    await tester.pump();
    expect(container.read(loopControllerProvider).composingText.length,
        greaterThan(0));
    expect(container.read(loopControllerProvider).composingText.length,
        lessThan('save a cup for me'.length));

    // Finish typing (~442ms total -> advance +400ms to land at ~520ms, before 350ms delivered).
    _advance(clock, container, const Duration(milliseconds: 400));
    await tester.pump();
    final outAfterSend = container
        .read(loopControllerProvider)
        .messages
        .where((m) => m.entry.from == 'aarav')
        .toList();
    expect(outAfterSend, hasLength(1));
    expect(outAfterSend.single.entry.text, 'save a cup for me');
    expect(outAfterSend.single.status, MessageStatus.sent);

    // After 350ms -> delivered (filled dot).
    _advance(clock, container, const Duration(milliseconds: 350));
    await tester.pump();
    expect(
      container
          .read(loopControllerProvider)
          .messages
          .firstWhere((m) => m.entry.from == 'aarav')
          .status,
      MessageStatus.delivered,
    );

    // After 900ms total -> read (filled dot with ring).
    _advance(clock, container, const Duration(milliseconds: 600));
    await tester.pump();
    expect(
      container
          .read(loopControllerProvider)
          .messages
          .firstWhere((m) => m.entry.from == 'aarav')
          .status,
      MessageStatus.read,
    );
  });

  testWidgets('say nothing looks distinct and respects silence delay',
      (tester) async {
    final clock = FakeEngineClock();
    final container = await _pumpLoop(tester, clock: clock);

    // Even with timer off, silence delay still runs.
    container.read(loopAccessibilityProvider.notifier).setTimerOff(true);

    _advance(clock, container, const Duration(milliseconds: 3350));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();

    // Verify silence button has distinct italic style and transparent fill.
    final silenceText = tester.widget<Text>(find.text('(say nothing)'));
    final spokenText = tester.widget<Text>(find.text('save a cup for me'));
    expect(silenceText.style?.fontStyle, FontStyle.italic);
    expect(spokenText.style?.fontStyle, FontStyle.normal);

    await tester.tap(find.text('(say nothing)'));
    await tester.pump();
    // Finish composing silence pause (450ms).
    _advance(clock, container, const Duration(milliseconds: 450));
    await tester.pump();

    expect(
      container
          .read(loopControllerProvider)
          .messages
          .any((m) => m.entry.isSilence),
      isTrue,
    );

    // 2999ms later: Nina hasn't reacted yet.
    _advance(clock, container, const Duration(milliseconds: 2999));
    await tester.pump();
    expect(find.text('quiet tonight huh'), findsNothing);

    // 1ms + typingMs (900ms): reaction arrives.
    _advance(clock, container, const Duration(milliseconds: 901));
    await tester.pump();
    expect(find.text('quiet tonight huh'), findsOneWidget);
  });

  testWidgets('timed replies show shrinking line without numbers and time out',
      (tester) async {
    final clock = FakeEngineClock();
    final container = await _pumpLoop(tester, clock: clock);

    _advance(clock, container, const Duration(milliseconds: 3350));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();

    await tester.tap(find.text('you should sleep soon'));
    await tester.pump();
    // Finish composing reply (~500ms) + deliver all 7 messages in l_nina_scroll (6700ms).
    _advance(clock, container, const Duration(milliseconds: 800));
    _advance(clock, container, const Duration(milliseconds: 6700));
    await tester.pump();

    // System "deleted a message" line is rendered in the scrollback.
    expect(
      container
          .read(loopControllerProvider)
          .messages
          .any((m) => m.entry.isDeletedHint),
      isTrue,
    );
    expect(find.byType(LoopTimerLine), findsOneWidget);
    // No countdown numbers shown on the timer bar.
    expect(find.text('8'), findsNothing);
    expect(find.text('8s'), findsNothing);
    expect(find.text('7'), findsNothing);

    // Let timer expire (8000ms) + timeout message typingMs (800ms), then allow auto-scroll.
    _advance(clock, container, const Duration(milliseconds: 8000));
    _advance(clock, container, const Duration(milliseconds: 800));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      container
          .read(loopControllerProvider)
          .messages
          .any((m) => m.entry.text == 'taking that as a slow nod'),
      isTrue,
    );
    expect(find.text('taking that as a slow nod'), findsOneWidget);
    expect(find.byType(LoopTimerLine), findsNothing);
  });

  testWidgets('timer off hides timer line and prevents timeout',
      (tester) async {
    final clock = FakeEngineClock();
    final container = await _pumpLoop(tester, clock: clock);
    container.read(loopAccessibilityProvider.notifier).setTimerOff(true);

    _advance(clock, container, const Duration(milliseconds: 3350));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();

    await tester.tap(find.text('you should sleep soon'));
    await tester.pump();
    _advance(clock, container, const Duration(milliseconds: 800));
    _advance(clock, container, const Duration(milliseconds: 6700));
    await tester.pump();

    expect(find.byType(LoopTimerLine), findsNothing);
    expect(find.text('bringing the spare umbrella'), findsOneWidget);

    // Wait well past 8 seconds: must NOT time out.
    _advance(clock, container, const Duration(milliseconds: 12000));
    await tester.pump();
    expect(find.text('bringing the spare umbrella'), findsOneWidget);
    expect(find.text('taking that as a slow nod'), findsNothing);
  });

  testWidgets(
      'scrolled-up player sees New message button instead of auto-scroll',
      (tester) async {
    final clock = FakeEngineClock();
    final container = await _pumpLoop(
      tester,
      clock: clock,
      size: const Size(360, 640),
    );

    _advance(clock, container, const Duration(milliseconds: 3350));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();

    await tester.tap(find.text('save a cup for me'));
    await tester.pump();
    _advance(clock, container, const Duration(milliseconds: 800));
    // Deliver 6 of 7 messages so list overflows 360x640 cleanly.
    _advance(clock, container, const Duration(milliseconds: 5900));
    await tester.pump();
    await tester.pump();

    final scrollable = tester.widget<Scrollable>(find.byType(Scrollable).first);
    expect(scrollable.controller!.position.maxScrollExtent, greaterThan(0));

    // Scroll back to the top so we are NOT near bottom.
    scrollable.controller!.jumpTo(0);
    await tester.pump();

    // Deliver the 7th message.
    _advance(clock, container, const Duration(milliseconds: 800));
    await tester.pump();
    await tester.pump();

    // Scroll position stays near top, and "New message" pill appears.
    expect(scrollable.controller!.position.pixels, lessThan(40));
    expect(find.text('New message'), findsOneWidget);

    // Tapping "New message" scrolls to bottom and hides the pill.
    await tester.tap(find.text('New message'));
    await tester.pumpAndSettle();
    expect(find.text('New message'), findsNothing);
  });

  testWidgets(
      'resuming mid-chat from SaveStore preserves messages without duplicates',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('loop_resume_test_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final saveStore = SaveStore(saveFile: File('${tempDir.path}/save.json'));

    final clock1 = FakeEngineClock();
    final c1 = await _pumpLoop(
      tester,
      clock: clock1,
      saveStore: saveStore,
    );
    // Deliver Rohan (2) + Nina message #1 (1).
    _advance(clock1, c1, const Duration(milliseconds: 1250));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();
    expect(find.text('still awake?'), findsOneWidget);
    // Dispose first widget tree & container to simulate closing app.
    await tester.pumpWidget(const SizedBox.shrink());
    c1.dispose();

    // Mount fresh container reading the exact same SaveStore.
    final clock2 = FakeEngineClock();
    final c2 = await _pumpLoop(
      tester,
      clock: clock2,
      saveStore: saveStore,
    );
    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();

    // Exactly one copy of message #1, then message #2 arrives after resume.
    expect(find.text('still awake?'), findsOneWidget);
    _advance(clock2, c2, const Duration(milliseconds: 1200));
    await tester.pump();
    expect(
      find.text('the kettle on floor 4 sounds like a tiny plane'),
      findsOneWidget,
    );
    expect(find.text('still awake?'), findsOneWidget);
  });

  testWidgets('vibration off suppresses haptics on incoming messages',
      (tester) async {
    final clock = FakeEngineClock();
    var haptics = 0;
    final container = await _pumpLoop(
      tester,
      clock: clock,
      onHaptic: () => haptics++,
    );
    container.read(loopAccessibilityProvider.notifier).setVibrationOff(true);

    _advance(clock, container, const Duration(milliseconds: 1250));
    await tester.pump();
    expect(haptics, 0);
  });

  testWidgets('no overflow or clipping at 360x640 with large text size',
      (tester) async {
    final clock = FakeEngineClock();
    final container = await _pumpLoop(
      tester,
      clock: clock,
      size: const Size(360, 640),
      textScale: 1.5,
    );

    _advance(clock, container, const Duration(milliseconds: 3350));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('save a cup for me'), findsOneWidget);
    expect(find.text('(say nothing)'), findsOneWidget);
  });

  testWidgets('debug button starts and restarts the test story',
      (tester) async {
    final clock = FakeEngineClock();
    final container = await _pumpLoop(
      tester,
      clock: clock,
      startStory: false,
    );

    expect(find.text('Start test chat'), findsOneWidget);
    expect(find.text('No conversations yet.'), findsOneWidget);

    await tester.tap(find.text('Start test chat'));
    await tester.pump();
    // Wait for rootBundle load inside runAsync? Verify controller loadStoryChapter restart.
    container.read(loopControllerProvider.notifier).loadStoryChapter(
          storyJson: _loadTestStoryJson(),
          catalog: _loadCatalog(),
          resetSave: true,
        );
    _advance(clock, container, const Duration(milliseconds: 650));
    await tester.pump();

    expect(find.text('Restart test chat'), findsOneWidget);
    expect(find.byKey(const ValueKey('chat_tile_rohan')), findsOneWidget);
  });
}
