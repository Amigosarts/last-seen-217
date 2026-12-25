import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/pebble_app_id.dart';
import '../app/pebble_app_scaffold.dart';
import '../app/phone_state.dart';
import '../app/theme.dart';
import '../engine/engine.dart';

/// Pebble OS Notes app driven by `items.json` and engine state.
/// Supports pinned notes, added notes, edited notes with strikethrough,
/// empty spaces for lost notes, and hidden notes count (only when story state allows).
class NotesAppScreen extends ConsumerStatefulWidget {
  const NotesAppScreen({super.key});

  @override
  ConsumerState<NotesAppScreen> createState() => _NotesAppScreenState();
}

class _NotesAppScreenState extends ConsumerState<NotesAppScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(phoneStateProvider.notifier).ensureLoaded();
      ref.read(phoneStateProvider.notifier).clearAppBadge(PebbleAppId.notes);
    });
  }

  @override
  Widget build(BuildContext context) {
    final phone = ref.watch(phoneStateProvider);
    final hiddenCount = phone.hiddenNotesCount;

    final itemNotes = phone.catalog
        .itemsForApp('notes')
        .where((m) =>
            phone.ownedItems.contains(m.item.id) ||
            phone.lostItems.contains(m.item.id))
        .toList(growable: false);

    final engineNotes = phone.gameState.notes
        .where((n) => !n.hidden)
        .toList(growable: false);

    // Combine pinned notes first, then standard notes, leaving empty spaces for lost notes.
    final pinnedEntries = <_DisplayNote>[
      for (final n in engineNotes.where((n) => n.pinned))
        _DisplayNote.fromEngine(n),
      for (final m in itemNotes.where(
          (m) => m.pinned && phone.ownedItems.contains(m.item.id)))
        _DisplayNote.fromItem(m),
    ];

    final lostItemNotes = itemNotes
        .where((m) =>
            phone.lostItems.contains(m.item.id) &&
            !phone.ownedItems.contains(m.item.id))
        .toList(growable: false);

    final regularEntries = <_DisplayNote>[
      for (final n in engineNotes.where((n) => !n.pinned))
        _DisplayNote.fromEngine(n),
      for (final m in itemNotes.where(
          (m) => !m.pinned && phone.ownedItems.contains(m.item.id)))
        _DisplayNote.fromItem(m),
    ];

    return PebbleAppScaffold(
      appId: PebbleAppId.notes,
      subtitle: 'Drafts',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        children: [
          if (pinnedEntries.isNotEmpty) ...[
            for (final note in pinnedEntries) ...[
              _NoteCard(note: note),
              const SizedBox(height: 10),
            ],
          ],
          for (final lost in lostItemNotes) ...[
            _EmptyNoteSpace(key: ValueKey('lost_${lost.item.id}')),
            const SizedBox(height: 10),
          ],
          for (final note in regularEntries) ...[
            _NoteCard(note: note),
            const SizedBox(height: 10),
          ],
          if (pinnedEntries.isEmpty &&
              regularEntries.isEmpty &&
              lostItemNotes.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No notes yet.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: PebbleColors.rain,
                    ),
                textAlign: TextAlign.center,
              ),
            ),
          if (hiddenCount != null) ...[
            const SizedBox(height: 8),
            _HiddenNotesRow(count: hiddenCount),
          ],
        ],
      ),
    );
  }
}

class _DisplayNote {
  const _DisplayNote({
    required this.id,
    required this.title,
    required this.body,
    this.pinned = false,
    this.dateLabel,
    this.strikethroughLine,
    this.appendedLine,
  });

  final String id;
  final String title;
  final String body;
  final bool pinned;
  final String? dateLabel;
  final String? strikethroughLine;
  final String? appendedLine;

  factory _DisplayNote.fromEngine(NoteEntry n) => _DisplayNote(
        id: n.id,
        title: n.title,
        body: n.body,
        pinned: n.pinned,
        strikethroughLine: n.strikethroughLine,
        appendedLine: n.appendedLine,
      );

  factory _DisplayNote.fromItem(PhoneItemMeta m) => _DisplayNote(
        id: m.item.id,
        title: m.item.title,
        body: m.item.body,
        pinned: m.pinned,
        dateLabel: m.item.dateLabel,
      );
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note});

  final _DisplayNote note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      label: [
        if (note.pinned) 'Pinned note',
        if (note.title.isNotEmpty) note.title,
        if (note.body.isNotEmpty) note.body,
        if (note.strikethroughLine != null)
          'crossed out: ${note.strikethroughLine}',
        if (note.appendedLine != null) note.appendedLine!,
      ].join(', '),
      excludeSemantics: true,
      child: Container(
        key: ValueKey('note_${note.id}'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: PebbleColors.slate.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: note.pinned
                ? PebbleColors.lamp.withValues(alpha: 0.42)
                : PebbleColors.hairline,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (note.pinned || note.dateLabel != null) ...[
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (note.pinned)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.push_pin_outlined,
                          size: 14,
                          color: PebbleColors.lamp,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Pinned',
                          style: textTheme.labelMedium?.copyWith(
                            color: PebbleColors.lamp,
                          ),
                        ),
                      ],
                    ),
                  if (note.dateLabel != null)
                    Text(
                      note.dateLabel!,
                      style: textTheme.labelMedium?.copyWith(
                        color: PebbleColors.rain,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            if (note.title.isNotEmpty) ...[
              Text(
                note.title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
            ],
            if (note.body.isNotEmpty)
              Text(
                note.body,
                style: textTheme.bodyMedium?.copyWith(
                  color: PebbleColors.mist.withValues(alpha: 0.9),
                ),
              ),
            if (note.strikethroughLine != null) ...[
              const SizedBox(height: 8),
              Text(
                note.strikethroughLine!,
                style: textTheme.bodyMedium?.copyWith(
                  color: PebbleColors.rain,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: PebbleColors.rain,
                ),
              ),
            ],
            if (note.appendedLine != null) ...[
              const SizedBox(height: 4),
              Text(
                note.appendedLine!,
                style: textTheme.bodyMedium?.copyWith(
                  color: PebbleColors.lamp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyNoteSpace extends StatelessWidget {
  const _EmptyNoteSpace({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Empty note space',
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: PebbleColors.nightDeep.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: PebbleColors.rain.withValues(alpha: 0.25),
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.crop_free_rounded,
          color: PebbleColors.rain.withValues(alpha: 0.32),
          size: 22,
        ),
      ),
    );
  }
}

class _HiddenNotesRow extends StatelessWidget {
  const _HiddenNotesRow({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final label = '$count hidden notes';
    return Semantics(
      label: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: PebbleColors.nightDeep.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: PebbleColors.hairline),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: PebbleColors.rain,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: PebbleColors.rain,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
