import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen/engine/engine.dart';

const _itemsJson = '''
{
  "items": [
    { "id": "known_a", "app": "gallery", "title": "A" },
    { "id": "known_b", "app": "notes", "title": "B" }
  ]
}
''';

void main() {
  const validator = StoryValidator();

  test('validates all real files in assets/story/', () {
    final result = validator.validateDirectory('assets/story');
    expect(
      result.isValid,
      isTrue,
      reason: result.issues.map((i) => i.toString()).join('\n'),
    );
  });

  test('catches missing target node and missing start node', () {
    final result = validator.validateRaw(
      itemsJson: _itemsJson,
      storyFiles: {
        'broken.json': jsonEncode({
          'chapter': 1,
          'start': 'ghost_start',
          'nodes': {
            'a': {
              'messages': [
                {'from': 'm', 'text': 'hi'},
              ],
              'next': 'does_not_exist',
            },
          },
        }),
      },
    );

    expect(result.isValid, isFalse);
    final messages = result.issues.map((i) => i.message).join(' | ');
    expect(messages, contains('Start node "ghost_start" does not exist'));
    expect(messages, contains('Missing target node "does_not_exist"'));
  });

  test('catches dead-end node with no exit or ending', () {
    final result = validator.validateRaw(
      itemsJson: _itemsJson,
      storyFiles: {
        'dead_end.json': jsonEncode({
          'chapter': 1,
          'start': 'a',
          'nodes': {
            'a': {
              'messages': [
                {'from': 'm', 'text': 'stuck forever'},
              ],
            },
          },
        }),
      },
    );

    expect(result.isValid, isFalse);
    expect(
      result.issues.any((i) => i.message.contains('Dead-end node')),
      isTrue,
    );
  });

  test('catches unreachable node', () {
    final result = validator.validateRaw(
      itemsJson: _itemsJson,
      storyFiles: {
        'unreachable.json': jsonEncode({
          'chapter': 1,
          'start': 'a',
          'nodes': {
            'a': {
              'messages': [
                {'from': 'm', 'text': 'done'},
              ],
              'effects': [
                {'type': 'endChapter', 'chapter': 1},
              ],
            },
            'orphan': {
              'messages': [
                {'from': 'm', 'text': 'nobody can reach me'},
              ],
              'effects': [
                {'type': 'endChapter', 'chapter': 1},
              ],
            },
          },
        }),
      },
    );

    expect(result.isValid, isFalse);
    expect(
      result.issues.any(
        (i) => i.nodeId == 'orphan' && i.message.contains('Unreachable node'),
      ),
      isTrue,
    );
  });

  test('catches unknown item IDs in ripple, unlockItem, and hasItem', () {
    final result = validator.validateRaw(
      itemsJson: _itemsJson,
      storyFiles: {
        'bad_items.json': jsonEncode({
          'chapter': 1,
          'start': 'a',
          'nodes': {
            'a': {
              'conditions': [
                {
                  'type': 'all',
                  'conditions': [
                    {'type': 'hasItem', 'itemId': 'fake_cond_item'},
                  ],
                },
              ],
              'effects': [
                {
                  'type': 'ripple',
                  'gain': 'fake_gain',
                  'lose': 'fake_lose',
                },
                {'type': 'unlockItem', 'itemId': 'fake_unlock'},
                {'type': 'endChapter', 'chapter': 1},
              ],
            },
          },
        }),
      },
    );

    expect(result.isValid, isFalse);
    final text = result.issues.map((i) => i.message).join(' | ');
    expect(text, contains('fake_cond_item'));
    expect(text, contains('fake_gain'));
    expect(text, contains('fake_lose'));
    expect(text, contains('fake_unlock'));
  });

  test('catches duplicate choice IDs in the same node', () {
    final result = validator.validateRaw(
      itemsJson: _itemsJson,
      storyFiles: {
        'dup_choice.json': jsonEncode({
          'chapter': 1,
          'start': 'a',
          'nodes': {
            'a': {
              'choices': [
                {'id': 'same', 'text': 'one', 'next': 'end'},
                {'id': 'same', 'text': 'two', 'next': 'end'},
              ],
            },
            'end': {
              'effects': [
                {'type': 'endChapter', 'chapter': 1},
              ],
            },
          },
        }),
      },
    );

    expect(result.isValid, isFalse);
    expect(
      result.issues.any((i) => i.message.contains('Duplicate choice id')),
      isTrue,
    );
  });

  test('catches malformed JSON gracefully', () {
    final result = validator.validateRaw(
      itemsJson: _itemsJson,
      storyFiles: {
        'corrupt.json': '{not valid json',
      },
    );

    expect(result.isValid, isFalse);
    expect(
      result.issues.any((i) => i.message.contains('Invalid JSON')),
      isTrue,
    );
  });
}
