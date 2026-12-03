import 'dart:async';

import 'package:cat_petting/cat_scene.dart';
import 'package:cat_petting/main.dart';
import 'package:cat_petting/petting_feedback.dart';
import 'package:cat_petting/purr_haptics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <bool>[];
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(PurrHaptics.channel, (call) async {
          if (call.method == 'setActive') calls.add(call.arguments as bool);
          return true;
        });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(PurrHaptics.channel, null);
  });

  test(
    'Slow channel coalesces motion and preserves release ordering',
    () async {
      final gate = Completer<void>();
      final events = <String>[];
      final textures = <Map<Object?, Object?>>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(PurrHaptics.channel, (call) async {
            events.add(call.method);
            if (call.method == 'setActive' && call.arguments == true) {
              await gate.future;
            }
            if (call.method == 'setTexture') {
              textures.add(call.arguments as Map<Object?, Object?>);
            }
            return true;
          });
      final haptics = PurrHaptics();
      haptics.setActive(true);
      await Future<void>.delayed(Duration.zero);
      for (var i = 0; i < 100; i++) {
        haptics.setTexture(HapticTexture(i / 100, i / 200));
      }
      final stopped = haptics.setActive(false);
      gate.complete();
      await stopped;
      expect(events, ['setActive', 'setTexture', 'setActive']);
      expect(textures.single['intensity'], .99);
      expect(textures.single['sharpness'], .495);
      await haptics.dispose();
      expect(events.length, 3);
    },
  );

  test(
    'Texture can be prepared silently and strength stays independent',
    () async {
      final events = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(PurrHaptics.channel, (call) async {
            events.add(call.method);
            if (call.method == 'setTexture') {
              expect(call.arguments, {'intensity': 1.0, 'sharpness': 0.0});
            }
            return true;
          });
      final haptics = PurrHaptics();
      await haptics.setTexture(const HapticTexture(2, -1));
      await haptics.setIntensity(.7);
      expect(events, ['setTexture', 'setIntensity']);
      await haptics.dispose();
      expect(
        events.length,
        2,
        reason: 'Preparing texture must not start playback',
      );
    },
  );

  test(
    'Continuous feedback starts once and stops after rapid release',
    () async {
      final haptics = PurrHaptics();
      final start = haptics.setActive(true);
      for (var i = 0; i < 100; i++) {
        haptics.setActive(true);
      }
      await haptics.setActive(false);
      await start;
      expect(calls, [true, false]);
      await haptics.dispose();
      expect(calls, [true, false]);
    },
  );

  test(
    'Strength changes update the active player without restarting contact',
    () async {
      final events = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(PurrHaptics.channel, (call) async {
            events.add('${call.method}:${call.arguments}');
            return true;
          });
      final haptics = PurrHaptics();
      haptics.setIntensity(.5);
      haptics.setActive(true);
      haptics.setIntensity(.8);
      haptics.setIntensity(.8);
      await haptics.dispose();
      expect(events, [
        'setIntensity:0.5',
        'setActive:true',
        'setIntensity:0.8',
        'setActive:false',
      ]);
    },
  );

  testWidgets(
    'Real scene sends moving grain, resting purr and fresh contact after exit',
    (tester) async {
      final textures = <Map<Object?, Object?>>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(PurrHaptics.channel, (call) async {
            if (call.method == 'setActive') calls.add(call.arguments as bool);
            if (call.method == 'setTexture') {
              textures.add(call.arguments as Map<Object?, Object?>);
            }
            return true;
          });
      await tester.pumpWidget(
        MaterialApp(
          home: CatScene(haptics: true, sound: false, onContact: (_) {}),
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
      final origin = tester.getTopLeft(paints);
      final point = origin + painter.rect.center;
      final gesture = await tester.startGesture(point);
      await tester.pump();
      for (var i = 1; i <= 8; i++) {
        await gesture.moveTo(
          point + Offset(0, i * painter.rect.height * .012),
          timeStamp: Duration(milliseconds: i * 16),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(textures.last['sharpness'] as double, greaterThan(.05));
      expect(calls, [
        true,
      ], reason: 'Motion modulates without restarting the motor');
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(textures.last['sharpness'], 0);
      expect(textures.last['intensity'] as double, lessThan(.28));
      await gesture.moveTo(
        origin + const Offset(1, 1),
        timeStamp: const Duration(milliseconds: 400),
      );
      await tester.pump();
      expect(calls, [true, false]);
      await gesture.moveTo(point, timeStamp: const Duration(milliseconds: 500));
      await tester.pump();
      expect(calls, [true, false, true]);
      expect(
        textures.last['sharpness'],
        0,
        reason: 'Re-entry must discard the movement across empty space',
      );
      await gesture.cancel();
      await tester.pump();
      final count = textures.length;
      await tester.pump(const Duration(milliseconds: 300));
      expect(textures.length, count);
      expect(calls.last, false);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'Contact, toggle, cancellation, background and disposal stop feedback',
    (tester) async {
      await tester.pumpWidget(const CatPettingApp());
      await tester.tap(find.byKey(const ValueKey('purr-sound')));
      await tester.pump();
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
      expect(calls, [true]);
      await tester.pump(const Duration(seconds: 3));
      expect(calls, [
        true,
      ], reason: 'Holding contact must not create pulses or restart playback');
      await tester.tap(find.byKey(const ValueKey('touch-feedback')));
      await tester.pump();
      expect(calls, [true, false]);
      await tester.tap(find.byKey(const ValueKey('touch-feedback')));
      await tester.pump();
      expect(calls, [true, false, true]);
      await gesture.cancel();
      await tester.pump();
      expect(calls.last, false);
      gesture = await tester.startGesture(point);
      await tester.pump();
      expect(calls.last, true);
      await tester.tap(find.byKey(const ValueKey('pet-settings')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        calls.last,
        false,
        reason: 'Settings must end the underlying touch',
      );
      await tester.tap(find.byTooltip('Close settings'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        calls.last,
        false,
        reason: 'Closing settings must require a fresh touch',
      );
      await gesture.up();
      gesture = await tester.startGesture(point);
      await tester.pump();
      expect(calls.last, true);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(calls.last, false);
      await gesture.up();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(
        calls.last,
        false,
        reason: 'Returning to the app must not restart vibration',
      );
      gesture = await tester.startGesture(point);
      await tester.pump();
      expect(calls.last, true);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(calls.last, false);
      await gesture.up();
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
