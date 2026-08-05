import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_store.dart';
import 'cue_service.dart';
import 'models.dart';
import 'timer_engine.dart';

class RoutineEditorPage extends StatefulWidget {
  const RoutineEditorPage({
    super.key,
    required this.store,
    this.initial,
    this.seedItems,
  });

  final AppStore store;
  final WorkoutRoutine? initial;
  final List<ActivityItem>? seedItems;

  @override
  State<RoutineEditorPage> createState() => _RoutineEditorPageState();
}

class _RoutineEditorPageState extends State<RoutineEditorPage> {
  late WorkoutRoutine _draft;
  late TextEditingController _nameController;
  late TextEditingController _memoController;
  late TextEditingController _prepController;
  late TextEditingController _cooldownController;
  bool _selectingRepeat = false;
  int? _repeatSelectionStart;
  int? _repeatSelectionEnd;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _draft =
        widget.initial ??
        WorkoutRoutine(
          id: newId('routine'),
          name: '',
          items:
              widget.seedItems ??
              <ActivityItem>[
                ActivityItem.blank(ActivityKind.work),
                ActivityItem.blank(ActivityKind.rest),
              ],
          createdAt: now,
          updatedAt: now,
        );
    _nameController = TextEditingController(text: _draft.name);
    _memoController = TextEditingController(text: _draft.memo);
    _prepController = TextEditingController(
      text: _draft.prepSeconds.toString(),
    );
    _cooldownController = TextEditingController(
      text: _draft.cooldownSeconds.toString(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _memoController.dispose();
    _prepController.dispose();
    _cooldownController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final next = _draft.copyWith(
      name: _nameController.text.trim(),
      memo: _memoController.text.trim(),
      prepSeconds: int.tryParse(_prepController.text) ?? 0,
      cooldownSeconds: int.tryParse(_cooldownController.text) ?? 0,
      updatedAt: DateTime.now(),
    );
    final error = next.validate();
    if (error != null) {
      _showMessage(error);
      return;
    }
    await widget.store.upsertRoutine(next);
    if (mounted) Navigator.of(context).pop(next);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _updateItem(int index, ActivityItem item) {
    final next = [..._draft.items];
    next[index] = item;
    setState(() => _draft = _draft.copyWith(items: next));
  }

  void _addItem() {
    final type =
        widget.store.settings.activityTypes.firstOrNull ??
        defaultActivityTypes.first;
    setState(() {
      _draft = _draft.copyWith(
        items: <ActivityItem>[
          ..._draft.items,
          ActivityItem.blank(
            type.kind,
          ).copyWith(activityTypeId: type.id, activityTypeName: type.name),
        ],
      );
    });
  }

  void _removeItem(int index) {
    final next = [..._draft.items]..removeAt(index);
    setState(
      () =>
          _draft = _draft.copyWith(items: next, repeats: const <RepeatRange>[]),
    );
  }

  void _startRepeatSelection() {
    if (_draft.items.isEmpty) {
      _showMessage('먼저 활동을 추가하세요.');
      return;
    }
    setState(() {
      _selectingRepeat = true;
      _repeatSelectionStart = null;
      _repeatSelectionEnd = null;
    });
  }

  void _selectRepeatEndpoint(int index) {
    if (_draft.repeats.any(
      (repeat) => index >= repeat.startIndex && index <= repeat.endIndex,
    )) {
      _showMessage('이미 반복 박스에 포함된 활동입니다.');
      return;
    }
    setState(() {
      if (_repeatSelectionStart == null || _repeatSelectionEnd != null) {
        _repeatSelectionStart = index;
        _repeatSelectionEnd = null;
      } else {
        final start = min(_repeatSelectionStart!, index);
        final end = max(_repeatSelectionStart!, index);
        final candidate = RepeatRange(
          id: 'selection',
          startIndex: start,
          endIndex: end,
          count: 2,
        );
        if (_draft.repeats.any((repeat) => repeat.overlaps(candidate))) {
          _showMessage('기존 반복 박스를 가로질러 선택할 수 없습니다.');
          _repeatSelectionStart = null;
          return;
        }
        _repeatSelectionStart = start;
        _repeatSelectionEnd = end;
      }
    });
  }

  bool _isRepeatSelectionIndex(int index) {
    final start = _repeatSelectionStart;
    if (start == null) return false;
    final end = _repeatSelectionEnd ?? start;
    return index >= min(start, end) && index <= max(start, end);
  }

  Future<void> _completeRepeatSelection() async {
    final start = _repeatSelectionStart;
    if (start == null) {
      _showMessage('반복할 활동을 선택하세요.');
      return;
    }
    final end = _repeatSelectionEnd ?? start;
    var count = 3;
    final selectedCount = end - start + 1;
    final confirmedCount = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('반복 박스 설정'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text('$selectedCount개 활동을 하나의 반복 박스로 묶습니다.'),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: count.toString(),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: '반복 횟수'),
              onChanged: (value) => count = int.tryParse(value) ?? 2,
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, count),
            child: const Text('묶기'),
          ),
        ],
      ),
    );
    if (confirmedCount == null) return;
    if (confirmedCount < 2) {
      _showMessage('반복 횟수는 2회 이상이어야 합니다.');
      return;
    }
    setState(() {
      _draft = _draft.copyWith(
        repeats: <RepeatRange>[
          ..._draft.repeats,
          RepeatRange(
            id: newId('repeat'),
            startIndex: start,
            endIndex: end,
            count: confirmedCount,
          ),
        ],
      );
      _selectingRepeat = false;
      _repeatSelectionStart = null;
      _repeatSelectionEnd = null;
    });
  }

  Future<void> _appendBlock() async {
    if (widget.store.blocks.isEmpty) {
      _showMessage('저장된 운동 블록이 없습니다.');
      return;
    }
    final block = await showDialog<WorkoutBlock>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('추가할 운동 블록'),
        children: widget.store.blocks
            .map(
              (item) => SimpleDialogOption(
                onPressed: () => Navigator.pop(context, item),
                child: ListTile(
                  title: Text(item.name),
                  subtitle: Text(
                    '${item.items.length}개 활동 · ${formatSeconds(item.totalSeconds)}',
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
    if (block == null) return;
    final copied = block.items
        .map((item) => item.copyWith(id: newId('item')))
        .toList();
    setState(() {
      _draft = _draft.copyWith(
        items: <ActivityItem>[..._draft.items, ...copied],
      );
    });
  }

  void _reorderActivity(int oldIndex, int newIndex) {
    setState(() {
      _draft = _draft.reorderActivity(oldIndex, newIndex);
    });
  }

  Widget _buildComposition() {
    return Column(
      children: <Widget>[
        if (_selectingRepeat)
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: <Widget>[
                  const Expanded(child: Text('반복할 첫 활동과 마지막 활동을 차례로 선택하세요.')),
                  TextButton(
                    onPressed: () => setState(() {
                      _selectingRepeat = false;
                      _repeatSelectionStart = null;
                      _repeatSelectionEnd = null;
                    }),
                    child: const Text('취소'),
                  ),
                  FilledButton(
                    onPressed: _completeRepeatSelection,
                    child: const Text('반복 설정'),
                  ),
                ],
              ),
            ),
          ),
        if (_selectingRepeat) const SizedBox(height: 10),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: _draft.items.length,
          onReorderItem: _selectingRepeat ? (_, _) {} : _reorderActivity,
          itemBuilder: (context, itemIndex) {
            final item = _draft.items[itemIndex];
            final repeat = _draft.repeats
                .where(
                  (candidate) =>
                      itemIndex >= candidate.startIndex &&
                      itemIndex <= candidate.endIndex,
                )
                .firstOrNull;
            final isRepeatStart = repeat?.startIndex == itemIndex;
            final isRepeatEnd = repeat?.endIndex == itemIndex;
            return Padding(
              key: ValueKey(item.id),
              padding: EdgeInsets.only(
                bottom: repeat == null || isRepeatEnd ? 10 : 3,
              ),
              child: _RepeatSelectionTarget(
                enabled: _selectingRepeat,
                selected: _isRepeatSelectionIndex(itemIndex),
                onTap: () => _selectRepeatEndpoint(itemIndex),
                child: Container(
                  decoration: repeat == null
                      ? null
                      : BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer
                              .withValues(alpha: 0.18),
                          border: Border(
                            left: BorderSide(
                              color: Theme.of(context).colorScheme.primary,
                              width: 2,
                            ),
                            right: BorderSide(
                              color: Theme.of(context).colorScheme.primary,
                              width: 2,
                            ),
                            top: isRepeatStart
                                ? BorderSide(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    width: 2,
                                  )
                                : BorderSide.none,
                            bottom: isRepeatEnd
                                ? BorderSide(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    width: 2,
                                  )
                                : BorderSide.none,
                          ),
                          borderRadius: BorderRadius.vertical(
                            top: isRepeatStart
                                ? const Radius.circular(18)
                                : Radius.zero,
                            bottom: isRepeatEnd
                                ? const Radius.circular(18)
                                : Radius.zero,
                          ),
                        ),
                  padding: repeat == null
                      ? EdgeInsets.zero
                      : const EdgeInsets.fromLTRB(8, 4, 8, 4),
                  child: Column(
                    children: <Widget>[
                      if (isRepeatStart)
                        Row(
                          children: <Widget>[
                            const Icon(Icons.repeat, size: 19),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                '${repeat!.count}회 반복 · 활동을 드래그해 추가·제외·정렬',
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                            ),
                            IconButton(
                              tooltip: '반복 해제',
                              onPressed: () => setState(() {
                                _draft = _draft.copyWith(
                                  repeats: _draft.repeats
                                      .where(
                                        (candidate) =>
                                            candidate.id != repeat.id,
                                      )
                                      .toList(),
                                );
                              }),
                              icon: const Icon(Icons.link_off),
                            ),
                          ],
                        ),
                      ActivityEditorCard(
                        index: itemIndex,
                        item: item,
                        activityTypes: widget.store.settings.activityTypes,
                        defaultReadMemo: widget.store.settings.readMemo,
                        previewSettings: widget.store.settings,
                        accentColor: _activityAccent(item),
                        dragHandle: ReorderableDragStartListener(
                          index: itemIndex,
                          child: const Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(Icons.drag_indicator),
                          ),
                        ),
                        onChanged: (updated) => _updateItem(itemIndex, updated),
                        onDelete: () => _removeItem(itemIndex),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initial == null ? '새 루틴' : '루틴 수정'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('저장'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: <Widget>[
          _EditorSection(
            title: '기본 정보',
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 700;
                final fields = <Widget>[
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: '루틴명'),
                  ),
                  TextField(
                    controller: _prepController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: '전체 준비 시간(초)'),
                  ),
                  TextField(
                    controller: _cooldownController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: '전체 정리 시간(초)'),
                  ),
                  _AlertCheckboxes(
                    countdownEnabled:
                        _draft.countdownEnabled ??
                        (_draft.alertMode == null
                            ? widget.store.settings.resolvedCountdownEnabled
                            : _alertModeHasSound(_draft.alertMode!)),
                    transitionSoundEnabled:
                        _draft.transitionSoundEnabled ??
                        (_draft.alertMode == null
                            ? widget
                                  .store
                                  .settings
                                  .resolvedTransitionSoundEnabled
                            : _alertModeHasSound(_draft.alertMode!)),
                    activityVoiceEnabled:
                        _draft.activityVoiceEnabled ??
                        (_draft.alertMode == null
                            ? widget.store.settings.resolvedActivityVoiceEnabled
                            : _alertModeHasVoice(_draft.alertMode!)),
                    onCountdownChanged: (value) => setState(
                      () => _draft = _draft.copyWith(countdownEnabled: value),
                    ),
                    onTransitionChanged: (value) => setState(
                      () => _draft = _draft.copyWith(
                        transitionSoundEnabled: value,
                      ),
                    ),
                    onVoiceChanged: (value) => setState(
                      () =>
                          _draft = _draft.copyWith(activityVoiceEnabled: value),
                    ),
                  ),
                ];
                return Column(
                  children: <Widget>[
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(flex: 2, child: fields[0]),
                          const SizedBox(width: 12),
                          Expanded(child: fields[1]),
                          const SizedBox(width: 12),
                          Expanded(child: fields[2]),
                        ],
                      )
                    else
                      ...fields
                          .take(3)
                          .expand(
                            (field) => <Widget>[
                              field,
                              const SizedBox(height: 12),
                            ],
                          ),
                    const SizedBox(height: 12),
                    fields[3],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _memoController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: '루틴 메모',
                        hintText: '전체 운동 시 유의사항',
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          _EditorSection(
            title: '운동 구성',
            trailing: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: _selectingRepeat ? null : _startRepeatSelection,
                  icon: const Icon(Icons.select_all),
                  label: const Text('반복 묶기'),
                ),
                OutlinedButton.icon(
                  onPressed: _appendBlock,
                  icon: const Icon(Icons.view_module_outlined),
                  label: const Text('블록 추가'),
                ),
                OutlinedButton.icon(
                  onPressed: _addItem,
                  icon: const Icon(Icons.add),
                  label: const Text('활동'),
                ),
              ],
            ),
            child: _draft.items.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('활동을 하나 이상 추가하세요.'),
                  )
                : _buildComposition(),
          ),
        ],
      ),
    );
  }
}

