import 'dart:async';

import 'package:flutter/foundation.dart';

import 'cue_service.dart';
import 'models.dart';
import 'runtime_service.dart';

enum TimerPhase { prep, work, rest, cooldown }

class TimerStep {
  const TimerStep({
    required this.id,
    required this.phase,
    required this.name,
    required this.seconds,
    this.note = '',
    this.metronomeEnabled = false,
    this.bpm = 60,
    this.beats = 4,
    this.typeName = '운동',
    this.activityColorValue = 0xFF66E3A4,
    this.typeColorValue = 0xFF66E3A4,
    this.readMemo = false,
    this.repeatId,
    this.repeatRound,
    this.repeatCount,
  });

  final String id;
  final TimerPhase phase;
  final String name;
  final int seconds;
  final String note;
  final bool metronomeEnabled;
  final int bpm;
  final int beats;
  final String typeName;
  final int activityColorValue;
  final int typeColorValue;
  final bool readMemo;
  final String? repeatId;
  final int? repeatRound;
  final int? repeatCount;

  factory TimerStep.fromActivity(
    ActivityItem item,
    List<ActivityTypeDefinition> activityTypes,
    bool defaultReadMemo, {
    String? repeatId,
    int? repeatRound,
    int? repeatCount,
  }) {
    final type = activityTypes
        .where((candidate) => candidate.id == item.resolvedTypeId)
        .firstOrNull;
    return TimerStep(
      id: item.id,
      phase: item.kind == ActivityKind.work ? TimerPhase.work : TimerPhase.rest,
      name: item.name,
      seconds: item.seconds,
      note: item.note,
      metronomeEnabled: item.metronomeEnabled,
      bpm: item.bpm,
      beats: item.beats,
      typeName: type?.name ?? item.resolvedTypeName,
      activityColorValue: item.resolvedColorValue,
      typeColorValue:
          type?.colorValue ??
          (item.kind == ActivityKind.work ? 0xFF66E3A4 : 0xFF64B5F6),
      readMemo: item.readMemo ?? defaultReadMemo,
      repeatId: repeatId,
      repeatRound: repeatRound,
      repeatCount: repeatCount,
    );
  }
}

/// Runs the metronome preview against real elapsed time without starting a
/// workout or creating a record.
class MetronomePreviewEngine extends ChangeNotifier {
  MetronomePreviewEngine({
    required this.cues,
    required this.settings,
    int bpm = 60,
    int beats = 4,
    DateTime Function()? now,
    Duration? tickerInterval = const Duration(milliseconds: 50),
  }) : _bpm = bpm.clamp(1, 240).toInt(),
       _beats = beats.clamp(1, 4).toInt(),
       _now = now ?? DateTime.now,
       _tickerInterval = tickerInterval;

  final CueController cues;
  final AppSettings settings;
  final DateTime Function() _now;
  final Duration? _tickerInterval;

  Timer? _ticker;
  DateTime? _lastTick;
  int _bpm;
  int _beats;
  double _elapsedMilliseconds = 0;
  double _metronomeAccumulatorMs = 0;
  int _nextBeatIndex = 0;
  int _visibleBeatIndex = 0;
  bool _running = false;
  bool _tickInProgress = false;

  int get bpm => _bpm;
  int get beats => _beats;
  bool get running => _running;
  int get beatIndex => _visibleBeatIndex;
  Duration get elapsed =>
      Duration(microseconds: (_elapsedMilliseconds * 1000).round());
  int get clicksPerMinute => _bpm * _beats;

  void configure({int? bpm, int? beats}) {
    final nextBpm = (bpm ?? _bpm).clamp(1, 240).toInt();
    final nextBeats = (beats ?? _beats).clamp(1, 4).toInt();
    if (nextBpm == _bpm && nextBeats == _beats) return;
    _bpm = nextBpm;
    _beats = nextBeats;
    _metronomeAccumulatorMs = 0;
    _nextBeatIndex = 0;
    _visibleBeatIndex = 0;
    notifyListeners();
  }

  Future<void> start() async {
    if (_running) return;
    _running = true;
    _lastTick = _now();
    await cues.metronome(settings, accent: true);
    _visibleBeatIndex = 0;
    _nextBeatIndex = 1 % _beats;
    if (_tickerInterval != null) {
      _ticker = Timer.periodic(_tickerInterval, (_) => unawaited(_tick()));
    }
    notifyListeners();
  }

