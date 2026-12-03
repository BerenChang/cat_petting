// Browser test of the real audio backend. Click Run to grant audio permission.
import 'package:audioplayers/audioplayers.dart';
import 'package:cat_petting/purr_audio.dart';
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: AudioSmoke()));

class AudioSmoke extends StatefulWidget {
  const AudioSmoke({super.key});
  @override
  State<AudioSmoke> createState() => _AudioSmokeState();
}

class _AudioSmokeState extends State<AudioSmoke> {
  late final AudioPlayer _player;
  late final PurrAudio _purr;
  String _status = 'Ready: tap Run audio check';
  bool _running = false;
  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _purr = PurrAudio(output: PlayerPurrAudioOutput(_player));
  }

  Future<void> _run() async {
    setState(() {
      _running = true;
      _status = 'Playing purr: checking an entire loop...';
    });
    try {
      await _purr.setActive(true);
      final duration = await _player.getDuration();
      if (duration == null || (duration.inMilliseconds - 15550).abs() > 100) {
        throw StateError('Bundled recorded purr did not decode');
      }
      await Future<void>.delayed(const Duration(milliseconds: 17000));
      final position = await _player.getCurrentPosition();
      if (_player.state != PlayerState.playing ||
          position == null ||
          position.inMilliseconds < 100) {
        throw StateError('Loop did not continue playing');
      }
      await _purr.setExpression(.75);
      if ((_player.volume - .65 * .75).abs() > .01 ||
          _player.state != PlayerState.playing) {
        throw StateError(
          'Breathing expression did not modulate the existing player',
        );
      }
      await _purr.setExpression(1);
      final fadeOut = _purr.setActive(false);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (_player.state != PlayerState.playing ||
          _player.volume <= 0 ||
          _player.volume >= .65) {
        throw StateError('Purr did not remain audible during the release fade');
      }
      await fadeOut;
      if (_player.state != PlayerState.paused || _player.volume != 0) {
        throw StateError('Release did not pause silent audio');
      }
      await _purr.setActive(true);
      await _purr.setActive(false, immediate: true);
      if (_player.state != PlayerState.paused || _player.volume != 0) {
        throw StateError('Immediate stop failed');
      }
      if (mounted) {
        setState(
          () => _status = 'PASS: decode, playback, looping, expression, fade-out, restart and immediate stop',
        );
      }
    } catch (error) {
      await _purr.setActive(false, immediate: true);
      if (mounted) setState(() => _status = 'FAIL: $error');
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  void dispose() {
    _purr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_status, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _running ? null : _run,
              child: const Text('Run audio check'),
            ),
          ],
        ),
      ),
    ),
  );
}
