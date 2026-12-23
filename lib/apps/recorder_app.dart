import 'package:material_ui/material_ui.dart';

import '../app/pebble_app_id.dart';
import '../app/pebble_app_scaffold.dart';
import '../app/theme.dart';

class RecorderAppScreen extends StatelessWidget {
  const RecorderAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PebbleAppScaffold(
      appId: PebbleAppId.recorder,
      subtitle: 'Voice notes',
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Nothing here yet.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: PebbleColors.rain,
                ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
