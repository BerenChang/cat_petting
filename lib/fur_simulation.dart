import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'cat_idle_motion.dart';
import 'cat_behavior.dart';
import 'cat_companion.dart';
import 'petting_feedback.dart';

/// A damped spring field: contact drags nearby fur, then relaxes over time.
class FurSimulation extends ChangeNotifier {
  FurSimulation({
    int? idleSeed,
    this.nuzzle,
    this.behavior,
    this.anatomy = const CatAnatomy(),
    double activity = 1,
  }) : idle = CatIdleMotion(seed: idleSeed, activity: activity) {
    for (var i = 0; i < count; i++) {
      final u = (i % (columns + 1)) / columns;
      final v = (i ~/ (columns + 1)) / rows;
      _u[i] = u;
      _v[i] = v;
      _torso[i] = math.exp(
        -((u - .5) * (u - .5) / .08 + (v - .43) * (v - .43) / .06),
      );
      _ridge[i] = math.sin(u * 133 + v * 81);
      _grain[i] = math.sin(u * 390 + v * 74) * .0008;
      _nuzzleWeights[i] = CatNuzzleMotion.weightAt(Offset(u, v));
    }
  }
  final CatIdleMotion idle;
  final CatNuzzleMotion? nuzzle;
  final CatBehavior? behavior;
  final CatAnatomy anatomy;
  static const columns = 48;
  static const rows = 72;
  static const count = (columns + 1) * (rows + 1);
  final dx = Float64List(count);
  final dy = Float64List(count);
  final vx = Float64List(count);
  final vy = Float64List(count);
  final raisedCoat = Float64List(count);
  final positions = Float32List(count * 2);
  final texture = Float32List(count * 2);
  final colors = Int32List(count);
  final _u = Float64List(count), _v = Float64List(count);
  final _torso = Float64List(count), _ridge = Float64List(count);
  final _grain = Float64List(count), _nuzzleWeights = Float64List(count);
  List<CatIdleAttachment> _attachments = [];
  Size? _textureSize;
  Offset? _textureOrigin;
  bool _settled = true;
  bool get settled => _settled;
  late final Uint16List indices = _indices();
  Offset? contact;
  double time = 0;

