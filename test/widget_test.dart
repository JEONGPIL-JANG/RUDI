import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rudi/app.dart';
import 'package:rudi/app_store.dart';
import 'package:rudi/design_system.dart';
import 'package:rudi/models.dart';
import 'package:rudi/runtime_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StartupRuntimeController extends NoopWorkoutRuntimeController {
  int permissionRequests = 0;

  @override
  Future<void> requestNotificationPermission() async {
    permissionRequests += 1;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('RUDI application shell renders sample dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(RudiApp(store: AppStore()));
    await tester.pump();

    expect(find.text('운동 흐름을 끊지 않는 타이머'), findsNothing);
    expect(find.text('전신 인터벌 기본'), findsWidgets);
    expect(find.byType(RudiBackdrop), findsOneWidget);
    final theme = Theme.of(tester.element(find.text('RUDI').first));
    expect(theme.colorScheme.surface, RudiColors.midnightCanvas);
    expect(theme.cardTheme.color, RudiColors.glassSurface);
  });

  testWidgets('notification permission is requested once when app opens', (
    tester,
  ) async {
    final runtime = _StartupRuntimeController();

    await tester.pumpWidget(
      RudiApp(store: AppStore(), notificationPermissionController: runtime),
    );
    await tester.pump();

    expect(runtime.permissionRequests, 1);
  });

  testWidgets('phone timer renders type label and all runtime controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = AppStore();

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: TimerPage(store: store, routine: store.routines.first),
      ),
    );
    await tester.pump();

    expect(find.text('준비'), findsWidgets);
    expect(find.text('이전 활동'), findsOneWidget);
    expect(find.text('건너뛰기'), findsOneWidget);
    expect(find.text('10초'), findsNWidgets(2));
    expect(
      find.byKey(const ValueKey('timer_activity_progress')),
      findsOneWidget,
    );
    expect(find.text('진행 00:00'), findsOneWidget);
    expect(find.text('전체 05:10'), findsOneWidget);
    expect(
      tester
          .getSize(find.byKey(const ValueKey('timer_progress_segment_0')))
          .height,
      greaterThan(0),
    );
    final adjacentSegment = tester.widget<Container>(
      find.byKey(const ValueKey('timer_progress_segment_2')),
    );
    expect((adjacentSegment.padding! as EdgeInsets).left, 1);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'timer_repeat_group_',
            ),
      ),
      findsNWidgets(3),
    );
    expect(find.text('↻ 1/3'), findsOneWidget);
    expect(find.text('↻ 2/3'), findsOneWidget);
    expect(find.text('↻ 3/3'), findsOneWidget);
    final previousCenter = tester.getCenter(find.text('이전 활동'));
    final startCenter = tester.getCenter(find.text('시작'));
    final skipCenter = tester.getCenter(find.text('건너뛰기'));
    expect(previousCenter.dx, lessThan(startCenter.dx));
    expect(startCenter.dx, lessThan(skipCenter.dx));
    expect((previousCenter.dy - startCenter.dy).abs(), lessThan(1));
    expect((startCenter.dy - skipCenter.dy).abs(), lessThan(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('global settings expose volume without alert combinations', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(body: SettingsPage(store: AppStore())),
      ),
    );
    await tester.pump();

    expect(find.text('볼륨'), findsOneWidget);
    expect(find.text('알림·메트로놈 음량 65%'), findsOneWidget);
    expect(find.text('음성 음량 85%'), findsOneWidget);
    expect(find.text('기본 알림 조합'), findsNothing);
    expect(find.text('3초 전 알림'), findsNothing);
    expect(find.text('활동 전환음'), findsNothing);
    expect(find.text('활동명 음성 안내'), findsNothing);
    expect(find.text('알림 미리듣기'), findsNothing);
    expect(find.text('음성 미리듣기'), findsNothing);
    expect(find.text('기록 초기화'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('records use a calendar summary and open daily details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final store = AppStore();
    final routine = store.routines.first;
    final startedAt = DateTime.now();
    await store.addRecord(
      WorkoutRecord(
        id: 'record',
        routineId: routine.id,
        routineName: routine.name,
        status: 'completed',
        startedAt: startedAt,
        endedAt: startedAt.add(const Duration(minutes: 5)),
        actualTotalSeconds: 300,
        actualWorkSeconds: 240,
        actualRestSeconds: 60,
        snapshot: routine,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(body: RecordsPage(store: store)),
      ),
    );
    await tester.pumpAndSettle();

    final calendarDayKey =
        '${startedAt.year}-${startedAt.month}-${startedAt.day}';
    expect(find.text('${startedAt.year}년 ${startedAt.month}월'), findsOneWidget);
    expect(find.text('횟수'), findsOneWidget);
    expect(find.text('누적 시간'), findsOneWidget);
    expect(find.text('운동 시간'), findsOneWidget);
    expect(find.text('누적 휴식 시간'), findsNothing);
    expect(find.text('기록 초기화'), findsNothing);
    expect(find.text('1회'), findsNothing);
    expect(
      find.byKey(ValueKey('calendar_duration_$calendarDayKey')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey('calendar_status_$calendarDayKey')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey('calendar_count_$calendarDayKey')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);

    await store.addRecord(
      WorkoutRecord(
        id: 'record-interrupted',
        routineId: routine.id,
        routineName: routine.name,
        status: 'interrupted',
        startedAt: startedAt.add(const Duration(hours: 1)),
        endedAt: startedAt.add(const Duration(hours: 1, minutes: 2)),
        actualTotalSeconds: 120,
        actualWorkSeconds: 90,
        actualRestSeconds: 30,
        snapshot: routine,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(body: RecordsPage(store: store)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2'), findsWidgets);
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(ValueKey('calendar_count_$calendarDayKey')),
      findsOneWidget,
    );
    final statusDot = tester.widget<Container>(
      find.byKey(ValueKey('calendar_status_$calendarDayKey')),
    );
    expect(
      (statusDot.decoration! as BoxDecoration).color,
      const Color(0xFFFFB74D),
    );
    final dayFinder = find.text('${startedAt.day}');
    await tester.ensureVisible(dayFinder);
    await tester.pumpAndSettle();
    await tester.tap(dayFinder);
    await tester.pumpAndSettle();
    expect(
      find.text('${startedAt.year}년 ${startedAt.month}월 ${startedAt.day}일 기록'),
      findsOneWidget,
    );
    expect(find.text(routine.name), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
