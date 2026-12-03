import 'package:cat_petting/cat_behavior.dart';
import 'package:cat_petting/petting_feedback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Purr expression shares the continuous breath and grows with comfort',
    () {
      final feedback = PettingFeedback(seed: 1)..touch(const Offset(.5, .5));
      feedback.advance(0);
      final quiet = feedback.purrGain;
      feedback.behavior.calmness = .9;
      expect(feedback.purrGain, greaterThan(quiet));
      for (var i = 0; i < 600; i++) {
        feedback.advance(1 / 60, animate: false);
        expect(feedback.purrGain, inInclusiveRange(.7, 1));
        if (i > 12) {
          expect(feedback.texture.intensity, lessThan(.29));
        }
      }
      feedback.release();
      final phase = feedback.behavior.breathPhase;
      feedback.advance(1 / 60);
      expect(feedback.behavior.breathPhase, isNot(phase));
      expect(feedback.texture.intensity, 0);
    },
  );
  test('Gentle contact relaxes then settles; brisk touch wakes gradually', () {
    final cat = CatBehavior();
    void run(int frames, bool contact, double speed) {
      for (var i = 0; i < frames; i++) {
        cat.advance(1 / 60, contact: contact, speed: speed);
      }
    }

    run(12 * 60, true, .12);
    expect(cat.mood, CatMood.relaxed);
    run(15 * 60, true, .1);
    expect(cat.mood, CatMood.sleepy);
    expect(cat.motionScale, lessThan(.65));
    run(5 * 60, true, 1.2);
    expect(cat.mood, CatMood.attentive);
    run(90 * 60, false, 0);
    expect(cat.calmness, 0);
  });

  test('Mood boundaries have hysteresis and breathing stays continuous', () {
    final cat = CatBehavior()..calmness = .479;
    cat.advance(.1, contact: true, speed: .1);
    expect(cat.mood, CatMood.relaxed);
    cat.calmness = .47;
    cat.advance(.1, contact: false, speed: 0);
    expect(cat.mood, CatMood.relaxed);
    final before = cat.breath;
    cat.advance(1 / 60, contact: true, speed: .1);
    expect((cat.breath - before).abs(), lessThan(.02));
    expect(cat.breath, inInclusiveRange(0, 1));
  });

  test('Nuzzle timing is reproducible per seed, varies, and pauses between gestures', () {
    final a = PettingFeedback(seed: 1)..touch(const Offset(.4, .2));
    final b = PettingFeedback(seed: 1)..touch(const Offset(.4, .2));
    final c = PettingFeedback(seed: 99)..touch(const Offset(.4, .2));
    var different = false;
    var starts = 0;
    var wasActive = false;
    var previousEnd = -100.0;
    for (var i = 0; i < 40 * 60; i++) {
      for (final f in [a, b, c]) {
        f.advance(1 / 60);
      }
      expect(a.nuzzle.amount, b.nuzzle.amount);
      different |= (a.nuzzle.amount - c.nuzzle.amount).abs() > .02;
      if (a.nuzzle.active && !wasActive) {
        expect(i / 60 - previousEnd, greaterThanOrEqualTo(7));
        starts++;
      }
      if (!a.nuzzle.active && wasActive) previousEnd = i / 60;
      wasActive = a.nuzzle.active;
    }
    expect(different, true);
    expect(starts, inInclusiveRange(2, 4));
    a.release();
    expect(a.nuzzle.active, false);
  });
}
