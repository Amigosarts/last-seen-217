import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../apps/loop/loop_controller.dart';

/// Persisted accessibility and pacing options (GAME_SPEC.md Section 7.5).
class PebbleSettingsState {
  const PebbleSettingsState({
    this.timerOff = false,
    this.textScale = 1.0,
    this.reducedMotion = false,
    this.vibrationOff = false,
    this.fasterMessages = false,
  });

  final bool timerOff;
  final double textScale;
  final bool reducedMotion;
  final bool vibrationOff;
  final bool fasterMessages;

  static const List<double> textScaleOptions = [0.9, 1.0, 1.2, 1.4];

  PebbleSettingsState copyWith({
    bool? timerOff,
    double? textScale,
    bool? reducedMotion,
    bool? vibrationOff,
    bool? fasterMessages,
  }) {
    return PebbleSettingsState(
      timerOff: timerOff ?? this.timerOff,
      textScale: textScale ?? this.textScale,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      vibrationOff: vibrationOff ?? this.vibrationOff,
      fasterMessages: fasterMessages ?? this.fasterMessages,
    );
  }
}

abstract final class _SettingKeys {
  static const String timerOff = 'settings.timer_off';
  static const String textScale = 'settings.text_scale';
  static const String reducedMotion = 'settings.reduced_motion';
  static const String vibrationOff = 'settings.vibration_off';
  static const String fasterMessages = 'settings.faster_messages';
}

/// Optional preloaded [SharedPreferences] instance injected in `main.dart` or tests.
final sharedPreferencesProvider = Provider<SharedPreferences?>(
  (ref) => null,
);

class PebbleSettingsNotifier extends Notifier<PebbleSettingsState> {
  @override
  PebbleSettingsState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final initial = prefs == null
        ? const PebbleSettingsState()
        : PebbleSettingsState(
            timerOff: prefs.getBool(_SettingKeys.timerOff) ?? false,
            textScale:
                (prefs.getDouble(_SettingKeys.textScale) ?? 1.0).clamp(0.85, 2.0),
            reducedMotion: prefs.getBool(_SettingKeys.reducedMotion) ?? false,
            vibrationOff: prefs.getBool(_SettingKeys.vibrationOff) ?? false,
            fasterMessages: prefs.getBool(_SettingKeys.fasterMessages) ?? false,
          );

    // Keep Loop's accessibility provider synchronized immediately.
    Future.microtask(() => _syncToLoop(initial));
    return initial;
  }

  Future<void> setTimerOff(bool value) async {
    state = state.copyWith(timerOff: value);
    _syncToLoop(state);
    await _prefs()?.setBool(_SettingKeys.timerOff, value);
  }

  Future<void> setTextScale(double value) async {
    final clamped = value.clamp(0.85, 2.0);
    state = state.copyWith(textScale: clamped);
    await _prefs()?.setDouble(_SettingKeys.textScale, clamped);
  }

  Future<void> setReducedMotion(bool value) async {
    state = state.copyWith(reducedMotion: value);
    _syncToLoop(state);
    await _prefs()?.setBool(_SettingKeys.reducedMotion, value);
  }

  Future<void> setVibrationOff(bool value) async {
    state = state.copyWith(vibrationOff: value);
    _syncToLoop(state);
    await _prefs()?.setBool(_SettingKeys.vibrationOff, value);
  }

  Future<void> setFasterMessages(bool value) async {
    state = state.copyWith(fasterMessages: value);
    _syncToLoop(state);
    await _prefs()?.setBool(_SettingKeys.fasterMessages, value);
  }

  SharedPreferences? _prefs() => ref.read(sharedPreferencesProvider);

  void _syncToLoop(PebbleSettingsState s) {
    if (!ref.mounted) return;
    final loop = ref.read(loopAccessibilityProvider.notifier);
    loop.setTimerOff(s.timerOff);
    loop.setReducedMotion(s.reducedMotion);
    loop.setVibrationOff(s.vibrationOff);
    loop.setFasterMessages(s.fasterMessages);
  }
}

final pebbleSettingsProvider =
    NotifierProvider<PebbleSettingsNotifier, PebbleSettingsState>(
  PebbleSettingsNotifier.new,
);
