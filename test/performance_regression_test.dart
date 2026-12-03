import 'package:cat_petting/cat_scene.dart';
import 'package:cat_petting/fur_simulation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Cached attachments and texture coordinates refresh after a resize', () {
    final fur = FurSimulation(idleSeed: 1);
    const rect = Rect.fromLTWH(10, 20, 200, 500);
    fur.fillMesh(
      rect,
      const Size(557, 1505),
      textureOrigin: const Offset(266, 25),
    );
    final previous = fur.texture.toList();
    fur.fillMesh(rect, const Size(1024, 1536));
    expect(fur.texture, isNot(orderedEquals(previous)));
    expect(fur.texture.first, 0);
    expect(fur.texture.last, 1536);
    final i = 65 * (FurSimulation.columns + 1) + 40;
    final mapped = fur.texturePointAt(
      Offset(fur.positions[i * 2], fur.positions[i * 2 + 1]),
    );
    expect(mapped, isNotNull);
    expect(
      (mapped! - Offset(fur.texture[i * 2], fur.texture[i * 2 + 1])).distance,
      lessThan(.01),
    );
    fur.dispose();
  });

  test(
    'Local stroke bounds work at the edges and springs eventually sleep',
    () {
      final fur = FurSimulation();
      for (final p in [const Offset(.02, .02), const Offset(.98, .98)]) {
        fur.stroke(p, const Offset(.005, .005));
        expect(fur.settled, false);
        expect(fur.dx.any((v) => v != 0), true);
        fur.release();
        for (var i = 0; i < 1200; i++) {
          fur.advance(1 / 60);
        }
        expect(fur.settled, true);
        expect(fur.dx.every((v) => v == 0), true);
        expect(fur.raisedCoat.every((v) => v == 0), true);
      }
      fur.dispose();
    },
  );

  testWidgets(
    'Reduced motion sleeps at rest, wakes for touch, then sleeps again',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: CatScene(haptics: false, sound: false, onContact: (_) {}),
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
        await tester.pump(const Duration(milliseconds: 40));
        if ((tester.widget<CustomPaint>(paints).painter! as RealisticCatPainter)
                .texture !=
            null) {
          break;
        }
      }
      final painter =
          tester.widget<CustomPaint>(paints).painter! as RealisticCatPainter;
      expect(painter.texture, isNotNull);
      await tester.pump(const Duration(milliseconds: 40));
      final restingTime = painter.fur.time;
      await tester.pump(const Duration(seconds: 1));
      expect(painter.fur.time, restingTime);
      final gesture = await tester.startGesture(
        tester.getTopLeft(paints) + painter.rect.center,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(painter.fur.time, greaterThan(restingTime));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 40));
      final releasedTime = painter.fur.time;
      await tester.pump(const Duration(seconds: 1));
      expect(painter.fur.time, releasedTime);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
