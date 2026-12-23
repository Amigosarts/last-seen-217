import 'package:material_ui/material_ui.dart';

import '../app/pebble_app_id.dart';
import '../app/pebble_app_scaffold.dart';
import '../app/theme.dart';

class NotesAppScreen extends StatelessWidget {
  const NotesAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PebbleAppScaffold(
      appId: PebbleAppId.notes,
      subtitle: 'Drafts',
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
