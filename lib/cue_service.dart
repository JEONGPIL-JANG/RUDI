import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'models.dart';
import 'runtime_service.dart';

abstract interface class CueController {
  Future<void> countdown(AppSettings settings);

  Future<void> transition(AppSettings settings);

  Future<void> metronome(AppSettings settings, {required bool accent});

  Future<void> finish(AppSettings settings);

  Future<void> speak(String text, AppSettings settings);

  Future<void> stopSpeech();

  Future<void> setWakeLock(bool enabled);

  Future<void> dispose();
}

class CueService implements CueController {
  CueService({AudioDuckingController? ducking})
    : _ducking = ducking ?? AudioDuckingController() {
    _tts.setLanguage('ko-KR');
    _tts.setSpeechRate(0.48);
  }

  final FlutterTts _tts = FlutterTts();
  final AudioDuckingController _ducking;
  final Set<AudioPlayer> _players = <AudioPlayer>{};

  Future<void> _play(
    String asset,
    double volume, {
    bool duckOthers = false,
  }) async {
    if (duckOthers) await _ducking.acquire();
    final player = AudioPlayer();
    _players.add(player);
    final completed = player.onPlayerComplete.first;
    try {
      await player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
      await player.play(
        AssetSource('audio/$asset'),
        volume: volume.clamp(0.0, 1.0).toDouble(),
      );
    } catch (_) {
      _players.remove(player);
      await player.dispose();
      if (duckOthers) await _ducking.release();
      rethrow;
    }
    unawaited(() async {
      try {
        await completed.timeout(const Duration(seconds: 5));
      } on TimeoutException {
        // Release focus even if a platform player misses its completion event.
      } finally {
        _players.remove(player);
        await player.dispose();
        if (duckOthers) await _ducking.release();
      }
    }());
  }

  @override
  Future<void> countdown(AppSettings settings) {
    return _play('countdown.wav', settings.soundVolume, duckOthers: true);
  }

  @override
  Future<void> transition(AppSettings settings) async {
    await _play('transition.wav', settings.soundVolume, duckOthers: true);
    if (settings.vibrate) {
      await HapticFeedback.mediumImpact();
    }
  }

  @override
  Future<void> metronome(AppSettings settings, {required bool accent}) {
    return _play(
      accent ? 'metro_accent.wav' : 'metro_beat.wav',
      settings.soundVolume,
    );
  }

  @override
  Future<void> finish(AppSettings settings) async {
    await _play('finish.wav', settings.soundVolume, duckOthers: true);
    if (settings.vibrate) {
      await HapticFeedback.heavyImpact();
    }
  }

  @override
  Future<void> speak(String text, AppSettings settings) async {
    if (text.trim().isEmpty) return;
    await _ducking.acquire();
    try {
      await _tts.stop();
      await _tts.awaitSpeakCompletion(true);
      await _tts.setVolume(settings.voiceVolume.clamp(0.0, 1.0).toDouble());
      await _tts.speak(text);
    } finally {
      await _ducking.release();
    }
  }

  @override
  Future<void> stopSpeech() => _tts.stop();

  @override
  Future<void> setWakeLock(bool enabled) async {
    if (enabled) {
      await WakelockPlus.enable();
    } else {
      await WakelockPlus.disable();
    }
  }

  @override
  Future<void> dispose() async {
    await _tts.stop();
    for (final player in _players.toList()) {
      await player.dispose();
    }
    _players.clear();
    await _ducking.reset();
    await WakelockPlus.disable();
  }
}
