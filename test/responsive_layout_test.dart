import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rudi/app.dart';
import 'package:rudi/app_store.dart';
import 'package:rudi/design_system.dart';
import 'package:rudi/editors.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpPhone(
    WidgetTester tester, {
    required Size logicalSize,
    required double textScale,
  }) async {
    tester.view.physicalSize = logicalSize;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(RudiApp(store: AppStore()));
    await tester.pump();
  }

  testWidgets('Galaxy S26 Ultra layout has no overflow at default display', (
    tester,
  ) async {
    await pumpPhone(tester, logicalSize: const Size(480, 1040), textScale: 1);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Galaxy S26 Ultra layout supports large One UI text', (
    tester,
  ) async {
    await pumpPhone(tester, logicalSize: const Size(411, 891), textScale: 1.3);

    expect(tester.takeException(), isNull);
    for (var index = 1; index < 5; index += 1) {
      await tester.tap(find.byType(NavigationDestination).at(index));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'tab index $index');
    }
  });

  testWidgets('Galaxy S26 Ultra timer supports large One UI text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = AppStore();

    await tester.pumpWidget(
      MaterialApp(
        theme: buildRudiTheme(),
        home: TimerPage(store: store, routine: store.routines.first),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsNothing);
  });

  testWidgets('Samsung display zoom keeps all timer controls reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = AppStore();

    await tester.pumpWidget(
      MaterialApp(
        theme: buildRudiTheme(),
        home: TimerPage(store: store, routine: store.routines.first),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('timer_primary_controls')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('timer_adjustment_controls')),
      findsOneWidget,
    );
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(find.text('10초'), findsNWidgets(2));
    final decreaseCenter = tester.getCenter(find.text('10초').first);
    final increaseCenter = tester.getCenter(find.text('10초').last);
    expect((decreaseCenter.dy - increaseCenter.dy).abs(), lessThan(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Galaxy S26 Ultra routine editor expands without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = AppStore();

    await tester.pumpWidget(
      MaterialApp(
        theme: buildRudiTheme(),
        home: RoutineEditorPage(store: store, initial: store.routines.first),
      ),
    );
    await tester.pump();
    await tester.ensureVisible(find.byType(ExpansionTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ExpansionTile).first);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
