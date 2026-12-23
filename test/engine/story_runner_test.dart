import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen/engine/engine.dart';

StoryChapter _ch1() => const StoryChapter(
      chapter: 1,
      start: 'open',
      initialClock: StoryClock(timeText: '2:14 AM', dateText: 'Thu, 12 Nov'),
      nodes: {
        'open': StoryNode(
          id: 'open',
          chat: 'meera',
          messages: [
            StoryMessage(from: 'meera', text: 'first', typingMs: 1000),
            StoryMessage(from: 'meera', text: 'second', typingMs: 1500),
          ],
          choices: [
            StoryChoice(
              id: 'truth',
              text: 'honest reply',
              effects: [
                StoryEffect(type: 'setFlag', key: 'k1', value: 'truth'),
                StoryEffect(type: 'addHonesty', value: 1),
                StoryEffect(
                  type: 'ripple',
                  gain: 'photo_terrace_mic',
                  lose: 'photo_bus_stop',
                ),
              ],
              next: 'timed',
            ),
            StoryChoice(
              id: 'silence',
              text: '(say nothing)',
              isSilence: true,
              silenceDelayMs: 5000,
              next: 'timed',
            ),
          ],
        ),
        'timed': StoryNode(
          id: 'timed',
          chat: 'meera',
          messages: [
            StoryMessage(from: 'meera', text: 'quick?', typingMs: 500),
          ],
          timerMs: 8000,
          onTimeout: 'timeout_end',
          choices: [
            StoryChoice(
              id: 'answer',
              text: 'here',
              effects: [StoryEffect(type: 'addHonesty', value: 1)],
              next: 'date_reveal',
            ),
          ],
        ),
        'timeout_end': StoryNode(
          id: 'timeout_end',
          chat: 'meera',
          messages: [
            StoryMessage(from: 'meera', text: 'too slow', typingMs: 200),
          ],
          effects: [StoryEffect(type: 'endChapter', chapter: 1)],
        ),
        'date_reveal': StoryNode(
          id: 'date_reveal',
          chat: 'meera',
          dateHeader: 'Wed, 12 Nov',
          dateHeaderExpanded: '12 November 2025',
          messages: [
            StoryMessage(from: 'meera', text: '12 nov??', typingMs: 200),
          ],
          onDateHeaderTapEffects: [
            StoryEffect(
              type: 'setClock',
              timeText: '2:17 AM',
              dateText: '12 November 2026',
              isHighlighted: true,
            ),
            StoryEffect(type: 'endChapter', chapter: 1),
          ],
        ),
      },
    );

StoryChapter _ch2() => const StoryChapter(
      chapter: 2,
      start: 'c2_open',
      initialClock:
          StoryClock(timeText: '2:17 AM', dateText: '13 November 2026'),
      nodes: {
        'c2_open': StoryNode(
          id: 'c2_open',
          chat: 'meera',
          messages: [
            StoryMessage(from: 'meera', text: 'chapter two', typingMs: 300),
          ],
          choices: [
            StoryChoice(
              id: 'c2_truth',
              text: 'told her',
              effects: [StoryEffect(type: 'addHonesty', value: 1)],
              next: 'c2_done',
            ),
          ],
        ),
        'c2_done': StoryNode(
          id: 'c2_done',
          chat: 'meera',
          messages: [
            StoryMessage(from: 'meera', text: 'good', typingMs: 100),
          ],
          effects: [StoryEffect(type: 'endChapter', chapter: 2)],
        ),
      },
    );

const _catalog = ItemCatalog(
  items: {
    'photo_terrace_mic':
        StoryItem(id: 'photo_terrace_mic', app: 'gallery', title: 'Mic'),
    'photo_bus_stop': StoryItem(
      id: 'photo_bus_stop',
      app: 'gallery',
      title: 'Bus',
      startsUnlocked: true,
    ),
  },
);

