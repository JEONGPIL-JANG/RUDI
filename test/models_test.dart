import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rudi/models.dart';

void main() {
  test('activity BPM accepts the full 1 to 240 range', () {
    const minimum = ActivityItem(
      id: 'minimum-bpm',
      kind: ActivityKind.work,
      name: '느린 활동',
      seconds: 30,
      metronomeEnabled: true,
      bpm: 1,
    );

    expect(minimum.validate(), isNull);
    expect(minimum.copyWith(bpm: 0).validate(), contains('1~240'));
    expect(minimum.copyWith(bpm: 241).validate(), contains('1~240'));
  });

  test('repeat range expands the selected segment', () {
    final now = DateTime(2026, 8, 5);
    final routine = WorkoutRoutine(
      id: 'routine',
      name: 'test',
      items: const <ActivityItem>[
        ActivityItem(id: 'a', kind: ActivityKind.work, name: 'A', seconds: 10),
        ActivityItem(id: 'b', kind: ActivityKind.rest, name: 'B', seconds: 5),
      ],
      repeats: const <RepeatRange>[
        RepeatRange(id: 'repeat', startIndex: 0, endIndex: 1, count: 3),
      ],
      createdAt: now,
      updatedAt: now,
    );

    expect(routine.expandedItems.length, 6);
    expect(routine.workSeconds, 30);
    expect(routine.restSeconds, 15);
  });

  test('overlapping repeat ranges are rejected', () {
    final now = DateTime(2026, 8, 5);
    final routine = WorkoutRoutine(
      id: 'routine',
      name: 'test',
      items: const <ActivityItem>[
        ActivityItem(id: 'a', kind: ActivityKind.work, name: 'A', seconds: 10),
        ActivityItem(id: 'b', kind: ActivityKind.work, name: 'B', seconds: 10),
        ActivityItem(id: 'c', kind: ActivityKind.rest, name: 'C', seconds: 5),
      ],
      repeats: const <RepeatRange>[
        RepeatRange(id: 'r1', startIndex: 0, endIndex: 1, count: 2),
        RepeatRange(id: 'r2', startIndex: 1, endIndex: 2, count: 2),
      ],
      createdAt: now,
      updatedAt: now,
    );

    expect(routine.validate(), contains('겹치거나 중첩'));
  });

  test('composition parts keep repeat boxes intact while reordering', () {
    final now = DateTime(2026, 8, 5);
    final routine = WorkoutRoutine(
      id: 'routine',
      name: 'test',
      items: const <ActivityItem>[
        ActivityItem(id: 'a', kind: ActivityKind.work, name: 'A', seconds: 10),
        ActivityItem(id: 'b', kind: ActivityKind.work, name: 'B', seconds: 10),
        ActivityItem(id: 'c', kind: ActivityKind.rest, name: 'C', seconds: 5),
        ActivityItem(id: 'd', kind: ActivityKind.work, name: 'D', seconds: 10),
      ],
      repeats: const <RepeatRange>[
        RepeatRange(id: 'repeat', startIndex: 1, endIndex: 2, count: 3),
      ],
      createdAt: now,
      updatedAt: now,
    );

    expect(routine.compositionParts.length, 3);
    expect(routine.compositionParts[1].items.map((item) => item.id), <String>[
      'b',
      'c',
    ]);

    final reordered = routine.reorderCompositionParts(1, 0);
    expect(reordered.items.map((item) => item.id), <String>[
      'b',
      'c',
      'a',
      'd',
    ]);
    expect(reordered.repeats.single.startIndex, 0);
    expect(reordered.repeats.single.endIndex, 1);
    expect(reordered.repeats.single.count, 3);
  });

  test('activities can move within, into, and out of repeat ranges', () {
    final now = DateTime(2026, 8, 5);
    final routine = WorkoutRoutine(
      id: 'routine',
      name: 'test',
      items: const <ActivityItem>[
        ActivityItem(id: 'a', kind: ActivityKind.work, name: 'A', seconds: 10),
        ActivityItem(id: 'b', kind: ActivityKind.work, name: 'B', seconds: 10),
        ActivityItem(id: 'c', kind: ActivityKind.rest, name: 'C', seconds: 5),
        ActivityItem(id: 'd', kind: ActivityKind.work, name: 'D', seconds: 10),
      ],
      repeats: const <RepeatRange>[
        RepeatRange(id: 'repeat', startIndex: 1, endIndex: 2, count: 3),
      ],
      createdAt: now,
      updatedAt: now,
    );

    final reorderedInside = routine.reorderActivity(2, 1);
    expect(reorderedInside.items.map((item) => item.id), <String>[
      'a',
      'c',
      'b',
      'd',
    ]);
    expect(reorderedInside.repeats.single.startIndex, 1);
    expect(reorderedInside.repeats.single.endIndex, 2);

    final added = routine.reorderActivity(3, 2);
    expect(added.items.map((item) => item.id), <String>['a', 'b', 'd', 'c']);
    expect(added.repeats.single.startIndex, 1);
    expect(added.repeats.single.endIndex, 3);

    final removed = routine.reorderActivity(1, 0);
    expect(removed.items.map((item) => item.id), <String>['b', 'a', 'c', 'd']);
    expect(removed.repeats.single.startIndex, 2);
    expect(removed.repeats.single.endIndex, 2);
  });

  test('app data round trip retains routines', () {
    final original = AppData.samples();
    final restored = AppData.decode(original.encode());

    expect(restored.routines.length, original.routines.length);
    expect(restored.blocks.length, original.blocks.length);
    expect(restored.settings.lastRoutineId, original.settings.lastRoutineId);
  });

  test('schema v1 data with missing optional fields uses safe defaults', () {
    final restored = AppData.decode(
      jsonEncode(<String, Object?>{
        'routines': <Object?>[
          <String, Object?>{
            'id': 'routine',
            'name': '이전 백업',
            'items': <Object?>[
              <String, Object?>{
                'id': 'item',
                'kind': 'work',
                'name': '운동',
                'seconds': 30,
              },
            ],
          },
        ],
      }),
    );

    expect(restored.schemaVersion, AppData.currentSchemaVersion);
    expect(restored.routines.single.prepSeconds, 10);
    expect(restored.routines.single.items.single.bpm, 60);
    expect(restored.settings.alertMode, AlertMode.beepVoice);
    expect(restored.settings.adjustmentSeconds, 10);
    expect(restored.settings.activityTypes.map((type) => type.name), <String>[
      '운동',
      '휴식',
    ]);
    expect(restored.routines.single.items.single.resolvedTypeName, '운동');
    expect(restored.routines.single.items.single.readMemo, isNull);
    expect(restored.settings.resolvedCountdownEnabled, isTrue);
    expect(restored.settings.resolvedTransitionSoundEnabled, isTrue);
    expect(restored.settings.resolvedActivityVoiceEnabled, isTrue);
  });

  test('custom activity type, color and adjustment setting survive JSON', () {
    final original = AppData(
      routines: <WorkoutRoutine>[
        WorkoutRoutine(
          id: 'routine',
          name: '테스트',
          items: const <ActivityItem>[
            ActivityItem(
              id: 'warmup',
              kind: ActivityKind.work,
              name: '스쿼트',
              seconds: 30,
              activityTypeId: 'warmup',
              activityTypeName: '워밍업',
              colorValue: 0xFFFF849C,
              readMemo: true,
            ),
          ],
          createdAt: DateTime(2026, 8, 5),
          updatedAt: DateTime(2026, 8, 5),
        ),
      ],
      blocks: const <WorkoutBlock>[],
      records: const <WorkoutRecord>[],
      settings: const AppSettings(
        adjustmentSeconds: 15,
        countdownEnabled: false,
        transitionSoundEnabled: true,
        activityVoiceEnabled: false,
        activityTypes: <ActivityTypeDefinition>[
          ActivityTypeDefinition(
            id: 'warmup',
            name: '워밍업',
            kind: ActivityKind.work,
            colorValue: 0xFFFFB45F,
          ),
        ],
      ),
    );

    final restored = AppData.decode(original.encode());
    expect(restored.settings.adjustmentSeconds, 15);
    expect(restored.settings.activityTypes.single.name, '워밍업');
    expect(restored.routines.single.items.single.colorValue, 0xFFFF849C);
    expect(restored.routines.single.items.single.readMemo, isTrue);
    expect(restored.settings.resolvedCountdownEnabled, isFalse);
    expect(restored.settings.resolvedTransitionSoundEnabled, isTrue);
    expect(restored.settings.resolvedActivityVoiceEnabled, isFalse);
  });

  test('future schema versions are rejected', () {
    expect(
      () => AppData.decode('{"schemaVersion": 2}'),
      throwsA(isA<FormatException>()),
    );
  });

  test('invalid field types are reported as format errors', () {
    expect(
      () => AppData.decode('{"schemaVersion": 1, "routines": "invalid"}'),
      throwsA(isA<FormatException>()),
    );
  });

  test('imported volumes are clamped to supported range', () {
    final restored = AppData.decode(
      '{"schemaVersion": 1, "settings": {"soundVolume": 3, "voiceVolume": -1}}',
    );

    expect(restored.settings.soundVolume, 1);
    expect(restored.settings.voiceVolume, 0);
  });
}
