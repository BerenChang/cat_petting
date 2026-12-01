import 'package:cat_petting/fur_simulation.dart';
import 'package:cat_petting/cat_idle_motion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Against-coat strokes raise and drag fur more, smoothing reverses it',
    () {
      final withCoat = FurSimulation(idleSeed: 1);
      final against = FurSimulation(idleSeed: 1);
      const point = Offset(.5, .45);
      for (var i = 0; i < 4; i++) {
        withCoat.stroke(point, const Offset(0, .008));
        against.stroke(point, const Offset(0, -.008));
      }
      final index = 32 * (FurSimulation.columns + 1) + 24;
      expect(against.raisedCoat[index], greaterThan(.5));
      expect(withCoat.raisedCoat[index], 0);
      expect(
        against.dy[index].abs(),
        greaterThan(withCoat.dy[index].abs() * 1.5),
      );
      for (var i = 0; i < 4; i++) {
        against.stroke(point, const Offset(0, .008));
      }
      expect(against.raisedCoat[index], 0);
      against.stroke(point, const Offset(0, -.02));
      against.release();
      for (var i = 0; i < 240; i++) {
        against.advance(1 / 60);
      }
      expect(against.raisedCoat[index], lessThan(.002));
      withCoat.dispose();
      against.dispose();
    },
  );

  test(
    'Head strokes react on the touched side; back and tail strokes swish',
    () {
      final head = CatIdleMotion(seed: 1);
      final back = CatIdleMotion(seed: 1);
      final tail = CatIdleMotion(seed: 1);
      head.reactToStroke(const Offset(.3, .12), const Offset(0, .01));
      back.reactToStroke(const Offset(.5, .5), const Offset(0, .01));
      tail.reactToStroke(const Offset(.8, .85), const Offset(0, .01));
      for (var i = 0; i < 20; i++) {
        for (final motion in [head, back, tail]) {
          motion.advance(1 / 60);
        }
      }
      expect(head.leftEarAngle.abs(), greaterThan(.15));
      expect(head.rightEarAngle, 0);
      expect(back.tailAngle.abs(), greaterThan(.01));
      expect(tail.tailAngle.abs(), greaterThan(back.tailAngle.abs()));
    },
  );
}
