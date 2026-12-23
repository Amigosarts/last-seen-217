import 'package:material_ui/material_ui.dart';

import 'app_config.dart';
import 'pebble_background.dart';
import 'theme.dart';

/// Small title screen outside Pebble OS (GAME_SPEC.md Section 10 Decision 10).
/// Unreached chapters show only "Chapter N" because chapter titles are spoilers.
class TitleScreen extends StatelessWidget {
  const TitleScreen({
    super.key,
    required this.onEnterPhone,
    this.reachedChapter = 1,
  });

  final VoidCallback onEnterPhone;
  final int reachedChapter;

  void _showLockedChapterSheet(BuildContext context, int chapterNumber) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chapter $chapterNumber',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Locked. Full chapter unlock arrives in a later step.',
                  style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(
                        color: PebbleColors.rain,
                      ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: PebbleColors.slateSoft,
                      foregroundColor: PebbleColors.mist,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: PebbleNightBackground(
        showRain: true,
        warmGlowOpacity: 0.08,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 56,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: PebbleColors.lampDim,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: PebbleColors.lamp.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              '2:17 AM',
                              style: textTheme.labelMedium?.copyWith(
                                color: PebbleColors.lamp,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            AppConfig.appDisplayName,
                            style: textTheme.headlineMedium?.copyWith(
                              fontSize: 30,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: PebbleColors.lamp,
                                foregroundColor: PebbleColors.lampText,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: onEnterPhone,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Pick up phone',
                                  style: textTheme.labelLarge?.copyWith(
                                    color: PebbleColors.lampText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chapters',
                            style: textTheme.labelMedium?.copyWith(
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            decoration: BoxDecoration(
                              color: PebbleColors.slate.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: PebbleColors.hairline),
                            ),
                            child: Column(
                              children: List.generate(
                                AppConfig.totalChapters,
                                (index) {
                                  final chapterNumber = index + 1;
                                  final unlocked =
                                      chapterNumber <= reachedChapter;
                                  final isLast =
                                      chapterNumber == AppConfig.totalChapters;

                                  return Column(
                                    children: [
                                      Semantics(
                                        button: true,
                                        label: unlocked
                                            ? 'Chapter $chapterNumber, free, play'
                                            : 'Chapter $chapterNumber, locked',
                                        child: InkWell(
                                          borderRadius: BorderRadius.vertical(
                                            top: index == 0
                                                ? const Radius.circular(20)
                                                : Radius.zero,
                                            bottom: isLast
                                                ? const Radius.circular(20)
                                                : Radius.zero,
                                          ),
                                          onTap: unlocked
                                              ? onEnterPhone
                                              : () => _showLockedChapterSheet(
                                                    context,
                                                    chapterNumber,
                                                  ),
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              minHeight: 48,
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 18,
                                                vertical: 12,
                                              ),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      'Chapter $chapterNumber',
                                                      style: textTheme
                                                          .titleMedium
                                                          ?.copyWith(
                                                        color: unlocked
                                                            ? PebbleColors.mist
                                                            : PebbleColors.rain,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  if (unlocked)
                                                    Text(
                                                      'Free',
                                                      style: textTheme
                                                          .labelMedium
                                                          ?.copyWith(
                                                        color:
                                                            PebbleColors.lamp,
                                                      ),
                                                    )
                                                  else
                                                    const Icon(
                                                      Icons.lock_outline_rounded,
                                                      size: 18,
                                                      color: PebbleColors.rain,
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (!isLast) const Divider(indent: 18),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
