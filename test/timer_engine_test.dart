import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rudi/cue_service.dart';
import 'package:rudi/models.dart';
import 'package:rudi/runtime_service.dart';
import 'package:rudi/timer_engine.dart';

class FakeCueController implements CueController {
  final wakeLockChanges = <bool>[];
  int metronomeCount = 0;
  final metronomeAccents = <bool>[];
  int transitionCount = 0;
  int finishCount = 0;
  int countdownCount = 0;

  @override
  Future<void> countdown(AppSettings settings) async {
    countdownCount += 1;
  }

  @override
  Future<void> dispose() async {}

  @override
  Future<void> finish(AppSettings settings) async {
    finishCount += 1;
  }

  @override
  Future<void> metronome(AppSettings settings, {required bool accent}) async {
    metronomeCount += 1;
    metronomeAccents.add(accent);
  }

  @override
  Future<void> setWakeLock(bool enabled) async {
    wakeLockChanges.add(enabled);
  }

  @override
  Future<void> speak(String text, AppSettings settings) async {}

  @override
  Future<void> stopSpeech() async {}

  @override
  Future<void> transition(AppSettings settings) async {
    transitionCount += 1;
  }
}

class BlockingSpeechCueController extends FakeCueController {
  final speechCompleter = Completer<void>();

  @override
  Future<void> speak(String text, AppSettings settings) {
    return speechCompleter.future;
  }
}

class FakeRuntimeController implements WorkoutRuntimeController {
  int permissionRequests = 0;
  int starts = 0;
  int updates = 0;
  int stops = 0;
  bool running = false;

  @override
  Future<void> requestNotificationPermission() async {
    permissionRequests += 1;
  }

  @override
  Future<void> start({required String title, required String subtitle}) async {
    starts += 1;
    running = true;
  }

  @override
  Future<void> update({required String title, required String subtitle}) async {
    if (running) updates += 1;
  }

  @override
  Future<void> stop() async {
    if (!running) return;
    stops += 1;
    running = false;
  }

  @override
  Future<void> dispose() => stop();
}

