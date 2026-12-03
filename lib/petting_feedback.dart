import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'cat_behavior.dart';
import 'cat_companion.dart';

enum CatTouchRegion { head, neck, back, flank, tail }

/// Coordinates follow the fitted, alpha-tested artwork: head above, tail below.
CatTouchRegion catTouchRegion(Offset point) {
  if (point.dy < .23) return CatTouchRegion.head;
  if (point.dy < .36) return CatTouchRegion.neck;
  if (point.dy > .73) return CatTouchRegion.tail;
  if ((point.dx - .5).abs() > .19) return CatTouchRegion.flank;
  return CatTouchRegion.back;
}

class HapticTexture {
  const HapticTexture(this.intensity, this.sharpness);
  static const silent = HapticTexture(0, 0);
  final double intensity;
  final double sharpness;
}

/// Two gentle presses toward the hand, with quiet time between invitations.
/// The renderer and haptic mixer read the very same envelope.
class CatNuzzleMotion {
  CatNuzzleMotion({int? seed, this.pace = 1}) : _random = math.Random(seed) {
    _wait = (2.6 + _random.nextDouble() * .6) * pace;
  }
  final double pace;
  final math.Random _random;
  late double _wait;
  double _duration = 2.4;
  Offset? target;
  double amount = 0;
  double _quiet = 0;
  double _elapsed = 0;
  double _cooldown = 0;
  bool get active => target != null;

  void reset() {
    target = null;
    amount = _quiet = _elapsed = _cooldown = 0;
  }

  void advance(
    double dt,
    Offset? contact,
    double speed, {
    bool enabled = true,
    double calmness = .2,
  }) {
    if (!enabled || contact == null || contact.dy > .68 || speed > .8) {
      reset();
      return;
    }
    _cooldown = math.max(0, _cooldown - dt);
    if (!active) {
      _quiet = speed < .25 ? _quiet + dt : 0;
      if (_quiet < _wait || _cooldown > 0) return;
      target = contact;
      _elapsed = 0;
      _quiet = 0;
      _duration = 2.2 + _random.nextDouble() * .6 + calmness * .25;
    }
    _elapsed += dt;
    final progress = (_elapsed / _duration).clamp(0.0, 1.0);
    amount =
        math.pow(math.sin(math.pi * progress), 2).toDouble() *
        math.pow(math.sin(2 * math.pi * progress), 2).toDouble();
    if (progress >= 1) {
      target = null;
      amount = 0;
      _cooldown = (7 + _random.nextDouble() * 4 + calmness * 2) * pace;
      _wait = (2.6 + _random.nextDouble() * 1.2) * pace;
    }
  }

  Offset displacement(Offset point) {
    return lean * weightAt(point);
  }

  Offset get lean {
    if (target == null || amount == 0) return Offset.zero;
    final side = target!.dx < .5 ? -1.0 : 1.0;
    return Offset(side * .038, (target!.dy - .25) * .025) * amount;
  }

  static double weightAt(Offset point) {
    // Neck/shoulders remain anchored while the head and upper body lean.
    return math.exp(
          -math.pow((point.dx - .5) / .42, 2) -
              math.pow((point.dy - .2) / .32, 2),
        ) *
        (1 - point.dy / .68).clamp(0.0, 1.0);
  }
}

/// A quiet purr under a soft contact envelope, speed-driven grain and nuzzling.
/// Motion uses screen distance / rendered cat height, independent of mesh motion
/// and pointer event frequency. No pointer events means friction decays to zero.
class PettingFeedback {
  PettingFeedback({int? seed, this.companion = CatCompanion.midnight})
    : nuzzle = CatNuzzleMotion(seed: seed, pace: companion.nuzzlePace),
      behavior = CatBehavior(settleRate: companion.settleRate);
  final CatCompanion companion;
  final CatBehavior behavior;
  final CatNuzzleMotion nuzzle;
  Offset? _point;
  double _age = 0;
  double _motionAge = 1;
  double _speed = 0;
  double _grainPhase = 0;
  double _roughness = 1;
  double _crispness = .2;
  double _against = 0;
  HapticTexture texture = HapticTexture.silent;
  double friction = 0;
  double get speed => _motionAge >= .16
      ? 0
      : _speed * math.exp(-math.max(0, _motionAge - .04) * 24);
  CatTouchRegion get region => catTouchRegion(_point ?? const Offset(.5, .5));
  bool get active => _point != null;
  double get purrGain => .7 + .18 * behavior.calmness + .12 * behavior.breath;

  void touch(
    Offset point, {
    Offset movement = Offset.zero,
    double seconds = 0,
  }) {
    if (!active) {
      _age = 0;
      _motionAge = 1;
      _speed = 0;
      _grainPhase = 0;
      _against = 0;
      nuzzle.reset();
    }
    _point = point;
    if (seconds > 0 && movement.distance > .0001) {
      if (_motionAge >= .16) _speed = 0;
      final measured = (movement.distance / seconds).clamp(0.0, 2.5);
      final blend = 1 - math.exp(-seconds * 35);
      _speed += (measured - _speed) * blend;
      _motionAge = 0;
      final coat = Offset(point.dy > .72 ? .45 : (point.dx - .5) * .25, 1);
      _against = math.max(
        0,
        -(movement.dx * coat.dx + movement.dy * coat.dy) /
            (movement.distance * coat.distance),
      );
    }
  }

  void release() {
    _point = null;
    _speed = friction = 0;
    nuzzle.reset();
    texture = HapticTexture.silent;
  }

  void advance(double seconds, {bool animate = true}) {
    final dt = seconds.clamp(0.0, .25);
    behavior.advance(dt, contact: active, speed: speed);
    if (!active) return;
    _age += dt;
    _motionAge += dt;
    final velocity = speed;
    nuzzle.advance(
      dt,
      _point,
      velocity,
      enabled: animate,
      calmness: behavior.calmness,
    );
    final (roughness, crispness) = switch (region) {
      CatTouchRegion.head => (.62, .08),
      CatTouchRegion.neck => (.8, .13),
      CatTouchRegion.back => (1.0, .23),
      CatTouchRegion.flank => (.78, .17),
      CatTouchRegion.tail => (1.18, .34),
    };
    final blend = 1 - math.exp(-dt * 16);
    _roughness += (roughness - _roughness) * blend;
    _crispness += (crispness - _crispness) * blend;
    final motion = ((velocity - .012) / .95).clamp(0.0, 1.0);
    _grainPhase =
        (_grainPhase + dt * 2 * math.pi * (3 + 8 * motion)) % (2 * math.pi);
    friction =
        math.sqrt(motion) *
        .28 *
        companion.coatGrip *
        _roughness *
        (1 + .22 * _against) *
        (.78 + .22 * math.sin(_grainPhase));
    final contact = _age < .18 ? .13 * math.sin(math.pi * _age / .18) : 0.0;
    final purr =
        .2 +
        .025 * behavior.calmness +
        .025 * behavior.breath +
        .022 * math.sin(_age * 2 * math.pi * 3.7);
    // Soft cap leaves room for layers even at the user's maximum strength.
    texture = HapticTexture(
      (purr + contact + friction + nuzzle.amount * .2).clamp(0.0, .82),
      (math.sqrt(motion) * (_crispness + .1 * _against)).clamp(0.0, .55),
    );
  }
}
