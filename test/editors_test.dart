import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rudi/editors.dart';
import 'package:rudi/models.dart';

void main() {
  testWidgets('activity card is compact until details are expanded', (
    tester,
  ) async {
    const item = ActivityItem(
      id: 'burpee',
      kind: ActivityKind.work,
      name: '버피',
      seconds: 30,
      note: '허리를 곧게 유지',
      metronomeEnabled: true,
      bpm: 90,
      beats: 4,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 400,
              child: ActivityEditorCard(
                index: 0,
                item: item,
                onChanged: (_) {},
                onDelete: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('운동'), findsOneWidget);
    expect(find.text('버피'), findsOneWidget);
    expect(find.text('30초'), findsOneWidget);
    expect(find.text('메모 표시만'), findsOneWidget);
    expect(find.text('메트로놈 켬'), findsOneWidget);
    expect(find.byKey(const ValueKey('burpee_note')), findsNothing);
    expect(find.byTooltip('삭제'), findsNothing);

    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('burpee_note')), findsOneWidget);
    expect(find.text('메모 음성으로 읽기'), findsOneWidget);
    expect(find.text('90 BPM × 4박 = 분당 360회'), findsOneWidget);
    expect(find.text('BPM당 박자'), findsOneWidget);
    expect(find.text('메트로놈 미리듣기'), findsOneWidget);
    expect(find.byKey(const ValueKey('burpee_bpm_input')), findsOneWidget);
    expect(find.byTooltip('삭제'), findsOneWidget);
  });

  testWidgets('BPM can be entered directly from 1', (tester) async {
    var changed = const ActivityItem(
      id: 'pace',
      kind: ActivityKind.work,
      name: '페이스',
      seconds: 30,
      metronomeEnabled: true,
      bpm: 60,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ActivityEditorCard(
              index: 0,
              item: changed,
              onChanged: (value) => changed = value,
              onDelete: () {},
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('pace_bpm_input')), '1');

    expect(changed.bpm, 1);
  });

  testWidgets('activity card shows inactive memo and metronome states', (
    tester,
  ) async {
    const item = ActivityItem(
      id: 'rest',
      kind: ActivityKind.rest,
      name: '휴식',
      seconds: 20,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityEditorCard(
            index: 1,
            item: item,
            onChanged: (_) {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('메모 없음'), findsOneWidget);
    expect(find.text('메트로놈 꺼짐'), findsOneWidget);
  });
}
