import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/pebble_app_id.dart';
import '../app/pebble_app_scaffold.dart';
import '../app/phone_state.dart';
import '../app/theme.dart';

/// Pebble OS Tunes app displaying the shared playlist from `items.json`.
/// Playlist title updates dynamically when rippled (e.g. `tune_liar_playlist`).
class TunesAppScreen extends ConsumerStatefulWidget {
  const TunesAppScreen({super.key});

  @override
  ConsumerState<TunesAppScreen> createState() => _TunesAppScreenState();
}

class _TunesAppScreenState extends ConsumerState<TunesAppScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(phoneStateProvider.notifier).ensureLoaded();
      ref.read(phoneStateProvider.notifier).clearAppBadge(PebbleAppId.tunes);
    });
  }

  @override
  Widget build(BuildContext context) {
    final phone = ref.watch(phoneStateProvider);
    final textTheme = Theme.of(context).textTheme;
    final tracks = phone.catalog.catalog.playlistTracks;
    final title = phone.playlistTitle;
    final renamed = phone.ownedItems.contains('tune_liar_playlist');

    return PebbleAppScaffold(
      appId: PebbleAppId.tunes,
      subtitle: 'Playlist',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: PebbleColors.slate.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: renamed
                    ? PebbleColors.lamp.withValues(alpha: 0.48)
                    : PebbleColors.hairline,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SHARED PLAYLIST',
                  style: textTheme.labelMedium?.copyWith(
                    color: renamed ? PebbleColors.lamp : PebbleColors.rain,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                Semantics(
                  header: true,
                  label: 'Playlist $title',
                  child: Text(
                    title,
                    style: textTheme.headlineMedium?.copyWith(fontSize: 22),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${tracks.length} tracks',
                  style: textTheme.labelMedium?.copyWith(
                    color: PebbleColors.rain,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < tracks.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _TrackRow(index: i + 1, title: tracks[i]),
          ],
        ],
      ),
    );
  }
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({
    required this.index,
    required this.title,
  });

  final int index;
  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      label: 'Track $index: $title',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: PebbleColors.slate.withValues(alpha: 0.68),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: PebbleColors.hairline),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                index.toString().padLeft(2, '0'),
                style: textTheme.labelMedium?.copyWith(
                  color: PebbleColors.rain,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