  static Uint16List _indices() {
    final result = Uint16List(columns * rows * 6);
    var index = 0;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < columns; x++) {
        final a = y * (columns + 1) + x;
        for (final vertex in [
          a,
          a + 1,
          a + columns + 1,
          a + 1,
          a + columns + 2,
          a + columns + 1,
        ]) {
          result[index++] = vertex;
        }
      }
    }
    return result;
  }

  void stroke(Offset point, Offset delta) {
    contact = point;
    final movement = delta.distance > .055
        ? delta / delta.distance * .055
        : delta;
    idle.reactToStroke(point, movement);
    // Hair grows from head towards rump; the curved tail fans to the right.
    final coat = Offset(point.dy > .72 ? .45 : (point.dx - .5) * .25, 1);
    final direction = movement.distance == 0
        ? 0.0
        : (movement.dx * coat.dx + movement.dy * coat.dy) /
              (movement.distance * coat.distance);
    final against = math.max(0.0, -direction);
    final drag = .4 + against * 1.05;
    if (movement != Offset.zero) _settled = false;
    final minX = ((point.dx - .2) * columns).ceil().clamp(1, columns - 1);
    final maxX = ((point.dx + .2) * columns).floor().clamp(1, columns - 1);
    final minY = ((point.dy - .2) * rows).ceil().clamp(1, rows - 1);
    final maxY = ((point.dy + .2) * rows).floor().clamp(1, rows - 1);
    for (var y = minY; y <= maxY; y++) {
      for (var x = minX; x <= maxX; x++) {
        final i = y * (columns + 1) + x;
        final distance = (Offset(_u[i], _v[i]) - point).distanceSquared;
        if (distance > .04) continue;
        final weight = math.exp(-distance / .009);
        raisedCoat[i] =
            (raisedCoat[i] +
                    movement.distance *
                        weight *
                        (against * 24 - math.max(0.0, direction) * 32))
                .clamp(0.0, 1.0);
        dx[i] = (dx[i] + movement.dx * weight * drag).clamp(-.028, .028);
        dy[i] = (dy[i] + movement.dy * weight * drag).clamp(-.028, .028);
        vx[i] += movement.dx * weight * 3;
        vy[i] += movement.dy * weight * 3;
      }
    }
  }

  void release() {
    contact = null;
    notifyListeners();
  }

  void advance(double seconds) {
    final dt = seconds.clamp(0.0, 1 / 30);
    time += dt;
    idle.advance(dt, relaxation: behavior?.calmness ?? 0);
    var allSettled = true;
    for (var i = 0; !_settled && i < count; i++) {
      raisedCoat[i] *= math.exp(-dt * 1.6);
      vx[i] += (-110 * dx[i] - 17 * vx[i]) * dt;
      vy[i] += (-110 * dy[i] - 17 * vy[i]) * dt;
      dx[i] = (dx[i] + vx[i] * dt).clamp(-.035, .035);
      dy[i] = (dy[i] + vy[i] * dt).clamp(-.035, .035);
      if (dx[i].abs() > 1e-7 ||
          dy[i].abs() > 1e-7 ||
          vx[i].abs() > 1e-6 ||
          vy[i].abs() > 1e-6 ||
          raisedCoat[i] > 1e-6) {
        allSettled = false;
      }
    }
    if (!_settled && allSettled) {
      _settled = true;
      for (final field in [dx, dy, vx, vy, raisedCoat]) {
        field.fillRange(0, count, 0);
      }
    }
    notifyListeners();
  }

  void fillMesh(
    Rect rect,
    Size imageSize, {
    bool animate = true,
    Offset textureOrigin = Offset.zero,
  }) {
    if (_textureSize != imageSize || _textureOrigin != textureOrigin) {
      _textureSize = imageSize;
      _textureOrigin = textureOrigin;
      _attachments = List.generate(count, (i) {
        final source = Offset(
          textureOrigin.dx + _u[i] * imageSize.width,
          textureOrigin.dy + _v[i] * imageSize.height,
        );
        texture[i * 2] = source.dx;
        texture[i * 2 + 1] = source.dy;
        return CatIdleAttachment(source, anatomy: anatomy);
      });
    }
    final breathing = animate
        ? (behavior?.breathing ?? math.sin(time * math.pi / 2.1))
        : 0.0;
    final leftEar = animate ? idle.leftEarAngle : 0.0;
    final rightEar = animate ? idle.rightEarAngle : 0.0;
    final tailAngle = animate ? idle.tailAngle : 0.0;
    final lean = animate ? nuzzle?.lean ?? Offset.zero : Offset.zero;
    final idleActive =
        leftEar.abs() > .000001 ||
        rightEar.abs() > .000001 ||
        tailAngle.abs() > .000001;
    for (var y = 0; y <= rows; y++) {
      for (var x = 0; x <= columns; x++) {
        final i = y * (columns + 1) + x;
        final u = _u[i];
        final v = _v[i];
        final torso = _torso[i];
        var px = u + dx[i] + (u - .5) * breathing * .009 * torso;
        var py = v + dy[i] + breathing * .0018 * torso;
        if (lean != Offset.zero) {
          px += lean.dx * _nuzzleWeights[i];
          py += lean.dy * _nuzzleWeights[i];
        }
        var shade = 1.0;
        // A raised coat catches alternating light along the photographed fur;
        // a following head-to-tail stroke smooths this field back down.
        final ridge = _ridge[i];
        px += raisedCoat[i] * ridge * .0035;
        py -= raisedCoat[i] * (.003 + ridge * .0015);
        shade -= raisedCoat[i] * (.075 + .06 * ridge);
        if (contact != null) {
          final relative = Offset(u, v) - contact!;
          final influence = math.exp(-relative.distanceSquared / .006);
          // Compression and an irregular, direction-sensitive fur ridge.
          final grain = _grain[i];
          px += relative.dx * influence * -.045 + grain * influence;
          py += relative.dy * influence * -.045;
          shade -= influence * .055;
        }
        if (idleActive) {
          final shift = _attachments[i].displacement(
            leftEar,
            rightEar,
            tailAngle,
          );
          px += shift.dx / imageSize.width;
          py += shift.dy / imageSize.height;
        }
        positions[i * 2] = rect.left + px * rect.width;
        positions[i * 2 + 1] = rect.top + py * rect.height;
        final c = (255 * shade).round().clamp(0, 255);
        colors[i] = (0xFF000000 | c << 16 | c << 8 | c).toSigned(32);
      }
    }
  }

  /// Map a touch through the rendered triangles, so swishing ears/tail and
  /// compressed fur remain touchable at their current onscreen position.
  Offset? texturePointAt(Offset point) {
    for (var triangle = 0; triangle < indices.length; triangle += 3) {
      final a = indices[triangle];
      final b = indices[triangle + 1];
      final c = indices[triangle + 2];
      final ax = positions[a * 2], ay = positions[a * 2 + 1];
      final bx = positions[b * 2], by = positions[b * 2 + 1];
      final cx = positions[c * 2], cy = positions[c * 2 + 1];
      if (point.dx < math.min(ax, math.min(bx, cx)) ||
          point.dx > math.max(ax, math.max(bx, cx)) ||
          point.dy < math.min(ay, math.min(by, cy)) ||
          point.dy > math.max(ay, math.max(by, cy))) {
        continue;
      }
      final determinant = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);
      if (determinant.abs() < .000001) continue;
      final wa =
          ((by - cy) * (point.dx - cx) + (cx - bx) * (point.dy - cy)) /
          determinant;
      final wb =
          ((cy - ay) * (point.dx - cx) + (ax - cx) * (point.dy - cy)) /
          determinant;
      final wc = 1 - wa - wb;
      if (wa < -.00001 || wb < -.00001 || wc < -.00001) continue;
      return Offset(
        wa * texture[a * 2] + wb * texture[b * 2] + wc * texture[c * 2],
        wa * texture[a * 2 + 1] +
            wb * texture[b * 2 + 1] +
            wc * texture[c * 2 + 1],
      );
    }
    return null;
  }
}
