import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apps/loop/loop_controller.dart';
import '../apps/loop/loop_models.dart';
import '../apps/loop/loop_save_paths.dart';
import '../engine/engine.dart';
import 'pebble_app_id.dart';

class TimedCaptionLine {
  const TimedCaptionLine({
    required this.atMs,
    required this.text,
  });

  final int atMs;
  final String text;

  factory TimedCaptionLine.fromJson(Map<String, dynamic> json) {
    return TimedCaptionLine(
      atMs: (json['atMs'] as num?)?.toInt() ?? 0,
      text: json['text'] as String? ?? '',
    );
  }
}

class StorageRowData {
  const StorageRowData({
    required this.label,
    required this.size,
  });

  final String label;
  final String size;

  factory StorageRowData.fromJson(Map<String, dynamic> json) {
    return StorageRowData(
      label: json['label'] as String? ?? '',
      size: json['size'] as String? ?? '',
    );
  }
}

class StorageMeta {
  const StorageMeta({
    this.usedLabel = '',
    this.rows = const [],
    this.blockedLabel = '',
    this.blockedStatus = '',
  });

  final String usedLabel;
  final List<StorageRowData> rows;
  final String blockedLabel;
  final String blockedStatus;

  factory StorageMeta.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const StorageMeta();
    final rawRows = json['rows'] as List<dynamic>? ?? const [];
    return StorageMeta(
      usedLabel: json['usedLabel'] as String? ?? '',
      rows: rawRows
          .map((e) => StorageRowData.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      blockedLabel: json['blockedLabel'] as String? ?? '',
      blockedStatus: json['blockedStatus'] as String? ?? '',
    );
  }
}

/// Extra item metadata read straight from `items.json` without changing `lib/engine/`.
class PhoneItemMeta {
  const PhoneItemMeta({
    required this.item,
    this.pinned = false,
    this.durationMs = 6000,
    this.timedCaptions = const [],
  });

  final StoryItem item;
  final bool pinned;
  final int durationMs;
  final List<TimedCaptionLine> timedCaptions;

  List<TimedCaptionLine> get effectiveCaptions {
    if (timedCaptions.isNotEmpty) return timedCaptions;
    if (item.caption.trim().isNotEmpty) {
      return [TimedCaptionLine(atMs: 0, text: item.caption.trim())];
    }
    return const [];
  }
}

class PhoneCatalog {
  const PhoneCatalog({
    required this.catalog,
    required this.metaById,
    this.storage = const StorageMeta(),
  });

  final ItemCatalog catalog;
  final Map<String, PhoneItemMeta> metaById;
  final StorageMeta storage;

  static const PhoneCatalog empty = PhoneCatalog(
    catalog: ItemCatalog.empty,
    metaById: {},
  );

  List<PhoneItemMeta> itemsForApp(String app) => metaById.values
      .where((m) => m.item.app == app)
      .toList(growable: false);

  factory PhoneCatalog.fromJson(Map<String, dynamic> json) {
    final catalog = ItemCatalog.fromJson(json);
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final metaMap = <String, PhoneItemMeta>{};
    for (final raw in rawItems) {
      final map = raw as Map<String, dynamic>;
      final id = map['id'] as String;
      final item = catalog[id]!;
      final rawCaptions = map['timedCaptions'] as List<dynamic>? ?? const [];
      metaMap[id] = PhoneItemMeta(
        item: item,
        pinned: map['pinned'] as bool? ?? false,
        durationMs: (map['durationMs'] as num?)?.toInt() ?? 6000,
        timedCaptions: rawCaptions
            .map((e) => TimedCaptionLine.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );
    }
    return PhoneCatalog(
      catalog: catalog,
      metaById: metaMap,
      storage: StorageMeta.fromJson(json['storage'] as Map<String, dynamic>?),
    );
  }
}

class PhoneViewState {
  const PhoneViewState({
    this.catalog = PhoneCatalog.empty,
    this.gameState = const GameState(),
    this.isCatalogLoaded = false,
    this.rippleRunId = 0,
    this.rippleToastText,
  });

  final PhoneCatalog catalog;
  final GameState gameState;
  final bool isCatalogLoaded;
  final int rippleRunId;
  final String? rippleToastText;

  Set<String> get ownedItems => gameState.ownedItems;
  Set<String> get lostItems => gameState.lostItems;
  String get playlistTitle => gameState.playlistTitle;

