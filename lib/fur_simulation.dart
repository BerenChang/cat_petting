import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'cat_idle_motion.dart';
import 'petting_feedback.dart';

/// A damped spring field: contact drags nearby fur, then relaxes over time.
class FurSimulation extends ChangeNotifier {
  FurSimulation({int? idleSeed, this.nuzzle})
    : idle = CatIdleMotion(seed: idleSeed);
  final CatIdleMotion idle;
  final CatNuzzleMotion? nuzzle;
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
    for (var y = 1; y < rows; y++) {
      for (var x = 1; x < columns; x++) {
        final i = y * (columns + 1) + x;
        final distance = (Offset(x / columns, y / rows) - point).distance;
        if (distance > .2) continue;
        final weight = math.exp(-distance * distance / .009);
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
  }

  void advance(double seconds) {
    final dt = seconds.clamp(0.0, 1 / 30);
    time += dt;
    idle.advance(dt);
    for (var i = 0; i < count; i++) {
      raisedCoat[i] *= math.exp(-dt * 1.6);
      vx[i] += (-110 * dx[i] - 17 * vx[i]) * dt;
      vy[i] += (-110 * dy[i] - 17 * vy[i]) * dt;
      dx[i] = (dx[i] + vx[i] * dt).clamp(-.035, .035);
      dy[i] = (dy[i] + vy[i] * dt).clamp(-.035, .035);
    }
    notifyListeners();
  }

  void fillMesh(
    Rect rect,
    Size imageSize, {
    bool animate = true,
    Offset textureOrigin = Offset.zero,
  }) {
    final breathing = animate ? math.sin(time * math.pi / 2.1) : 0.0;
    final leftEar = animate ? idle.leftEarAngle : 0.0;
    final rightEar = animate ? idle.rightEarAngle : 0.0;
    final tailAngle = animate ? idle.tailAngle : 0.0;
    final idleActive =
        leftEar.abs() > .000001 ||
        rightEar.abs() > .000001 ||
        tailAngle.abs() > .000001;
    for (var y = 0; y <= rows; y++) {
      for (var x = 0; x <= columns; x++) {
        final i = y * (columns + 1) + x;
        final u = x / columns;
        final v = y / rows;
        final torso = math.exp(
          -((u - .5) * (u - .5) / .08 + (v - .43) * (v - .43) / .06),
        );
        var px = u + dx[i] + (u - .5) * breathing * .009 * torso;
        var py = v + dy[i] + breathing * .0018 * torso;
        if (animate && nuzzle != null) {
          final lean = nuzzle!.displacement(Offset(u, v));
          px += lean.dx;
          py += lean.dy;
        }
        var shade = 1.0;
        // A raised coat catches alternating light along the photographed fur;
        // a following head-to-tail stroke smooths this field back down.
        final ridge = math.sin(u * 133 + v * 81);
        px += raisedCoat[i] * ridge * .0035;
        py -= raisedCoat[i] * (.003 + ridge * .0015);
        shade -= raisedCoat[i] * (.075 + .06 * ridge);
        if (contact != null) {
          final relative = Offset(u, v) - contact!;
          final influence = math.exp(-relative.distanceSquared / .006);
          // Compression and an irregular, direction-sensitive fur ridge.
          final grain = math.sin(u * 390 + v * 74) * .0008;
          px += relative.dx * influence * -.045 + grain * influence;
          py += relative.dy * influence * -.045;
          shade -= influence * .055;
        }
        if (idleActive) {
          final shift = idle.displacement(
            Offset(
              textureOrigin.dx + u * imageSize.width,
              textureOrigin.dy + v * imageSize.height,
            ),
            leftEar: leftEar,
            rightEar: rightEar,
            tail: tailAngle,
          );
          px += shift.dx / imageSize.width;
          py += shift.dy / imageSize.height;
        }
        positions[i * 2] = rect.left + px * rect.width;
        positions[i * 2 + 1] = rect.top + py * rect.height;
        texture[i * 2] = textureOrigin.dx + u * imageSize.width;
        texture[i * 2 + 1] = textureOrigin.dy + v * imageSize.height;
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
