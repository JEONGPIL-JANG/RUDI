import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract interface class WorkoutRuntimeController {
  Future<void> requestNotificationPermission();

  Future<void> start({required String title, required String subtitle});

  Future<void> update({required String title, required String subtitle});

  Future<void> stop();

  Future<void> dispose();
}

class NoopWorkoutRuntimeController implements WorkoutRuntimeController {
  const NoopWorkoutRuntimeController();

  @override
  Future<void> requestNotificationPermission() async {}

  @override
  Future<void> start({required String title, required String subtitle}) async {}

  @override
  Future<void> update({
    required String title,
    required String subtitle,
  }) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

class PlatformWorkoutRuntimeController implements WorkoutRuntimeController {
  PlatformWorkoutRuntimeController({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName);

  static const _channelName = 'com.example.rudi/runtime';
  final MethodChannel _channel;
  bool _running = false;

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _invoke(String method, [Map<String, Object?>? arguments]) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // Other platforms intentionally use the foreground UI runtime.
    } on PlatformException {
      // A failed native bridge must not prevent the workout from starting.
    }
  }

  @override
  Future<void> requestNotificationPermission() =>
      _invoke('requestNotificationPermission');

  @override
  Future<void> start({required String title, required String subtitle}) async {
    await _invoke('startRuntime', <String, Object?>{
      'title': title,
      'subtitle': subtitle,
    });
    _running = true;
  }

  @override
  Future<void> update({required String title, required String subtitle}) {
    if (!_running) return Future<void>.value();
    return _invoke('updateRuntime', <String, Object?>{
      'title': title,
      'subtitle': subtitle,
    });
  }

  @override
  Future<void> stop() async {
    if (!_running) return;
    _running = false;
    await _invoke('stopRuntime');
  }

  @override
  Future<void> dispose() => stop();
}

class AudioDuckingController {
  AudioDuckingController({
    MethodChannel? channel,
    Future<void> Function(String method)? invokeForTesting,
  }) : _channel = channel ?? const MethodChannel(_channelName),
       _invokeForTesting = invokeForTesting;

  static const _channelName = 'com.example.rudi/runtime';
  final MethodChannel _channel;
  final Future<void> Function(String method)? _invokeForTesting;
  int _depth = 0;

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _invoke(String method) async {
    final testInvoker = _invokeForTesting;
    if (testInvoker != null) {
      await testInvoker(method);
      return;
    }
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>(method);
    } on MissingPluginException {
      // Audio focus ducking is Android-specific.
    } on PlatformException {
      // Cue playback should continue even when another app rejects focus.
    }
  }

  Future<void> acquire() async {
    _depth += 1;
    if (_depth == 1) await _invoke('requestDuck');
  }

  Future<void> release() async {
    if (_depth == 0) return;
    _depth -= 1;
    if (_depth == 0) await _invoke('abandonDuck');
  }

  Future<void> reset() async {
    final hadFocus = _depth > 0;
    _depth = 0;
    if (hadFocus) await _invoke('abandonDuck');
  }
}
