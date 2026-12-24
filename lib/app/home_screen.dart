import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'clock_state.dart';
import 'pebble_app_id.dart';
import 'pebble_background.dart';
import 'pebble_icons.dart';
import 'pebble_status_bar.dart';
import 'theme.dart';

/// Pebble OS home screen housing the six original apps in a calm 2×3 layout.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    required this.onOpenApp,
    required this.onLockPhone,
    this.badgedApps = const {},
  });

  final ValueChanged<PebbleAppId> onOpenApp;
  final VoidCallback onLockPhone;
  final Set<PebbleAppId> badgedApps;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clock = ref.watch(inGameClockProvider);
    final textTheme = Theme.of(context).textTheme;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final isCompact = screenHeight < 720;

    return Scaffold(
      body: PebbleNightBackground(
        showRain: false,
        warmGlowOpacity: 0.06,
        child: SafeArea(
          child: Column(
            children: [
              const PebbleStatusBar(),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    isCompact ? 8 : 14,
                    20,
                    12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  clock.dateText,
                                  style: textTheme.headlineMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Pebble OS',
                                  style: textTheme.labelMedium?.copyWith(
                                    letterSpacing: 0.9,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Semantics(
                            button: true,
                            label: 'Lock screen',
                            child: IconButton(
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              tooltip: 'Lock screen',
                              onPressed: onLockPhone,
                              icon: const Icon(
                                Icons.nightlight_outlined,
                                color: PebbleColors.rain,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: isCompact ? 16 : 24),
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        mainAxisSpacing: isCompact ? 12 : 14,
                        crossAxisSpacing: isCompact ? 12 : 14,
                        childAspectRatio: (isCompact &&
                                MediaQuery.textScalerOf(context).scale(16) > 22)
                            ? 0.98
                            : (isCompact ? 1.32 : 1.08),
                        children: PebbleAppId.values.map((appId) {
                          return _AppTile(
                            appId: appId,
                            compact: isCompact,
                            hasBadge: badgedApps.contains(appId),
                            onTap: () => onOpenApp(appId),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Return to lock screen',
                child: InkWell(
                  onTap: onLockPhone,
                  borderRadius: BorderRadius.circular(24),
                  child: SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: Center(
                      child: Container(
                        width: 96,
                        height: 4,
                        decoration: BoxDecoration(
                          color: PebbleColors.rain.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  const _AppTile({
    required this.appId,
    required this.compact,
    required this.hasBadge,
    required this.onTap,
  });

  final PebbleAppId appId;
  final bool compact;
  final bool hasBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: hasBadge
          ? '${appId.semanticsLabel}, updated'
          : appId.semanticsLabel,
      child: Material(
        color: PebbleColors.slate.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 14,
              vertical: compact ? 10 : 14,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: PebbleColors.hairline,
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PebbleAppIcon(
                  appId: appId,
                  size: compact ? 44 : 52,
                  showBadge: hasBadge,
                ),
                SizedBox(height: compact ? 8 : 10),
                Text(
                  appId.label,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
