import 'dart:convert';
import 'dart:math';

enum ActivityKind { work, rest }

enum AlertMode { none, beep, beepVoice, voice }

class ActivityTypeDefinition {
  const ActivityTypeDefinition({
    required this.id,
    required this.name,
    required this.kind,
    required this.colorValue,
  });

  final String id;
  final String name;
  final ActivityKind kind;
  final int colorValue;

  ActivityTypeDefinition copyWith({
    String? id,
    String? name,
    ActivityKind? kind,
    int? colorValue,
  }) {
    return ActivityTypeDefinition(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'kind': kind.name,
    'colorValue': colorValue,
  };

  factory ActivityTypeDefinition.fromJson(Map<String, Object?> json) {
    final kind = activityKindFromJson(json['kind']);
    return ActivityTypeDefinition(
      id: json['id'] as String? ?? newId('type'),
      name:
          json['name'] as String? ?? (kind == ActivityKind.work ? '운동' : '휴식'),
      kind: kind,
      colorValue:
          (json['colorValue'] as num?)?.toInt() ??
          (kind == ActivityKind.work ? 0xFF66E3A4 : 0xFF64B5F6),
    );
  }
}

const defaultActivityTypes = <ActivityTypeDefinition>[
  ActivityTypeDefinition(
    id: 'work',
    name: '운동',
    kind: ActivityKind.work,
    colorValue: 0xFF66E3A4,
  ),
  ActivityTypeDefinition(
    id: 'rest',
    name: '휴식',
    kind: ActivityKind.rest,
    colorValue: 0xFF64B5F6,
  ),
];

const activityColorValues = <int>[
  0xFF72D6A0,
  0xFF70BFFF,
  0xFFFFB45F,
  0xFFB99CFF,
  0xFFFF849C,
  0xFF65D1CC,
  0xFFFFD166,
  0xFFEF8EFF,
];

int defaultActivityColorValue(String name) {
  final normalized = name.trim().toLowerCase();
  final hash = normalized.codeUnits.fold<int>(
    0,
    (value, unit) => (value * 31 + unit) & 0x7fffffff,
  );
  return activityColorValues[hash % activityColorValues.length];
}

String newId(String prefix) {
  final random = Random().nextInt(1 << 32).toRadixString(36);
  return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$random';
}

ActivityKind activityKindFromJson(Object? value) {
  return ActivityKind.values.firstWhere(
    (item) => item.name == value,
    orElse: () => ActivityKind.work,
  );
}

AlertMode alertModeFromJson(Object? value) {
  return AlertMode.values.firstWhere(
    (item) => item.name == value,
    orElse: () => AlertMode.beepVoice,
  );
}

class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.kind,
    required this.name,
    required this.seconds,
    this.note = '',
    this.metronomeEnabled = false,
    this.bpm = 60,
    this.beats = 4,
    this.activityTypeId,
    this.activityTypeName,
    this.colorValue,
    this.readMemo,
  });

  final String id;
  final ActivityKind kind;
  final String name;
  final int seconds;
  final String note;
  final bool metronomeEnabled;
  final int bpm;
  final int beats;
  final String? activityTypeId;
  final String? activityTypeName;
  final int? colorValue;
  final bool? readMemo;

  String get resolvedTypeId => activityTypeId ?? kind.name;
  String get resolvedTypeName =>
      activityTypeName ?? (kind == ActivityKind.work ? '운동' : '휴식');
  int get resolvedColorValue => colorValue ?? defaultActivityColorValue(name);

  String? validate() {
    if (name.trim().isEmpty) return '모든 활동명을 입력하세요.';
    if (seconds < 1) return '활동 시간은 1초 이상이어야 합니다.';
    if (bpm < 1 || bpm > 240) return 'BPM은 1~240 범위여야 합니다.';
    if (beats < 1 || beats > 4) return '박자는 1~4박 범위여야 합니다.';
    return null;
  }

  factory ActivityItem.blank(ActivityKind kind) {
    return ActivityItem(
      id: newId('item'),
      kind: kind,
      name: kind == ActivityKind.work ? '새 운동' : '휴식',
      seconds: kind == ActivityKind.work ? 30 : 20,
      activityTypeId: kind.name,
      activityTypeName: kind == ActivityKind.work ? '운동' : '휴식',
    );
  }

  ActivityItem copyWith({
    String? id,
    ActivityKind? kind,
    String? name,
    int? seconds,
    String? note,
    bool? metronomeEnabled,
    int? bpm,
    int? beats,
    String? activityTypeId,
    String? activityTypeName,
    int? colorValue,
    bool? readMemo,
  }) {
    return ActivityItem(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      seconds: seconds ?? this.seconds,
      note: note ?? this.note,
      metronomeEnabled: metronomeEnabled ?? this.metronomeEnabled,
      bpm: bpm ?? this.bpm,
      beats: beats ?? this.beats,
      activityTypeId: activityTypeId ?? this.activityTypeId,
      activityTypeName: activityTypeName ?? this.activityTypeName,
      colorValue: colorValue ?? this.colorValue,
      readMemo: readMemo ?? this.readMemo,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'kind': kind.name,
    'name': name,
    'seconds': seconds,
    'note': note,
    'metronomeEnabled': metronomeEnabled,
    'bpm': bpm,
    'beats': beats,
    'activityTypeId': resolvedTypeId,
    'activityTypeName': resolvedTypeName,
    'colorValue': colorValue,
    'readMemo': readMemo,
  };

  factory ActivityItem.fromJson(Map<String, Object?> json) {
    final kind = activityKindFromJson(json['kind']);
    return ActivityItem(
      id: json['id'] as String? ?? newId('item'),
      kind: kind,
      name: json['name'] as String? ?? '운동',
      seconds: (json['seconds'] as num?)?.toInt() ?? 30,
      note: json['note'] as String? ?? '',
      metronomeEnabled: json['metronomeEnabled'] as bool? ?? false,
      bpm: (json['bpm'] as num?)?.toInt() ?? 60,
      beats: (json['beats'] as num?)?.toInt() ?? 4,
      activityTypeId: json['activityTypeId'] as String? ?? kind.name,
      activityTypeName:
          json['activityTypeName'] as String? ??
          (kind == ActivityKind.work ? '운동' : '휴식'),
      colorValue: (json['colorValue'] as num?)?.toInt(),
      readMemo: json['readMemo'] as bool?,
    );
  }
}

