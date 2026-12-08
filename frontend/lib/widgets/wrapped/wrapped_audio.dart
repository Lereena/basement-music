import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:basement_music/logger.dart';
import 'package:basement_music/models/wrapped.dart';
import 'package:flutter/foundation.dart';

/// Plays a snippet of each story's track on a dedicated player, so Wrapped
/// neither disturbs the user's queue nor gets recorded as listening history.
/// Switching tracks cross-fades; snippets start partway in, where songs
/// usually get going.
class WrappedAudio {
  WrappedAudio({required this.baseUrl}) {
    _player
      ..setReleaseMode(ReleaseMode.loop)
      ..setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(category: AVAudioSessionCategory.playback, options: const {}),
          android: const AudioContextAndroid(
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
        ),
      );
  }

  final String baseUrl;
  final _player = AudioPlayer(playerId: 'wrapped');

  final nowPlaying = ValueNotifier<WrappedTrack?>(null);
  final muted = ValueNotifier<bool>(false);

  static const _fadeStep = Duration(milliseconds: 40);
  static const _fadeIn = Duration(milliseconds: 1400);
  static const _fadeOut = Duration(milliseconds: 380);

  double _volume = 0;
  int _generation = 0;
  bool _paused = false;
  bool _disposed = false;
  Timer? _fadeTimer;
  Completer<void>? _fadeDone;

  Future<void> play(WrappedTrack? track) async {
    if (_disposed || track == null || track.id == nowPlaying.value?.id) return;
    final generation = ++_generation;
    nowPlaying.value = track;

    await _fadeTo(0, _fadeOut);
    if (generation != _generation || _disposed) return;

    try {
      await _player.stop();
      await _player.setVolume(0);
      _volume = 0;
      await _player.play(UrlSource('$baseUrl/api/track/${track.id}'), position: _snippetStart(track), volume: 0);
      if (generation != _generation || _disposed) return;
      if (_paused) {
        await _player.pause();
        return;
      }
      await _fadeTo(muted.value ? 0 : 1, _fadeIn);
    } catch (e) {
      logger.w('Wrapped audio failed for ${track.id}: $e');
    }
  }

  Duration _snippetStart(WrappedTrack track) {
    if (track.duration < 50) return Duration.zero;
    final start = math.min(track.duration * 0.3, track.duration - 40.0);
    return Duration(seconds: start.round());
  }

  Future<void> toggleMute() async {
    muted.value = !muted.value;
    await _fadeTo(muted.value ? 0 : 1, const Duration(milliseconds: 300));
  }

  Future<void> pause() async {
    _paused = true;
    await _fadeTo(0, const Duration(milliseconds: 200));
    if (_paused && !_disposed) await _player.pause();
  }

  Future<void> resume() async {
    if (!_paused || _disposed) return;
    _paused = false;
    if (nowPlaying.value == null) return;
    await _player.resume();
    await _fadeTo(muted.value ? 0 : 1, const Duration(milliseconds: 400));
  }

  Future<void> _fadeTo(double target, Duration duration) {
    _fadeTimer?.cancel();
    if (!(_fadeDone?.isCompleted ?? true)) _fadeDone!.complete();
    final done = _fadeDone = Completer<void>();

    final from = _volume;
    final steps = math.max(1, duration.inMilliseconds ~/ _fadeStep.inMilliseconds);
    var step = 0;
    _fadeTimer = Timer.periodic(_fadeStep, (timer) {
      step++;
      final t = step / steps;
      _volume = from + (target - from) * _easeInOut(t.clamp(0, 1).toDouble());
      if (!_disposed) _player.setVolume(_volume).catchError((_) {});
      if (step >= steps) {
        timer.cancel();
        if (!done.isCompleted) done.complete();
      }
    });
    return done.future;
  }

  Future<void> dispose() async {
    _disposed = true;
    _generation++;
    _fadeTimer?.cancel();
    if (!(_fadeDone?.isCompleted ?? true)) _fadeDone!.complete();
    nowPlaying.dispose();
    muted.dispose();
    try {
      await _player.stop();
    } catch (_) {}
    await _player.dispose();
  }
}

double _easeInOut(double t) => t < 0.5 ? 2 * t * t : 1 - math.pow(-2 * t + 2, 2) / 2;
