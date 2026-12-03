import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'cat_companion.dart';

/// Quiet pauses, independent ear flicks and occasional relaxed tail swishes.
/// Random choices are made only when a gesture begins, never per mesh vertex.
class CatIdleMotion {
  CatIdleMotion({int? seed, this.activity = 1}) : _random = math.Random(seed) {
    _left.nextAt = .8 + _random.nextDouble() * 2;
    _right.nextAt = 1.8 + _random.nextDouble() * 3;
    _tail.nextAt = 1.2 + _random.nextDouble() * 2.5;
  }
  final math.Random _random;
  final double activity;
  final _left = _IdleGesture();
  final _right = _IdleGesture();
  final _tail = _IdleGesture();
  final _leftReaction = _IdleGesture();
  final _rightReaction = _IdleGesture();
  final _tailReaction = _IdleGesture();
  double _nextReaction = 0;
  double time = 0;
  double _relaxation = 0;
  double get leftEarAngle =>
      (_left.value(time) + _leftReaction.value(time)).clamp(-.3, .3) *
      (1 - .4 * _relaxation) *
      activity;
  double get rightEarAngle =>
      (_right.value(time) + _rightReaction.value(time)).clamp(-.3, .3) *
      (1 - .4 * _relaxation) *
      activity;
  double get tailAngle =>
      (_tail.value(time, swish: true) + _tailReaction.value(time, swish: true))
          .clamp(-.42, .42) *
      (1 - .4 * _relaxation) *
      activity;

  /// React to a moving stroke, with pauses so continuous input cannot reset
  /// the gesture every frame. Coordinates use the fitted texture (head at top).
  void reactToStroke(Offset point, Offset delta) {
    if (delta.distance < .0005 || time < _nextReaction) return;
    _nextReaction = time + 1.1 + _random.nextDouble() * .8;
    if (point.dy < .25) {
      final ear = point.dx < .5 ? _leftReaction : _rightReaction;
      ear.trigger(time, .65, point.dx < .5 ? -.19 : .19);
    } else {
      _tailReaction.trigger(
        time,
        point.dy > .7 ? 2.1 : 3.2,
        (point.dx < .5 ? -1 : 1) * (point.dy > .7 ? .34 : .19),
      );
    }
  }

  void advance(double dt, {double relaxation = 0}) {
    _relaxation = relaxation.clamp(0.0, 1.0);
    time += dt * (1 - .2 * _relaxation);
    _left.update(time, _random, ear: true);
    _right.update(time, _random, ear: true);
    _tail.update(time, _random, ear: false);
  }

  /// Anatomy is specified in the original 1024 x 1536 texture, independent of
  /// transparent-margin fitting. The ears rotate around their attached bases;
  /// tail bending increases progressively from its stationary root.
  Offset displacement(
    Offset source, {
    required double leftEar,
    required double rightEar,
    required double tail,
  }) => CatIdleAttachment(source).displacement(leftEar, rightEar, tail);
}

/// Anatomy weights depend on texture coordinates, not animation frames.
class CatIdleAttachment {
  CatIdleAttachment(this.source, {this.anatomy = const CatAnatomy()}) {
    _left = _earWeight(source, anatomy.leftCenter);
    _right = _earWeight(source, anatomy.rightCenter);
    final progress =
        ((source.dy - anatomy.tailRoot.dy) /
                (anatomy.tailTip.dy - anatomy.tailRoot.dy))
            .clamp(0.0, 1.0);
    final curve = math.pow(progress, 1.6).toDouble();
    final distance =
        (source.dx -
            (anatomy.tailRoot.dx +
                (anatomy.tailTip.dx - anatomy.tailRoot.dx) * curve)) /
        150;
    final weight = math.exp(-distance * distance);
    _tailX = 380 * curve * weight;
    _tailY = -45 * progress * progress * weight;
  }
  final Offset source;
  final CatAnatomy anatomy;
  late final double _left, _right, _tailX, _tailY;

  static double _earWeight(Offset source, Offset center) {
    final ex = (source.dx - center.dx) / 85;
    final ey = (source.dy - center.dy) / 110;
    final distance = ex * ex + ey * ey;
    if (distance >= 2.5) return 0;
    return math.exp(-distance * 1.5) * (1 - distance / 2.5);
  }

  Offset displacement(double left, double right, double tail) {
    var shift = Offset(tail * _tailX, tail.abs() * _tailY);
    if (_left > 0 && left.abs() > .000001) {
      shift += _rotate(anatomy.leftBase, left * _left);
    }
    if (_right > 0 && right.abs() > .000001) {
      shift += _rotate(anatomy.rightBase, right * _right);
    }
    return shift;
  }

  Offset _rotate(Offset base, double rotation) {
    final relative = source - base;
    return Offset(
      (math.cos(rotation) - 1) * relative.dx - math.sin(rotation) * relative.dy,
      math.sin(rotation) * relative.dx + (math.cos(rotation) - 1) * relative.dy,
    );
  }
}

class _IdleGesture {
  double nextAt = 0;
  double start = -100;
  double duration = 1;
  double amplitude = 0;

  void trigger(double time, double seconds, double amount) {
    start = time;
    duration = seconds;
    amplitude = amount;
  }

  void update(double time, math.Random random, {required bool ear}) {
    if (time < nextAt) return;
    start = time;
    duration = ear
        ? .38 + random.nextDouble() * .48
        : 2.6 + random.nextDouble() * 1.8;
    amplitude =
        (ear
            ? .12 + random.nextDouble() * .12
            : .25 + random.nextDouble() * .13) *
        (random.nextBool() ? 1 : -1);
    nextAt =
        start +
        duration +
        (ear ? 2.0 + random.nextDouble() * 6 : 2.5 + random.nextDouble() * 6);
  }

  double value(double time, {bool swish = false}) {
    final progress = (time - start) / duration;
    if (progress <= 0 || progress >= 1) return 0;
    final envelope = math.pow(math.sin(math.pi * progress), 2).toDouble();
    return amplitude *
        envelope *
        (swish ? math.sin(2 * math.pi * progress) : 1);
  }
}
