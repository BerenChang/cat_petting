import 'package:cat_petting/fur_simulation.dart';
import 'package:cat_petting/main.dart';
import 'package:cat_petting/cat_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Stroke is local and settles when contact ends', () {
    final fur = FurSimulation();
    fur.stroke(const Offset(.5, .5), const Offset(.03, .01));
    final center = 36 * (FurSimulation.columns + 1) + 24;
    expect(fur.dx[center], greaterThan(.01));
    expect(fur.dx.first, 0);
    fur.release();
    for (var i = 0; i < 240; i++) {
      fur.advance(1 / 60);
    }
    expect(fur.dx[center].abs(), lessThan(.00001));
    expect(fur.dy[center].abs(), lessThan(.00001));
    fur.dispose();
  });

  test('Mesh fits portrait and landscape without stretching texture', () {
    final fur = FurSimulation();
    fur.fillMesh(
      const Rect.fromLTWH(50, 10, 200, 300),
      const Size(1024, 1536),
      animate: false,
    );
    expect(fur.positions.first, 50);
    expect(fur.positions[1], 10);
    expect(fur.positions[fur.positions.length - 2], 250);
    expect(fur.positions.last, 310);
    expect(fur.texture.last, 1536);
    expect(fur.indices.every((i) => i < FurSimulation.count), true);
    fur.dispose();
  });

  testWidgets('Small phone layout and feedback toggle', (tester) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const CatPettingApp());
    expect(find.text('Little Purr'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('touch-feedback')));
    await tester.pump();
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('touch-feedback')))
          .isSelected,
      false,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Compact header leaves almost the whole phone for the cat', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const CatPettingApp());
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(CatScene)).height, greaterThan(500));
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('purr-sound'))).dy,
      lessThan(56),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('purr-sound'))).shortestSide,
      greaterThanOrEqualTo(44),
    );
    await tester.tap(find.byKey(const ValueKey('purr-sound')));
    await tester.pump();
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('purr-sound')))
          .isSelected,
      false,
    );
    expect(find.byTooltip('Enable purring'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
