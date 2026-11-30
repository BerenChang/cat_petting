import 'package:cat_petting/fur_simulation.dart';
import 'package:cat_petting/main.dart';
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
          .widget<SwitchListTile>(find.byKey(const ValueKey('touch-feedback')))
          .value,
      false,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