class RepeatRange {
  const RepeatRange({
    required this.id,
    required this.startIndex,
    required this.endIndex,
    required this.count,
  });

  final String id;
  final int startIndex;
  final int endIndex;
  final int count;

  bool overlaps(RepeatRange other) {
    return max(startIndex, other.startIndex) <= min(endIndex, other.endIndex);
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'startIndex': startIndex,
    'endIndex': endIndex,
    'count': count,
  };

  factory RepeatRange.fromJson(Map<String, Object?> json) {
    return RepeatRange(
      id: json['id'] as String? ?? newId('repeat'),
      startIndex: (json['startIndex'] as num?)?.toInt() ?? 0,
      endIndex: (json['endIndex'] as num?)?.toInt() ?? 0,
      count: (json['count'] as num?)?.toInt() ?? 2,
    );
  }
}

class RoutineCompositionPart {
  const RoutineCompositionPart({
    required this.id,
    required this.items,
    this.repeat,
  });

  final String id;
  final List<ActivityItem> items;
  final RepeatRange? repeat;

  bool get isRepeat => repeat != null;
}

class WorkoutRoutine {
  const WorkoutRoutine({
    required this.id,
    required this.name,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
    this.prepSeconds = 10,
    this.cooldownSeconds = 30,
    this.memo = '',
    this.alertMode,
    this.countdownEnabled,
    this.transitionSoundEnabled,
    this.activityVoiceEnabled,
    this.repeats = const <RepeatRange>[],
  });

  final String id;
  final String name;
  final int prepSeconds;
  final int cooldownSeconds;
  final String memo;
  final AlertMode? alertMode;
  final bool? countdownEnabled;
  final bool? transitionSoundEnabled;
  final bool? activityVoiceEnabled;
  final List<ActivityItem> items;
  final List<RepeatRange> repeats;
  final DateTime createdAt;
  final DateTime updatedAt;

