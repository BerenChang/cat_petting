import 'dart:ui' as ui;

import 'package:cat_petting/cat_companion.dart';
import 'package:cat_petting/cat_idle_motion.dart';
import 'package:cat_petting/cat_scene.dart';
import 'package:cat_petting/petting_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Both photographic coats have transparent edges and attached anatomy',
    (tester) async {
      await tester.runAsync(() async {
        for (final cat in CatCompanion.values) {
          final data = await rootBundle.load(cat.asset);
          final codec = await ui.instantiateImageCodec(
            data.buffer.asUint8List(),
          );
          final image = (await codec.getNextFrame()).image;
          codec.dispose();
          expect(image.width, 1024);
          expect(image.height, 1536);
          final pixels = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          expect(pixels.getUint8(3), 0);
          for (final anchor in [
            cat.anatomy.leftBase,
            cat.anatomy.rightBase,
            cat.anatomy.tailRoot,
          ]) {
            expect(
              pixels.getUint8(
                (anchor.dy.round() * image.width + anchor.dx.round()) * 4 + 3,
              ),
              greaterThan(100),
              reason: '${cat.label} attachment must lie on real fur',
            );
          }
          final root = CatIdleAttachment(
            cat.anatomy.tailRoot,
            anatomy: cat.anatomy,
          );
          expect(root.displacement(0, 0, .3), Offset.zero);
          final ear = CatIdleAttachment(
            cat.anatomy.leftCenter,
            anatomy: cat.anatomy,
          );
          expect(ear.displacement(.2, 0, 0).distance, greaterThan(5));
          image.dispose();
        }
      });
    },
  );

  test('Companions have distinct settling and coat response', () {
    final gentle = PettingFeedback(seed: 1, companion: CatCompanion.midnight);
    final curious = PettingFeedback(seed: 1, companion: CatCompanion.mist);
    for (var i = 0; i < 600; i++) {
      for (final f in [gentle, curious]) {
        f.touch(
          const Offset(.5, .5),
          movement: const Offset(0, .002),
          seconds: 1 / 60,
        );
        f.advance(1 / 60);
      }
    }
    expect(gentle.behavior.calmness, greaterThan(curious.behavior.calmness));
    expect(gentle.friction, greaterThan(curious.friction));
    expect(curious.nuzzle.pace, lessThan(gentle.nuzzle.pace));
  });

  testWidgets(
    'Switching cats cancels contact and rapid loads keep only the last coat',
    (tester) async {
      final selected = ValueNotifier(CatCompanion.midnight);
      final contacts = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          home: ValueListenableBuilder<CatCompanion>(
            valueListenable: selected,
            builder: (_, cat, _) => CatScene(
              companion: cat,
              haptics: false,
              sound: false,
              onContact: contacts.add,
            ),
          ),
        ),
      );
      final paints = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is RealisticCatPainter,
      );
      Future<RealisticCatPainter> loaded() async {
        for (var i = 0; i < 100; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
          final painter =
              tester.widget<CustomPaint>(paints).painter!
                  as RealisticCatPainter;
          if (painter.texture != null) return painter;
        }
        throw StateError('Cat did not load');
      }

      final first = await loaded();
      final gesture = await tester.startGesture(
        tester.getTopLeft(paints) + first.rect.center,
      );
      await tester.pump();
      expect(contacts.last, true);
      selected.value = CatCompanion.mist;
      await tester.pump();
      expect(contacts.last, false);
      for (final cat in [
        CatCompanion.midnight,
        CatCompanion.mist,
        CatCompanion.midnight,
        CatCompanion.mist,
      ]) {
        selected.value = cat;
        await tester.pump();
      }
      final last = await loaded();
      expect(identical(last.fur.anatomy, CatCompanion.mist.anatomy), true);
      await tester.runAsync(() async {
        final actual = (await last.texture!.image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final codec = await ui.instantiateImageCodec(
          (await rootBundle.load(CatCompanion.mist.asset)).buffer.asUint8List(),
        );
        final expected = (await codec.getNextFrame()).image;
        codec.dispose();
        final pixels = (await expected.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final center = (700 * 1024 + 512) * 4;
        expect(actual.getUint32(center), pixels.getUint32(center));
        expected.dispose();
      });
      await gesture.up();
      await tester.pump();
      expect(last.fur.contact, isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      selected.dispose();
    },
  );
}
