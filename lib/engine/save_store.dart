import 'dart:convert';
import 'dart:io';

import 'models.dart';

enum SaveLoadStatus {
  missing,
  loaded,
  recoveredFromBackup,
  corruptReset,
}

class SaveLoadResult {
  const SaveLoadResult({
    required this.status,
    this.state,
  });

  final SaveLoadStatus status;
  final GameState? state;
}

/// Atomic versioned JSON save store with backup recovery.
///
/// Writes to `<file>.tmp`, flushes, backs up the previous valid `<file>` to
/// `<file>.bak`, and renames `.tmp` into place. If the primary save is damaged,
/// loading falls back to `.bak` and never throws.
class SaveStore {
  SaveStore({required this.saveFile});

  final File saveFile;

  File get backupFile => File('${saveFile.path}.bak');
  File get tempFile => File('${saveFile.path}.tmp');

  /// Persists [state] atomically. Keeps the previous valid save as `.bak`.
  Future<void> save(GameState state) async {
    await saveFile.parent.create(recursive: true);
    final encoded = jsonEncode(state.toJson());

    await tempFile.writeAsString(encoded, flush: true);

    if (await saveFile.exists()) {
      final existingValid = await _tryParse(saveFile);
      if (existingValid != null) {
        await saveFile.copy(backupFile.path);
      }
    }

    if (await saveFile.exists()) {
      await saveFile.delete();
    }
    await tempFile.rename(saveFile.path);
  }

  /// Synchronous version of [save] for deterministic engine calls.
  void saveSync(GameState state) {
    saveFile.parent.createSync(recursive: true);
    final encoded = jsonEncode(state.toJson());

    tempFile.writeAsStringSync(encoded, flush: true);

    if (saveFile.existsSync()) {
      final existingValid = _tryParseSync(saveFile);
      if (existingValid != null) {
        saveFile.copySync(backupFile.path);
      }
    }

    if (saveFile.existsSync()) {
      saveFile.deleteSync();
    }
    tempFile.renameSync(saveFile.path);
  }

  /// Loads the latest valid save, falling back to `.bak` if primary is damaged.
  Future<SaveLoadResult> load() async {
    final primaryExists = await saveFile.exists();
    final backupExists = await backupFile.exists();

    if (!primaryExists && !backupExists) {
      return const SaveLoadResult(status: SaveLoadStatus.missing);
    }

    if (primaryExists) {
      final primary = await _tryParse(saveFile);
      if (primary != null) {
        return SaveLoadResult(
          status: SaveLoadStatus.loaded,
          state: primary,
        );
      }
    }

    if (backupExists) {
      final backup = await _tryParse(backupFile);
      if (backup != null) {
        return SaveLoadResult(
          status: SaveLoadStatus.recoveredFromBackup,
          state: backup,
        );
      }
    }

    return const SaveLoadResult(status: SaveLoadStatus.corruptReset);
  }

  SaveLoadResult loadSync() {
    final primaryExists = saveFile.existsSync();
    final backupExists = backupFile.existsSync();

    if (!primaryExists && !backupExists) {
      return const SaveLoadResult(status: SaveLoadStatus.missing);
    }

    if (primaryExists) {
      final primary = _tryParseSync(saveFile);
      if (primary != null) {
        return SaveLoadResult(
          status: SaveLoadStatus.loaded,
          state: primary,
        );
      }
    }

    if (backupExists) {
      final backup = _tryParseSync(backupFile);
      if (backup != null) {
        return SaveLoadResult(
          status: SaveLoadStatus.recoveredFromBackup,
          state: backup,
        );
      }
    }

    return const SaveLoadResult(status: SaveLoadStatus.corruptReset);
  }

  Future<GameState?> _tryParse(File file) async {
    try {
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return GameState.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  GameState? _tryParseSync(File file) {
    try {
      final raw = file.readAsStringSync();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return GameState.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }
}
