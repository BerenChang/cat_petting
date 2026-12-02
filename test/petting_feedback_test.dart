import 'package:cat_petting/fur_simulation.dart';
import 'package:cat_petting/petting_feedback.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void hold(PettingFeedback feedback, int frames, {bool animate = true}) {
  for (var i = 0; i < frames; i++) {
    feedback.advance(1 / 60, animate: animate);
  }
}

PettingFeedback stroke(Offset point, double velocity, {int hz = 60}) {
  final feedback = PettingFeedback()..touch(point);
  for (var i = 0; i < hz; i++) {
    feedback.touch(point, movement: Offset(0, velocity / hz), seconds: 1 / hz);
    feedback.advance(1 / hz, animate: false);
  }
  return feedback;
}

void main() {
  test('Contact has a brief soft envelope then only a low-sharpness purr', () {
    final feedback = PettingFeedback()..touch(const Offset(.5, .5));
    hold(feedback, 5);
    expect(feedback.texture.intensity, greaterThan(.33));
    expect(feedback.texture.sharpness, 0);
    hold(feedback, 35);
    expect(feedback.texture.intensity, inInclusiveRange(.19, .27));
    expect(feedback.friction, 0);
    expect(feedback.nuzzle.active, false);
  });

  test('Friction follows velocity, coat direction and not input frequency', () {
    const back = Offset(.5, .5);
    final slow = stroke(back, .08);
    final fast = stroke(back, .9);
    final fast120 = stroke(back, .9, hz: 120);
    final against = stroke(back, -.9);
    expect(fast.friction, greaterThan(slow.friction * 1.5));
    expect(fast.texture.sharpness, greaterThan(slow.texture.sharpness));
    expect(fast120.friction, closeTo(fast.friction, .035));
    expect(against.friction, greaterThan(fast.friction));
    hold(fast, 15, animate: false);
    expect(
      fast.friction,
      0,
      reason: 'No more move events means no fur friction',
    );
    expect(fast.texture.sharpness, 0);
    // Resuming slowly must not inherit the previous fast stroke's velocity.
    fast.touch(back, movement: const Offset(0, .0003), seconds: 1 / 60);
    fast.advance(1 / 60, animate: false);
    expect(fast.speed, lessThan(.02));
  });

  test('Five anatomical regions differ in motion, share the resting purr', () {
    const points = [
      Offset(.5, .14),
      Offset(.5, .3),
      Offset(.5, .5),
      Offset(.75, .5),
      Offset(.6, .85),
    ];
    expect(points.map(catTouchRegion), CatTouchRegion.values);
    final feedback = points.map((p) => stroke(p, .5)).toList();
    expect(feedback[0].friction, lessThan(feedback[1].friction));
    expect(feedback[1].friction, lessThan(feedback[2].friction));
    expect(feedback[3].friction, lessThan(feedback[2].friction));
    expect(feedback[2].friction, lessThan(feedback[4].friction));
    expect(
      feedback[0].texture.sharpness,
      lessThan(feedback[4].texture.sharpness),
    );
    for (final f in feedback) {
      hold(f, 30, animate: false);
      expect(f.friction, 0);
      expect(f.texture.sharpness, 0);
      expect(f.texture.intensity, feedback.first.texture.intensity);
    }
  });

  test('Nuzzle animation and added haptics use exactly the same envelope', () {
    final feedback = PettingFeedback()..touch(const Offset(.3, .2));
    final resting = PettingFeedback()..touch(const Offset(.3, .2));
    final fur = FurSimulation(idleSeed: 1, nuzzle: feedback.nuzzle);
    final still = FurSimulation(idleSeed: 1);
    var presses = 0;
    var rising = false;
    var previous = 0.0;
    for (var i = 0; i < 600; i++) {
      feedback.advance(1 / 60);
      resting.advance(1 / 60, animate: false);
      expect(
        feedback.texture.intensity - resting.texture.intensity,
        closeTo(feedback.nuzzle.amount * .2, 1e-10),
      );
      final amount = feedback.nuzzle.amount;
      if (amount < previous && rising) presses++;
      rising = amount > previous;
      previous = amount;
      if (amount > .2) {
        fur.fillMesh(
          const Rect.fromLTWH(0, 0, 300, 600),
          const Size(600, 1200),
        );
        still.fillMesh(
          const Rect.fromLTWH(0, 0, 300, 600),
          const Size(600, 1200),
        );
        final head = 14 * (FurSimulation.columns + 1) + 24;
        expect(fur.positions[head * 2], lessThan(still.positions[head * 2]));
        final mapped = fur.texturePointAt(
          Offset(fur.positions[head * 2], fur.positions[head * 2 + 1]),
        );
        expect(mapped, isNotNull);
        expect(
          (mapped! - Offset(fur.texture[head * 2], fur.texture[head * 2 + 1]))
              .distance,
          lessThan(.01),
        );
        final root = 60 * (FurSimulation.columns + 1) + 24;
        expect(fur.positions[root * 2], still.positions[root * 2]);
      }
    }
    expect(
      presses,
      2,
      reason: 'Two presses, then a seven-second quiet cooldown',
    );
    feedback.release();
    expect(feedback.nuzzle.displacement(const Offset(.5, .2)), Offset.zero);
    expect(feedback.texture.intensity, 0);
    fur.dispose();
    still.dispose();
  });

  test('Reduced motion, tail contact and fast strokes suppress nuzzling', () {
    final reduced = PettingFeedback()..touch(const Offset(.5, .2));
    final tail = PettingFeedback()..touch(const Offset(.6, .85));
    hold(reduced, 600, animate: false);
    hold(tail, 600);
    expect(reduced.nuzzle.amount, 0);
    expect(reduced.nuzzle.active, false);
    expect(tail.nuzzle.active, false);
    final feedback = PettingFeedback()..touch(const Offset(.5, .2));
    hold(feedback, 195);
    expect(feedback.nuzzle.amount, greaterThan(0));
    feedback.touch(
      const Offset(.5, .2),
      movement: const Offset(0, .1),
      seconds: .03,
    );
    feedback.advance(1 / 60);
    expect(feedback.nuzzle.active, false);
    feedback.release();
    hold(feedback, 300);
    expect(feedback.texture.intensity, 0);
    expect(feedback.friction, 0);
    feedback.touch(const Offset(.5, .5));
    feedback.advance(1 / 60);
    expect(feedback.friction, 0);
    expect(feedback.nuzzle.active, false);
  });

  test('Jitter stays quiet and long layered contact remains bounded', () {
    final feedback = PettingFeedback()..touch(const Offset(.5, .5));
    for (var i = 0; i < 60; i++) {
      feedback.touch(
        const Offset(.5, .5),
        movement: const Offset(.00005, 0),
        seconds: 1 / 60,
      );
      feedback.advance(1 / 60);
      expect(feedback.friction, 0);
    }
    for (var i = 0; i < 2400; i++) {
      feedback.touch(
        const Offset(.6, .8),
        movement: const Offset(0, -.08),
        seconds: 1 / 60,
      );
      feedback.advance(1 / 60);
      expect(feedback.texture.intensity, inInclusiveRange(0, .82));
      expect(feedback.texture.sharpness, inInclusiveRange(0, .55));
    }
  });
}
