import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'models.dart';

class ValidationIssue {
  const ValidationIssue({
    required this.file,
    required this.message,
    this.nodeId,
  });

  final String file;
  final String? nodeId;
  final String message;

  @override
  String toString() {
    if (nodeId != null) return '$file [$nodeId]: $message';
    return '$file: $message';
  }
}

class ValidationResult {
  const ValidationResult({required this.issues});

  final List<ValidationIssue> issues;

  bool get isValid => issues.isEmpty;
}

/// Validates story files against `items.json`:
/// - Valid JSON and required schema fields (`chapter`, `start`, `nodes`)
/// - `start` node exists
/// - All targets (`next`, `choices[*].next`, `onTimeout`, `onDateHeaderTapNext`) exist
/// - No dead-end nodes (must exit via target, `endChapter`, `playEnding`, or `ending`)
/// - No unreachable nodes from `start`
/// - No duplicate choice IDs in a node
/// - No unknown item IDs in `ripple`, `unlockItem`, or `hasItem`
class StoryValidator {
  const StoryValidator();

  ValidationResult validateDirectory(String directoryPath) {
    final dir = Directory(directoryPath);
    if (!dir.existsSync()) {
      return ValidationResult(
        issues: [
          ValidationIssue(
            file: directoryPath,
            message: 'Story directory does not exist',
          ),
        ],
      );
    }

    final jsonFiles = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.json'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    final itemsFile = jsonFiles
        .where((f) => f.uri.pathSegments.last == 'items.json')
        .firstOrNull;
    if (itemsFile == null) {
      return const ValidationResult(
        issues: [
          ValidationIssue(
            file: 'items.json',
            message: 'Missing items.json catalog',
          ),
        ],
      );
    }

    final storyContents = <String, String>{};
    for (final file in jsonFiles) {
      final name = file.uri.pathSegments.last;
      if (name == 'items.json') continue;
      storyContents[name] = file.readAsStringSync();
    }

    return validateRaw(
      itemsJson: itemsFile.readAsStringSync(),
      storyFiles: storyContents,
    );
  }

  ValidationResult validateRaw({
    required String itemsJson,
    required Map<String, String> storyFiles,
  }) {
    final issues = <ValidationIssue>[];
    final knownItems = <String>{};

    // 1. Parse items.json.
    try {
      final decoded = jsonDecode(itemsJson);
      if (decoded is! Map<String, dynamic>) {
        issues.add(
          const ValidationIssue(
            file: 'items.json',
            message: 'items.json must be a JSON object',
          ),
        );
      } else {
        final catalog = ItemCatalog.fromJson(decoded);
        knownItems.addAll(catalog.items.keys);
      }
    } catch (e) {
      issues.add(
        ValidationIssue(
          file: 'items.json',
          message: 'Invalid items.json: $e',
        ),
      );
    }

    if (storyFiles.isEmpty) {
      issues.add(
        const ValidationIssue(
          file: 'assets/story/',
          message: 'No story JSON files found',
        ),
      );
      return ValidationResult(issues: issues);
    }

    // 2. Parse & validate every story JSON file.
    for (final entry in storyFiles.entries) {
      _validateStoryFile(entry.key, entry.value, knownItems, issues);
    }

    return ValidationResult(issues: issues);
  }

