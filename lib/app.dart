import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_store.dart';
import 'cue_service.dart';
import 'design_system.dart';
import 'editors.dart';
import 'models.dart';
import 'runtime_service.dart';
import 'timer_engine.dart';

class RudiApp extends StatelessWidget {
  const RudiApp({
    super.key,
    required this.store,
    this.notificationPermissionController,
  });

  final AppStore store;
  final WorkoutRuntimeController? notificationPermissionController;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RUDI',
      debugShowCheckedModeBanner: false,
      theme: buildRudiTheme(),
      builder: (context, child) =>
          RudiBackdrop(child: child ?? const SizedBox.shrink()),
      home: AppShell(
        store: store,
        notificationPermissionController:
            notificationPermissionController ??
            PlatformWorkoutRuntimeController(),
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.store,
    required this.notificationPermissionController,
  });

  final AppStore store;
  final WorkoutRuntimeController notificationPermissionController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await widget.notificationPermissionController
          .requestNotificationPermission();
    });
  }

  static const destinations = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: '홈',
    ),
    NavigationDestination(
      icon: Icon(Icons.list_alt_outlined),
      selectedIcon: Icon(Icons.list_alt),
      label: '루틴',
    ),
    NavigationDestination(
      icon: Icon(Icons.view_module_outlined),
      selectedIcon: Icon(Icons.view_module),
      label: '블록',
    ),
    NavigationDestination(
      icon: Icon(Icons.calendar_month_outlined),
      selectedIcon: Icon(Icons.calendar_month),
      label: '기록',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: '설정',
    ),
  ];

  Future<void> _startRoutine(WorkoutRoutine routine) async {
    await widget.store.setLastRoutine(routine.id);
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TimerPage(store: widget.store, routine: routine),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final pages = <Widget>[
          HomePage(
            store: widget.store,
            onNavigate: (index) => setState(() => _index = index),
            onStart: _startRoutine,
          ),
          RoutinesPage(store: widget.store, onStart: _startRoutine),
          BlocksPage(store: widget.store),
          RecordsPage(store: widget.store),
          SettingsPage(store: widget.store),
        ];
        return LayoutBuilder(
          builder: (context, constraints) {
            final desktop = constraints.maxWidth >= 920;
            final body = IndexedStack(index: _index, children: pages);
            if (desktop) {
              return Scaffold(
                body: SafeArea(
                  child: Row(
                    children: <Widget>[
                      NavigationRail(
                        selectedIndex: _index,
                        onDestinationSelected: (value) =>
                            setState(() => _index = value),
                        labelType: NavigationRailLabelType.all,
                        leading: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: _Brand(),
                        ),
                        destinations: destinations
                            .map(
                              (item) => NavigationRailDestination(
                                icon: item.icon,
                                selectedIcon: item.selectedIcon,
                                label: Text(item.label),
                              ),
                            )
                            .toList(),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(child: body),
                    ],
                  ),
                ),
              );
            }
            return Scaffold(
              appBar: AppBar(title: const _Brand()),
              body: body,
              bottomNavigationBar: NavigationBar(
                selectedIndex: _index,
                destinations: destinations,
                onDestinationSelected: (value) =>
                    setState(() => _index = value),
              ),
            );
          },
        );
      },
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            'R',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onPrimary,
              fontWeight: FontWeight.w900,
              fontSize: 20,
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'RUDI',
              style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2),
            ),
            Text(
              'Routine Dynamic Interval',
              style: TextStyle(fontSize: 10, color: Colors.white54),
            ),
          ],
        ),
      ],
    );
  }
}

class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.action,
    this.showHeader = true,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget? action;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
      children: <Widget>[
        Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (showHeader) ...<Widget>[
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    runSpacing: 16,
                    spacing: 20,
                    children: <Widget>[
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              title,
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                color: RudiColors.moonMist,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ?action,
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
                child,
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.store,
    required this.onNavigate,
    required this.onStart,
  });

  final AppStore store;
  final ValueChanged<int> onNavigate;
  final ValueChanged<WorkoutRoutine> onStart;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: (now.weekday - 1)));
    final weeklyCompleted = store.records
        .where(
          (record) => record.completed && !record.startedAt.isBefore(monday),
        )
        .length;
    final lastId = store.settings.lastRoutineId;
    WorkoutRoutine? lastRoutine;
    for (final routine in store.routines) {
      if (routine.id == lastId) lastRoutine = routine;
    }
    lastRoutine ??= store.routines.isEmpty ? null : store.routines.first;

    return PageFrame(
      title: '',
      subtitle: '',
      showHeader: false,
      child: Column(
        children: <Widget>[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Color(0x523F4959),
                  Color(0x1FBAD6F7),
                  Color(0xE605060F),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: RudiColors.glassEdge),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x2906060E),
                  blurRadius: 32,
                  offset: Offset(0, 18),
                ),
                BoxShadow(color: Color(0x1FD8ECF8), blurRadius: 8),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 700;
                final routineSummary = ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'RUDI',
                        style: Theme.of(
                          context,
                        ).textTheme.labelLarge?.copyWith(letterSpacing: 2),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        lastRoutine == null
                            ? '첫 루틴을 만들어 보세요'
                            : lastRoutine.name,
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(
                              color: RudiColors.iceHighlight,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        lastRoutine == null
                            ? '운동과 휴식 시간을 자유롭게 구성할 수 있습니다.'
                            : '전체 ${durationLabel(lastRoutine.totalSeconds)} · 운동 ${durationLabel(lastRoutine.workSeconds)} · 휴식 ${durationLabel(lastRoutine.restSeconds)}',
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: <Widget>[
                          FilledButton.icon(
                            onPressed: lastRoutine == null
                                ? () => onNavigate(1)
                                : () => onStart(lastRoutine!),
                            icon: const Icon(Icons.play_arrow),
                            label: Text(
                              lastRoutine == null ? '루틴 만들기' : '최근 루틴 시작',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => onNavigate(1),
                            icon: const Icon(Icons.list_alt),
                            label: const Text('루틴 관리'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
                final weeklySummary = Card(
                  child: Padding(
                    padding: EdgeInsets.all(compact ? 16 : 20),
                    child: Column(
                      children: <Widget>[
                        Text(
                          '$weeklyCompleted',
                          style: Theme.of(context).textTheme.displayMedium
                              ?.copyWith(fontWeight: FontWeight.w500),
                        ),
                        const Text('이번 주 완료 운동', textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                );
                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      routineSummary,
                      const SizedBox(height: 20),
                      weeklySummary,
                    ],
                  );
                }
                return Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 20,
                  spacing: 24,
                  children: <Widget>[
                    routineSummary,
                    SizedBox(width: 190, child: weeklySummary),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 780;
              final routines = _DashboardRoutines(
                store: store,
                onStart: onStart,
                onMore: () => onNavigate(1),
              );
              final records = _DashboardRecords(
                store: store,
                onMore: () => onNavigate(3),
              );
              return wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: routines),
                        const SizedBox(width: 16),
                        Expanded(child: records),
                      ],
                    )
                  : Column(
                      children: <Widget>[
                        routines,
                        const SizedBox(height: 16),
                        records,
                      ],
                    );
            },
          ),
        ],
      ),
    );
  }
}

