import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

abstract interface class PurrAudioOutput {
  Future<void> prepare();
  Future<void> setVolume(double volume);
  Future<void> resume();
  Future<void> pause();
  Future<void> dispose();
}

class PlayerPurrAudioOutput implements PurrAudioOutput {
  PlayerPurrAudioOutput([this._player]);
  AudioPlayer? _player;
  final _random = Random();
  int _variation = 0;
  static const recordings = [
    'audio/purr.wav',
    'audio/purr-2.wav',
    'audio/purr-3.wav',
  ];

  @override
  Future<void> prepare() async {
    final player = _player ??= AudioPlayer();
    await player.setAudioContext(
      AudioContext(
        iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
      ),
    );
    await player.setReleaseMode(ReleaseMode.loop);
    await player.setVolume(0);
    await player.setSource(AssetSource('audio/purr.wav'));
  }

  @override
  Future<void> setVolume(double volume) async {
    await _player?.setVolume(volume);
  }

  @override
  Future<void> resume() async {
    // Choose a different real recording mix only while silent. Recontact
    // during a fade reuses the playing loop and does not interrupt it.
    _variation = (_variation + 1 + _random.nextInt(2)) % recordings.length;
    await _player?.setSource(AssetSource(recordings[_variation]));
    await _player?.resume();
  }

  @override
  Future<void> pause() async {
    await _player?.pause();
  }

  @override
  Future<void> dispose() async {
    await _player?.dispose();
    _player = null;
  }
}

/// One loop per scene. Stale loads/fades cannot restart sound after release.
class PurrAudio {
  PurrAudio({
    PurrAudioOutput? output,
    this.fadeDuration,
    this.fadeInDuration = const Duration(milliseconds: 700),
    this.fadeOutDuration = const Duration(milliseconds: 1800),
  }) : _output = output ?? PlayerPurrAudioOutput();
  final PurrAudioOutput _output;

  /// Optional override for deterministic tests or custom envelopes.
  final Duration? fadeDuration;
  final Duration fadeInDuration;
  final Duration fadeOutDuration;
  Future<void> _pending = Future<void>.value();
  bool _desired = false;
  bool _ready = false;
  bool _playing = false;
  bool _disposed = false;
  int _generation = 0;
  double _volume = 0;
  double _level = .65;
  double _expression = 1;
  bool _expressionQueued = false;

  /// A shared breath/comfort gain, independent of the user's volume and fades.
  /// Changes never reload a recording, restart a fade or awaken muted audio.
  Future<void> setExpression(double value) {
    _expression = value.isFinite ? value.clamp(0.0, 1.0) : 1;
    if (_disposed || !_desired || !_playing || !_ready || _expressionQueued) {
      return _pending;
    }
    _expressionQueued = true;
    _pending = _pending
        .then((_) async {
          _expressionQueued = false;
          if (_disposed || !_desired || !_playing) return;
          await _output.setVolume(_volume * _expression);
        })
        .catchError((Object error) {
          debugPrint('Purr expression unavailable: $error');
        });
    return _pending;
  }

  /// Change the level without starting sound or interrupting a release fade.
  Future<void> setVolume(double value) {
    _level = value.clamp(0.0, 1.0);
    if (!_desired || _disposed) return _pending;
    return setActive(true, immediate: true);
  }

  Future<void> setActive(bool active, {bool immediate = false}) {
    if (_disposed || (_desired == active && !immediate)) return _pending;
    _desired = active;
    final generation = ++_generation;
    _pending = _pending
        .then((_) async {
          if (generation != _generation) return;
          if (active) {
            if (!_ready) {
              await _output.prepare();
              _ready = true;
            }
            if (generation != _generation) return;
            if (!_playing) {
              await _output.setVolume(0);
              if (generation != _generation) return;
              await _output.resume();
              _playing = true;
            }
            await _fadeTo(_level, generation, fadeDuration ?? fadeInDuration);
          } else if (_ready) {
            if (immediate) {
              _volume = 0;
              await _output.setVolume(0);
            } else {
              await _fadeTo(0, generation, fadeDuration ?? fadeOutDuration);
            }
            if (generation != _generation) return;
            await _output.pause();
            _playing = false;
          }
        })
        .catchError((Object error) {
          debugPrint('Purr audio unavailable: $error');
        });
    return _pending;
  }

  Future<void> _fadeTo(double target, int generation, Duration duration) async {
    final start = _volume;
    final steps = duration == Duration.zero
        ? 1
        : (duration.inMilliseconds / 25).ceil().clamp(1, 120);
    for (var i = 1; i <= steps; i++) {
      if (duration != Duration.zero) {
        await Future<void>.delayed(duration ~/ steps);
      }
      if (generation != _generation) return;
      final progress = i / steps;
      final eased = progress * progress * (3 - 2 * progress);
      _volume = start + (target - start) * eased;
      await _output.setVolume(_volume * _expression);
    }
  }

  Future<void> dispose() {
    if (_disposed) return _pending;
    _disposed = true;
    _desired = false;
    _generation++;
    _pending = _pending
        .then((_) async {
          if (_ready) await _output.setVolume(0);
          await _output.dispose();
        })
        .catchError((Object error) {
          debugPrint('Purr audio cleanup: $error');
        });
    return _pending;
  }
}
