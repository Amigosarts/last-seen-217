import 'models.dart';

class EffectApplyResult {
  const EffectApplyResult({
    required this.state,
    required this.events,
  });

  final GameState state;
  final List<EngineEvent> events;
}

/// Pure applier for all story effects from GAME_SPEC.md Section 7.2.
class EffectApplier {
  const EffectApplier();

  EffectApplyResult applyAll(
    List<StoryEffect> effects,
    GameState state,
    ItemCatalog catalog,
  ) {
    var current = state;
    final events = <EngineEvent>[];

    for (final effect in effects) {
      final result = apply(effect, current, catalog);
      current = result.state;
      events.addAll(result.events);
    }

    return EffectApplyResult(state: current, events: events);
  }

  EffectApplyResult apply(
    StoryEffect effect,
    GameState state,
    ItemCatalog catalog,
  ) {
    switch (effect.type) {
      case 'setFlag':
        final key = effect.key;
        if (key == null || key.isEmpty) {
          throw ArgumentError('setFlag requires a non-empty key');
        }
        final nextFlags = Map<String, dynamic>.from(state.flags);
        nextFlags[key] = effect.value;
        return EffectApplyResult(
          state: state.copyWith(flags: nextFlags),
          events: const [],
        );

      case 'addHonesty':
        final delta = (effect.value as num?)?.toInt() ?? 0;
        final clamped = (state.honesty + delta).clamp(kMinHonesty, kMaxHonesty);
        return EffectApplyResult(
          state: state.copyWith(honesty: clamped),
          events: const [],
        );

      case 'ripple':
        final owned = Set<String>.from(state.ownedItems);
        final lost = Set<String>.from(state.lostItems);
        final badged = Set<String>.from(state.badgedApps);
        final affectedApps = <String>{};
        var playlistTitle = state.playlistTitle;

        if (effect.gain != null && effect.gain!.isNotEmpty) {
          final gainId = effect.gain!;
          owned.add(gainId);
          lost.remove(gainId);
          if (gainId == 'tune_liar_playlist') {
            playlistTitle = kLiarPlaylistTitle;
          }
          final app = catalog[gainId]?.app;
          if (app != null) {
            affectedApps.add(app);
            badged.add(app);
          }
        }

        if (effect.lose != null && effect.lose!.isNotEmpty) {
          final loseId = effect.lose!;
          owned.remove(loseId);
          lost.add(loseId);
          final app = catalog[loseId]?.app;
          if (app != null) {
            affectedApps.add(app);
            badged.add(app);
          }
        }

        const toastText = 'Something changed.';
        return EffectApplyResult(
          state: state.copyWith(
            ownedItems: owned,
            lostItems: lost,
            badgedApps: badged,
            playlistTitle: playlistTitle,
          ),
          events: [
            const SoundEvent('ripple'),
            RippleEvent(
              gain: effect.gain,
              lose: effect.lose,
              affectedApps: affectedApps,
              toastText: toastText,
            ),
            const ToastEvent(toastText),
          ],
        );

      case 'unlockItem':
        final itemId = effect.itemId;
        if (itemId == null || itemId.isEmpty) {
          throw ArgumentError('unlockItem requires a non-empty itemId');
        }
        final owned = Set<String>.from(state.ownedItems)..add(itemId);
        final lost = Set<String>.from(state.lostItems)..remove(itemId);
        final badged = Set<String>.from(state.badgedApps);
        final app = catalog[itemId]?.app;
        if (app != null) badged.add(app);
        return EffectApplyResult(
          state: state.copyWith(
            ownedItems: owned,
            lostItems: lost,
            badgedApps: badged,
          ),
          events: const [],
        );

      case 'addNote':
        final noteId = effect.noteId;
        if (noteId == null || noteId.isEmpty) {
          throw ArgumentError('addNote requires a noteId');
        }
        final notes = List<NoteEntry>.from(state.notes);
        final existingIndex = notes.indexWhere((n) => n.id == noteId);
        final entry = NoteEntry(
          id: noteId,
          title: effect.title ?? '',
          body: effect.body ?? '',
          pinned: effect.pinned,
          hidden: effect.hidden,
        );
        if (existingIndex >= 0) {
          notes[existingIndex] = entry;
        } else {
          notes.add(entry);
        }
        final badged = Set<String>.from(state.badgedApps)..add('notes');
        return EffectApplyResult(
          state: state.copyWith(notes: notes, badgedApps: badged),
          events: const [],
        );

      case 'editNote':
        final noteId = effect.noteId;
        if (noteId == null || noteId.isEmpty) {
          throw ArgumentError('editNote requires a noteId');
        }
        final notes = List<NoteEntry>.from(state.notes);
        final idx = notes.indexWhere((n) => n.id == noteId);
        if (idx >= 0) {
          notes[idx] = notes[idx].copyWith(
            title: effect.title,
            body: effect.body,
            strikethroughLine: effect.strikethroughLine,
            appendedLine: effect.appendedLine,
          );
        } else {
          notes.add(
            NoteEntry(
              id: noteId,
              title: effect.title ?? '',
              body: effect.body ?? '',
              pinned: effect.pinned,
              hidden: effect.hidden,
              strikethroughLine: effect.strikethroughLine,
              appendedLine: effect.appendedLine,
            ),
          );
        }
        final badged = Set<String>.from(state.badgedApps)..add('notes');
        return EffectApplyResult(
          state: state.copyWith(notes: notes, badgedApps: badged),
          events: const [],
        );

      case 'showToast':
        return EffectApplyResult(
          state: state,
          events: [ToastEvent(effect.text ?? '')],
        );

      case 'setClock':
        final nextClock = state.clock.copyWith(
          timeText: effect.timeText,
          dateText: effect.dateText,
          isHighlighted: effect.isHighlighted,
        );
        return EffectApplyResult(
          state: state.copyWith(clock: nextClock),
          events: const [],
        );

      case 'endChapter':
        final chapterNum = effect.chapter ?? state.currentChapter;
        final completed = Set<int>.from(state.completedChapters)..add(chapterNum);
        return EffectApplyResult(
          state: state.copyWith(completedChapters: completed),
          events: [ChapterEndedEvent(chapterNum)],
        );

      case 'playEnding':
        final endingId = effect.endingId;
        if (endingId == null || endingId.isEmpty) {
          throw ArgumentError('playEnding requires an endingId');
        }
        return EffectApplyResult(
          state: state.copyWith(endingId: endingId),
          events: [EndingPlayedEvent(endingId)],
        );

      default:
        throw ArgumentError('Unknown effect type: ${effect.type}');
    }
  }
}