void main() {
  late Directory tempDir;
  late SaveStore saveStore;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('last_seen_runner_test_');
    saveStore = SaveStore(saveFile: File('${tempDir.path}/save.json'));
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test('delivers messages with FakeEngineClock and supports skipTypingDelay',
      () {
    final clock = FakeEngineClock();
    final runner = StoryRunner(
      chapters: {1: _ch1(), 2: _ch2()},
      catalog: _catalog,
      clock: clock,
      saveStore: saveStore,
    );

    runner.startChapter(1);
    expect(runner.state.chatHistory['meera'], isNull);

    // Advance 999ms: first message not yet delivered.
    clock.elapse(const Duration(milliseconds: 999));
    expect(runner.state.chatHistory['meera'], isNull);

    // Advance 1ms: first message delivered.
    clock.elapse(const Duration(milliseconds: 1));
    expect(runner.state.chatHistory['meera']!.map((m) => m.text).toList(),
        ['first']);

    // Tap chat skips remaining delay for second message immediately.
    runner.skipTypingDelay();
    expect(runner.state.chatHistory['meera']!.map((m) => m.text).toList(),
        ['first', 'second']);
    expect(runner.availableChoices, hasLength(2));
    runner.dispose();
  });

  test('resuming mid-conversation continues at the exact next message', () {
    final clock1 = FakeEngineClock();
    final runner1 = StoryRunner(
      chapters: {1: _ch1()},
      catalog: _catalog,
      clock: clock1,
      saveStore: saveStore,
    );
    runner1.startChapter(1);
    clock1.elapse(const Duration(milliseconds: 1000));
    expect(runner1.state.nextMessageIndex, 1);
    runner1.dispose();

    // Simulate app restart from saved file.
    final loaded = saveStore.loadSync().state!;
    final clock2 = FakeEngineClock();
    final runner2 = StoryRunner(
      chapters: {1: _ch1()},
      catalog: _catalog,
      clock: clock2,
      saveStore: saveStore,
      initialState: loaded,
    );
    runner2.resume();
    expect(runner2.state.chatHistory['meera']!.map((m) => m.text).toList(),
        ['first']);

    clock2.elapse(const Duration(milliseconds: 1500));
    expect(runner2.state.chatHistory['meera']!.map((m) => m.text).toList(),
        ['first', 'second']);
    runner2.dispose();
  });

  test('resuming never applies a choice effects twice', () {
    final clock = FakeEngineClock();
    final runner = StoryRunner(
      chapters: {1: _ch1()},
      catalog: _catalog,
      clock: clock,
      saveStore: saveStore,
    );
    runner.startChapter(1);
    clock.elapse(const Duration(milliseconds: 2500));

    runner.choose('truth');
    expect(runner.state.honesty, 1);
    expect(runner.state.ownedItems, contains('photo_terrace_mic'));

    // Save mid-state where the choice is already recorded in appliedChoiceKeys,
    // then simulate choosing/resuming again.
    final saved = saveStore.loadSync().state!;
    final resumed = StoryRunner(
      chapters: {1: _ch1()},
      catalog: _catalog,
      clock: FakeEngineClock(),
      saveStore: saveStore,
      initialState: saved.copyWith(currentNodeId: 'open', nextMessageIndex: 2),
    );
    resumed.resume();
    resumed.choose('truth');
    expect(resumed.state.honesty, 1);
    runner.dispose();
    resumed.dispose();
  });

  test('timed choice expires to onTimeout and restarts full timer on resume',
      () async {
    final clock1 = FakeEngineClock();
    final runner1 = StoryRunner(
      chapters: {1: _ch1()},
      catalog: _catalog,
      clock: clock1,
      saveStore: saveStore,
    );
    runner1.startChapter(1);
    clock1.elapse(const Duration(milliseconds: 2500));
    runner1.choose('truth');
    clock1.elapse(const Duration(milliseconds: 500)); // timed messages done

    expect(runner1.state.currentNodeId, 'timed');
    expect(runner1.hasActiveReplyTimer, isTrue);

    // Wait 5 seconds then simulate closing app before 8s expires.
    clock1.elapse(const Duration(milliseconds: 5000));
    expect(runner1.state.currentNodeId, 'timed');
    runner1.dispose();

    // Resume on a fresh clock: timer must RESTART for full 8000ms.
    final events = <EngineEvent>[];
    final clock2 = FakeEngineClock();
    final runner2 = StoryRunner(
      chapters: {1: _ch1()},
      catalog: _catalog,
      clock: clock2,
      saveStore: saveStore,
      initialState: saveStore.loadSync().state,
    );
    final sub = runner2.events.listen(events.add);
    runner2.resume();

    // After 4s it must still be on `timed` (would have expired if not reset).
    clock2.elapse(const Duration(milliseconds: 4000));
    expect(runner2.state.currentNodeId, 'timed');

    // After full 8s it transitions to `timeout_end`.
    clock2.elapse(const Duration(milliseconds: 4000));
    expect(runner2.state.currentNodeId, 'timeout_end');
    clock2.elapse(const Duration(milliseconds: 200));
    expect(runner2.state.completedChapters, contains(1));
    await pumpEventQueue();
    expect(
      events.whereType<TimerStartedEvent>().first.restartedOnResume,
      isTrue,
    );

    await sub.cancel();
    runner2.dispose();
  });

  test('silence 5s delay works even when timerDisabled is true', () {
    final clock = FakeEngineClock();
    final runner = StoryRunner(
      chapters: {1: _ch1()},
      catalog: _catalog,
      clock: clock,
      saveStore: saveStore,
      timerDisabled: true,
    );
    runner.startChapter(1);
    clock.elapse(const Duration(milliseconds: 2500));

    runner.choose('silence');
    expect(runner.hasActiveSilenceDelay, isTrue);
    expect(runner.state.currentNodeId, 'open');

    clock.elapse(const Duration(milliseconds: 4999));
    expect(runner.state.currentNodeId, 'open');

    clock.elapse(const Duration(milliseconds: 1));
    expect(runner.state.currentNodeId, 'timed');
    // Timed reply timer stays off because timerDisabled is true.
    clock.elapse(const Duration(milliseconds: 500));
    expect(runner.hasActiveReplyTimer, isFalse);
    runner.dispose();
  });

  test('replaying an earlier chapter warns first and prevents honesty farming',
      () {
    final clock = FakeEngineClock();
    final runner = StoryRunner(
      chapters: {1: _ch1(), 2: _ch2()},
      catalog: _catalog,
      clock: clock,
      saveStore: saveStore,
    );

    // Complete Ch 1 with honesty = 2.
    runner.startChapter(1);
    clock.elapse(const Duration(milliseconds: 2500));
    runner.choose('truth'); // +1 -> 1
    clock.elapse(const Duration(milliseconds: 500));
    runner.choose('answer'); // +1 -> 2
    clock.elapse(const Duration(milliseconds: 200));
    runner.tapDateHeader(); // ends Ch 1
    expect(runner.state.honesty, 2);

    // Start and complete Ch 2 with honesty = 3.
    runner.startChapter(2);
    clock.elapse(const Duration(milliseconds: 300));
    runner.choose('c2_truth'); // +1 -> 3
    clock.elapse(const Duration(milliseconds: 100));
    expect(runner.state.honesty, 3);
    expect(runner.state.completedChapters, containsAll([1, 2]));

    // Replaying Ch 1 without confirmation must warn and NOT mutate state.
    final unconfirmed = runner.replayChapter(1);
    expect(unconfirmed.started, isFalse);
    expect(unconfirmed.requiresConfirmation, isTrue);
    expect(unconfirmed.warning, contains('replace'));
    expect(runner.state.honesty, 3);
    expect(runner.state.currentChapter, 2);

    // Confirm replay: restores Ch 1 start snapshot (honesty 0), clears Ch 2.
    final confirmed =
        runner.replayChapter(1, confirmReplaceLaterProgress: true);
    expect(confirmed.started, isTrue);
    expect(runner.state.currentChapter, 1);
    expect(runner.state.highestReachedChapter, 1);
    expect(runner.state.honesty, 0);
    expect(runner.state.completedChapters, isEmpty);

    // Re-earning the same choices yields honesty = 2, NOT 5.
    clock.elapse(const Duration(milliseconds: 2500));
    runner.choose('truth');
    clock.elapse(const Duration(milliseconds: 500));
    runner.choose('answer');
    expect(runner.state.honesty, 2);
    runner.dispose();
  });
}