  Set<PebbleAppId> get badgedApps {
    final result = <PebbleAppId>{};
    for (final id in gameState.badgedApps) {
      for (final appId in PebbleAppId.values) {
        if (appId.name == id) {
          result.add(appId);
        }
      }
    }
    return result;
  }

  /// Hidden notes count appears ONLY when story state allows it.
  int? get hiddenNotesCount {
    final raw = gameState.flags['hidden_notes_count'];
    if (raw is num && raw.toInt() > 0) return raw.toInt();
    if (gameState.flags['show_hidden_notes'] == true) return 41;
    return null;
  }

  /// Locked Blocked storage row appears ONLY when story state allows it.
  int? get blockedStorageCount {
    final raw = gameState.flags['blocked_count'];
    if (raw is num && raw.toInt() > 0) return raw.toInt();
    if (gameState.flags['show_blocked_storage'] == true) return 23;
    return null;
  }

  bool isAlbumLocked(String albumId) {
    final albumItems = catalog.metaById.values
        .where((m) => m.item.albumId == albumId)
        .toList();
    if (albumItems.isEmpty) return true;
    final puzzleId = albumItems.first.item.lockedByPuzzle;
    if (puzzleId == null) return false;
    return !gameState.solvedPuzzles.contains(puzzleId);
  }
}

/// Optional configuration for tests and audio hook integration (no sound yet).
class PhoneEngineConfig {
  const PhoneEngineConfig({
    this.initialCatalog,
    this.onRippleTone,
    this.toastDurationMs = 2400,
    this.clock,
  });

  final PhoneCatalog? initialCatalog;
  final VoidCallback? onRippleTone;
  final int toastDurationMs;
  final EngineClock? clock;
}

final phoneEngineConfigProvider = Provider<PhoneEngineConfig>(
  (ref) => const PhoneEngineConfig(),
);

/// Shared Pebble OS state driving Gallery, Recorder, Tunes, Notes, Storage,
/// Home app badges, and the ripple overlay — persisted through [SaveStore].
class PhoneStateNotifier extends Notifier<PhoneViewState> {
  static const EffectApplier _effectApplier = EffectApplier();

  PhoneCatalog _catalog = PhoneCatalog.empty;
  GameState _gameState = const GameState();
  bool _loaded = false;
  int _rippleRunId = 0;
  String? _rippleToastText;
  EngineTimer? _toastTimer;
  StreamSubscription<EngineEvent>? _loopEventSub;
  StoryRunner? _subscribedRunner;
  GameState? _lastRunnerState;

  EngineClock get _clock =>
      ref.read(phoneEngineConfigProvider).clock ?? const RealEngineClock();

  @override
  PhoneViewState build() {
    final config = ref.watch(phoneEngineConfigProvider);
    final saveStore = ref.watch(loopEngineConfigProvider).saveStore;

    // React whenever Loop updates or loads a runner state.
    ref.listen<LoopViewState>(loopControllerProvider, (_, _) {
      _syncFromLoopRunner();
    });

    ref.onDispose(() {
      _toastTimer?.cancel();
      _loopEventSub?.cancel();
    });

    if (config.initialCatalog != null) {
      _catalog = config.initialCatalog!;
      _loaded = true;
      _gameState = _loadInitialGameState(saveStore, _catalog.catalog);
      Future.microtask(_syncFromLoopRunner);
      return PhoneViewState(
        catalog: _catalog,
        gameState: _gameState,
        isCatalogLoaded: true,
      );
    }

    Future.microtask(ensureLoaded);
    return const PhoneViewState();
  }