class _DashboardRoutines extends StatelessWidget {
  const _DashboardRoutines({
    required this.store,
    required this.onStart,
    required this.onMore,
  });

  final AppStore store;
  final ValueChanged<WorkoutRoutine> onStart;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: '내 루틴',
      action: TextButton(onPressed: onMore, child: const Text('전체 보기')),
      child: store.routines.isEmpty
          ? const _EmptyState(text: '저장된 루틴이 없습니다.')
          : Column(
              children: store.routines.take(3).map((routine) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    routine.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${durationLabel(routine.totalSeconds)} · ${routine.expandedItems.length}단계',
                  ),
                  trailing: IconButton(
                    onPressed: () => onStart(routine),
                    style: IconButton.styleFrom(
                      backgroundColor: RudiColors.luminousFill,
                      foregroundColor: RudiColors.frostGlow,
                      side: const BorderSide(color: RudiColors.glassEdge),
                    ),
                    icon: const Icon(Icons.play_arrow),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class _DashboardRecords extends StatelessWidget {
  const _DashboardRecords({required this.store, required this.onMore});

  final AppStore store;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: '최근 기록',
      action: TextButton(onPressed: onMore, child: const Text('기록 보기')),
      child: store.records.isEmpty
          ? const _EmptyState(text: '아직 운동 기록이 없습니다.')
          : Column(
              children: store.records.take(3).map((record) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    record.completed
                        ? Icons.check_circle
                        : Icons.pause_circle_outline,
                  ),
                  title: Text(
                    record.routineName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${dateTimeLabel(record.startedAt)} · ${durationLabel(record.actualTotalSeconds)}',
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class RoutinesPage extends StatelessWidget {
  const RoutinesPage({super.key, required this.store, required this.onStart});

  final AppStore store;
  final ValueChanged<WorkoutRoutine> onStart;

  Future<void> _openEditor(
    BuildContext context, {
    WorkoutRoutine? routine,
  }) async {
    await Navigator.of(context).push<WorkoutRoutine>(
      MaterialPageRoute<WorkoutRoutine>(
        builder: (_) => RoutineEditorPage(store: store, initial: routine),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: '루틴',
      subtitle: '운동 순서, 시간, 반복 구간, 메모와 메트로놈을 관리합니다.',
      action: FilledButton.icon(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('새 루틴'),
      ),
      child: store.routines.isEmpty
          ? const _EmptyState(text: '새 루틴을 만들어 운동을 시작하세요.')
          : Column(
              children: store.routines.map((routine) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _RoutineCard(
                    routine: routine,
                    onStart: () => onStart(routine),
                    onEdit: () => _openEditor(context, routine: routine),
                    onDuplicate: () => store.upsertRoutine(routine.duplicate()),
                    onDelete: () async {
                      final yes = await confirmDialog(
                        context,
                        title: '루틴 삭제',
                        message: '"${routine.name}" 루틴을 삭제하시겠습니까?',
                      );
                      if (yes) await store.deleteRoutine(routine.id);
                    },
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({
    required this.routine,
    required this.onStart,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
  });

  final WorkoutRoutine routine;
  final VoidCallback onStart;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              routine.name,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              '총 ${durationLabel(routine.totalSeconds)} · ${routine.expandedItems.length}단계',
              style: TextStyle(color: mutedColor),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _Tag(text: '운동 ${durationLabel(routine.workSeconds)}'),
                _Tag(text: '휴식 ${durationLabel(routine.restSeconds)}'),
                if (routine.hasMetronome) const _Tag(text: '메트로놈'),
              ],
            ),
            if (routine.memo.isNotEmpty) ...<Widget>[
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.notes, size: 18, color: mutedColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      routine.memo,
                      style: TextStyle(color: mutedColor),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Divider(color: Theme.of(context).colorScheme.outlineVariant),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: onStart,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('운동 시작'),
                ),
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('수정'),
                ),
                PopupMenuButton<String>(
                  tooltip: '더보기',
                  icon: const Icon(Icons.more_horiz),
                  onSelected: (value) {
                    if (value == 'duplicate') {
                      onDuplicate();
                    } else if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (_) => const <PopupMenuEntry<String>>[
                    PopupMenuItem(
                      value: 'duplicate',
                      child: ListTile(
                        leading: Icon(Icons.copy_outlined),
                        title: Text('복제'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete_outline),
                        title: Text('삭제'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class BlocksPage extends StatelessWidget {
  const BlocksPage({super.key, required this.store});

  final AppStore store;

  Future<void> _openEditor(BuildContext context, {WorkoutBlock? block}) async {
    await Navigator.of(context).push<WorkoutBlock>(
      MaterialPageRoute<WorkoutBlock>(
        builder: (_) => BlockEditorPage(store: store, initial: block),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: '운동 블록',
      subtitle: '자주 쓰는 운동 묶음을 저장하고 루틴에 재사용합니다.',
      action: FilledButton.icon(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('새 블록'),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 980
              ? 3
              : (constraints.maxWidth >= 650 ? 2 : 1);
          final cards = store.blocks.map((block) {
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            block.name,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == 'edit') {
                              await _openEditor(context, block: block);
                              return;
                            }
                            if (value == 'delete') {
                              final yes = await confirmDialog(
                                context,
                                title: '블록 삭제',
                                message: '"${block.name}" 블록을 삭제하시겠습니까?',
                              );
                              if (yes) await store.deleteBlock(block.id);
                            }
                          },
                          itemBuilder: (_) => const <PopupMenuEntry<String>>[
                            PopupMenuItem(value: 'edit', child: Text('수정')),
                            PopupMenuItem(value: 'delete', child: Text('삭제')),
                          ],
                        ),
                      ],
                    ),
                    Text(
                      '${block.items.length}개 활동 · ${durationLabel(block.totalSeconds)}',
                    ),
                    const SizedBox(height: 12),
                    for (final item in block.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              item.kind == ActivityKind.work
                                  ? Icons.fitness_center
                                  : Icons.self_improvement,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(item.name)),
                            Text(durationLabel(item.seconds)),
                          ],
                        ),
                      ),
                    if (columns > 1) const Spacer(),
                    const SizedBox(height: 12),
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final now = DateTime.now();
                        final routine = WorkoutRoutine(
                          id: newId('routine'),
                          name: block.name,
                          items: block.items
                              .map((item) => item.copyWith(id: newId('item')))
                              .toList(),
                          createdAt: now,
                          updatedAt: now,
                        );
                        await Navigator.of(context).push<WorkoutRoutine>(
                          MaterialPageRoute<WorkoutRoutine>(
                            builder: (_) => RoutineEditorPage(
                              store: store,
                              initial: routine,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.playlist_add),
                      label: const Text('루틴으로 만들기'),
                    ),
                  ],
                ),
              ),
            );
          }).toList();
          if (cards.isEmpty) return const _EmptyState(text: '저장된 운동 블록이 없습니다.');
          if (columns == 1) {
            return Column(
              children: <Widget>[
                for (var index = 0; index < cards.length; index++) ...<Widget>[
                  cards[index],
                  if (index < cards.length - 1) const SizedBox(height: 12),
                ],
              ],
            );
          }
          return GridView.count(
            crossAxisCount: columns,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.15,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: cards,
          );
        },
      ),
    );
  }
}

class RecordsPage extends StatefulWidget {
  const RecordsPage({super.key, required this.store});

  final AppStore store;

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  late DateTime _visibleMonth;

  AppStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    final seed = store.records.isEmpty
        ? DateTime.now()
        : store.records.first.startedAt;
    _visibleMonth = DateTime(seed.year, seed.month);
  }

  List<WorkoutRecord> _recordsForDay(DateTime day) {
    return store.records
        .where(
          (record) =>
              record.startedAt.year == day.year &&
              record.startedAt.month == day.month &&
              record.startedAt.day == day.day,
        )
        .toList();
  }

  Future<void> _showDayRecords(
    BuildContext context,
    DateTime day,
    List<WorkoutRecord> records,
  ) async {
    if (records.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.78,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  '${day.year}년 ${day.month}월 ${day.day}일 기록',
                  style: Theme.of(
                    sheetContext,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: records.map((record) {
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Icon(
                              record.completed ? Icons.check : Icons.pause,
                            ),
                          ),
                          title: Text(
                            record.routineName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${dateTimeLabel(record.startedAt)} · 실제 ${durationLabel(record.actualTotalSeconds)}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () =>
                              showRecordDialog(sheetContext, store, record),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _calendar(BuildContext context) {
    final firstWeekday = _visibleMonth.weekday;
    final days = DateUtils.getDaysInMonth(
      _visibleMonth.year,
      _visibleMonth.month,
    );
    const weekLabels = <String>['월', '화', '수', '목', '금', '토', '일'];
    final dayCells = <Widget>[
      ...List<Widget>.filled(firstWeekday - 1, const SizedBox.shrink()),
      ...List<Widget>.generate(days, (index) {
        final day = DateTime(
          _visibleMonth.year,
          _visibleMonth.month,
          index + 1,
        );
        final records = _recordsForDay(day);
        final total = records.fold<int>(
          0,
          (sum, record) => sum + record.actualTotalSeconds,
        );
        final allCompleted = records.every((record) => record.completed);
        final dayKey = '${day.year}-${day.month}-${day.day}';
        final isToday = DateUtils.isSameDay(day, DateTime.now());
        return Padding(
          padding: const EdgeInsets.all(3),
          child: Material(
            color: records.isEmpty
                ? Theme.of(context).colorScheme.surfaceContainerLow
                : Theme.of(
                    context,
                  ).colorScheme.primaryContainer.withValues(alpha: 0.42),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: isToday
                    ? Theme.of(context).colorScheme.primary
                    : Colors.transparent,
                width: 1.5,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: records.isEmpty
                  ? null
                  : () => _showDayRecords(context, day, records),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${day.day}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (records.length > 1) ...<Widget>[
                          const SizedBox(width: 2),
                          Semantics(
                            label: '${records.length}회',
                            child: Container(
                              key: ValueKey('calendar_count_$dayKey'),
                              width: 16,
                              height: 16,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Colors.black38,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${records.length}',
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                  height: 1,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (records.isNotEmpty) ...<Widget>[
                      const Spacer(),
                      Row(
                        children: <Widget>[
                          Semantics(
                            label: allCompleted ? '모두 완료' : '중단 기록 포함',
                            child: Container(
                              key: ValueKey('calendar_status_$dayKey'),
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: allCompleted
                                    ? const Color(0xFF66E3A4)
                                    : const Color(0xFFFFB74D),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              durationLabel(total),
                              key: ValueKey('calendar_duration_$dayKey'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton(
                  tooltip: '이전 달',
                  onPressed: () => setState(
                    () => _visibleMonth = DateTime(
                      _visibleMonth.year,
                      _visibleMonth.month - 1,
                    ),
                  ),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    '${_visibleMonth.year}년 ${_visibleMonth.month}월',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: '다음 달',
                  onPressed: () => setState(
                    () => _visibleMonth = DateTime(
                      _visibleMonth.year,
                      _visibleMonth.month + 1,
                    ),
                  ),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              children: <Widget>[
                _CalendarStatusLegend(color: Color(0xFF66E3A4), label: '완료'),
                _CalendarStatusLegend(color: Color(0xFFFFB74D), label: '중단 포함'),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) => Column(
                children: <Widget>[
                  Row(
                    children: weekLabels.map((label) {
                      return Expanded(
                        child: Center(
                          child: Text(
                            label,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  GridView.count(
                    crossAxisCount: 7,
                    childAspectRatio: constraints.maxWidth >= 700 ? 1.25 : 0.62,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: dayCells,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = store.records.length;
    final total = store.records.fold<int>(
      0,
      (sum, record) => sum + record.actualTotalSeconds,
    );
    final work = store.records.fold<int>(
      0,
      (sum, record) => sum + record.actualWorkSeconds,
    );
    return PageFrame(
      title: '운동 기록',
      subtitle: '운동 횟수와 실제 운동 시간을 확인합니다.',
      child: Column(
        children: <Widget>[
          LayoutBuilder(
            builder: (context, constraints) {
              final stats = <Widget>[
                _StatCard(value: '$count', label: '횟수'),
                _StatCard(value: durationLabel(total), label: '누적 시간'),
                _StatCard(value: durationLabel(work), label: '운동 시간'),
              ];
              return GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: constraints.maxWidth >= 850 ? 2.1 : 1.05,
                children: stats,
              );
            },
          ),
          const SizedBox(height: 16),
          if (store.records.isEmpty)
            const _EmptyState(text: '타이머를 실행하면 기록이 자동 저장됩니다.')
          else
            _calendar(context),
        ],
      ),
    );
  }
}

class _CalendarStatusLegend extends StatelessWidget {
  const _CalendarStatusLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.store});

  final AppStore store;

  Future<void> _editActivityType(
    BuildContext context, {
    ActivityTypeDefinition? initial,
  }) async {
    final nameController = TextEditingController(text: initial?.name ?? '');
    var kind = initial?.kind ?? ActivityKind.work;
    var colorValue = initial?.colorValue ?? activityColorValues.first;
    final saved = await showDialog<ActivityTypeDefinition>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(initial == null ? '활동 유형 추가' : '활동 유형 수정'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: '유형명'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<ActivityKind>(
                  initialValue: kind,
                  decoration: const InputDecoration(labelText: '시간 집계 분류'),
                  items: const <DropdownMenuItem<ActivityKind>>[
                    DropdownMenuItem(
                      value: ActivityKind.work,
                      child: Text('운동 시간으로 집계'),
                    ),
                    DropdownMenuItem(
                      value: ActivityKind.rest,
                      child: Text('휴식 시간으로 집계'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => kind = value);
                  },
                ),
                const SizedBox(height: 16),
                const Text('유형 색상'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: activityColorValues.map((value) {
                    final color = Color(value);
                    return InkWell(
                      onTap: () => setDialogState(() => colorValue = value),
                      borderRadius: BorderRadius.circular(99),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colorValue == value
                                ? Colors.white
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: colorValue == value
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
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(
                  dialogContext,
                  ActivityTypeDefinition(
                    id: initial?.id ?? newId('type'),
                    name: name,
                    kind: kind,
                    colorValue: colorValue,
                  ),
                );
              },
              child: const Text('저장'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    if (saved == null || !context.mounted) return;
    final next = [...store.settings.activityTypes];
    final index = next.indexWhere((type) => type.id == saved.id);
    if (index < 0) {
      next.add(saved);
    } else {
      next[index] = saved;
    }
    await store.updateActivityTypes(next);
  }

  Future<void> _deleteActivityType(
    BuildContext context,
    ActivityTypeDefinition type,
  ) async {
    if (store.settings.activityTypes.length <= 1) {
      showSnack(context, '활동 유형은 하나 이상 필요합니다.');
      return;
    }
    if (store.isActivityTypeInUse(type.id)) {
      showSnack(context, '루틴 또는 블록에서 사용 중인 유형은 삭제할 수 없습니다.');
      return;
    }
    final yes = await confirmDialog(
      context,
      title: '활동 유형 삭제',
      message: '"${type.name}"을(를) 삭제할까요?',
    );
    if (!yes) return;
    await store.updateActivityTypes(
      store.settings.activityTypes.where((item) => item.id != type.id).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = store.settings;
    return PageFrame(
      title: '설정',
      subtitle: '음량, 화면 유지와 데이터 백업을 관리합니다.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cards = <Widget>[
            _SectionCard(
              title: '볼륨',
              child: Column(
                children: <Widget>[
                  _SliderSetting(
                    label: '알림·메트로놈 음량',
                    value: settings.soundVolume,
                    onChanged: (value) => store.updateSettings(
                      settings.copyWith(soundVolume: value),
                    ),
                  ),
                  _SliderSetting(
                    label: '음성 음량',
                    value: settings.voiceVolume,
                    onChanged: (value) => store.updateSettings(
                      settings.copyWith(voiceVolume: value),
                    ),
                  ),
                ],
              ),
            ),
            _SectionCard(
              title: '활동 유형',
              action: IconButton(
                tooltip: '활동 유형 추가',
                onPressed: () => _editActivityType(context),
                icon: const Icon(Icons.add_circle_outline),
              ),
              child: Column(
                children: settings.activityTypes.map((type) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Color(type.colorValue),
                    ),
                    title: Text(type.name),
                    subtitle: Text(
                      type.kind == ActivityKind.work
                          ? '운동 시간으로 집계'
                          : '휴식 시간으로 집계',
                    ),
                    trailing: Wrap(
                      children: <Widget>[
                        IconButton(
                          tooltip: '수정',
                          onPressed: () =>
                              _editActivityType(context, initial: type),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: '삭제',
                          onPressed: () => _deleteActivityType(context, type),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            _SectionCard(
              title: '실행 환경',
              child: Column(
                children: <Widget>[
                  DropdownButtonFormField<int>(
                    initialValue:
                        <int>[
                          5,
                          10,
                          15,
                          20,
                          30,
                          60,
                        ].contains(settings.adjustmentSeconds)
                        ? settings.adjustmentSeconds
                        : 10,
                    decoration: const InputDecoration(
                      labelText: '진행 중 시간 증감 단위',
                    ),
                    items: const <int>[5, 10, 15, 20, 30, 60]
                        .map(
                          (seconds) => DropdownMenuItem<int>(
                            value: seconds,
                            child: Text('$seconds초'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        store.updateSettings(
                          settings.copyWith(adjustmentSeconds: value),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('화면 꺼짐 방지'),
                    subtitle: const Text('타이머 실행 중 화면을 유지합니다.'),
                    value: settings.wakeLock,
                    onChanged: (value) => store.updateSettings(
                      settings.copyWith(wakeLock: value),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('진동 사용'),
                    subtitle: const Text('지원 기기에서 활동 전환 시 진동합니다.'),
                    value: settings.vibrate,
                    onChanged: (value) =>
                        store.updateSettings(settings.copyWith(vibrate: value)),
                  ),
                ],
              ),
            ),
            _SectionCard(
              title: '데이터 관리',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('루틴, 블록, 기록과 설정을 JSON으로 복사하거나 붙여 넣어 복원합니다.'),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      FilledButton.tonalIcon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: store.exportJson()),
                          );
                          if (context.mounted) {
                            showSnack(context, '전체 데이터를 클립보드에 복사했습니다.');
                          }
                        },
                        icon: const Icon(Icons.copy_all_outlined),
                        label: const Text('백업 복사'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => showImportDialog(context, store),
                        icon: const Icon(Icons.content_paste_outlined),
                        label: const Text('백업 붙여넣기'),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final yes = await confirmDialog(
                            context,
                            title: '샘플 초기화',
                            message: '모든 데이터를 삭제하고 샘플 상태로 초기화하시겠습니까?',
                          );
                          if (yes) await store.resetSamples();
                        },
                        icon: const Icon(Icons.restart_alt),
                        label: const Text('샘플로 초기화'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: store.records.isEmpty
                        ? null
                        : () async {
                            final yes = await confirmDialog(
                              context,
                              title: '기록 초기화',
                              message: '모든 운동 기록을 삭제하시겠습니까?',
                            );
                            if (yes) await store.clearRecords();
                          },
                    icon: const Icon(Icons.delete_sweep_outlined),
                    label: const Text('기록 초기화'),
                  ),
                ],
              ),
            ),
            const _SectionCard(
              title: '개발 연계 정보',
              child: Text(
                '저장 구조: routines / blocks / records / settings\n'
                '루틴 활동: kind, name, seconds, note, metronomeEnabled, bpm, beats\n'
                '반복 구간: startIndex, endIndex, count\n'
                '기록: 루틴 스냅샷과 실제 경과 시간 저장\n'
                '현재 데이터 스키마: v1',
              ),
            ),
          ];
          if (constraints.maxWidth >= 900) {
            return GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.25,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: cards,
            );
          }
          return Column(
            children: cards
                .expand((item) => <Widget>[item, const SizedBox(height: 14)])
                .toList(),
          );
        },
      ),
    );
  }
}

class TimerPage extends StatefulWidget {
  const TimerPage({super.key, required this.store, required this.routine});

  final AppStore store;
  final WorkoutRoutine routine;

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  late final WorkoutTimerEngine engine;
  bool _completionSaved = false;
  bool _allowPop = false;

  @override
  void initState() {
    super.initState();
    engine = WorkoutTimerEngine(
      cues: CueService(),
      runtime: PlatformWorkoutRuntimeController(),
    );
    engine.prepare(widget.routine, widget.store.settings);
    engine.addListener(_handleEngineChange);
  }

  Future<void> _handleEngineChange() async {
    if (engine.finished && !_completionSaved) {
      _completionSaved = true;
      final record = await engine.stopAndCreateRecord(completed: true);
      if (record != null) await widget.store.addRecord(record);
    }
    if (mounted) setState(() {});
  }

  Future<bool> _requestExit() async {
    if (!engine.started || engine.finished) return true;
    return confirmDialog(
      context,
      title: '타이머 종료',
      message: '타이머를 종료하면 현재 진행 기록은 저장되지 않습니다. 나가시겠습니까?',
    );
  }

  Future<void> _stop() async {
    if (!engine.started) {
      Navigator.pop(context);
      return;
    }
    final shouldStop = await confirmDialog(
      context,
      title: '운동 중단',
      message: '현재 운동을 중단할까요?',
    );
    if (!shouldStop) return;
    await engine.pause();
    if (!mounted) return;
    final shouldSave = await confirmDialog(
      context,
      title: '중단 기록 저장',
      message: '지금까지의 실제 운동 시간을 기록으로 저장할까요?',
    );
    final record = await engine.stopAndCreateRecord(completed: false);
    if (shouldSave && record != null) await widget.store.addRecord(record);
    if (mounted) {
      setState(() => _allowPop = true);
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    engine.removeListener(_handleEngineChange);
    engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final step = engine.current;
    final activityColor = Color(step?.activityColorValue ?? 0xFF66E3A4);
    final vividActivityColor = _vividTimerColor(activityColor);
    final adjustment = widget.store.settings.adjustmentSeconds;
    final timerBackground = Color.alphaBlend(
      vividActivityColor.withValues(alpha: 0.7),
      const Color(0xFF0F1116),
    );
    return PopScope<void>(
      canPop: _allowPop || !engine.started || engine.finished,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldExit = await _requestExit();
        if (!context.mounted || !shouldExit) return;
        setState(() => _allowPop = true);
        Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: timerBackground,
        appBar: AppBar(
          backgroundColor: timerBackground,
          surfaceTintColor: Colors.transparent,
          title: Text(widget.routine.name),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () async {
              final shouldExit = await _requestExit();
              if (!context.mounted || !shouldExit) return;
              setState(() => _allowPop = true);
              Navigator.pop(context);
            },
          ),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, viewport) {
              final compactHeight = viewport.maxHeight < 760;
              final verticalPadding = compactHeight ? 8.0 : 12.0;
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  verticalPadding,
                  16,
                  verticalPadding,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 880),
                    child: SizedBox(
                      height: viewport.maxHeight - (verticalPadding * 2),
                      child: Card(
                        color: Color.alphaBlend(
                          vividActivityColor.withValues(alpha: 0.34),
                          const Color(0xFF1B1F27),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(compactHeight ? 12 : 20),
                          child: LayoutBuilder(
                            builder: (context, panel) => FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.center,
                              child: SizedBox(
                                width: panel.maxWidth,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    _ActivityProgress(engine: engine),
                                    SizedBox(height: compactHeight ? 14 : 28),
                                    Text(
                                      engine.finished
                                          ? '완료'
                                          : (step?.typeName ?? '준비'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            letterSpacing: 2,
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                          ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      engine.finished
                                          ? '완료'
                                          : (step?.name ?? '준비'),
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .displaySmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w500,
                                          ),
                                    ),
                                    const SizedBox(height: 20),
                                    FittedBox(
                                      child: Text(
                                        clockLabel(engine.remaining.ceil()),
                                        style: const TextStyle(
                                          fontSize: 124,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -8,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.surfaceContainerLow,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Text(
                                        engine.finished
                                            ? '수고했습니다. 운동 기록이 저장되었습니다.'
                                            : (step?.note.isEmpty ?? true
                                                  ? '등록된 메모가 없습니다.'
                                                  : step!.note),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      engine.finished
                                          ? '운동 완료'
                                          : engine.next == null
                                          ? '마지막 활동'
                                          : '다음: ${engine.next!.name} · ${durationLabel(engine.next!.seconds)}',
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    if (step?.metronomeEnabled ?? false)
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: <Widget>[
                                          Text(
                                            '${step!.bpm} BPM · ${step.beats}박',
                                          ),
                                          const SizedBox(width: 12),
                                          for (
                                            var index = 0;
                                            index < step.beats;
                                            index += 1
                                          )
                                            AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 80,
                                              ),
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 3,
                                                  ),
                                              width: engine.beatIndex == index
                                                  ? 13
                                                  : 9,
                                              height: engine.beatIndex == index
                                                  ? 13
                                                  : 9,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: engine.beatIndex == index
                                                    ? Theme.of(
                                                        context,
                                                      ).colorScheme.tertiary
                                                    : Colors.white24,
                                              ),
                                            ),
                                        ],
                                      )
                                    else
                                      const Text(
                                        '메트로놈 꺼짐',
                                        style: TextStyle(color: Colors.white54),
                                      ),
                                    SizedBox(height: compactHeight ? 14 : 28),
                                    Row(
                                      key: const ValueKey(
                                        'timer_primary_controls',
                                      ),
                                      children: <Widget>[
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 4,
                                                    vertical: 14,
                                                  ),
                                            ),
                                            onPressed: engine.canGoPrevious
                                                ? engine.previous
                                                : null,
                                            icon: const Icon(
                                              Icons.skip_previous,
                                              size: 20,
                                            ),
                                            label: const FittedBox(
                                              child: Text('이전 활동'),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: FilledButton.icon(
                                            style: FilledButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 4,
                                                    vertical: 14,
                                                  ),
                                            ),
                                            onPressed: engine.finished
                                                ? null
                                                : engine.toggle,
                                            icon: Icon(
                                              engine.running
                                                  ? Icons.pause
                                                  : Icons.play_arrow,
                                              size: 20,
                                            ),
                                            label: FittedBox(
                                              child: Text(
                                                engine.running
                                                    ? '일시정지'
                                                    : (engine.started
                                                          ? '계속'
                                                          : '시작'),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 4,
                                                    vertical: 14,
                                                  ),
                                            ),
                                            onPressed: engine.finished
                                                ? null
                                                : engine.skip,
                                            icon: const Icon(
                                              Icons.skip_next,
                                              size: 20,
                                            ),
                                            label: const FittedBox(
                                              child: Text('건너뛰기'),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      key: const ValueKey(
                                        'timer_adjustment_controls',
                                      ),
                                      children: <Widget>[
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 2,
                                                    vertical: 12,
                                                  ),
                                            ),
                                            onPressed: engine.finished
                                                ? null
                                                : () => engine.adjustRemaining(
                                                    -adjustment,
                                                  ),
                                            icon: const Icon(
                                              Icons.remove,
                                              size: 19,
                                            ),
                                            label: FittedBox(
                                              child: Text('$adjustment초'),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 2,
                                                    vertical: 12,
                                                  ),
                                            ),
                                            onPressed: engine.finished
                                                ? null
                                                : () => engine.adjustRemaining(
                                                    adjustment,
                                                  ),
                                            icon: const Icon(
                                              Icons.add,
                                              size: 19,
                                            ),
                                            label: FittedBox(
                                              child: Text('$adjustment초'),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: TextButton.icon(
                                            style: TextButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 2,
                                                    vertical: 12,
                                                  ),
                                            ),
                                            onPressed: engine.finished
                                                ? () => Navigator.pop(context)
                                                : _stop,
                                            icon: Icon(
                                              engine.finished
                                                  ? Icons.check
                                                  : Icons.stop_circle_outlined,
                                              size: 19,
                                            ),
                                            label: FittedBox(
                                              child: Text(
                                                engine.finished
                                                    ? '기록 보기'
                                                    : '중단',
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${(engine.index + 1).clamp(1, engine.steps.length)}/${engine.steps.length} 단계 · 전체 ${durationLabel(engine.plannedTotalSeconds)}',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ?action,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _ActivityProgress extends StatelessWidget {
  const _ActivityProgress({required this.engine});

  final WorkoutTimerEngine engine;

  List<_ProgressGroup> get _groups {
    final result = <_ProgressGroup>[];
    var index = 0;
    while (index < engine.steps.length) {
      final repeatId = engine.steps[index].repeatId;
      if (repeatId == null) {
        result.add(_ProgressGroup(indexes: <int>[index]));
        index += 1;
        continue;
      }
      final repeatRound = engine.steps[index].repeatRound;
      final indexes = <int>[];
      while (index < engine.steps.length &&
          engine.steps[index].repeatId == repeatId &&
          engine.steps[index].repeatRound == repeatRound) {
        indexes.add(index);
        index += 1;
      }
      result.add(
        _ProgressGroup(
          indexes: indexes,
          repeatId: repeatId,
          repeatRound: repeatRound,
          repeatCount: engine.steps[indexes.first].repeatCount,
        ),
      );
    }
    return result;
  }

  double _fillFor(int index) {
    if (index < engine.index) return 1;
    if (index == engine.index) return engine.currentStepProgress;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    if (engine.steps.isEmpty) return const SizedBox(height: 38);
    return Column(
      children: <Widget>[
        Row(
          key: const ValueKey('timer_overall_time'),
          children: <Widget>[
            Text(
              '진행 ${clockLabel(engine.timelineElapsedSeconds)}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Colors.white70,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              '전체 ${clockLabel(engine.timelineTotalSeconds)}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Colors.white70,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: <Widget>[
            const Text('전체 진행', style: TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            Text('${(engine.progress * 100).round()}%'),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          key: const ValueKey('timer_activity_progress'),
          height: 32,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _groups.map((group) {
              final isRepeat = group.repeatId != null;
              return Expanded(
                flex: group.indexes.fold<int>(
                  0,
                  (sum, index) =>
                      sum + engine.steps[index].seconds.clamp(1, 86400),
                ),
                child: Container(
                  key: isRepeat
                      ? ValueKey(
                          'timer_repeat_group_${group.repeatId}_${group.repeatRound}',
                        )
                      : null,
                  margin: EdgeInsets.symmetric(horizontal: isRepeat ? 1.5 : 2),
                  padding: EdgeInsets.all(isRepeat ? 2 : 1),
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    border: Border.all(
                      color: isRepeat ? Colors.white : Colors.white24,
                      width: isRepeat ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(isRepeat ? 7 : 5),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: group.indexes.map((index) {
                          final step = engine.steps[index];
                          final color = Color(step.activityColorValue);
                          final hasPreviousSegment =
                              index > group.indexes.first;
                          final separatorWidth = hasPreviousSegment ? 1.0 : 0.0;
                          return Expanded(
                            flex: step.seconds.clamp(1, 86400),
                            child: Container(
                              key: ValueKey('timer_progress_segment_$index'),
                              color: Colors.black87,
                              padding: EdgeInsets.only(left: separatorWidth),
                              child: ColoredBox(
                                color: color.withValues(alpha: 0.24),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: _fillFor(index),
                                  child: ColoredBox(color: color),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      if (isRepeat)
                        IgnorePointer(
                          child: Align(
                            alignment: Alignment.center,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.62),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '↻ ${group.repeatRound}/${group.repeatCount}',
                                maxLines: 1,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  height: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _ProgressGroup {
  const _ProgressGroup({
    required this.indexes,
    this.repeatId,
    this.repeatRound,
    this.repeatCount,
  });

  final List<int> indexes;
  final String? repeatId;
  final int? repeatRound;
  final int? repeatCount;
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: RudiColors.glassSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RudiColors.glassEdge),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: RudiColors.luminousFill,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: RudiColors.glassEdge),
      ),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: RudiColors.frostGlow),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderSetting extends StatelessWidget {
  const _SliderSetting({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('$label ${(_safeDouble(value) * 100).round()}%'),
        Slider(value: _safeDouble(value), onChanged: onChanged),
      ],
    );
  }
}

double _safeDouble(double value) => value.clamp(0.0, 1.0).toDouble();

Color _vividTimerColor(Color color) {
  final hsl = HSLColor.fromColor(color);
  if (hsl.saturation < 0.12) return color;
  return hsl
      .withSaturation(hsl.saturation < 0.82 ? 0.82 : hsl.saturation)
      .withLightness(hsl.lightness.clamp(0.46, 0.58).toDouble())
      .toColor();
}

String durationLabel(int seconds) {
  if (seconds < 60) return '$seconds초';
  final minutes = seconds ~/ 60;
  final remain = seconds % 60;
  return remain == 0 ? '$minutes분' : '$minutes분 $remain초';
}

String clockLabel(int seconds) {
  final safe = seconds < 0 ? 0 : seconds;
  final minutes = safe ~/ 60;
  final remain = safe % 60;
  return '${minutes.toString().padLeft(2, '0')}:${remain.toString().padLeft(2, '0')}';
}

String dateTimeLabel(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${date.year}.${two(date.month)}.${two(date.day)} ${two(date.hour)}:${two(date.minute)}';
}

String phaseLabel(TimerPhase? phase) {
  switch (phase) {
    case TimerPhase.prep:
      return 'READY';
    case TimerPhase.work:
      return 'WORK';
    case TimerPhase.rest:
      return 'REST';
    case TimerPhase.cooldown:
      return 'COOL DOWN';
    case null:
      return 'READY';
  }
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('확인'),
            ),
          ],
        ),
      ) ??
      false;
}

Future<void> showImportDialog(BuildContext context, AppStore store) async {
  final controller = TextEditingController();
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('백업 데이터 붙여넣기'),
      content: SizedBox(
        width: 650,
        child: TextField(
          controller: controller,
          minLines: 10,
          maxLines: 18,
          decoration: const InputDecoration(hintText: 'JSON 백업 데이터를 붙여 넣으세요.'),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: () async {
            try {
              await store.importJson(controller.text);
              if (context.mounted) Navigator.pop(context);
            } on FormatException {
              if (context.mounted) showSnack(context, '올바른 RUDI 백업 데이터가 아닙니다.');
            }
          },
          child: const Text('가져오기'),
        ),
      ],
    ),
  );
  controller.dispose();
}

Future<void> showRecordDialog(
  BuildContext context,
  AppStore store,
  WorkoutRecord record,
) async {
  final memoController = TextEditingController(text: record.dayMemo);
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(record.routineName),
      content: SizedBox(
        width: 650,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _Tag(text: record.completed ? '완료' : '중단'),
                  _Tag(text: '전체 ${durationLabel(record.actualTotalSeconds)}'),
                  _Tag(text: '운동 ${durationLabel(record.actualWorkSeconds)}'),
                  _Tag(text: '휴식 ${durationLabel(record.actualRestSeconds)}'),
                ],
              ),
              const SizedBox(height: 14),
              Text(dateTimeLabel(record.startedAt)),
              const SizedBox(height: 14),
              TextField(
                controller: memoController,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(labelText: '일자 메모'),
              ),
              if (record.snapshot != null) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  '운동 구성',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                for (final item in record.snapshot!.expandedItems)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      item.kind == ActivityKind.work
                          ? Icons.fitness_center
                          : Icons.self_improvement,
                    ),
                    title: Text(item.name),
                    trailing: Text(durationLabel(item.seconds)),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () async {
            await store.deleteRecord(record.id);
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('삭제'),
        ),
        if (record.snapshot != null)
          TextButton(
            onPressed: () async {
              await store.upsertRoutine(
                record.snapshot!.duplicate(suffix: ' 재추가'),
              );
              if (context.mounted) showSnack(context, '기록의 구성을 새 루틴으로 추가했습니다.');
            },
            child: const Text('루틴 재추가'),
          ),
        FilledButton(
          onPressed: () async {
            await store.updateRecord(
              record.copyWith(dayMemo: memoController.text.trim()),
            );
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('메모 저장'),
        ),
      ],
    ),
  );
  memoController.dispose();
}