  void pause() {
    if (!_running) return;
    _running = false;
    _ticker?.cancel();
    _ticker = null;
    _lastTick = null;
    notifyListeners();
  }

  Future<void> toggle() => _running ? Future<void>.sync(pause) : start();

  void reset() {
    pause();
    _elapsedMilliseconds = 0;
    _metronomeAccumulatorMs = 0;
    _nextBeatIndex = 0;
    _visibleBeatIndex = 0;
    notifyListeners();
  }

  Future<void> _tick() async {
    if (_tickInProgress || !_running) return;
    _tickInProgress = true;
    try {
      final currentTime = _now();
      final previous = _lastTick ?? currentTime;
      _lastTick = currentTime;
      final measuredMs = currentTime.difference(previous).inMicroseconds / 1000;
      final elapsedMs = measuredMs < 0 ? 0.0 : measuredMs;
      _elapsedMilliseconds += elapsedMs;
      _metronomeAccumulatorMs += elapsedMs;

      final beatInterval = 60000 / clicksPerMinute;
      if (_metronomeAccumulatorMs >= beatInterval) {
        final crossedBeats = (_metronomeAccumulatorMs / beatInterval).floor();
        _metronomeAccumulatorMs %= beatInterval;
        final latestBeat = (_nextBeatIndex + crossedBeats - 1) % _beats;
        await cues.metronome(settings, accent: latestBeat == 0);
        _visibleBeatIndex = latestBeat;
        _nextBeatIndex = (_nextBeatIndex + crossedBeats) % _beats;
      }
      notifyListeners();
    } finally {
      _tickInProgress = false;
    }
  }

  @visibleForTesting
  Future<void> tickForTesting() => _tick();

  @override
  void dispose() {
    _ticker?.cancel();
    unawaited(cues.dispose());
    super.dispose();
  }
}

class WorkoutTimerEngine extends ChangeNotifier {
  WorkoutTimerEngine({
    required this.cues,
    WorkoutRuntimeController? runtime,
    DateTime Function()? now,
    Duration? tickerInterval = const Duration(milliseconds: 50),
  }) : runtime = runtime ?? const NoopWorkoutRuntimeController(),
       _now = now ?? DateTime.now,
       _tickerInterval = tickerInterval;

  final CueController cues;
  final WorkoutRuntimeController runtime;
  final DateTime Function() _now;
  final Duration? _tickerInterval;
  Timer? _ticker;
  DateTime? _lastTick;
  DateTime? _startedAt;
  WorkoutRoutine? _routine;
  AppSettings _settings = const AppSettings();
  List<TimerStep> _steps = const <TimerStep>[];
  int _index = 0;
  double _remaining = 0;
  double _currentTargetSeconds = 0;
  double _actualTotal = 0;
  double _actualWork = 0;
  double _actualRest = 0;
  double _metronomeAccumulatorMs = 0;
  int _beatIndex = 0;
  int _visibleBeatIndex = 0;
  int? _lastCountdownSecond;
  bool _running = false;
  bool _started = false;
  bool _finished = false;
  bool _recordCreated = false;
  bool _tickInProgress = false;
  int _announcementGeneration = 0;

  WorkoutRoutine? get routine => _routine;
  List<TimerStep> get steps => _steps;
  int get index => _index;
  double get remaining => _remaining;
  bool get running => _running;
  bool get started => _started;
  bool get finished => _finished;
  int get beatIndex => _visibleBeatIndex;
  TimerStep? get current =>
      _index >= 0 && _index < _steps.length ? _steps[_index] : null;
  TimerStep? get next => _index + 1 < _steps.length ? _steps[_index + 1] : null;
  bool get canGoPrevious => !_finished && _index > 0;

  int get plannedTotalSeconds =>
      _steps.fold<int>(0, (sum, step) => sum + step.seconds);

  double get _timelineElapsedSeconds {
    if (_steps.isEmpty) return 0;
    final before = _steps
        .take(_index)
        .fold<int>(0, (sum, step) => sum + step.seconds);
    final elapsedCurrent = current == null
        ? 0.0
        : _currentTargetSeconds - _remaining;
    return before + elapsedCurrent;
  }

