import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class AppStore extends ChangeNotifier {
  static const _storageKey = 'rudi_app_data_v1';

  AppData _data = AppData.samples();
  bool _ready = false;

  bool get ready => _ready;
  AppData get data => _data;
  List<WorkoutRoutine> get routines => _data.routines;
  List<WorkoutBlock> get blocks => _data.blocks;
  List<WorkoutRecord> get records => _data.records;
  AppSettings get settings => _data.settings;

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(_storageKey);
    if (saved != null && saved.trim().isNotEmpty) {
      try {
        _data = AppData.decode(saved);
      } on FormatException {
        _data = AppData.samples();
      }
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, _data.encode());
  }

  Future<void> upsertRoutine(WorkoutRoutine routine) async {
    final next = [..._data.routines];
    final index = next.indexWhere((item) => item.id == routine.id);
    if (index >= 0) {
      next[index] = routine;
    } else {
      next.insert(0, routine);
    }
    _data = _data.copyWith(routines: next);
    notifyListeners();
    await _save();
  }

  Future<void> deleteRoutine(String id) async {
    _data = _data.copyWith(
      routines: _data.routines.where((item) => item.id != id).toList(),
    );
    notifyListeners();
    await _save();
  }

  Future<void> upsertBlock(WorkoutBlock block) async {
    final next = [..._data.blocks];
    final index = next.indexWhere((item) => item.id == block.id);
    if (index >= 0) {
      next[index] = block;
    } else {
      next.insert(0, block);
    }
    _data = _data.copyWith(blocks: next);
    notifyListeners();
    await _save();
  }

  Future<void> deleteBlock(String id) async {
    _data = _data.copyWith(
      blocks: _data.blocks.where((item) => item.id != id).toList(),
    );
    notifyListeners();
    await _save();
  }

  Future<void> addRecord(WorkoutRecord record) async {
    _data = _data.copyWith(records: <WorkoutRecord>[record, ..._data.records]);
    notifyListeners();
    await _save();
  }

  Future<void> updateRecord(WorkoutRecord record) async {
    final next = [..._data.records];
    final index = next.indexWhere((item) => item.id == record.id);
    if (index < 0) return;
    next[index] = record;
    _data = _data.copyWith(records: next);
    notifyListeners();
    await _save();
  }

  Future<void> deleteRecord(String id) async {
    _data = _data.copyWith(
      records: _data.records.where((item) => item.id != id).toList(),
    );
    notifyListeners();
    await _save();
  }

  Future<void> clearRecords() async {
    _data = _data.copyWith(records: const <WorkoutRecord>[]);
    notifyListeners();
    await _save();
  }

  Future<void> updateSettings(AppSettings settings) async {
    _data = _data.copyWith(settings: settings);
    notifyListeners();
    await _save();
  }

  bool isActivityTypeInUse(String typeId) {
    return _data.routines.any(
          (routine) =>
              routine.items.any((item) => item.resolvedTypeId == typeId),
        ) ||
        _data.blocks.any(
          (block) => block.items.any((item) => item.resolvedTypeId == typeId),
        );
  }

  Future<void> updateActivityTypes(
    List<ActivityTypeDefinition> activityTypes,
  ) async {
    if (activityTypes.isEmpty) return;
    final byId = <String, ActivityTypeDefinition>{
      for (final type in activityTypes) type.id: type,
    };
    ActivityItem syncItem(ActivityItem item) {
      final type = byId[item.resolvedTypeId];
      if (type == null) return item;
      return item.copyWith(
        kind: type.kind,
        activityTypeId: type.id,
        activityTypeName: type.name,
      );
    }

    _data = _data.copyWith(
      settings: _data.settings.copyWith(activityTypes: activityTypes),
      routines: _data.routines
          .map(
            (routine) =>
                routine.copyWith(items: routine.items.map(syncItem).toList()),
          )
          .toList(),
      blocks: _data.blocks
          .map(
            (block) =>
                block.copyWith(items: block.items.map(syncItem).toList()),
          )
          .toList(),
    );
    notifyListeners();
    await _save();
  }

  Future<void> setLastRoutine(String routineId) async {
    await updateSettings(_data.settings.copyWith(lastRoutineId: routineId));
  }

  String exportJson() => _data.encode();

  Future<void> importJson(String source) async {
    final imported = AppData.decode(source);
    _data = imported;
    notifyListeners();
    await _save();
  }

  Future<void> resetSamples() async {
    _data = AppData.samples();
    notifyListeners();
    await _save();
  }
}