  List<RoutineCompositionPart> get compositionParts {
    final repeatByStart = <int, RepeatRange>{
      for (final repeat in repeats) repeat.startIndex: repeat,
    };
    final result = <RoutineCompositionPart>[];
    var index = 0;
    while (index < items.length) {
      final repeat = repeatByStart[index];
      if (repeat == null) {
        final item = items[index];
        result.add(
          RoutineCompositionPart(
            id: 'item_${item.id}',
            items: <ActivityItem>[item],
          ),
        );
        index += 1;
        continue;
      }
      final end = repeat.endIndex.clamp(index, items.length - 1).toInt();
      result.add(
        RoutineCompositionPart(
          id: 'repeat_${repeat.id}',
          items: items.sublist(index, end + 1),
          repeat: repeat,
        ),
      );
      index = end + 1;
    }
    return result;
  }

  WorkoutRoutine reorderCompositionParts(int oldIndex, int newIndex) {
    final parts = compositionParts;
    if (oldIndex < 0 || oldIndex >= parts.length) return this;
    if (newIndex < 0 || newIndex >= parts.length) return this;
    final moved = parts.removeAt(oldIndex);
    parts.insert(newIndex, moved);

    final nextItems = <ActivityItem>[];
    final nextRepeats = <RepeatRange>[];
    for (final part in parts) {
      final start = nextItems.length;
      nextItems.addAll(part.items);
      final repeat = part.repeat;
      if (repeat != null) {
        nextRepeats.add(
          RepeatRange(
            id: repeat.id,
            startIndex: start,
            endIndex: nextItems.length - 1,
            count: repeat.count,
          ),
        );
      }
    }
    return copyWith(items: nextItems, repeats: nextRepeats);
  }

  WorkoutRoutine reorderActivity(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= items.length) return this;
    if (newIndex < 0 || newIndex >= items.length) return this;
    final insertionIndex = newIndex;
    if (insertionIndex == oldIndex) return this;

    final repeatByItemId = <String, String?>{};
    final repeatById = <String, RepeatRange>{
      for (final repeat in repeats) repeat.id: repeat,
    };
    for (var index = 0; index < items.length; index += 1) {
      String? repeatId;
      for (final repeat in repeats) {
        if (index >= repeat.startIndex && index <= repeat.endIndex) {
          repeatId = repeat.id;
          break;
        }
      }
      repeatByItemId[items[index].id] = repeatId;
    }

    final nextItems = [...items];
    final moved = nextItems.removeAt(oldIndex);
    final movedRepeatId = repeatByItemId[moved.id];
    final leftRepeatId = insertionIndex > 0
        ? repeatByItemId[nextItems[insertionIndex - 1].id]
        : null;
    final rightRepeatId = insertionIndex < nextItems.length
        ? repeatByItemId[nextItems[insertionIndex].id]
        : null;
    String? targetRepeatId;
    if (leftRepeatId != null && leftRepeatId == rightRepeatId) {
      targetRepeatId = leftRepeatId;
    } else if (movedRepeatId != null &&
        (leftRepeatId == movedRepeatId || rightRepeatId == movedRepeatId)) {
      targetRepeatId = movedRepeatId;
    }
    repeatByItemId[moved.id] = targetRepeatId;
    nextItems.insert(insertionIndex, moved);

