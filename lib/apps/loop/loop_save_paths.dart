import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../engine/engine.dart';

/// Private storage file name for the debug test story.
/// Kept strictly separate from the real story save file so restarting the
/// test chat can never touch real player progress.
const String kTestStorySaveFileName = 'test_story_save.json';

/// Reserved private storage file name for the real story (Prompts 6+).
const String kRealStorySaveFileName = 'story_save.json';

/// Opens the [SaveStore] for the debug test story inside private app storage.
/// Uses `getApplicationSupportDirectory()` (app-private internal storage,
/// requires zero Android runtime permissions).
Future<SaveStore> openTestStorySaveStore() async {
  final dir = await getApplicationSupportDirectory();
  return SaveStore(saveFile: File('${dir.path}/$kTestStorySaveFileName'));
}

/// Removes only the files belonging to [store] (primary, `.bak`, and `.tmp`).
/// Leaves all other files in the same directory completely untouched.
void clearSaveStore(SaveStore store) {
  for (final file in [store.saveFile, store.backupFile, store.tempFile]) {
    try {
      if (file.existsSync()) {
        file.deleteSync();
      }
    } catch (_) {
      // Best-effort cleanup; never crash on restart or corrupt recovery.
    }
  }
}
