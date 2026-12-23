import 'package:flutter_riverpod/flutter_riverpod.dart';

/// In-game clock state for Pebble OS.
///
/// Controlled strictly by the game — never by the device's real clock.
/// Initial values follow GAME_SPEC.md Section 10 decisions 5 and 11:
/// Chapter 1 opens at 2:14 AM on Thu, 12 Nov (2026).
class InGameClockState {
  const InGameClockState({
    required this.timeText,
    required this.dateText,
    this.isHighlighted = false,
    this.batteryPercent = 78,
    this.signalLevel = 3,
  });

  final String timeText;
  final String dateText;
  final bool isHighlighted;
  final int batteryPercent;
  final int signalLevel;

  InGameClockState copyWith({
    String? timeText,
    String? dateText,
    bool? isHighlighted,
    int? batteryPercent,
    int? signalLevel,
  }) {
    return InGameClockState(
      timeText: timeText ?? this.timeText,
      dateText: dateText ?? this.dateText,
      isHighlighted: isHighlighted ?? this.isHighlighted,
      batteryPercent: batteryPercent ?? this.batteryPercent,
      signalLevel: signalLevel ?? this.signalLevel,
    );
  }
}

class InGameClockNotifier extends Notifier<InGameClockState> {
  @override
  InGameClockState build() {
    return const InGameClockState(
      timeText: '2:14 AM',
      dateText: 'Thu, 12 Nov',
    );
  }

  void setClock({
    required String timeText,
    required String dateText,
    bool? isHighlighted,
  }) {
    state = state.copyWith(
      timeText: timeText,
      dateText: dateText,
      isHighlighted: isHighlighted ?? state.isHighlighted,
    );
  }
}

final inGameClockProvider =
    NotifierProvider<InGameClockNotifier, InGameClockState>(
  InGameClockNotifier.new,
);
