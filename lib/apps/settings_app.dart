import 'package:material_ui/material_ui.dart';

import '../app/pebble_app_id.dart';
import '../app/pebble_app_scaffold.dart';
import '../app/theme.dart';

class SettingsAppScreen extends StatelessWidget {
  const SettingsAppScreen({
    super.key,
    required this.onOpenChapters,
  });

  final VoidCallback onOpenChapters;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return PebbleAppScaffold(
      appId: PebbleAppId.settings,
      subtitle: 'Device & game',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        children: [
          Container(
            decoration: BoxDecoration(
              color: PebbleColors.slate.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: PebbleColors.hairline),
            ),
            child: Semantics(
              button: true,
              label: 'Open Chapters',
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onOpenChapters,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Chapters',
                            style: textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: PebbleColors.rain,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
