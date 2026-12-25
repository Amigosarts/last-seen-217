import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen/app/pebble_app_id.dart';
import 'package:last_seen/app/phone_state.dart';
import 'package:last_seen/app/settings_state.dart';
import 'package:last_seen/apps/gallery_app.dart';
import 'package:last_seen/apps/loop/loop_controller.dart';
import 'package:last_seen/apps/notes_app.dart';
import 'package:last_seen/apps/recorder_app.dart';
import 'package:last_seen/apps/settings_app.dart';
import 'package:last_seen/apps/tunes_app.dart';
import 'package:last_seen/engine/engine.dart';
import 'package:last_seen/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

PhoneCatalog _loadCatalog() {
  final raw = jsonDecode(File('assets/story/items.json').readAsStringSync())
      as Map<String, dynamic>;
  return PhoneCatalog.fromJson(raw);
}

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  required SharedPreferences prefs,
  required SaveStore saveStore,
  Size size = const Size(412, 915),
  double textScale = 1.0,
  VoidCallback? onRippleTone,
  FakeEngineClock? clock,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      loopEngineConfigProvider.overrideWithValue(
        LoopEngineConfig(saveStore: saveStore),
      ),
      phoneEngineConfigProvider.overrideWithValue(
        PhoneEngineConfig(
          initialCatalog: _loadCatalog(),
          onRippleTone: onRippleTone,
          clock: clock,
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
  await tester.pumpAndSettle();
  return container;
}

Future<void> _enterHome(WidgetTester tester) async {
  await tester.tap(find.text('Pick up phone'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Unlock'));
  await tester.pumpAndSettle();
}

void main() {
  late Directory tempDir;
  late SaveStore saveStore;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('other_apps_test_');
    saveStore = SaveStore(saveFile: File('${tempDir.path}/save.json'));
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  testWidgets('Gallery shows asset IDs, locked album 217, full view, and ripple empty frame',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    var toneCalls = 0;
    final clock = FakeEngineClock();
    final c = await _pumpApp(
      tester,
      prefs: prefs,
      saveStore: saveStore,
      onRippleTone: () => toneCalls++,
      clock: clock,
    );

    // Trigger K1 truth ripple: gain photo_terrace_mic, lose photo_bus_stop.
    c.read(phoneStateProvider.notifier).triggerDebugK1Truth();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Something changed.'), findsOneWidget);
    expect(toneCalls, 1);
    expect(c.read(phoneStateProvider).badgedApps, contains(PebbleAppId.gallery));

    // Dismiss toast and open Home -> Gallery (badge dot clears).
    c.read(phoneStateProvider.notifier).dismissToast();
    await _enterHome(tester);
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    expect(c.read(phoneStateProvider).badgedApps, isNot(contains(PebbleAppId.gallery)));

    // Album 217 is visible & locked.
    expect(find.text('217'), findsOneWidget);
    expect(find.textContaining('Locked'), findsOneWidget);
    await tester.tap(find.text('217'));
    await tester.pumpAndSettle();
    expect(find.text('Album 217 is locked.'), findsOneWidget);

    // Gained item present, lost item leaves empty frame.
    expect(find.byKey(const ValueKey('photo_photo_terrace_mic')), findsOneWidget);
    expect(find.byKey(const ValueKey('lost_photo_bus_stop')), findsOneWidget);
    expect(find.text('photo_terrace_mic'), findsOneWidget);

    // Open full-screen viewer and close.
    await tester.tap(find.byKey(const ValueKey('photo_photo_terrace_mic')));
    await tester.pumpAndSettle();
    expect(find.text('Terrace mic'), findsOneWidget);
    expect(find.text('photo_terrace_mic'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('217'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });

  testWidgets('Recorder plays timed captions with no audio file and shows empty slot for lost note',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final c = await _pumpApp(tester, prefs: prefs, saveStore: saveStore);

    await _enterHome(tester);
    await tester.tap(find.text('Recorder'));
    await tester.pumpAndSettle();

    expect(find.text('Episode 1'), findsOneWidget);
    await tester.tap(find.text('Episode 1'));
    await tester.pump();
    expect(find.text('[static hum]'), findsOneWidget);

    // Advance timed captions without any audio file.
    await tester.pump(const Duration(milliseconds: 2400));
    expect(find.text('power is back. check the clock.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 3000));
    expect(find.text("2:17. guess that's our time now."), findsOneWidget);

    // Pause and close player cleanly.
    await tester.tap(find.byIcon(Icons.pause_circle_outline_rounded));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();

    // Lose voice_episode_1 via ripple -> empty recording slot remains.
    c.read(phoneStateProvider.notifier).applyEffects(const [
      StoryEffect(type: 'ripple', gain: 'photo_birthday', lose: 'voice_episode_1'),
    ]);
    await tester.pump();
    expect(find.byKey(const ValueKey('lost_voice_episode_1')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });

  testWidgets('Tunes renames playlist and Notes supports pinned, edited strikethrough, lost space, and hidden count',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final c = await _pumpApp(tester, prefs: prefs, saveStore: saveStore);

    await _enterHome(tester);
    await tester.tap(find.text('Tunes'));
    await tester.pumpAndSettle();
    expect(find.text('radio 217 bangers'), findsOneWidget);
    expect(find.text('Power Cut Lullaby'), findsOneWidget);

    // Trigger K1 lie ripple -> playlist renamed & note_episode_ideas lost.
    c.read(phoneStateProvider.notifier).triggerDebugK1Lie();
    await tester.pump();
    expect(find.text('songs aarav pretended to hear'), findsOneWidget);
    expect(c.read(phoneStateProvider).badgedApps, contains(PebbleAppId.notes));

    // Back to Home -> Notes.
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();

    // Hidden notes count must NOT appear until story state enables it.
    expect(find.textContaining('hidden notes'), findsNothing);
    // Lost note leaves empty space.
    expect(find.byKey(const ValueKey('lost_note_episode_ideas')), findsOneWidget);

    // Add pinned note, edited note with strikethrough, and enable hidden count.
    c.read(phoneStateProvider.notifier).applyEffects(const [
      StoryEffect(
        type: 'addNote',
        noteId: 'n_pinned',
        title: 'Pinned draft',
        body: 'check later',
        pinned: true,
      ),
      StoryEffect(
        type: 'editNote',
        noteId: 'n_pinned',
        strikethroughLine: 'old line',
        appendedLine: 'new line',
      ),
      StoryEffect(type: 'setFlag', key: 'hidden_notes_count', value: 41),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Pinned'), findsOneWidget);
    expect(find.text('Pinned draft'), findsOneWidget);
    final strikeText = tester.widget<Text>(find.text('old line'));
    expect(strikeText.style?.decoration, TextDecoration.lineThrough);
    expect(find.text('new line'), findsOneWidget);
    expect(find.text('41 hidden notes'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });

  testWidgets('Settings persist via shared_preferences, apply to Loop, and Storage gates Blocked item',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final c = await _pumpApp(tester, prefs: prefs, saveStore: saveStore);

    await _enterHome(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    // Toggle all settings and pick Large text size.
    await tester.tap(find.text('Timer off'));
    await tester.tap(find.text('Reduced motion'));
    await tester.tap(find.text('Vibration off'));
    await tester.tap(find.text('Faster messages'));
    await tester.tap(find.text('L'));
    await tester.pumpAndSettle();

    // Applied immediately to Loop accessibility state.
    final loopA11y = c.read(loopAccessibilityProvider);
    expect(loopA11y.timerOff, isTrue);
    expect(loopA11y.reducedMotion, isTrue);
    expect(loopA11y.vibrationOff, isTrue);
    expect(loopA11y.fasterMessages, isTrue);
    expect(c.read(pebbleSettingsProvider).textScale, 1.2);

    // Storage hides Blocked until story state allows it.
    await tester.tap(find.text('Storage'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Blocked'), findsNothing);

    // Story enables Blocked clue.
    c.read(phoneStateProvider.notifier).applyEffects(const [
      StoryEffect(type: 'setFlag', key: 'show_blocked_storage', value: true),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Blocked: 23 items'), findsOneWidget);
    await tester.tap(find.text('Blocked: 23 items'));
    await tester.pumpAndSettle();
    expect(find.text('Unlock required'), findsOneWidget);

    // Trigger K1 lie ripple so we also verify ripple persistence across restart.
    c.read(phoneStateProvider.notifier).triggerDebugK1Lie();
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();

    // Recreate entire app with same SharedPreferences & SaveStore.
    final c2 = await _pumpApp(tester, prefs: prefs, saveStore: saveStore);
    final s2 = c2.read(pebbleSettingsProvider);
    expect(s2.timerOff, isTrue);
    expect(s2.reducedMotion, isTrue);
    expect(s2.vibrationOff, isTrue);
    expect(s2.fasterMessages, isTrue);
    expect(s2.textScale, 1.2);
    expect(c2.read(phoneStateProvider).playlistTitle, 'songs aarav pretended to hear');
    expect(c2.read(phoneStateProvider).lostItems, contains('note_episode_ideas'));
    expect(c2.read(phoneStateProvider).blockedStorageCount, 23);

    await tester.pumpWidget(const SizedBox.shrink());
    c2.dispose();
  });

  testWidgets('all new apps render without overflow at 360x640 with 2.0x text scale',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        loopEngineConfigProvider.overrideWithValue(
          LoopEngineConfig(saveStore: saveStore),
        ),
        phoneEngineConfigProvider.overrideWithValue(
          PhoneEngineConfig(initialCatalog: _loadCatalog()),
        ),
      ],
    );
    addTearDown(container.dispose);

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final screens = <Widget>[
      const GalleryAppScreen(),
      const RecorderAppScreen(),
      const TunesAppScreen(),
      const NotesAppScreen(),
      SettingsAppScreen(onOpenChapters: () {}),
    ];

    for (final screen in screens) {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(2.0),
            ),
            child: MaterialApp(home: screen),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    // Also test Settings -> Storage page with Blocked visible at 2.0x.
    container.read(phoneStateProvider.notifier).applyEffects(const [
      StoryEffect(type: 'setFlag', key: 'show_blocked_storage', value: true),
      StoryEffect(type: 'setFlag', key: 'hidden_notes_count', value: 41),
    ]);
    await tester.scrollUntilVisible(
      find.text('Storage'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Storage'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Blocked: 23 items'), findsOneWidget);
  });
}
