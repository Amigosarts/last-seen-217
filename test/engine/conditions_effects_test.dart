import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen/engine/engine.dart';

void main() {
  const evaluator = ConditionEvaluator();
  const applier = EffectApplier();

  const catalog = ItemCatalog(
    items: {
      'photo_terrace_mic': StoryItem(
        id: 'photo_terrace_mic',
        app: 'gallery',
        title: 'Terrace mic',
      ),
      'photo_bus_stop': StoryItem(
        id: 'photo_bus_stop',
        app: 'gallery',
        title: 'Bus stop',
        startsUnlocked: true,
      ),
      'tune_liar_playlist': StoryItem(
        id: 'tune_liar_playlist',
        app: 'tunes',
        title: 'songs aarav pretended to hear',
      ),
      'note_episode_ideas': StoryItem(
        id: 'note_episode_ideas',
        app: 'notes',
        title: 'Episode ideas',
        startsUnlocked: true,
      ),
      'note_admission_email': StoryItem(
        id: 'note_admission_email',
        app: 'notes',
        title: 'Admission email',
      ),
    },
  );

  group('ConditionEvaluator', () {
    final state = GameState(
      honesty: 3,
      flags: const {'k1': 'truth', 'k2': 'hide'},
      ownedItems: const {'photo_bus_stop'},
      solvedPuzzles: const {'p1'},
    );

    test('flagEquals matches and rejects', () {
      expect(
        evaluator.evaluate(
          const StoryCondition(type: 'flagEquals', key: 'k1', value: 'truth'),
          state,
        ),
        isTrue,
      );
      expect(
        evaluator.evaluate(
          const StoryCondition(type: 'flagEquals', key: 'k1', value: 'lie'),
          state,
        ),
        isFalse,
      );
    });

    test('honestyAtLeast checks threshold', () {
      expect(
        evaluator.evaluate(
          const StoryCondition(type: 'honestyAtLeast', value: 3),
          state,
        ),
        isTrue,
      );
      expect(
        evaluator.evaluate(
          const StoryCondition(type: 'honestyAtLeast', value: 4),
          state,
        ),
        isFalse,
      );
    });

    test('hasItem checks ownedItems', () {
      expect(
        evaluator.evaluate(
          const StoryCondition(type: 'hasItem', itemId: 'photo_bus_stop'),
          state,
        ),
        isTrue,
      );
      expect(
        evaluator.evaluate(
          const StoryCondition(type: 'hasItem', itemId: 'photo_terrace_mic'),
          state,
        ),
        isFalse,
      );
    });

    test('puzzleSolved checks solvedPuzzles', () {
      expect(
        evaluator.evaluate(
          const StoryCondition(type: 'puzzleSolved', puzzleId: 'p1'),
          state,
        ),
        isTrue,
      );
      expect(
        evaluator.evaluate(
          const StoryCondition(type: 'puzzleSolved', puzzleId: 'p2'),
          state,
        ),
        isFalse,
      );
    });

    test('all and any combine nested conditions', () {
      expect(
        evaluator.evaluate(
          const StoryCondition(
            type: 'all',
            conditions: [
              StoryCondition(type: 'flagEquals', key: 'k1', value: 'truth'),
              StoryCondition(type: 'honestyAtLeast', value: 3),
            ],
          ),
          state,
        ),
        isTrue,
      );
      expect(
        evaluator.evaluate(
          const StoryCondition(
            type: 'all',
            conditions: [
              StoryCondition(type: 'flagEquals', key: 'k1', value: 'truth'),
              StoryCondition(type: 'honestyAtLeast', value: 5),
            ],
          ),
          state,
        ),
        isFalse,
      );
      expect(
        evaluator.evaluate(
          const StoryCondition(
            type: 'any',
            conditions: [
              StoryCondition(type: 'puzzleSolved', puzzleId: 'missing'),
              StoryCondition(type: 'hasItem', itemId: 'photo_bus_stop'),
            ],
          ),
          state,
        ),
        isTrue,
      );
      expect(
        evaluator.evaluate(
          const StoryCondition(
            type: 'any',
            conditions: [
              StoryCondition(type: 'puzzleSolved', puzzleId: 'missing'),
              StoryCondition(type: 'honestyAtLeast', value: 5),
            ],
          ),
          state,
        ),
        isFalse,
      );
    });

    test('unknown condition throws ArgumentError', () {
      expect(
        () => evaluator.evaluate(
          const StoryCondition(type: 'bogus'),
          state,
        ),
        throwsArgumentError,
      );
    });
  });

  group('EffectApplier', () {
    test('setFlag stores key and value', () {
      final res = applier.apply(
        const StoryEffect(type: 'setFlag', key: 'k1', value: 'truth'),
        GameState.fresh(catalog: catalog),
        catalog,
      );
      expect(res.state.flags['k1'], 'truth');
    });

    test('addHonesty clamps strictly between 0 and 5', () {
      var state = GameState.fresh(catalog: catalog);
      state = applier
          .apply(
            const StoryEffect(type: 'addHonesty', value: 10),
            state,
            catalog,
          )
          .state;
      expect(state.honesty, 5);

      state = applier
          .apply(
            const StoryEffect(type: 'addHonesty', value: -99),
            state,
            catalog,
          )
          .state;
      expect(state.honesty, 0);
    });

    test('ripple gains, loses, badges apps, and emits tone + toast', () {
      final res = applier.apply(
        const StoryEffect(
          type: 'ripple',
          gain: 'photo_terrace_mic',
          lose: 'photo_bus_stop',
        ),
        GameState.fresh(catalog: catalog),
        catalog,
      );
      expect(res.state.ownedItems, contains('photo_terrace_mic'));
      expect(res.state.ownedItems, isNot(contains('photo_bus_stop')));
      expect(res.state.lostItems, contains('photo_bus_stop'));
      expect(res.state.badgedApps, contains('gallery'));
      expect(res.events.whereType<SoundEvent>().single.soundId, 'ripple');
      expect(res.events.whereType<ToastEvent>().single.message,
          'Something changed.');
      expect(res.events.whereType<RippleEvent>().single.affectedApps,
          contains('gallery'));
    });

    test('ripple tune_liar_playlist renames playlist', () {
      final res = applier.apply(
        const StoryEffect(
          type: 'ripple',
          gain: 'tune_liar_playlist',
          lose: 'note_episode_ideas',
        ),
        GameState.fresh(catalog: catalog),
        catalog,
      );
      expect(res.state.playlistTitle, 'songs aarav pretended to hear');
      expect(res.state.badgedApps, containsAll(['tunes', 'notes']));
      expect(res.state.lostItems, contains('note_episode_ideas'));
    });

    test('unlockItem adds item and badges its app', () {
      final res = applier.apply(
        const StoryEffect(type: 'unlockItem', itemId: 'note_admission_email'),
        GameState.fresh(catalog: catalog),
        catalog,
      );
      expect(res.state.ownedItems, contains('note_admission_email'));
      expect(res.state.badgedApps, contains('notes'));
    });

    test('addNote and editNote update notes list and badge notes app', () {
      var res = applier.apply(
        const StoryEffect(
          type: 'addNote',
          noteId: 'n1',
          title: 'Draft',
          body: 'line one',
          pinned: true,
        ),
        GameState.fresh(catalog: catalog),
        catalog,
      );
      expect(res.state.notes, hasLength(1));
      expect(res.state.notes.single.pinned, isTrue);
      expect(res.state.badgedApps, contains('notes'));

      res = applier.apply(
        const StoryEffect(
          type: 'editNote',
          noteId: 'n1',
          strikethroughLine: 'line one',
          appendedLine: 'line two',
        ),
        res.state,
        catalog,
      );
      expect(res.state.notes.single.strikethroughLine, 'line one');
      expect(res.state.notes.single.appendedLine, 'line two');
    });

    test('showToast emits ToastEvent without mutating state', () {
      final initial = GameState.fresh(catalog: catalog);
      final res = applier.apply(
        const StoryEffect(type: 'showToast', text: 'Quiet toast'),
        initial,
        catalog,
      );
      expect(res.events.whereType<ToastEvent>().single.message, 'Quiet toast');
      expect(res.state.honesty, initial.honesty);
    });

    test('setClock updates story clock fields', () {
      final res = applier.apply(
        const StoryEffect(
          type: 'setClock',
          timeText: '2:17 AM',
          dateText: '12 November 2026',
          isHighlighted: true,
        ),
        GameState.fresh(catalog: catalog),
        catalog,
      );
      expect(res.state.clock.timeText, '2:17 AM');
      expect(res.state.clock.dateText, '12 November 2026');
      expect(res.state.clock.isHighlighted, isTrue);
    });

    test('endChapter marks chapter complete and emits ChapterEndedEvent', () {
      final res = applier.apply(
        const StoryEffect(type: 'endChapter', chapter: 1),
        GameState.fresh(catalog: catalog),
        catalog,
      );
      expect(res.state.completedChapters, contains(1));
      expect(res.events.whereType<ChapterEndedEvent>().single.chapter, 1);
    });

    test('playEnding records endingId and emits EndingPlayedEvent', () {
      final res = applier.apply(
        const StoryEffect(type: 'playEnding', endingId: 'delivered'),
        GameState.fresh(catalog: catalog),
        catalog,
      );
      expect(res.state.endingId, 'delivered');
      expect(res.events.whereType<EndingPlayedEvent>().single.endingId,
          'delivered');
    });
  });
}