  double get _timelineTotalSeconds {
    if (_steps.isEmpty) return 0;
    if (current == null) return plannedTotalSeconds.toDouble();
    return plannedTotalSeconds - current!.seconds + _currentTargetSeconds;
  }

  int get timelineElapsedSeconds =>
      _timelineElapsedSeconds.clamp(0.0, _timelineTotalSeconds).floor();

  int get timelineTotalSeconds => _timelineTotalSeconds.round();

  double get progress {
    if (_steps.isEmpty || plannedTotalSeconds == 0) return 0;
    return (_timelineElapsedSeconds / _timelineTotalSeconds)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  double get currentStepProgress {
    if (current == null || _currentTargetSeconds <= 0) return 0;
    return ((_currentTargetSeconds - _remaining) / _currentTargetSeconds)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  void prepare(WorkoutRoutine routine, AppSettings settings) {
    _ticker?.cancel();
    unawaited(runtime.stop());
    _routine = routine;
    _settings = settings;
    _steps = <TimerStep>[
      if (routine.prepSeconds > 0)
        TimerStep(
          id: newId('prep'),
          phase: TimerPhase.prep,
          name: '준비',
          seconds: routine.prepSeconds,
          note: routine.memo.isEmpty ? '운동을 준비하세요.' : routine.memo,
          typeName: '준비',
          activityColorValue: 0xFF8D99AE,
          typeColorValue: 0xFF8D99AE,
          readMemo: settings.readMemo,
        ),
      ..._buildActivitySteps(routine, settings),
      if (routine.cooldownSeconds > 0)
        TimerStep(
          id: newId('cooldown'),
          phase: TimerPhase.cooldown,
          name: '정리 운동',
          seconds: routine.cooldownSeconds,
          note: '호흡을 정리하고 가볍게 몸을 풀어주세요.',
          typeName: '정리',
          activityColorValue: 0xFF9C89B8,
          typeColorValue: 0xFF9C89B8,
          readMemo: settings.readMemo,
        ),
    ];
    _index = 0;
    _remaining = _steps.isEmpty ? 0 : _steps.first.seconds.toDouble();
    _currentTargetSeconds = _remaining;
    _actualTotal = 0;
    _actualWork = 0;
    _actualRest = 0;
    _metronomeAccumulatorMs = 0;
    _beatIndex = 0;
    _visibleBeatIndex = 0;
    _lastCountdownSecond = null;
    _running = false;
    _started = false;
    _finished = false;
    _recordCreated = false;
    _tickInProgress = false;
    _announcementGeneration += 1;
    _lastTick = null;
    _startedAt = null;
    notifyListeners();
  }

  List<TimerStep> _buildActivitySteps(
    WorkoutRoutine routine,
    AppSettings settings,
  ) {
    final repeatByStart = <int, RepeatRange>{
      for (final repeat in routine.repeats) repeat.startIndex: repeat,
    };
    final result = <TimerStep>[];
    var index = 0;
    while (index < routine.items.length) {
      final repeat = repeatByStart[index];
      if (repeat == null) {
        result.add(
          TimerStep.fromActivity(
            routine.items[index],
            settings.activityTypes,
            settings.readMemo,
          ),
        );
        index += 1;
        continue;
      }

      final safeEnd = repeat.endIndex
          .clamp(index, routine.items.length - 1)
          .toInt();
      for (var round = 1; round <= repeat.count; round += 1) {
        for (var itemIndex = index; itemIndex <= safeEnd; itemIndex += 1) {
          result.add(
            TimerStep.fromActivity(
              routine.items[itemIndex],
              settings.activityTypes,
              settings.readMemo,
              repeatId: repeat.id,
              repeatRound: round,
              repeatCount: repeat.count,
            ),
          );
        }
      }
      index = safeEnd + 1;
    }
    return result;
  }

  AlertMode get resolvedAlertMode => _routine?.alertMode ?? _settings.alertMode;

  bool get _countdownEnabled {
    final routine = _routine;
    if (routine?.countdownEnabled != null) return routine!.countdownEnabled!;
    if (routine?.alertMode != null) {
      return routine!.alertMode == AlertMode.beep ||
          routine.alertMode == AlertMode.beepVoice;
    }
    return _settings.resolvedCountdownEnabled;
  }

  bool get _transitionSoundEnabled {
    final routine = _routine;
    if (routine?.transitionSoundEnabled != null) {
      return routine!.transitionSoundEnabled!;
    }
    if (routine?.alertMode != null) {
      return routine!.alertMode == AlertMode.beep ||
          routine.alertMode == AlertMode.beepVoice;
    }
    return _settings.resolvedTransitionSoundEnabled;
  }

  bool get _activityVoiceEnabled {
    final routine = _routine;
    if (routine?.activityVoiceEnabled != null) {
      return routine!.activityVoiceEnabled!;
    }
    if (routine?.alertMode != null) {
      return routine!.alertMode == AlertMode.voice ||
          routine.alertMode == AlertMode.beepVoice;
    }
    return _settings.resolvedActivityVoiceEnabled;
  }

  Future<void> toggle() async {
    if (_finished || _steps.isEmpty) return;
    if (_running) {
      await pause();
      return;
    }
    final firstStart = !_started;
    if (firstStart) {
      _started = true;
      _startedAt = _now();
      await runtime.requestNotificationPermission();
    }
    await runtime.start(
      title: _routine?.name ?? 'RUDI 운동 진행 중',
      subtitle: _runtimeSubtitle,
    );
    _running = true;
    if (firstStart) _announceCurrent();
    await cues.setWakeLock(_settings.wakeLock);
    _lastTick = _now();
    if (_tickerInterval != null) {
      _ticker = Timer.periodic(_tickerInterval, (_) => unawaited(_tick()));
    }
    notifyListeners();
  }

  Future<void> pause() async {
    _running = false;
    _ticker?.cancel();
    _ticker = null;
    _lastTick = null;
    await cues.setWakeLock(false);
    await runtime.stop();
    notifyListeners();
  }

  String get _runtimeSubtitle {
    final step = current;
    if (step == null) return '타이머 실행 중';
    return '${step.typeName} · ${step.name} · ${_remaining.ceil()}초';
  }

  Future<void> _updateRuntime() {
    return runtime.update(
      title: _routine?.name ?? 'RUDI 운동 진행 중',
      subtitle: _runtimeSubtitle,
    );
  }

  Future<void> _tick() async {
    if (_tickInProgress || !_running || current == null) return;
    _tickInProgress = true;
    try {
      final now = _now();
      final previous = _lastTick ?? now;
      _lastTick = now;
      final measuredMs = now.difference(previous).inMicroseconds / 1000;
      final elapsedMs = measuredMs < 0 ? 0.0 : measuredMs;
      await _consumeElapsed(elapsedMs);
      notifyListeners();
    } finally {
      _tickInProgress = false;
    }
  }

  @visibleForTesting
  Future<void> tickForTesting() => _tick();

  Future<void> _consumeElapsed(double elapsedMs) async {
    var pendingSeconds = elapsedMs / 1000;
    while (pendingSeconds > 0 && _running && current != null) {
      final consumedSeconds = pendingSeconds < _remaining
          ? pendingSeconds
          : _remaining;
      final phase = current!.phase;
      _remaining -= consumedSeconds;
      pendingSeconds -= consumedSeconds;
      _actualTotal += consumedSeconds;
      if (phase == TimerPhase.work) _actualWork += consumedSeconds;
      if (phase == TimerPhase.rest) _actualRest += consumedSeconds;

      await _handleCountdown();
      await _handleMetronome(consumedSeconds * 1000);

      if (_remaining <= 0) {
        _remaining = 0;
        if (_index + 1 < _steps.length && _transitionSoundEnabled) {
          await cues.transition(_settings);
        }
        await _advance();
      }
    }
  }

  Future<void> _handleCountdown() async {
    if (!_countdownEnabled) return;
    final whole = _remaining.ceil();
    if (whole >= 1 && whole <= 3 && whole != _lastCountdownSecond) {
      _lastCountdownSecond = whole;
      await cues.countdown(_settings);
    }
    if (whole > 3) _lastCountdownSecond = null;
  }

  Future<void> _handleMetronome(double deltaMs) async {
    final step = current;
    if (step == null || !step.metronomeEnabled || step.bpm <= 0) return;
    _metronomeAccumulatorMs += deltaMs;
    final beats = step.beats.clamp(1, 4).toInt();
    final beatInterval = 60000 / (step.bpm * beats);
    if (_metronomeAccumulatorMs >= beatInterval) {
      final crossedBeats = (_metronomeAccumulatorMs / beatInterval).floor();
      _metronomeAccumulatorMs %= beatInterval;
      final latestBeat = (_beatIndex + crossedBeats - 1) % beats;
      await cues.metronome(_settings, accent: latestBeat == 0);
      _visibleBeatIndex = latestBeat;
      _beatIndex = (_beatIndex + crossedBeats) % beats;
    }
  }

  Future<void> _advance() async {
    _index += 1;
    _metronomeAccumulatorMs = 0;
    _beatIndex = 0;
    _visibleBeatIndex = 0;
    _lastCountdownSecond = null;
    if (_index >= _steps.length) {
      await complete();
      return;
    }
    _remaining = current!.seconds.toDouble();
    _currentTargetSeconds = _remaining;
    await _updateRuntime();
    _announceCurrent();
  }

  Future<void> skip() async {
    if (_finished || current == null) return;
    if (_transitionSoundEnabled) await cues.transition(_settings);
    await _advance();
    notifyListeners();
  }

  Future<void> previous() async {
    if (!canGoPrevious) return;
    if (_transitionSoundEnabled) await cues.transition(_settings);
    _index -= 1;
    _remaining = current!.seconds.toDouble();
    _currentTargetSeconds = _remaining;
    _metronomeAccumulatorMs = 0;
    _beatIndex = 0;
    _visibleBeatIndex = 0;
    _lastCountdownSecond = null;
    await _updateRuntime();
    _announceCurrent();
    notifyListeners();
  }

  void adjustRemaining(int deltaSeconds) {
    if (_finished || current == null || deltaSeconds == 0) return;
    final adjusted = (_remaining + deltaSeconds).clamp(1.0, 86400.0);
    final applied = adjusted - _remaining;
    _remaining = adjusted;
    _currentTargetSeconds = (_currentTargetSeconds + applied).clamp(
      1.0,
      86400.0,
    );
    _lastCountdownSecond = null;
    if (_running) unawaited(_updateRuntime());
    notifyListeners();
  }

  void _announceCurrent() {
    final step = current;
    if (step == null) return;
    final generation = ++_announcementGeneration;
    if (step.metronomeEnabled && step.bpm > 0) {
      unawaited(cues.metronome(_settings, accent: true));
      _visibleBeatIndex = 0;
      _beatIndex = 1 % step.beats.clamp(1, 4).toInt();
      _metronomeAccumulatorMs = 0;
    }
    unawaited(_speakAnnouncement(step, generation));
  }

  Future<void> _speakAnnouncement(TimerStep step, int generation) async {
    if (_activityVoiceEnabled) {
      await cues.speak('${step.name}, ${step.seconds}초', _settings);
    }
    if (generation != _announcementGeneration) return;
    if (step.readMemo && step.note.isNotEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (generation != _announcementGeneration) return;
      await cues.speak(step.note, _settings);
    }
  }

  Future<void> complete() async {
    if (_finished) return;
    _ticker?.cancel();
    _ticker = null;
    _running = false;
    _finished = true;
    _remaining = 0;
    _announcementGeneration += 1;
    await cues.stopSpeech();
    await cues.setWakeLock(false);
    await cues.finish(_settings);
    await cues.speak('운동을 완료했습니다.', _settings);
    await runtime.stop();
    notifyListeners();
  }

  Future<WorkoutRecord?> stopAndCreateRecord({required bool completed}) async {
    if (!_started || _recordCreated || _routine == null || _startedAt == null) {
      return null;
    }
    _recordCreated = true;
    _announcementGeneration += 1;
    _ticker?.cancel();
    _ticker = null;
    _running = false;
    await cues.stopSpeech();
    await cues.setWakeLock(false);
    await runtime.stop();
    return WorkoutRecord(
      id: newId('record'),
      routineId: _routine!.id,
      routineName: _routine!.name,
      status: completed ? 'completed' : 'stopped',
      startedAt: _startedAt!,
      endedAt: _now(),
      actualTotalSeconds: _actualTotal.round(),
      actualWorkSeconds: _actualWork.round(),
      actualRestSeconds: _actualRest.round(),
      snapshot: _routine,
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    unawaited(cues.dispose());
    unawaited(runtime.dispose());
    super.dispose();
  }
}
