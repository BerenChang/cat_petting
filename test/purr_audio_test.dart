import 'dart:async';

import 'package:cat_petting/cat_scene.dart';
import 'package:cat_petting/purr_audio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakePurrOutput implements PurrAudioOutput {
  final events = <String>[];
  final volumes = <double>[];
  Completer<void>? loadGate;
  @override
  Future<void> prepare() async {
    events.add('prepare');
    await loadGate?.future;
  }

  @override
  Future<void> setVolume(double volume) async {
    volumes.add(volume);
  }

  @override
  Future<void> resume() async {
    events.add('resume');
  }

  @override
  Future<void> pause() async {
    events.add('pause');
  }

  @override
  Future<void> dispose() async {
    events.add('dispose');
  }
}

void main() {
  test(
    'Expression follows comfort without restarting or waking a muted loop',
    () async {
      final output = FakePurrOutput();
      final audio = PurrAudio(output: output, fadeDuration: Duration.zero);
      await audio.setExpression(.7);
      expect(output.events, isEmpty);
      await audio.setActive(true);
      expect(output.volumes.last, closeTo(.65 * .7, 1e-9));
      for (var i = 0; i < 100; i++) {
        audio.setExpression(.7 + i / 1000);
      }
      await audio.setExpression(.9);
      expect(output.volumes.last, closeTo(.65 * .9, 1e-9));
      expect(output.events, ['prepare', 'resume']);
      await audio.setActive(false, immediate: true);
      await audio.setExpression(1);
      expect(output.volumes.last, 0);
      expect(output.events.last, 'pause');
      await audio.dispose();
      await audio.setExpression(.8);
      expect(output.events.last, 'dispose');
    },
  );

  testWidgets(
    'Breathing changes preserve fade progress and release reaches silence',
    (tester) async {
      final output = FakePurrOutput();
      final audio = PurrAudio(output: output);
      final started = audio.setActive(true);
      await tester.pump();
      for (var i = 0; i < 28; i++) {
        audio.setExpression(.8);
        await tester.pump(const Duration(milliseconds: 25));
      }
      await started;
      await tester.pump();
      expect(output.volumes.last, closeTo(.65 * .8, 1e-9));
      expect(output.events.where((e) => e == 'resume').length, 1);
      final stopped = audio.setActive(false);
      await tester.pump();
      for (var i = 0; i < 72; i++) {
        await tester.pump(const Duration(milliseconds: 25));
      }
      await stopped;
      expect(output.volumes.last, 0);
      expect(output.events.last, 'pause');
      await audio.dispose();
    },
  );

  test(
    'Volume setting stays silent until contact and survives mute/restart',
    () async {
      final output = FakePurrOutput();
      final audio = PurrAudio(output: output, fadeDuration: Duration.zero);
      await audio.setVolume(.22);
      expect(output.events, isEmpty);
      await audio.setActive(true);
      expect(output.volumes.last, .22);
      await audio.setVolume(.4);
      expect(output.volumes.last, .4);
      expect(output.events.where((e) => e == 'resume').length, 1);
      await audio.setActive(false, immediate: true);
      await audio.setVolume(.1);
      expect(output.volumes.last, 0);
      await audio.setActive(true);
      expect(output.volumes.last, .1);
      await audio.dispose();
    },
  );
  testWidgets('Purr lingers after release and recontact reverses the fade', (
    tester,
  ) async {
    final output = FakePurrOutput();
    final audio = PurrAudio(output: output);
    Future<void> tick(int count) async {
      for (var i = 0; i < count; i++) {
        await tester.pump(const Duration(milliseconds: 25));
      }
    }

    final start = audio.setActive(true);
    await tester.pump();
    expect(output.events.last, 'resume');
    await tick(14);
    expect(output.volumes.last, inExclusiveRange(0, .65));
    await tick(14);
    await start;
    expect(output.volumes.last, .65);

    final release = audio.setActive(false);
    await tester.pump();
    await tick(18);
    expect(
      output.events.last,
      'resume',
      reason: 'Release must leave the loop playing during its fade',
    );
    expect(output.volumes.last, inExclusiveRange(0, .65));
    final fadingVolume = output.volumes.last;
    final recontact = audio.setActive(true);
    await tester.pump();
    await tick(30);
    await Future.wait([release, recontact]);
    expect(output.volumes.last, greaterThan(fadingVolume));
    expect(
      output.events.where((event) => event == 'resume').length,
      1,
      reason: 'Recontact must reuse the playing loop instead of cutting or restarting it',
    );

    final stop = audio.setActive(false);
    await tester.pump();
    await tick(60);
    expect(output.volumes.last, greaterThan(0));
    expect(output.events.last, 'resume');
    await tick(12);
    await stop;
    expect(output.events.last, 'pause');
    expect(output.volumes.last, 0);
    await audio.dispose();
  });

  test('Held contact uses a single player and releases to silence', () async {
    final output = FakePurrOutput();
    final audio = PurrAudio(output: output, fadeDuration: Duration.zero);
    await audio.setActive(true);
    for (var i = 0; i < 100; i++) {
      await audio.setActive(true);
    }
    expect(output.events, ['prepare', 'resume']);
    expect(output.volumes.last, .65);
    await audio.setActive(false);
    expect(output.volumes.last, 0);
    expect(output.events.last, 'pause');
    await audio.setActive(true);
    expect(output.events.where((e) => e == 'prepare').length, 1);
    await audio.dispose();
    expect(output.events.last, 'dispose');
    final count = output.events.length;
    await audio.setActive(true);
    expect(output.events.length, count);
  });

  test('Release while loading never starts delayed audio', () async {
    final output = FakePurrOutput()..loadGate = Completer<void>();
    final audio = PurrAudio(output: output, fadeDuration: Duration.zero);
    final start = audio.setActive(true);
    await Future<void>.delayed(Duration.zero);
    final stop = audio.setActive(false, immediate: true);
    output.loadGate!.complete();
    await Future.wait([start, stop]);
    expect(output.events, isNot(contains('resume')));
    expect(output.events.last, 'pause');
    expect(output.volumes.last, 0);
    await audio.dispose();
  });

  test('Disposal cancels a fade and silences the output', () async {
    final output = FakePurrOutput();
    final audio = PurrAudio(
      output: output,
      fadeDuration: const Duration(milliseconds: 80),
    );
    final start = audio.setActive(true);
    await Future<void>.delayed(const Duration(milliseconds: 15));
    await audio.dispose();
    await start;
    expect(output.volumes.last, 0);
    expect(output.events.last, 'dispose');
  });

  testWidgets(
    'Scene sound follows touch, sound switch, cancellation and background',
    (tester) async {
      final output = FakePurrOutput();
      final audio = PurrAudio(output: output, fadeDuration: Duration.zero);
      final sound = ValueNotifier(true);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: sound,
              builder: (_, enabled, _) => CatScene(
                haptics: false,
                sound: enabled,
                audio: audio,
                onContact: (_) {},
              ),
            ),
          ),
        ),
      );
      final paints = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is RealisticCatPainter,
      );
      for (var i = 0; i < 100; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        if ((tester.widget<CustomPaint>(paints).painter! as RealisticCatPainter)
                .texture !=
            null) {
          break;
        }
      }
      final painter =
          tester.widget<CustomPaint>(paints).painter! as RealisticCatPainter;
      expect(painter.texture, isNotNull);
      final point = tester.getTopLeft(paints) + painter.rect.center;
      var gesture = await tester.startGesture(point);
      await tester.pump();
      expect(output.events.last, 'resume');
      sound.value = false;
      await tester.pump();
      expect(output.events.last, 'pause');
      sound.value = true;
      await tester.pump();
      expect(output.events.last, 'resume');
      await gesture.cancel();
      await tester.pump();
      expect(output.events.last, 'pause');
      gesture = await tester.startGesture(point);
      await tester.pump();
      expect(output.events.last, 'resume');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(output.events.last, 'pause');
      expect(output.volumes.last, 0);
      await gesture.up();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(output.events.last, 'pause');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(output.events.last, 'dispose');
      sound.dispose();
    },
  );
}
