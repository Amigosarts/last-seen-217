import 'package:material_ui/material_ui.dart';

import 'pebble_app_id.dart';
import 'pebble_icons.dart';
import 'pebble_status_bar.dart';
import 'theme.dart';

/// Shared shell for all six Pebble OS apps.
/// Handles safe areas (edge-to-edge), header, back button, and bottom pill.
class PebbleAppScaffold extends StatelessWidget {
  const PebbleAppScaffold({
    super.key,
    required this.appId,
    required this.body,
    this.subtitle,
  });

  final PebbleAppId appId;
  final Widget body;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: PebbleColors.night,
      body: SafeArea(
        child: Column(
          children: [
            const PebbleStatusBar(),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 12),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Back to Home',
                    child: IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: PebbleColors.mist,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  PebbleAppIcon(appId: appId, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          appId.label,
                          style: textTheme.titleLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: textTheme.labelMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(child: body),
            const _BottomHomePill(),
          ],
        ),
      ),
    );
  }
}

class _BottomHomePill extends StatelessWidget {
  const _BottomHomePill();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Return to Home screen',
      child: InkWell(
        onTap: () => Navigator.of(context).maybePop(),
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
    );
  }
}
