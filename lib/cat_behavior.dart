import 'dart:math' as math;

enum CatMood { attentive, relaxed, sleepy }

/// Session-local comfort, with hysteresis so a boundary never flickers.
/// One breathing clock is shared by the mesh, tactile purr and audio envelope.
class CatBehavior {
  CatBehavior({this.settleRate = 1});
  final double settleRate;
  double calmness = .2;
  double breathPhase = 0;
  CatMood mood = CatMood.attentive;
  double get breath => .5 - .5 * math.cos(2 * math.pi * breathPhase);
  double get breathing => breath * 2 - 1;
  double get motionScale => 1 - .45 * calmness;

  void advance(double seconds, {required bool contact, required double speed}) {
    final dt = seconds.clamp(0.0, .25);
    final change = !contact
        ? -.012
        : speed > .8
        ? -.12
        : speed < .3
        ? .025
        : -.015;
    calmness = (calmness + change * dt * (change > 0 ? settleRate : 1)).clamp(
      0.0,
      1.0,
    );
    mood = switch (mood) {
      CatMood.attentive when calmness >= .48 => CatMood.relaxed,
      CatMood.relaxed when calmness >= .82 => CatMood.sleepy,
      CatMood.relaxed when calmness < .38 => CatMood.attentive,
      CatMood.sleepy when calmness < .7 => CatMood.relaxed,
      _ => mood,
    };
    breathPhase = (breathPhase + dt / (4.1 + 1.5 * calmness)) % 1;
  }
}
