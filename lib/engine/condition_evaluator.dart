import 'models.dart';

/// Pure evaluator for all story conditions from GAME_SPEC.md Section 7.2.
class ConditionEvaluator {
  const ConditionEvaluator();

  bool evaluateAll(List<StoryCondition> conditions, GameState state) {
    for (final condition in conditions) {
      if (!evaluate(condition, state)) return false;
    }
    return true;
  }

  bool evaluate(StoryCondition condition, GameState state) {
    return switch (condition.type) {
      'flagEquals' => state.flags[condition.key] == condition.value,
      'honestyAtLeast' => state.honesty >= ((condition.value as num?)?.toInt() ?? 0),
      'hasItem' => condition.itemId != null &&
          state.ownedItems.contains(condition.itemId),
      'puzzleSolved' => condition.puzzleId != null &&
          state.solvedPuzzles.contains(condition.puzzleId),
      'all' => condition.conditions.every((c) => evaluate(c, state)),
      'any' => condition.conditions.any((c) => evaluate(c, state)),
      _ => throw ArgumentError('Unknown condition type: ${condition.type}'),
    };
  }
}