  void _validateStoryFile(
    String fileName,
    String rawJson,
    Set<String> knownItems,
    List<ValidationIssue> issues,
  ) {
    final Map<String, dynamic> decoded;
    try {
      final parsed = jsonDecode(rawJson);
      if (parsed is! Map<String, dynamic>) {
        issues.add(
          ValidationIssue(
            file: fileName,
            message: 'Story file must be a JSON object',
          ),
        );
        return;
      }
      decoded = parsed;
    } catch (e) {
      issues.add(
        ValidationIssue(
          file: fileName,
          message: 'Invalid JSON: $e',
        ),
      );
      return;
    }

    if (decoded['chapter'] is! num ||
        decoded['start'] is! String ||
        decoded['nodes'] is! Map<String, dynamic>) {
      issues.add(
        ValidationIssue(
          file: fileName,
          message: 'Missing required fields: chapter, start, and nodes',
        ),
      );
      return;
    }

    final StoryChapter chapter;
    try {
      chapter = StoryChapter.fromJson(decoded);
    } catch (e) {
      issues.add(
        ValidationIssue(
          file: fileName,
          message: 'Failed to parse story schema: $e',
        ),
      );
      return;
    }

    if (!chapter.nodes.containsKey(chapter.start)) {
      issues.add(
        ValidationIssue(
          file: fileName,
          nodeId: chapter.start,
          message: 'Start node "${chapter.start}" does not exist',
        ),
      );
    }

    // Validate each node's exits, item references, and duplicate choice IDs.
    final adjacency = <String, Set<String>>{};
    for (final nodeEntry in chapter.nodes.entries) {
      final nodeId = nodeEntry.key;
      final node = nodeEntry.value;
      final targets = <String>{};

      _checkConditions(fileName, nodeId, node.conditions, knownItems, issues);
      _checkEffects(fileName, nodeId, node.effects, knownItems, issues);
      _checkEffects(
        fileName,
        nodeId,
        node.onDateHeaderTapEffects,
        knownItems,
        issues,
      );

      final seenChoiceIds = <String>{};
      for (final choice in node.choices) {
        if (!seenChoiceIds.add(choice.id)) {
          issues.add(
            ValidationIssue(
              file: fileName,
              nodeId: nodeId,
              message: 'Duplicate choice id "${choice.id}"',
            ),
          );
        }
        _checkConditions(
          fileName,
          nodeId,
          choice.conditions,
          knownItems,
          issues,
        );
        _checkEffects(fileName, nodeId, choice.effects, knownItems, issues);
        if (choice.next != null) {
          targets.add(choice.next!);
        }
      }

      if (node.next != null) targets.add(node.next!);
      if (node.onTimeout != null) targets.add(node.onTimeout!);
      if (node.onDateHeaderTapNext != null) {
        targets.add(node.onDateHeaderTapNext!);
      }

      // Check missing target nodes.
      for (final target in targets) {
        if (!chapter.nodes.containsKey(target)) {
          issues.add(
            ValidationIssue(
              file: fileName,
              nodeId: nodeId,
              message: 'Missing target node "$target"',
            ),
          );
        }
      }

      // Check dead ends: a node must exit via a target, ending, or endChapter.
      final terminates = node.ending != null ||
          _hasTerminalEffect(node.effects) ||
          _hasTerminalEffect(node.onDateHeaderTapEffects) ||
          node.choices.any((c) => _hasTerminalEffect(c.effects));
      final hasChoicesWithExits = node.choices.isNotEmpty &&
          node.choices.every(
            (c) => c.next != null || _hasTerminalEffect(c.effects),
          );

      final hasAnyExit = node.next != null ||
          node.onTimeout != null ||
          node.onDateHeaderTapNext != null ||
          hasChoicesWithExits ||
          terminates;

      if (!hasAnyExit) {
        issues.add(
          ValidationIssue(
            file: fileName,
            nodeId: nodeId,
            message: 'Dead-end node: no outgoing path or ending',
          ),
        );
      }

      adjacency[nodeId] = targets;
    }

    // BFS reachability check from `start`.
    if (chapter.nodes.containsKey(chapter.start)) {
      final visited = <String>{chapter.start};
      final queue = Queue<String>()..add(chapter.start);
      while (queue.isNotEmpty) {
        final current = queue.removeFirst();
        for (final next in adjacency[current] ?? const <String>{}) {
          if (chapter.nodes.containsKey(next) && visited.add(next)) {
            queue.add(next);
          }
        }
      }

      for (final nodeId in chapter.nodes.keys) {
        if (!visited.contains(nodeId)) {
          issues.add(
            ValidationIssue(
              file: fileName,
              nodeId: nodeId,
              message: 'Unreachable node from start "${chapter.start}"',
            ),
          );
        }
      }
    }
  }

  bool _hasTerminalEffect(List<StoryEffect> effects) {
    return effects
        .any((e) => e.type == 'endChapter' || e.type == 'playEnding');
  }

  void _checkConditions(
    String fileName,
    String nodeId,
    List<StoryCondition> conditions,
    Set<String> knownItems,
    List<ValidationIssue> issues,
  ) {
    for (final condition in conditions) {
      if (condition.type == 'hasItem') {
        final id = condition.itemId;
        if (id == null || !knownItems.contains(id)) {
          issues.add(
            ValidationIssue(
              file: fileName,
              nodeId: nodeId,
              message: 'Unknown item ID "$id" in hasItem condition',
            ),
          );
        }
      }
      if (condition.conditions.isNotEmpty) {
        _checkConditions(
          fileName,
          nodeId,
          condition.conditions,
          knownItems,
          issues,
        );
      }
    }
  }

  void _checkEffects(
    String fileName,
    String nodeId,
    List<StoryEffect> effects,
    Set<String> knownItems,
    List<ValidationIssue> issues,
  ) {
    for (final effect in effects) {
      if (effect.type == 'ripple') {
        if (effect.gain != null && !knownItems.contains(effect.gain)) {
          issues.add(
            ValidationIssue(
              file: fileName,
              nodeId: nodeId,
              message: 'Unknown item ID "${effect.gain}" in ripple.gain',
            ),
          );
        }
        if (effect.lose != null && !knownItems.contains(effect.lose)) {
          issues.add(
            ValidationIssue(
              file: fileName,
              nodeId: nodeId,
              message: 'Unknown item ID "${effect.lose}" in ripple.lose',
            ),
          );
        }
      } else if (effect.type == 'unlockItem') {
        if (effect.itemId == null || !knownItems.contains(effect.itemId)) {
          issues.add(
            ValidationIssue(
              file: fileName,
              nodeId: nodeId,
              message: 'Unknown item ID "${effect.itemId}" in unlockItem',
            ),
          );
        }
      }
    }
  }
}