  Future<void> ensureLoaded() async {
    if (_loaded) {
      _syncFromLoopRunner();
      return;
    }
    try {
      final raw = await rootBundle.loadString('assets/story/items.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _catalog = PhoneCatalog.fromJson(decoded);
      _loaded = true;
      final saveStore = ref.read(loopEngineConfigProvider).saveStore;
      _gameState = _loadInitialGameState(saveStore, _catalog.catalog);
      _syncFromLoopRunner();
      _emit();
    } catch (_) {
      // Never crash phone apps if catalog load fails in tests.
    }
  }

  GameState _loadInitialGameState(SaveStore? saveStore, ItemCatalog catalog) {
    final loadResult = saveStore?.loadSync();
    if (loadResult?.status == SaveLoadStatus.corruptReset && saveStore != null) {
      clearSaveStore(saveStore);
    }
    final saved = loadResult?.state;
    if (saved != null) {
      if (saved.ownedItems.isEmpty && saved.lostItems.isEmpty) {
        return saved.copyWith(ownedItems: catalog.startingItemIds);
      }
      return saved;
    }
    return GameState.fresh(catalog: catalog);
  }

  void _syncFromLoopRunner() {
    final runner = ref.read(loopControllerProvider.notifier).runner;
    if (runner == null) return;

    if (!identical(_subscribedRunner, runner)) {
      _loopEventSub?.cancel();
      _subscribedRunner = runner;
      _lastRunnerState = null;
      _loopEventSub = runner.events.listen((event) {
        if (event is RippleEvent) {
          _triggerRippleVisual(event.toastText);
        } else if (event is SoundEvent && event.soundId == 'ripple') {
          ref.read(phoneEngineConfigProvider).onRippleTone?.call();
        }
      });
    }

    if (!identical(_lastRunnerState, runner.state)) {
      _lastRunnerState = runner.state;
      _gameState = runner.state;
      _emit();
    }
  }

  /// Clears the updated dot badge when the player opens an app.
  void clearAppBadge(PebbleAppId appId) {
    final runner = ref.read(loopControllerProvider.notifier).runner;
    if (runner != null) {
      runner.clearAppBadge(appId.name);
      _lastRunnerState = runner.state;
    }

    if (!_gameState.badgedApps.contains(appId.name)) return;
    final next = Set<String>.from(_gameState.badgedApps)..remove(appId.name);
    _gameState = _gameState.copyWith(badgedApps: next);
    _persistStandalone();
    _emit();
  }

  /// Applies a story ripple effect and persists it to [SaveStore].
  void applyEffects(List<StoryEffect> effects) {
    final result = _effectApplier.applyAll(
      effects,
      _gameState,
      _catalog.catalog,
    );
    _gameState = result.state;
    _persistStandalone();

    var hasRipple = false;
    String? toastText;
    for (final event in result.events) {
      if (event is RippleEvent) {
        hasRipple = true;
        toastText = event.toastText;
      } else if (event is ToastEvent && toastText == null) {
        toastText = event.message;
      }
    }

    if (hasRipple) {
      ref.read(phoneEngineConfigProvider).onRippleTone?.call();
      _triggerRippleVisual(toastText ?? 'Something changed.');
    } else {
      _emit();
    }
  }

  /// Debug-only K1 truth ripple (GAME_SPEC.md Section 3.3).
  void triggerDebugK1Truth() {
    applyEffects(const [
      StoryEffect(type: 'setFlag', key: 'k1', value: 'truth'),
      StoryEffect(type: 'addHonesty', value: 1),
      StoryEffect(
        type: 'ripple',
        gain: 'photo_terrace_mic',
        lose: 'photo_bus_stop',
      ),
    ]);
  }

  /// Debug-only K1 lie ripple (GAME_SPEC.md Section 3.3).
  void triggerDebugK1Lie() {
    applyEffects(const [
      StoryEffect(type: 'setFlag', key: 'k1', value: 'lie'),
      StoryEffect(
        type: 'ripple',
        gain: 'tune_liar_playlist',
        lose: 'note_episode_ideas',
      ),
    ]);
  }

  /// Resets standalone phone state when clearing the test save.
  void resetToStartingItems() {
    _gameState = GameState.fresh(catalog: _catalog.catalog);
    _rippleToastText = null;
    _emit();
  }

  void dismissToast() {
    _toastTimer?.cancel();
    _toastTimer = null;
    if (_rippleToastText != null) {
      _rippleToastText = null;
      _emit();
    }
  }

  void _triggerRippleVisual(String toastText) {
    _rippleRunId++;
    _rippleToastText = toastText;
    _toastTimer?.cancel();
    _toastTimer = _clock.schedule(
      Duration(milliseconds: ref.read(phoneEngineConfigProvider).toastDurationMs),
      () {
        _rippleToastText = null;
        _emit();
      },
    );
    _emit();
  }

  void _persistStandalone() {
    final saveStore = ref.read(loopEngineConfigProvider).saveStore;
    saveStore?.saveSync(_gameState);
  }

  void _emit() {
    if (!ref.mounted) return;
    state = PhoneViewState(
      catalog: _catalog,
      gameState: _gameState,
      isCatalogLoaded: _loaded,
      rippleRunId: _rippleRunId,
      rippleToastText: _rippleToastText,
    );
  }
}

final phoneStateProvider =
    NotifierProvider<PhoneStateNotifier, PhoneViewState>(
  PhoneStateNotifier.new,
);