    final nextRepeats = <RepeatRange>[];
    for (final entry in repeatById.entries) {
      final indexes = <int>[];
      for (var index = 0; index < nextItems.length; index += 1) {
        if (repeatByItemId[nextItems[index].id] == entry.key) {
          indexes.add(index);
        }
      }
      if (indexes.isEmpty) continue;
      nextRepeats.add(
        RepeatRange(
          id: entry.key,
          startIndex: indexes.first,
          endIndex: indexes.last,
          count: entry.value.count,
        ),
      );
    }
    nextRepeats.sort((a, b) => a.startIndex.compareTo(b.startIndex));
    return copyWith(items: nextItems, repeats: nextRepeats);
  }

  List<ActivityItem> get expandedItems {
    final sortedRepeats = [...repeats]
      ..sort((a, b) => a.startIndex.compareTo(b.startIndex));
    final result = <ActivityItem>[];
    var index = 0;
    while (index < items.length) {
      RepeatRange? repeat;
      for (final candidate in sortedRepeats) {
        if (candidate.startIndex == index) {
          repeat = candidate;
          break;
        }
      }
      if (repeat == null) {
        result.add(items[index]);
        index += 1;
        continue;
      }
      final safeEnd = repeat.endIndex.clamp(index, items.length - 1).toInt();
      final segment = items.sublist(index, safeEnd + 1);
      for (var round = 0; round < repeat.count; round += 1) {
        result.addAll(segment);
      }
      index = safeEnd + 1;
    }
    return result;
  }

  int get workSeconds => expandedItems
      .where((item) => item.kind == ActivityKind.work)
      .fold<int>(0, (sum, item) => sum + item.seconds);

  int get restSeconds => expandedItems
      .where((item) => item.kind == ActivityKind.rest)
      .fold<int>(0, (sum, item) => sum + item.seconds);

  int get totalSeconds =>
      prepSeconds + workSeconds + restSeconds + cooldownSeconds;

  bool get hasMetronome => items.any((item) => item.metronomeEnabled);

  String? validate() {
    if (name.trim().isEmpty) return '루틴명을 입력하세요.';
    if (items.isEmpty) return '활동을 하나 이상 추가하세요.';
    for (final item in items) {
      final error = item.validate();
      if (error != null) return error;
    }
    for (final repeat in repeats) {
      if (repeat.startIndex < 0 || repeat.endIndex >= items.length) {
        return '반복 구간 범위를 확인하세요.';
      }
      if (repeat.startIndex > repeat.endIndex) return '반복 구간 순서를 확인하세요.';
      if (repeat.count < 2) return '반복 횟수는 2회 이상이어야 합니다.';
    }
    for (var i = 0; i < repeats.length; i += 1) {
      for (var j = i + 1; j < repeats.length; j += 1) {
        if (repeats[i].overlaps(repeats[j])) {
          return '반복 구간은 서로 겹치거나 중첩될 수 없습니다.';
        }
      }
    }
    return null;
  }

  WorkoutRoutine copyWith({
    String? id,
    String? name,
    int? prepSeconds,
    int? cooldownSeconds,
    String? memo,
    AlertMode? alertMode,
    bool clearAlertMode = false,
    bool? countdownEnabled,
    bool? transitionSoundEnabled,
    bool? activityVoiceEnabled,
    List<ActivityItem>? items,
    List<RepeatRange>? repeats,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return WorkoutRoutine(
      id: id ?? this.id,
      name: name ?? this.name,
      prepSeconds: prepSeconds ?? this.prepSeconds,
      cooldownSeconds: cooldownSeconds ?? this.cooldownSeconds,
      memo: memo ?? this.memo,
      alertMode: clearAlertMode ? null : (alertMode ?? this.alertMode),
      countdownEnabled: countdownEnabled ?? this.countdownEnabled,
      transitionSoundEnabled:
          transitionSoundEnabled ?? this.transitionSoundEnabled,
      activityVoiceEnabled: activityVoiceEnabled ?? this.activityVoiceEnabled,
      items: items ?? this.items,
      repeats: repeats ?? this.repeats,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  WorkoutRoutine duplicate({String? suffix}) {
    final now = DateTime.now();
    return copyWith(
      id: newId('routine'),
      name: '$name${suffix ?? ' 복사본'}',
      items: items.map((item) => item.copyWith(id: newId('item'))).toList(),
      repeats: repeats
          .map(
            (repeat) => RepeatRange(
              id: newId('repeat'),
              startIndex: repeat.startIndex,
              endIndex: repeat.endIndex,
              count: repeat.count,
            ),
          )
          .toList(),
      createdAt: now,
      updatedAt: now,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'prepSeconds': prepSeconds,
    'cooldownSeconds': cooldownSeconds,
    'memo': memo,
    'alertMode': alertMode?.name,
    'countdownEnabled': countdownEnabled,
    'transitionSoundEnabled': transitionSoundEnabled,
    'activityVoiceEnabled': activityVoiceEnabled,
    'items': items.map((item) => item.toJson()).toList(),
    'repeats': repeats.map((repeat) => repeat.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory WorkoutRoutine.fromJson(Map<String, Object?> json) {
    final rawItems = json['items'] as List<Object?>? ?? const <Object?>[];
    final rawRepeats = json['repeats'] as List<Object?>? ?? const <Object?>[];
    return WorkoutRoutine(
      id: json['id'] as String? ?? newId('routine'),
      name: json['name'] as String? ?? '루틴',
      prepSeconds: (json['prepSeconds'] as num?)?.toInt() ?? 10,
      cooldownSeconds: (json['cooldownSeconds'] as num?)?.toInt() ?? 30,
      memo: json['memo'] as String? ?? '',
      alertMode: json['alertMode'] == null
          ? null
          : alertModeFromJson(json['alertMode']),
      countdownEnabled: json['countdownEnabled'] as bool?,
      transitionSoundEnabled: json['transitionSoundEnabled'] as bool?,
      activityVoiceEnabled: json['activityVoiceEnabled'] as bool?,
      items: rawItems
          .whereType<Map<Object?, Object?>>()
          .map((item) => ActivityItem.fromJson(item.cast<String, Object?>()))
          .toList(),
      repeats: rawRepeats
          .whereType<Map<Object?, Object?>>()
          .map((item) => RepeatRange.fromJson(item.cast<String, Object?>()))
          .toList(),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class WorkoutBlock {
  const WorkoutBlock({
    required this.id,
    required this.name,
    required this.items,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final List<ActivityItem> items;
  final DateTime updatedAt;

  int get totalSeconds => items.fold<int>(0, (sum, item) => sum + item.seconds);

  String? validate() {
    if (name.trim().isEmpty) return '블록명을 입력하세요.';
    if (items.isEmpty) return '활동을 하나 이상 추가하세요.';
    for (final item in items) {
      final error = item.validate();
      if (error != null) return error;
    }
    return null;
  }

  WorkoutBlock copyWith({
    String? id,
    String? name,
    List<ActivityItem>? items,
    DateTime? updatedAt,
  }) {
    return WorkoutBlock(
      id: id ?? this.id,
      name: name ?? this.name,
      items: items ?? this.items,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'items': items.map((item) => item.toJson()).toList(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory WorkoutBlock.fromJson(Map<String, Object?> json) {
    final rawItems = json['items'] as List<Object?>? ?? const <Object?>[];
    return WorkoutBlock(
      id: json['id'] as String? ?? newId('block'),
      name: json['name'] as String? ?? '운동 블록',
      items: rawItems
          .whereType<Map<Object?, Object?>>()
          .map((item) => ActivityItem.fromJson(item.cast<String, Object?>()))
          .toList(),
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class WorkoutRecord {
  const WorkoutRecord({
    required this.id,
    required this.routineId,
    required this.routineName,
    required this.status,
    required this.startedAt,
    required this.endedAt,
    required this.actualTotalSeconds,
    required this.actualWorkSeconds,
    required this.actualRestSeconds,
    this.dayMemo = '',
    this.snapshot,
  });

  final String id;
  final String routineId;
  final String routineName;
  final String status;
  final DateTime startedAt;
  final DateTime endedAt;
  final int actualTotalSeconds;
  final int actualWorkSeconds;
  final int actualRestSeconds;
  final String dayMemo;
  final WorkoutRoutine? snapshot;

  bool get completed => status == 'completed';

  WorkoutRecord copyWith({String? dayMemo}) {
    return WorkoutRecord(
      id: id,
      routineId: routineId,
      routineName: routineName,
      status: status,
      startedAt: startedAt,
      endedAt: endedAt,
      actualTotalSeconds: actualTotalSeconds,
      actualWorkSeconds: actualWorkSeconds,
      actualRestSeconds: actualRestSeconds,
      dayMemo: dayMemo ?? this.dayMemo,
      snapshot: snapshot,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'routineId': routineId,
    'routineName': routineName,
    'status': status,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt.toIso8601String(),
    'actualTotalSeconds': actualTotalSeconds,
    'actualWorkSeconds': actualWorkSeconds,
    'actualRestSeconds': actualRestSeconds,
    'dayMemo': dayMemo,
    'snapshot': snapshot?.toJson(),
  };

  factory WorkoutRecord.fromJson(Map<String, Object?> json) {
    final rawSnapshot = json['snapshot'];
    return WorkoutRecord(
      id: json['id'] as String? ?? newId('record'),
      routineId: json['routineId'] as String? ?? '',
      routineName: json['routineName'] as String? ?? '운동',
      status: json['status'] as String? ?? 'stopped',
      startedAt:
          DateTime.tryParse(json['startedAt'] as String? ?? '') ??
          DateTime.now(),
      endedAt:
          DateTime.tryParse(json['endedAt'] as String? ?? '') ?? DateTime.now(),
      actualTotalSeconds: (json['actualTotalSeconds'] as num?)?.toInt() ?? 0,
      actualWorkSeconds: (json['actualWorkSeconds'] as num?)?.toInt() ?? 0,
      actualRestSeconds: (json['actualRestSeconds'] as num?)?.toInt() ?? 0,
      dayMemo: json['dayMemo'] as String? ?? '',
      snapshot: rawSnapshot is Map<Object?, Object?>
          ? WorkoutRoutine.fromJson(rawSnapshot.cast<String, Object?>())
          : null,
    );
  }
}

class AppSettings {
  const AppSettings({
    this.alertMode = AlertMode.beepVoice,
    this.soundVolume = 0.65,
    this.voiceVolume = 0.85,
    this.wakeLock = true,
    this.readMemo = false,
    this.vibrate = true,
    this.lastRoutineId,
    this.adjustmentSeconds = 10,
    this.activityTypes = defaultActivityTypes,
    this.countdownEnabled,
    this.transitionSoundEnabled,
    this.activityVoiceEnabled,
  });

  final AlertMode alertMode;
  final double soundVolume;
  final double voiceVolume;
  final bool wakeLock;
  final bool readMemo;
  final bool vibrate;
  final String? lastRoutineId;
  final int adjustmentSeconds;
  final List<ActivityTypeDefinition> activityTypes;
  final bool? countdownEnabled;
  final bool? transitionSoundEnabled;
  final bool? activityVoiceEnabled;

  bool get resolvedCountdownEnabled =>
      countdownEnabled ??
      (alertMode == AlertMode.beep || alertMode == AlertMode.beepVoice);
  bool get resolvedTransitionSoundEnabled =>
      transitionSoundEnabled ??
      (alertMode == AlertMode.beep || alertMode == AlertMode.beepVoice);
  bool get resolvedActivityVoiceEnabled =>
      activityVoiceEnabled ??
      (alertMode == AlertMode.voice || alertMode == AlertMode.beepVoice);

  AppSettings copyWith({
    AlertMode? alertMode,
    double? soundVolume,
    double? voiceVolume,
    bool? wakeLock,
    bool? readMemo,
    bool? vibrate,
    String? lastRoutineId,
    bool clearLastRoutineId = false,
    int? adjustmentSeconds,
    List<ActivityTypeDefinition>? activityTypes,
    bool? countdownEnabled,
    bool? transitionSoundEnabled,
    bool? activityVoiceEnabled,
  }) {
    return AppSettings(
      alertMode: alertMode ?? this.alertMode,
      soundVolume: soundVolume ?? this.soundVolume,
      voiceVolume: voiceVolume ?? this.voiceVolume,
      wakeLock: wakeLock ?? this.wakeLock,
      readMemo: readMemo ?? this.readMemo,
      vibrate: vibrate ?? this.vibrate,
      lastRoutineId: clearLastRoutineId
          ? null
          : (lastRoutineId ?? this.lastRoutineId),
      adjustmentSeconds: adjustmentSeconds ?? this.adjustmentSeconds,
      activityTypes: activityTypes ?? this.activityTypes,
      countdownEnabled: countdownEnabled ?? this.countdownEnabled,
      transitionSoundEnabled:
          transitionSoundEnabled ?? this.transitionSoundEnabled,
      activityVoiceEnabled: activityVoiceEnabled ?? this.activityVoiceEnabled,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'alertMode': alertMode.name,
    'soundVolume': soundVolume,
    'voiceVolume': voiceVolume,
    'wakeLock': wakeLock,
    'readMemo': readMemo,
    'vibrate': vibrate,
    'lastRoutineId': lastRoutineId,
    'adjustmentSeconds': adjustmentSeconds,
    'activityTypes': activityTypes.map((item) => item.toJson()).toList(),
    'countdownEnabled': countdownEnabled,
    'transitionSoundEnabled': transitionSoundEnabled,
    'activityVoiceEnabled': activityVoiceEnabled,
  };

  factory AppSettings.fromJson(Map<String, Object?> json) {
    final rawActivityTypes =
        json['activityTypes'] as List<Object?>? ?? const <Object?>[];
    final activityTypes = rawActivityTypes
        .whereType<Map<Object?, Object?>>()
        .map(
          (item) =>
              ActivityTypeDefinition.fromJson(item.cast<String, Object?>()),
        )
        .where((item) => item.name.trim().isNotEmpty)
        .toList();
    return AppSettings(
      alertMode: alertModeFromJson(json['alertMode']),
      soundVolume: ((json['soundVolume'] as num?)?.toDouble() ?? 0.65)
          .clamp(0.0, 1.0)
          .toDouble(),
      voiceVolume: ((json['voiceVolume'] as num?)?.toDouble() ?? 0.85)
          .clamp(0.0, 1.0)
          .toDouble(),
      wakeLock: json['wakeLock'] as bool? ?? true,
      readMemo: json['readMemo'] as bool? ?? false,
      vibrate: json['vibrate'] as bool? ?? true,
      lastRoutineId: json['lastRoutineId'] as String?,
      adjustmentSeconds: ((json['adjustmentSeconds'] as num?)?.toInt() ?? 10)
          .clamp(1, 300),
      activityTypes: activityTypes.isEmpty
          ? defaultActivityTypes
          : activityTypes,
      countdownEnabled: json['countdownEnabled'] as bool?,
      transitionSoundEnabled: json['transitionSoundEnabled'] as bool?,
      activityVoiceEnabled: json['activityVoiceEnabled'] as bool?,
    );
  }
}

class AppData {
  static const int currentSchemaVersion = 1;

  const AppData({
    required this.routines,
    required this.blocks,
    required this.records,
    required this.settings,
    this.schemaVersion = currentSchemaVersion,
  });

  final int schemaVersion;
  final List<WorkoutRoutine> routines;
  final List<WorkoutBlock> blocks;
  final List<WorkoutRecord> records;
  final AppSettings settings;

  AppData copyWith({
    List<WorkoutRoutine>? routines,
    List<WorkoutBlock>? blocks,
    List<WorkoutRecord>? records,
    AppSettings? settings,
  }) {
    return AppData(
      schemaVersion: schemaVersion,
      routines: routines ?? this.routines,
      blocks: blocks ?? this.blocks,
      records: records ?? this.records,
      settings: settings ?? this.settings,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'schemaVersion': schemaVersion,
    'routines': routines.map((item) => item.toJson()).toList(),
    'blocks': blocks.map((item) => item.toJson()).toList(),
    'records': records.map((item) => item.toJson()).toList(),
    'settings': settings.toJson(),
  };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  String? validate() {
    if (schemaVersion < 1 || schemaVersion > currentSchemaVersion) {
      return '지원하지 않는 데이터 스키마 버전입니다: $schemaVersion';
    }
    for (final routine in routines) {
      final error = routine.validate();
      if (error != null) return '루틴 "${routine.name}": $error';
    }
    for (final block in blocks) {
      final error = block.validate();
      if (error != null) return '블록 "${block.name}": $error';
    }
    for (final record in records) {
      if (record.actualTotalSeconds < 0 ||
          record.actualWorkSeconds < 0 ||
          record.actualRestSeconds < 0) {
        return '운동 기록의 실제 시간은 음수일 수 없습니다.';
      }
      final snapshotError = record.snapshot?.validate();
      if (snapshotError != null) return '운동 기록 스냅샷: $snapshotError';
    }
    return null;
  }

  factory AppData.decode(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map<Object?, Object?>) {
        throw const FormatException('올바른 RUDI 데이터 객체가 아닙니다.');
      }
      final data = AppData.fromJson(decoded.cast<String, Object?>());
      final error = data.validate();
      if (error != null) throw FormatException(error);
      return data;
    } on FormatException {
      rethrow;
    } on Object catch (error) {
      throw FormatException('RUDI 데이터 형식이 올바르지 않습니다.', error);
    }
  }

  factory AppData.fromJson(Map<String, Object?> json) {
    final rawRoutines = json['routines'] as List<Object?>? ?? const <Object?>[];
    final rawBlocks = json['blocks'] as List<Object?>? ?? const <Object?>[];
    final rawRecords = json['records'] as List<Object?>? ?? const <Object?>[];
    final rawSettings = json['settings'];
    return AppData(
      schemaVersion:
          (json['schemaVersion'] as num?)?.toInt() ?? currentSchemaVersion,
      routines: rawRoutines
          .whereType<Map<Object?, Object?>>()
          .map((item) => WorkoutRoutine.fromJson(item.cast<String, Object?>()))
          .toList(),
      blocks: rawBlocks
          .whereType<Map<Object?, Object?>>()
          .map((item) => WorkoutBlock.fromJson(item.cast<String, Object?>()))
          .toList(),
      records: rawRecords
          .whereType<Map<Object?, Object?>>()
          .map((item) => WorkoutRecord.fromJson(item.cast<String, Object?>()))
          .toList(),
      settings: rawSettings is Map<Object?, Object?>
          ? AppSettings.fromJson(rawSettings.cast<String, Object?>())
          : const AppSettings(),
    );
  }

  factory AppData.samples() {
    final now = DateTime.now();
    final full = WorkoutRoutine(
      id: 'routine_sample_full',
      name: '전신 인터벌 기본',
      prepSeconds: 10,
      cooldownSeconds: 30,
      memo: '동작 정확도를 우선하고 무리하면 즉시 강도를 낮춥니다.',
      items: <ActivityItem>[
        ActivityItem(
          id: newId('item'),
          kind: ActivityKind.work,
          name: '버피',
          seconds: 30,
          note: '3~5초에 1개, 총 8~10회 목표',
          metronomeEnabled: true,
          bpm: 60,
          beats: 4,
        ),
        ActivityItem(
          id: newId('item'),
          kind: ActivityKind.work,
          name: '마운틴 클라이머',
          seconds: 30,
          note: '허리가 들리지 않게 복부에 힘주기',
          metronomeEnabled: true,
          bpm: 120,
          beats: 4,
        ),
        ActivityItem(
          id: newId('item'),
          kind: ActivityKind.rest,
          name: '걷기 휴식',
          seconds: 30,
          note: '제자리에서 천천히 걸으며 호흡 정리',
        ),
      ],
      repeats: <RepeatRange>[
        RepeatRange(id: newId('repeat'), startIndex: 0, endIndex: 2, count: 3),
      ],
      createdAt: now,
      updatedAt: now,
    );
    final tabata = WorkoutRoutine(
      id: 'routine_sample_tabata',
      name: '타바타 4분',
      prepSeconds: 10,
      cooldownSeconds: 20,
      memo: '20초 고강도, 10초 휴식을 8회 반복합니다.',
      alertMode: AlertMode.beep,
      items: <ActivityItem>[
        ActivityItem(
          id: newId('item'),
          kind: ActivityKind.work,
          name: '스쿼트',
          seconds: 20,
          note: '무릎 방향과 발끝 방향 맞추기',
          metronomeEnabled: true,
          bpm: 80,
          beats: 2,
        ),
        ActivityItem(
          id: newId('item'),
          kind: ActivityKind.rest,
          name: '휴식',
          seconds: 10,
          note: '다음 세트 준비',
        ),
      ],
      repeats: <RepeatRange>[
        RepeatRange(id: newId('repeat'), startIndex: 0, endIndex: 1, count: 8),
      ],
      createdAt: now,
      updatedAt: now,
    );
    final block = WorkoutBlock(
      id: 'block_sample',
      name: '버피 + 회복',
      items: <ActivityItem>[
        ActivityItem(
          id: newId('item'),
          kind: ActivityKind.work,
          name: '버피',
          seconds: 30,
          note: '8~10회',
          metronomeEnabled: true,
          bpm: 60,
          beats: 4,
        ),
        ActivityItem(
          id: newId('item'),
          kind: ActivityKind.rest,
          name: '걷기',
          seconds: 30,
          note: '호흡 정리',
        ),
      ],
      updatedAt: now,
    );
    return AppData(
      routines: <WorkoutRoutine>[full, tabata],
      blocks: <WorkoutBlock>[block],
      records: const <WorkoutRecord>[],
      settings: const AppSettings(lastRoutineId: 'routine_sample_full'),
    );
  }
}
