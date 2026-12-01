import 'package:cat_petting/cat_idle_motion.dart';
import 'package:cat_petting/fur_simulation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Idle gestures vary independently with pauses and bounded motion', () {
    final motion = CatIdleMotion(seed: 41);
    final same = CatIdleMotion(seed: 41);
    final other = CatIdleMotion(seed: 99);
    var earFrames = 0;
    var tailFrames = 0;
    var stillFrames = 0;
    var independent = false;
    var differentSeed = false;
    for (var i = 0; i < 3600; i++) {
      for (final m in [motion, same, other]) {
        m.advance(1 / 60);
      }
      expect(motion.leftEarAngle, same.leftEarAngle);
      expect(motion.tailAngle, same.tailAngle);
      expect(motion.leftEarAngle.abs(), lessThanOrEqualTo(.24));
      expect(motion.rightEarAngle.abs(), lessThanOrEqualTo(.24));
      expect(motion.tailAngle.abs(), lessThanOrEqualTo(.38));
      if (motion.leftEarAngle.abs() > .001) earFrames++;
      if (motion.tailAngle.abs() > .001) tailFrames++;
      if (motion.leftEarAngle == 0 &&
          motion.rightEarAngle == 0 &&
          motion.tailAngle == 0) {
        stillFrames++;
      }
      independent |= (motion.leftEarAngle - motion.rightEarAngle).abs() > .03;
      differentSeed |= (motion.tailAngle - other.tailAngle).abs() > .03;
    }
    expect(earFrames, greaterThan(50));
    expect(tailFrames, greaterThan(200));
    expect(stillFrames, greaterThan(200));
    expect(independent, true);
    expect(differentSeed, true);
  });

  test('Anatomy keeps tail root attached and separates the ears', () {
    final motion = CatIdleMotion(seed: 1);
    Offset shift(
      Offset p, {
      double left = 0,
      double right = 0,
      double tail = 0,
    }) => motion.displacement(p, leftEar: left, rightEar: right, tail: tail);
    expect(shift(const Offset(505, 1020), tail: .2), Offset.zero);
    expect(
      shift(const Offset(512, 700), left: .2, right: .2, tail: .2),
      Offset.zero,
    );
    expect(shift(const Offset(785, 1510), tail: .2).dx, greaterThan(40));
    expect(shift(const Offset(405, 80), left: .2).distance, greaterThan(5));
    expect(shift(const Offset(625, 80), left: .2).distance, lessThan(.001));
  });

  test(
    'Reduced motion freezes idle deformation and moving mesh maps touches',
    () {
      final fur = FurSimulation(idleSeed: 41);
      const rect = Rect.fromLTWH(30, 10, 220, 580);
      const sourceSize = Size(557, 1505);
      const sourceOrigin = Offset(266, 25);
      for (var i = 0; i < 180; i++) {
        fur.advance(1 / 60);
      }
      fur.fillMesh(
        rect,
        sourceSize,
        animate: false,
        textureOrigin: sourceOrigin,
      );
      final still = fur.positions.toList();
      for (var i = 0; i < 180; i++) {
        fur.advance(1 / 60);
      }
      fur.fillMesh(
        rect,
        sourceSize,
        animate: false,
        textureOrigin: sourceOrigin,
      );
      expect(fur.positions, orderedEquals(still));
      for (var i = 0; i < 600 && fur.idle.tailAngle.abs() < .05; i++) {
        fur.advance(1 / 60);
      }
      expect(fur.idle.tailAngle.abs(), greaterThanOrEqualTo(.05));
      fur.fillMesh(rect, sourceSize, textureOrigin: sourceOrigin);
      final i = 65 * (FurSimulation.columns + 1) + 40;
      final hit = fur.texturePointAt(
        Offset(fur.positions[i * 2], fur.positions[i * 2 + 1]),
      );
      expect(hit, isNotNull);
      expect(
        (hit! - Offset(fur.texture[i * 2], fur.texture[i * 2 + 1])).distance,
        lessThan(.01),
      );
      expect(fur.texturePointAt(const Offset(-500, -500)), isNull);
      fur.dispose();
    },
  );
}