class BlockEditorPage extends StatefulWidget {
  const BlockEditorPage({super.key, required this.store, this.initial});

  final AppStore store;
  final WorkoutBlock? initial;

  @override
  State<BlockEditorPage> createState() => _BlockEditorPageState();
}

class _BlockEditorPageState extends State<BlockEditorPage> {
  late WorkoutBlock _draft;
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _draft =
        widget.initial ??
        WorkoutBlock(
          id: newId('block'),
          name: '',
          items: <ActivityItem>[
            ActivityItem.blank(ActivityKind.work),
            ActivityItem.blank(ActivityKind.rest),
          ],
          updatedAt: DateTime.now(),
        );
    _nameController = TextEditingController(text: _draft.name);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _updateItem(int index, ActivityItem item) {
    final next = [..._draft.items];
    next[index] = item;
    setState(() => _draft = _draft.copyWith(items: next));
  }

  void _reorder(int oldIndex, int newIndex) {
    final next = [..._draft.items];
    final item = next.removeAt(oldIndex);
    next.insert(newIndex, item);
    setState(() => _draft = _draft.copyWith(items: next));
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final saved = _draft.copyWith(name: name, updatedAt: DateTime.now());
    final error = saved.validate();
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    await widget.store.upsertBlock(saved);
    if (mounted) Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initial == null ? '새 운동 블록' : '운동 블록 수정'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('저장'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: <Widget>[
          _EditorSection(
            title: '블록 정보',
            child: TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: '블록명'),
            ),
          ),
          const SizedBox(height: 14),
          _EditorSection(
            title: '활동 구성',
            trailing: Wrap(
              spacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: () {
                    final type =
                        widget.store.settings.activityTypes.firstOrNull ??
                        defaultActivityTypes.first;
                    setState(
                      () => _draft = _draft.copyWith(
                        items: <ActivityItem>[
                          ..._draft.items,
                          ActivityItem.blank(type.kind).copyWith(
                            activityTypeId: type.id,
                            activityTypeName: type.name,
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('활동'),
                ),
              ],
            ),
            child: ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: _draft.items.length,
              onReorderItem: _reorder,
              itemBuilder: (context, index) => Padding(
                key: ValueKey(_draft.items[index].id),
                padding: const EdgeInsets.only(bottom: 10),
                child: ActivityEditorCard(
                  index: index,
                  item: _draft.items[index],
                  activityTypes: widget.store.settings.activityTypes,
                  defaultReadMemo: widget.store.settings.readMemo,
                  previewSettings: widget.store.settings,
                  accentColor: _activityAccent(_draft.items[index]),
                  dragHandle: ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.drag_indicator),
                    ),
                  ),
                  onChanged: (item) => _updateItem(index, item),
                  onDelete: () {
                    final next = [..._draft.items]..removeAt(index);
                    setState(() => _draft = _draft.copyWith(items: next));
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ActivityEditorCard extends StatelessWidget {
  const ActivityEditorCard({
    super.key,
    required this.index,
    required this.item,
    required this.onChanged,
    required this.onDelete,
    this.onMoveUp,
    this.onMoveDown,
    this.dragHandle,
    this.accentColor,
    this.activityTypes = defaultActivityTypes,
    this.defaultReadMemo = false,
    this.previewSettings = const AppSettings(),
  });

  final int index;
  final ActivityItem item;
  final ValueChanged<ActivityItem> onChanged;
  final VoidCallback onDelete;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final Widget? dragHandle;
  final Color? accentColor;
  final List<ActivityTypeDefinition> activityTypes;
  final bool defaultReadMemo;
  final AppSettings previewSettings;

  Future<void> _openMetronomePreview(BuildContext context) async {
    final result = await showDialog<_MetronomePreviewResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _MetronomePreviewDialog(
        initialBpm: item.bpm,
        initialBeats: item.beats,
        settings: previewSettings,
      ),
    );
    if (result == null) return;
    onChanged(item.copyWith(bpm: result.bpm, beats: result.beats));
  }

  @override
  Widget build(BuildContext context) {
    final readMemo = item.readMemo ?? defaultReadMemo;
    final selectedType = activityTypes
        .where((type) => type.id == item.resolvedTypeId)
        .firstOrNull;
    final color = item.colorValue == null
        ? (accentColor ?? _activityAccent(item))
        : Color(item.colorValue!);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: color, width: 4)),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          leading: CircleAvatar(radius: 15, child: Text('${index + 1}')),
          title: Row(
            children: <Widget>[
              _ActivityStatusBadge(
                text: item.resolvedTypeName,
                active: true,
                color: color,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatSeconds(item.seconds),
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              ?dragHandle,
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: <Widget>[
                _ActivityStatusBadge(
                  text: item.note.trim().isEmpty
                      ? '메모 없음'
                      : (readMemo ? '메모 읽기' : '메모 표시만'),
                  icon: item.note.trim().isEmpty
                      ? Icons.notes_outlined
                      : Icons.notes,
                  active: item.note.trim().isNotEmpty,
                ),
                _ActivityStatusBadge(
                  text: item.metronomeEnabled ? '메트로놈 켬' : '메트로놈 꺼짐',
                  icon: item.metronomeEnabled
                      ? Icons.music_note
                      : Icons.music_off_outlined,
                  active: item.metronomeEnabled,
                ),
              ],
            ),
          ),
          children: <Widget>[
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 680;
                final kindField = DropdownButtonFormField<String>(
                  initialValue:
                      selectedType?.id ?? activityTypes.firstOrNull?.id,
                  decoration: const InputDecoration(labelText: '유형'),
                  items: activityTypes
                      .map(
                        (type) => DropdownMenuItem<String>(
                          value: type.id,
                          child: Text(type.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    final type = activityTypes
                        .where((candidate) => candidate.id == value)
                        .firstOrNull;
                    if (type != null) {
                      onChanged(
                        item.copyWith(
                          kind: type.kind,
                          activityTypeId: type.id,
                          activityTypeName: type.name,
                        ),
                      );
                    }
                  },
                );
                final nameField = TextFormField(
                  key: ValueKey('${item.id}_name'),
                  initialValue: item.name,
                  decoration: const InputDecoration(labelText: '활동명'),
                  onChanged: (value) => onChanged(item.copyWith(name: value)),
                );
                final secondsField = TextFormField(
                  key: ValueKey('${item.id}_seconds'),
                  initialValue: item.seconds.toString(),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: '시간(초)'),
                  onChanged: (value) => onChanged(
                    item.copyWith(seconds: int.tryParse(value) ?? 1),
                  ),
                );
                if (wide) {
                  return Row(
                    children: <Widget>[
                      SizedBox(width: 120, child: kindField),
                      const SizedBox(width: 10),
                      Expanded(child: nameField),
                      const SizedBox(width: 10),
                      SizedBox(width: 120, child: secondsField),
                    ],
                  );
                }
                return Column(
                  children: <Widget>[
                    kindField,
                    const SizedBox(height: 10),
                    nameField,
                    const SizedBox(height: 10),
                    secondsField,
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('활동 색상'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _activityColors.map((candidate) {
                      final selected = candidate.toARGB32() == color.toARGB32();
                      return InkWell(
                        onTap: () => onChanged(
                          item.copyWith(colorValue: candidate.toARGB32()),
                        ),
                        borderRadius: BorderRadius.circular(99),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: candidate,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? Colors.white
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                          child: selected
                              ? const Icon(
                                  Icons.check,
                                  size: 18,
                                  color: Colors.black,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              key: ValueKey('${item.id}_note'),
              initialValue: item.note,
              decoration: const InputDecoration(
                labelText: '메모',
                hintText: '타이머 실행 화면에 표시할 안내',
              ),
              onChanged: (value) => onChanged(item.copyWith(note: value)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('메모 음성으로 읽기'),
              subtitle: const Text('활동명 안내가 끝난 뒤 이 활동의 메모를 읽습니다.'),
              value: readMemo,
              onChanged: (value) => onChanged(item.copyWith(readMemo: value)),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('메트로놈'),
              subtitle: Text(
                item.metronomeEnabled
                    ? '${item.bpm} BPM × ${item.beats}박 = 분당 ${item.bpm * item.beats}회'
                    : '사용 안 함',
              ),
              value: item.metronomeEnabled,
              onChanged: (value) =>
                  onChanged(item.copyWith(metronomeEnabled: value)),
            ),
            if (item.metronomeEnabled)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _BpmControl(
                    key: ValueKey('${item.id}_bpm_control'),
                    bpm: item.bpm,
                    inputKey: ValueKey('${item.id}_bpm_input'),
                    onChanged: (value) => onChanged(item.copyWith(bpm: value)),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      SizedBox(
                        width: 130,
                        child: DropdownButtonFormField<int>(
                          initialValue: item.beats.clamp(1, 4).toInt(),
                          decoration: const InputDecoration(
                            labelText: 'BPM당 박자',
                          ),
                          items: List<DropdownMenuItem<int>>.generate(
                            4,
                            (index) => DropdownMenuItem<int>(
                              value: index + 1,
                              child: Text('${index + 1}박'),
                            ),
                          ),
                          onChanged: (value) {
                            if (value != null) {
                              onChanged(item.copyWith(beats: value));
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openMetronomePreview(context),
                          icon: const Icon(Icons.headphones_outlined),
                          label: const Text('메트로놈 미리듣기'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                if (onMoveUp != null || onMoveDown != null) ...<Widget>[
                  IconButton(
                    onPressed: onMoveUp,
                    tooltip: '위로',
                    icon: const Icon(Icons.arrow_upward),
                  ),
                  IconButton(
                    onPressed: onMoveDown,
                    tooltip: '아래로',
                    icon: const Icon(Icons.arrow_downward),
                  ),
                ],
                IconButton(
                  onPressed: onDelete,
                  tooltip: '삭제',
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BpmControl extends StatefulWidget {
  const _BpmControl({
    super.key,
    required this.bpm,
    required this.onChanged,
    this.inputKey,
  });

  final int bpm;
  final ValueChanged<int> onChanged;
  final Key? inputKey;

  @override
  State<_BpmControl> createState() => _BpmControlState();
}

class _BpmControlState extends State<_BpmControl> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.bpm.toString());
  }

  @override
  void didUpdateWidget(covariant _BpmControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text != widget.bpm.toString()) {
      _controller.text = widget.bpm.toString();
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    }
  }

  void _acceptText(String value) {
    final parsed = int.tryParse(value);
    if (parsed != null && parsed >= 1 && parsed <= 240) {
      widget.onChanged(parsed);
    }
  }

  void _normalizeText(String value) {
    final parsed = int.tryParse(value);
    final normalized = (parsed ?? widget.bpm).clamp(1, 240).toInt();
    _controller.text = normalized.toString();
    _controller.selection = TextSelection.collapsed(
      offset: _controller.text.length,
    );
    widget.onChanged(normalized);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bpm = widget.bpm.clamp(1, 240).toInt();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('BPM $bpm'),
              Slider(
                min: 1,
                max: 240,
                divisions: 239,
                value: bpm.toDouble(),
                onChanged: (value) => widget.onChanged(value.round()),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 88,
          child: TextFormField(
            key: widget.inputKey,
            controller: _controller,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            decoration: const InputDecoration(
              labelText: 'BPM',
              helperText: '1~240',
            ),
            onChanged: _acceptText,
            onFieldSubmitted: _normalizeText,
          ),
        ),
      ],
    );
  }
}

class _MetronomePreviewResult {
  const _MetronomePreviewResult({required this.bpm, required this.beats});

  final int bpm;
  final int beats;
}

class _MetronomePreviewDialog extends StatefulWidget {
  const _MetronomePreviewDialog({
    required this.initialBpm,
    required this.initialBeats,
    required this.settings,
  });

  final int initialBpm;
  final int initialBeats;
  final AppSettings settings;

  @override
  State<_MetronomePreviewDialog> createState() =>
      _MetronomePreviewDialogState();
}

class _MetronomePreviewDialogState extends State<_MetronomePreviewDialog> {
  late final MetronomePreviewEngine _engine;

  @override
  void initState() {
    super.initState();
    _engine = MetronomePreviewEngine(
      cues: CueService(),
      settings: widget.settings,
      bpm: widget.initialBpm,
      beats: widget.initialBeats,
    )..addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_engine.start());
    });
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _engine.removeListener(_refresh);
    _engine.dispose();
    super.dispose();
  }

  String _elapsedLabel(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('메트로놈 미리듣기'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                _elapsedLabel(_engine.elapsed),
                key: const ValueKey('metronome_preview_timer'),
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${_engine.bpm} BPM × ${_engine.beats}박 · '
                '분당 ${_engine.clicksPerMinute}회',
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(_engine.beats, (index) {
                  final active = index == _engine.beatIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 90),
                    width: active ? 24 : 16,
                    height: active ? 24 : 16,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: active
                          ? colorScheme.primary
                          : colorScheme.surfaceContainerHighest,
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),
              _BpmControl(
                bpm: _engine.bpm,
                inputKey: const ValueKey('metronome_preview_bpm_input'),
                onChanged: (value) => _engine.configure(bpm: value),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                key: const ValueKey('metronome_preview_beats'),
                initialValue: _engine.beats,
                decoration: const InputDecoration(labelText: 'BPM당 박자'),
                items: List<DropdownMenuItem<int>>.generate(
                  4,
                  (index) => DropdownMenuItem<int>(
                    value: index + 1,
                    child: Text('${index + 1}박'),
                  ),
                ),
                onChanged: (value) {
                  if (value != null) _engine.configure(beats: value);
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => unawaited(_engine.toggle()),
                      icon: Icon(
                        _engine.running ? Icons.pause : Icons.play_arrow,
                      ),
                      label: Text(_engine.running ? '일시정지' : '시작'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _engine.reset,
                      icon: const Icon(Icons.replay),
                      label: const Text('초기화'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _MetronomePreviewResult(bpm: _engine.bpm, beats: _engine.beats),
          ),
          child: const Text('이 설정 적용'),
        ),
      ],
    );
  }
}

class _ActivityStatusBadge extends StatelessWidget {
  const _ActivityStatusBadge({
    required this.text,
    required this.active,
    this.icon,
    this.color,
  });

  final String text;
  final bool active;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? Theme.of(context).colorScheme.primary;
    final foreground = active
        ? activeColor
        : Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.7);
    final background = active
        ? activeColor.withValues(alpha: 0.12)
        : Theme.of(context).colorScheme.surfaceContainerHighest;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 3),
          ],
          Text(
            text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _RepeatSelectionTarget extends StatelessWidget {
  const _RepeatSelectionTarget({
    required this.enabled,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool enabled;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    final color = Theme.of(context).colorScheme.primary;
    return Stack(
      children: <Widget>[
        IgnorePointer(child: child),
        Positioned.fill(
          child: Material(
            color: selected
                ? color.withValues(alpha: 0.22)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: color,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EditorSection extends StatelessWidget {
  const _EditorSection({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: <Widget>[
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

String formatSeconds(int seconds) {
  if (seconds < 60) return '$seconds초';
  final minutes = seconds ~/ 60;
  final remain = seconds % 60;
  return remain == 0 ? '$minutes분' : '$minutes분 $remain초';
}

Color _activityAccent(ActivityItem item) {
  return Color(item.resolvedColorValue);
}

const _activityColors = <Color>[
  Color(0xFF72D6A0),
  Color(0xFF70BFFF),
  Color(0xFFFFB45F),
  Color(0xFFB99CFF),
  Color(0xFFFF849C),
  Color(0xFF65D1CC),
  Color(0xFFFFD166),
  Color(0xFFEF8EFF),
];

class _AlertCheckboxes extends StatelessWidget {
  const _AlertCheckboxes({
    required this.countdownEnabled,
    required this.transitionSoundEnabled,
    required this.activityVoiceEnabled,
    required this.onCountdownChanged,
    required this.onTransitionChanged,
    required this.onVoiceChanged,
  });

  final bool countdownEnabled;
  final bool transitionSoundEnabled;
  final bool activityVoiceEnabled;
  final ValueChanged<bool> onCountdownChanged;
  final ValueChanged<bool> onTransitionChanged;
  final ValueChanged<bool> onVoiceChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: const InputDecoration(labelText: '알림 조합'),
      child: Column(
        children: <Widget>[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('3초 전 알림'),
            value: countdownEnabled,
            onChanged: (value) => onCountdownChanged(value ?? false),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('활동 전환음'),
            value: transitionSoundEnabled,
            onChanged: (value) => onTransitionChanged(value ?? false),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('활동명 음성 안내'),
            value: activityVoiceEnabled,
            onChanged: (value) => onVoiceChanged(value ?? false),
          ),
        ],
      ),
    );
  }
}

bool _alertModeHasSound(AlertMode mode) =>
    mode == AlertMode.beep || mode == AlertMode.beepVoice;

bool _alertModeHasVoice(AlertMode mode) =>
    mode == AlertMode.voice || mode == AlertMode.beepVoice;
