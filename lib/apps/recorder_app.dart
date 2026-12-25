import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/pebble_app_id.dart';
import '../app/pebble_app_scaffold.dart';
import '../app/phone_state.dart';
import '../app/theme.dart';

/// Pebble OS Recorder app driven by `items.json` and engine state.
/// Plays timed captions smoothly with NO audio file and NO `just_audio` package.
class RecorderAppScreen extends ConsumerStatefulWidget {
  const RecorderAppScreen({super.key});

  @override
  ConsumerState<RecorderAppScreen> createState() => _RecorderAppScreenState();
}

class _RecorderAppScreenState extends ConsumerState<RecorderAppScreen> {
  PhoneItemMeta? _activeNote;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(phoneStateProvider.notifier).ensureLoaded();
      ref.read(phoneStateProvider.notifier).clearAppBadge(PebbleAppId.recorder);
    });
  }

  @override
  Widget build(BuildContext context) {
    final phone = ref.watch(phoneStateProvider);
    final entries = phone.catalog
        .itemsForApp('recorder')
        .where((m) =>
            phone.ownedItems.contains(m.item.id) ||
            phone.lostItems.contains(m.item.id))
        .toList(growable: false);

    return PebbleAppScaffold(
      appId: PebbleAppId.recorder,
      subtitle: 'Voice notes',
      body: Column(
        children: [
          if (_activeNote != null)
            _CaptionPlayerCard(
              key: ValueKey('player_${_activeNote!.item.id}'),
              meta: _activeNote!,
              onClose: () => setState(() => _activeNote = null),
            ),
          Expanded(
            child: entries.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No recordings yet.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: PebbleColors.rain,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final meta = entries[index];
                      final isLost = phone.lostItems.contains(meta.item.id) &&
                          !phone.ownedItems.contains(meta.item.id);
                      if (isLost) {
                        return _LostVoiceFrame(
                          key: ValueKey('lost_${meta.item.id}'),
                        );
                      }
                      final selected = _activeNote?.item.id == meta.item.id;
                      return _VoiceNoteTile(
                        key: ValueKey('voice_${meta.item.id}'),
                        meta: meta,
                        selected: selected,
                        onTap: () => setState(() => _activeNote = meta),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _LostVoiceFrame extends StatelessWidget {
  const _LostVoiceFrame({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Empty recording slot',
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: PebbleColors.nightDeep.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: PebbleColors.rain.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.crop_free_rounded,
              color: PebbleColors.rain.withValues(alpha: 0.35),
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '—',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: PebbleColors.rain.withValues(alpha: 0.4),
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoiceNoteTile extends StatelessWidget {
  const _VoiceNoteTile({
    super.key,
    required this.meta,
    required this.selected,
    required this.onTap,
  });

  final PhoneItemMeta meta;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final seconds = (meta.durationMs / 1000).round();

    return Semantics(
      button: true,
      label: '${meta.item.title}, $seconds seconds, tap to play captions',
      excludeSemantics: true,
      child: Material(
        color: selected
            ? PebbleColors.slateSoft
            : PebbleColors.slate.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? PebbleColors.lamp.withValues(alpha: 0.5)
                    : PebbleColors.hairline,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected
                        ? PebbleColors.lampDim
                        : PebbleColors.nightDeep,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? PebbleColors.lamp.withValues(alpha: 0.6)
                          : PebbleColors.hairline,
                    ),
                  ),
                  child: Icon(
                    Icons.graphic_eq_rounded,
                    size: 20,
                    color: selected ? PebbleColors.lamp : PebbleColors.mist,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        meta.item.title,
                        style: textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meta.item.dateLabel != null
                            ? '${meta.item.dateLabel} · 0:${seconds.toString().padLeft(2, '0')}'
                            : '0:${seconds.toString().padLeft(2, '0')}',
                        style: textTheme.labelMedium?.copyWith(
                          color: PebbleColors.rain,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.play_arrow_rounded,
                  color: selected ? PebbleColors.lamp : PebbleColors.rain,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CaptionPlayerCard extends StatefulWidget {
  const _CaptionPlayerCard({
    super.key,
    required this.meta,
    required this.onClose,
  });

  final PhoneItemMeta meta;
  final VoidCallback onClose;

  @override
  State<_CaptionPlayerCard> createState() => _CaptionPlayerCardState();
}

class _CaptionPlayerCardState extends State<_CaptionPlayerCard> {
  static const int _tickMs = 100;
  Timer? _timer;
  int _elapsedMs = 0;
  bool _isPlaying = false;

  int get _durationMs =>
      widget.meta.durationMs > 0 ? widget.meta.durationMs : 6000;

  @override
  void initState() {
    super.initState();
    _startPlayback();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startPlayback() {
    _timer?.cancel();
    if (_elapsedMs >= _durationMs) {
      _elapsedMs = 0;
    }
    setState(() => _isPlaying = true);
    _timer = Timer.periodic(const Duration(milliseconds: _tickMs), (_) {
      if (!mounted) return;
      final next = _elapsedMs + _tickMs;
      if (next >= _durationMs) {
        _timer?.cancel();
        setState(() {
          _elapsedMs = _durationMs;
          _isPlaying = false;
        });
      } else {
        setState(() => _elapsedMs = next);
      }
    });
  }

  void _pausePlayback() {
    _timer?.cancel();
    setState(() => _isPlaying = false);
  }

  void _restartPlayback() {
    _timer?.cancel();
    setState(() => _elapsedMs = 0);
    _startPlayback();
  }

  String _currentCaption() {
    final captions = widget.meta.effectiveCaptions;
    if (captions.isEmpty) return '';
    var active = captions.first.text;
    for (final line in captions) {
      if (_elapsedMs >= line.atMs) {
        active = line.text;
      }
    }
    return active;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final progress = (_elapsedMs / _durationMs).clamp(0.0, 1.0);
    final caption = _currentCaption();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: PebbleColors.nightDeep,
        border: Border(
          bottom: BorderSide(color: PebbleColors.hairline),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.meta.item.title,
                  style: textTheme.titleMedium?.copyWith(
                    color: PebbleColors.lamp,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Semantics(
                button: true,
                label: 'Close player',
                child: IconButton(
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: widget.onClose,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: PebbleColors.rain,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          if (caption.isNotEmpty) ...[
            const SizedBox(height: 6),
            Semantics(
              liveRegion: true,
              label: 'Caption: $caption',
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: PebbleColors.slate.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: PebbleColors.hairline),
                ),
                child: Text(
                  caption,
                  style: textTheme.bodyLarge,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: progress,
            minHeight: 3,
            backgroundColor: PebbleColors.rain.withValues(alpha: 0.2),
            valueColor:
                const AlwaysStoppedAnimation<Color>(PebbleColors.lamp),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                '${_fmtMs(_elapsedMs)} / ${_fmtMs(_durationMs)}',
                style: textTheme.labelMedium?.copyWith(
                  color: PebbleColors.rain,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    button: true,
                    label: 'Restart captions',
                    child: IconButton(
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      onPressed: _restartPlayback,
                      icon: const Icon(
                        Icons.replay_rounded,
                        color: PebbleColors.rain,
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: _isPlaying ? 'Pause captions' : 'Play captions',
                    child: IconButton(
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      onPressed: _isPlaying ? _pausePlayback : _startPlayback,
                      icon: Icon(
                        _isPlaying
                            ? Icons.pause_circle_outline_rounded
                            : Icons.play_circle_outline_rounded,
                        color: PebbleColors.lamp,
                        size: 28,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _fmtMs(int ms) {
    final totalSec = (ms / 1000).floor();
    final min = totalSec ~/ 60;
    final sec = totalSec % 60;
    return '$min:${sec.toString().padLeft(2, '0')}';
  }
}
