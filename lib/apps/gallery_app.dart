import 'package:material_ui/material_ui.dart';

import '../app/pebble_app_id.dart';
import '../app/pebble_app_scaffold.dart';
import '../app/theme.dart';

class GalleryAppScreen extends StatelessWidget {
  const GalleryAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PebbleAppScaffold(
      appId: PebbleAppId.gallery,
      subtitle: 'Photos',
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
