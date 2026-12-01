import 'package:cat_petting/cat_scene.dart';
import 'package:cat_petting/main.dart';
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
