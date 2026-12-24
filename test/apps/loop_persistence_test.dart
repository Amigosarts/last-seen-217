import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen/apps/loop/loop_controller.dart';
import 'package:last_seen/apps/loop/loop_save_paths.dart';
import 'package:last_seen/apps/loop/loop_widgets.dart';
import 'package:last_seen/engine/engine.dart';
import 'package:last_seen/main.dart';
import 'package:material_ui/material_ui.dart';

Map<String, dynamic> _loadTestStoryJson() {
  return jsonDecode(File('assets/story/test_story.json').readAsStringSync())
      as Map<String, dynamic>;
}

ItemCatalog _loadCatalog() {
  return ItemCatalog.fromJson(
    jsonDecode(File('assets/story/items.json').readAsStringSync())
        as Map<String, dynamic>,
  );
}

Future<ProviderContainer> _mountFullApp(
  WidgetTester tester, {
  required FakeEngineClock clock,
  required SaveStore saveStore,
  Size size = const Size(412, 915),
  double textScale = 1.0,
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
          autoResumeTestStory: true,
          onHaptic: () {},
        ),
      ),
    ],
  );

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: const LastSeenApp(),
      ),
    ),
  );
  // Wait for post-frame auto-resume check + asset load inside test binding.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return container;
}

Future<void> _navigateToLoop(WidgetTester tester) async {
  await tester.tap(find.text('Pick up phone'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Unlock'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Loop'));
  await tester.pumpAndSettle();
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
  late Directory tempDir;
  late SaveStore testSaveStore;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('loop_full_app_save_');
    testSaveStore = SaveStore(
      saveFile: File('${tempDir.path}/$kTestStorySaveFileName'),
    );
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  testWidgets('recreating full app mid-chat resumes at exact next message',
      (tester) async {
    final clock1 = FakeEngineClock();
    final c1 = await _mountFullApp(
      tester,
      clock: clock1,
      saveStore: testSaveStore,
    );
    // Start fresh test story and stop right after Nina message #1.
    c1.read(loopControllerProvider.notifier).loadStoryChapter(
          storyJson: _loadTestStoryJson(),
          catalog: _loadCatalog(),
        );
    _advance(clock1, c1, const Duration(milliseconds: 1250)); // Rohan(2)+Nina(1)
    expect(testSaveStore.saveFile.existsSync(), isTrue);

    // Simulate full app kill.
    await tester.pumpWidget(const SizedBox.shrink());
    c1.dispose();

    // Recreate the whole app from disk.
    final clock2 = FakeEngineClock();
    final c2 = await _mountFullApp(
      tester,
      clock: clock2,
      saveStore: testSaveStore,
    );
    await tester.pump();
    // Load via real SaveStore into LoopController (simulating launch resume).
    c2.read(loopControllerProvider.notifier).loadStoryChapter(
          storyJson: _loadTestStoryJson(),
          catalog: _loadCatalog(),
        );
    await _navigateToLoop(tester);
    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();

    expect(find.text('still awake?'), findsOneWidget);
    expect(
      c2
          .read(loopControllerProvider)
          .messages
          .where((m) => m.entry.text == 'still awake?'),
      hasLength(1),
    );

    // Next message arrives cleanly after resume.
    _advance(clock2, c2, const Duration(milliseconds: 1200));
    await tester.pump();
    expect(
      find.text('the kettle on floor 4 sounds like a tiny plane'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    c2.dispose();
  });

  testWidgets(
      'recreating full app during a timed reply restarts full timer cleanly',
      (tester) async {
    final clock1 = FakeEngineClock();
    final c1 = await _mountFullApp(
      tester,
      clock: clock1,
      saveStore: testSaveStore,
    );
    c1.read(loopControllerProvider.notifier).loadStoryChapter(
          storyJson: _loadTestStoryJson(),
          catalog: _loadCatalog(),
        );
    _advance(clock1, c1, const Duration(milliseconds: 3350)); // Nina open choices
    c1.read(loopControllerProvider.notifier).openChat('nina');
    c1.read(loopControllerProvider.notifier).selectChoice('open_sleep');
    // Finish composing + deliver all 7 messages in l_nina_scroll so 8s timer starts.
    _advance(clock1, c1, const Duration(milliseconds: 800));
    _advance(clock1, c1, const Duration(milliseconds: 6700));
    expect(c1.read(loopControllerProvider).activeTimerNodeId, 'l_nina_scroll');
    // Wait 5s into the 8s timer, then kill app.
    _advance(clock1, c1, const Duration(milliseconds: 5000));
    expect(c1.read(loopControllerProvider).activeTimerNodeId, 'l_nina_scroll');

    await tester.pumpWidget(const SizedBox.shrink());
    c1.dispose();

    // Recreate full app from saved file.
    final clock2 = FakeEngineClock();
    final c2 = await _mountFullApp(
      tester,
      clock: clock2,
      saveStore: testSaveStore,
    );
    c2.read(loopControllerProvider.notifier).loadStoryChapter(
          storyJson: _loadTestStoryJson(),
          catalog: _loadCatalog(),
        );
    await _navigateToLoop(tester);
    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();

    expect(find.byType(LoopTimerLine), findsOneWidget);
    // After 4s it must still be waiting (full 8s restarted on resume).
    _advance(clock2, c2, const Duration(milliseconds: 4000));
    await tester.pump();
    expect(c2.read(loopControllerProvider).activeTimerNodeId, 'l_nina_scroll');
    expect(find.byType(LoopTimerLine), findsOneWidget);

    // After full 8s total it expires cleanly to timeout node.
    _advance(clock2, c2, const Duration(milliseconds: 4000));
    _advance(clock2, c2, const Duration(milliseconds: 800));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      c2
          .read(loopControllerProvider)
          .messages
          .any((m) => m.entry.text == 'taking that as a slow nod'),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    c2.dispose();
  });

  testWidgets(
      'recreating full app just after a choice does not repeat reply or double-apply effects',
      (tester) async {
    final clock1 = FakeEngineClock();
    final c1 = await _mountFullApp(
      tester,
      clock: clock1,
      saveStore: testSaveStore,
    );
    c1.read(loopControllerProvider.notifier).loadStoryChapter(
          storyJson: _loadTestStoryJson(),
          catalog: _loadCatalog(),
        );
    _advance(clock1, c1, const Duration(milliseconds: 3350));
    c1.read(loopControllerProvider.notifier).openChat('nina');
    // Pick honesty +1 choice ("save a cup for me").
    c1.read(loopControllerProvider.notifier).selectChoice('open_tea');
    _advance(clock1, c1, const Duration(milliseconds: 500));
    expect(
      c1.read(loopControllerProvider.notifier).runner!.state.honesty,
      1,
    );

    // Kill app right after choice committed.
    await tester.pumpWidget(const SizedBox.shrink());
    c1.dispose();

    // Recreate full app from saved file.
    final clock2 = FakeEngineClock();
    final c2 = await _mountFullApp(
      tester,
      clock: clock2,
      saveStore: testSaveStore,
    );
    final controller2 = c2.read(loopControllerProvider.notifier);
    controller2.loadStoryChapter(
      storyJson: _loadTestStoryJson(),
      catalog: _loadCatalog(),
    );
    // Honesty must still be 1 (never double-applied).
    expect(controller2.runner!.state.honesty, 1);

    await _navigateToLoop(tester);
    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();
    // Outgoing reply appears exactly once.
    expect(
      c2
          .read(loopControllerProvider)
          .messages
          .where((m) => m.entry.text == 'save a cup for me'),
      hasLength(1),
    );

    // Next node continues cleanly.
    _advance(clock2, c2, const Duration(milliseconds: 1500));
    await tester.pump();
    expect(
      c2
          .read(loopControllerProvider)
          .messages
          .any((m) => m.entry.text == 'ignore that typo'),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    c2.dispose();
  });

  testWidgets('damaged primary falls back to backup; both damaged start fresh',
      (tester) async {
    final good = const GameState(
      currentChapter: 1,
      currentNodeId: 'l_nina_open',
      nextMessageIndex: 1,
      honesty: 2,
      chatHistory: {
        'nina': [
          ChatMessageEntry(
            nodeId: 'l_nina_open',
            messageIndex: 0,
            from: 'nina',
            text: 'still awake?',
          ),
        ],
      },
    );
    testSaveStore.saveSync(good);
    testSaveStore.saveSync(good.copyWith(honesty: 3));
    // Corrupt primary save.
    testSaveStore.saveFile.writeAsStringSync('{not valid json');

    final clock1 = FakeEngineClock();
    final c1 = await _mountFullApp(
      tester,
      clock: clock1,
      saveStore: testSaveStore,
    );
    c1.read(loopControllerProvider.notifier).loadStoryChapter(
          storyJson: _loadTestStoryJson(),
          catalog: _loadCatalog(),
        );
    // Recovered from .bak with honesty == 2.
    expect(c1.read(loopControllerProvider.notifier).runner!.state.honesty, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    c1.dispose();

    // Corrupt BOTH primary and backup.
    testSaveStore.saveFile.writeAsStringSync('bad primary');
    testSaveStore.backupFile.writeAsStringSync('bad backup');

    final clock2 = FakeEngineClock();
    final c2 = await _mountFullApp(
      tester,
      clock: clock2,
      saveStore: testSaveStore,
    );
    c2.read(loopControllerProvider.notifier).loadStoryChapter(
          storyJson: _loadTestStoryJson(),
          catalog: _loadCatalog(),
        );
    expect(c2.read(loopControllerProvider.notifier).runner!.state.honesty, 0);
    expect(
      c2.read(loopControllerProvider.notifier).runner!.state.currentNodeId,
      'l_rohan_ping',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    c2.dispose();
  });

  test('clearing test save leaves story_save.json untouched', () {
    final realSaveFile = File('${tempDir.path}/$kRealStorySaveFileName');
    realSaveFile.writeAsStringSync('{"sentinel":"keep-me"}');
    testSaveStore.saveSync(const GameState(currentChapter: 1, honesty: 1));
    testSaveStore.saveSync(const GameState(currentChapter: 1, honesty: 2));
    testSaveStore.tempFile.writeAsStringSync('partial');

    clearSaveStore(testSaveStore);

    expect(testSaveStore.saveFile.existsSync(), isFalse);
    expect(testSaveStore.backupFile.existsSync(), isFalse);
    expect(testSaveStore.tempFile.existsSync(), isFalse);
    expect(realSaveFile.existsSync(), isTrue);
    expect(realSaveFile.readAsStringSync(), '{"sentinel":"keep-me"}');
  });

  testWidgets('no overflow or clipping at 360x640 with 2.0x text scale',
      (tester) async {
    final clock = FakeEngineClock();
    final c = await _mountFullApp(
      tester,
      clock: clock,
      saveStore: testSaveStore,
      size: const Size(360, 640),
      textScale: 2.0,
    );
    c.read(loopControllerProvider.notifier).loadStoryChapter(
          storyJson: _loadTestStoryJson(),
          catalog: _loadCatalog(),
        );
    await _navigateToLoop(tester);
    _advance(clock, c, const Duration(milliseconds: 3350));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('chat_tile_nina')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);
    expect(find.text('save a cup for me'), findsOneWidget);
    expect(find.text('(say nothing)'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });
}