WorkoutRoutine testRoutine() {
  final now = DateTime(2026, 8, 5);
  return WorkoutRoutine(
    id: 'routine',
    name: '테스트 루틴',
    prepSeconds: 0,
    cooldownSeconds: 0,
    items: const <ActivityItem>[
      ActivityItem(
        id: 'work',
        kind: ActivityKind.work,
        name: '운동',
        seconds: 2,
        metronomeEnabled: true,
        bpm: 120,
      ),
      ActivityItem(id: 'rest', kind: ActivityKind.rest, name: '휴식', seconds: 3),
    ],
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  test(
    'metronome preview uses elapsed time and BPM times beats cadence',
    () async {
      var now = DateTime(2026, 8, 6, 10);
      final cues = FakeCueController();
      final preview = MetronomePreviewEngine(
        cues: cues,
        settings: const AppSettings(),
        bpm: 60,
        beats: 4,
        now: () => now,
        tickerInterval: null,
      );

      await preview.start();
      expect(cues.metronomeAccents, <bool>[true]);

      now = now.add(const Duration(milliseconds: 249));
      await preview.tickForTesting();
      expect(cues.metronomeCount, 1);

      now = now.add(const Duration(milliseconds: 1));
      await preview.tickForTesting();
      expect(cues.metronomeAccents, <bool>[true, false]);
      expect(preview.elapsed.inMilliseconds, 250);
      expect(preview.clicksPerMinute, 240);

      preview.configure(bpm: 0, beats: 8);
      expect(preview.bpm, 1);
      expect(preview.beats, 4);
      preview.dispose();
    },
  );

  test('expanded repeat steps retain group and round metadata', () {
    final now = DateTime(2026, 8, 5);
    final routine = WorkoutRoutine(
      id: 'repeat-routine',
      name: '반복 루틴',
      prepSeconds: 0,
      cooldownSeconds: 0,
      items: const <ActivityItem>[
        ActivityItem(
          id: 'work',
          kind: ActivityKind.work,
          name: '운동',
          seconds: 10,
        ),
        ActivityItem(
          id: 'rest',
          kind: ActivityKind.rest,
          name: '휴식',
          seconds: 5,
        ),
      ],
      repeats: const <RepeatRange>[
        RepeatRange(id: 'repeat-a', startIndex: 0, endIndex: 1, count: 3),
      ],
      createdAt: now,
      updatedAt: now,
    );
    final engine = WorkoutTimerEngine(cues: FakeCueController())
      ..prepare(routine, const AppSettings());

    expect(engine.steps, hasLength(6));
    expect(engine.steps.map((step) => step.repeatId), everyElement('repeat-a'));
    expect(engine.steps.map((step) => step.repeatRound), <int?>[
      1,
      1,
      2,
      2,
      3,
      3,
    ]);
    expect(engine.steps.map((step) => step.repeatCount), everyElement(3));
    engine.dispose();
  });

  test('BPM is multiplied by beats for metronome click cadence', () async {
    var now = DateTime(2026, 8, 5, 10);
    final cues = FakeCueController();
    final routine = WorkoutRoutine(
      id: 'metronome-routine',
      name: '메트로놈 루틴',
      prepSeconds: 0,
      cooldownSeconds: 0,
      items: const <ActivityItem>[
        ActivityItem(
          id: 'metronome-work',
          kind: ActivityKind.work,
          name: '운동',
          seconds: 2,
          metronomeEnabled: true,
          bpm: 60,
          beats: 4,
        ),
      ],
      createdAt: now,
      updatedAt: now,
    );
    final engine = WorkoutTimerEngine(
      cues: cues,
      now: () => now,
      tickerInterval: null,
    )..prepare(routine, const AppSettings());

    await engine.toggle();
    expect(cues.metronomeCount, 1, reason: '활동 시작 즉시 첫 박을 재생합니다.');
    expect(cues.metronomeAccents, <bool>[true]);

    now = now.add(const Duration(milliseconds: 249));
    await engine.tickForTesting();
    expect(cues.metronomeCount, 1);

    for (final milliseconds in <int>[1, 250, 250, 250]) {
      now = now.add(Duration(milliseconds: milliseconds));
      await engine.tickForTesting();
    }

    expect(cues.metronomeCount, 5);
    expect(cues.metronomeAccents, <bool>[true, false, false, false, true]);
    expect(engine.beatIndex, 0);
    engine.dispose();
  });

  test('elapsed wall time is distributed across activity boundaries', () async {
    var now = DateTime(2026, 8, 5, 10);
    final cues = FakeCueController();
    final engine = WorkoutTimerEngine(
      cues: cues,
      now: () => now,
      tickerInterval: null,
    )..prepare(testRoutine(), const AppSettings());

    await engine.toggle();
    now = now.add(const Duration(milliseconds: 2600));
    await engine.tickForTesting();

    expect(engine.current?.phase, TimerPhase.rest);
    expect(engine.remaining, closeTo(2.4, 0.001));
    expect(engine.timelineElapsedSeconds, 2);
    expect(engine.timelineTotalSeconds, 5);
    expect(cues.transitionCount, 1);
    expect(cues.metronomeCount, 2, reason: '시작 첫 박과 긴 틱의 최신 박만 재생해야 합니다.');
    expect(cues.metronomeAccents.first, isTrue, reason: '첫 박이 강조되어야 합니다.');

    final record = await engine.stopAndCreateRecord(completed: false);
    expect(record?.actualTotalSeconds, 3);
    expect(record?.actualWorkSeconds, 2);
    expect(record?.actualRestSeconds, 1);
    engine.dispose();
  });

  test('pause and resume restore wake lock', () async {
    var now = DateTime(2026, 8, 5, 10);
    final cues = FakeCueController();
    final engine = WorkoutTimerEngine(
      cues: cues,
      now: () => now,
      tickerInterval: null,
    )..prepare(testRoutine(), const AppSettings(wakeLock: true));

    await engine.toggle();
    await engine.pause();
    now = now.add(const Duration(seconds: 1));
    await engine.toggle();

    expect(cues.wakeLockChanges, <bool>[true, false, true]);
    engine.dispose();
  });

  test('foreground runtime follows workout start pause and resume', () async {
    var now = DateTime(2026, 8, 6, 10);
    final runtime = FakeRuntimeController();
    final engine = WorkoutTimerEngine(
      cues: FakeCueController(),
      runtime: runtime,
      now: () => now,
      tickerInterval: null,
    )..prepare(testRoutine(), const AppSettings());

    await engine.toggle();
    expect(runtime.permissionRequests, 1);
    expect(runtime.starts, 1);
    expect(runtime.running, isTrue);

    await engine.skip();
    expect(runtime.updates, 1);

    await engine.pause();
    expect(runtime.stops, 1);
    expect(runtime.running, isFalse);

    await engine.toggle();
    expect(runtime.permissionRequests, 1);
    expect(runtime.starts, 2);
    expect(runtime.running, isTrue);

    await engine.stopAndCreateRecord(completed: false);
    expect(runtime.stops, 2);
    engine.dispose();
  });

  test('speech playback never blocks countdown progress', () async {
    var now = DateTime(2026, 8, 5, 10);
    final cues = BlockingSpeechCueController();
    final engine = WorkoutTimerEngine(
      cues: cues,
      now: () => now,
      tickerInterval: null,
    )..prepare(testRoutine(), const AppSettings());

    await engine.toggle();
    now = now.add(const Duration(seconds: 1));
    await engine.tickForTesting();

    expect(engine.remaining, closeTo(1, 0.001));
    expect(engine.running, isTrue);
    cues.speechCompleter.complete();
    engine.dispose();
  });

  test(
    'countdown and transition sounds can be configured separately',
    () async {
      var now = DateTime(2026, 8, 5, 10);
      final cues = FakeCueController();
      final engine =
          WorkoutTimerEngine(cues: cues, now: () => now, tickerInterval: null)
            ..prepare(
              testRoutine(),
              const AppSettings(
                countdownEnabled: false,
                transitionSoundEnabled: true,
                activityVoiceEnabled: false,
              ),
            );

      await engine.toggle();
      now = now.add(const Duration(milliseconds: 2100));
      await engine.tickForTesting();

      expect(cues.countdownCount, 0);
      expect(cues.transitionCount, 1);
      engine.dispose();
    },
  );

  test(
    'previous activity and configured time adjustment update the step',
    () async {
      var now = DateTime(2026, 8, 5, 10);
      final cues = FakeCueController();
      final engine = WorkoutTimerEngine(
        cues: cues,
        now: () => now,
        tickerInterval: null,
      )..prepare(testRoutine(), const AppSettings(adjustmentSeconds: 15));

      await engine.toggle();
      await engine.skip();
      expect(engine.current?.name, '휴식');
      expect(engine.canGoPrevious, isTrue);

      await engine.previous();
      expect(engine.current?.name, '운동');
      engine.adjustRemaining(15);
      expect(engine.remaining, 17);
      expect(engine.timelineTotalSeconds, 20);
      engine.adjustRemaining(-15);
      expect(engine.remaining, 2);
      expect(engine.timelineTotalSeconds, 5);
      engine.dispose();
    },
  );

  test(
    'large elapsed interval completes once with planned actual totals',
    () async {
      var now = DateTime(2026, 8, 5, 10);
      final cues = FakeCueController();
      final engine = WorkoutTimerEngine(
        cues: cues,
        now: () => now,
        tickerInterval: null,
      )..prepare(testRoutine(), const AppSettings());

      await engine.toggle();
      now = now.add(const Duration(seconds: 6));
      await engine.tickForTesting();

      expect(engine.finished, isTrue);
      expect(cues.finishCount, 1);
      final record = await engine.stopAndCreateRecord(completed: true);
      expect(record?.actualTotalSeconds, 5);
      expect(record?.actualWorkSeconds, 2);
      expect(record?.actualRestSeconds, 3);
      engine.dispose();
    },
  );
}
