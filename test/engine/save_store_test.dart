import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen/engine/engine.dart';

void main() {
  late Directory tempDir;
  late SaveStore store;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('last_seen_save_test_');
    store = SaveStore(saveFile: File('${tempDir.path}/save.json'));
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('saves atomically with no leftover temp file and creates backup', () {
    const s1 = GameState(currentChapter: 1, honesty: 1, currentNodeId: 'n1');
    const s2 = GameState(currentChapter: 1, honesty: 2, currentNodeId: 'n2');

    store.saveSync(s1);
    expect(store.saveFile.existsSync(), isTrue);
    expect(store.tempFile.existsSync(), isFalse);
    expect(store.backupFile.existsSync(), isFalse);

    store.saveSync(s2);
    expect(store.backupFile.existsSync(), isTrue);
    expect(store.tempFile.existsSync(), isFalse);

    final loaded = store.loadSync();
    expect(loaded.status, SaveLoadStatus.loaded);
    expect(loaded.state!.currentNodeId, 'n2');
    expect(loaded.state!.honesty, 2);
  });

  test('damaged primary save falls back to last good backup without crashing',
      () {
    const good = GameState(currentChapter: 2, honesty: 3, currentNodeId: 'n_ok');
    const newer =
        GameState(currentChapter: 2, honesty: 4, currentNodeId: 'n_new');

    store.saveSync(good);
    store.saveSync(newer);

    // Corrupt primary save file.
    store.saveFile.writeAsStringSync('{corrupted json!!!');

    final loaded = store.loadSync();
    expect(loaded.status, SaveLoadStatus.recoveredFromBackup);
    expect(loaded.state!.currentNodeId, 'n_ok');
    expect(loaded.state!.honesty, 3);
  });

  test('unsupported schemaVersion falls back to valid backup', () {
    const good = GameState(currentChapter: 1, honesty: 2, currentNodeId: 'n1');
    store.saveSync(good);
    store.saveSync(good.copyWith(honesty: 3));

    store.saveFile.writeAsStringSync(
      jsonEncode({'schemaVersion': 999, 'currentChapter': 1}),
    );

    final loaded = store.loadSync();
    expect(loaded.status, SaveLoadStatus.recoveredFromBackup);
    expect(loaded.state!.honesty, 2);
  });

  test('both primary and backup damaged returns corruptReset cleanly', () {
    store.saveFile.writeAsStringSync('not-json');
    store.backupFile.writeAsStringSync('also-bad');

    final loaded = store.loadSync();
    expect(loaded.status, SaveLoadStatus.corruptReset);
    expect(loaded.state, isNull);
  });

  test('save JSON contains no final typed message field', () {
    const state = GameState(currentChapter: 6, honesty: 4);
    final json = state.toJson();
    final lowerKeys = json.keys.map((k) => k.toLowerCase()).toList();
    expect(lowerKeys.any((k) => k.contains('final')), isFalse);
    expect(lowerKeys.any((k) => k.contains('typed')), isFalse);
    expect(lowerKeys.any((k) => k.contains('drafttext')), isFalse);
  });
}
