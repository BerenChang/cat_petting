import 'dart:async';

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
    this.fadeDuration = const Duration(milliseconds: 160),
  }) : _output = output ?? PlayerPurrAudioOutput();
  final PurrAudioOutput _output;
  final Duration fadeDuration;
  Future<void> _pending = Future<void>.value();
  bool _desired = false;
  bool _ready = false;
  bool _playing = false;
  bool _disposed = false;
  int _generation = 0;
  double _volume = 0;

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
            await _fadeTo(.65, generation);
          } else if (_ready) {
            if (immediate) {
              _volume = 0;
              await _output.setVolume(0);
            } else {
              await _fadeTo(0, generation);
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

  Future<void> _fadeTo(double target, int generation) async {
    final start = _volume;
    final steps = fadeDuration == Duration.zero ? 1 : 8;
    for (var i = 1; i <= steps; i++) {
      if (generation != _generation) return;
      _volume = start + (target - start) * i / steps;
      await _output.setVolume(_volume);
      if (i < steps) {
        await Future<void>.delayed(fadeDuration ~/ steps);
      }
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
