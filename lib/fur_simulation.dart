import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A damped spring field: contact drags nearby fur, then relaxes over time.
class FurSimulation extends ChangeNotifier {
  static const columns = 48;
  static const rows = 72;
  static const count = (columns + 1) * (rows + 1);
  final dx = Float64List(count);
  final dy = Float64List(count);
  final vx = Float64List(count);
  final vy = Float64List(count);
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
    for (var y = 1; y < rows; y++) {
      for (var x = 1; x < columns; x++) {
        final i = y * (columns + 1) + x;
        final distance = (Offset(x / columns, y / rows) - point).distance;
        if (distance > .2) continue;
        final weight = math.exp(-distance * distance / .009);
        dx[i] = (dx[i] + movement.dx * weight * .65).clamp(-.028, .028);
        dy[i] = (dy[i] + movement.dy * weight * .65).clamp(-.028, .028);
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
    for (var i = 0; i < count; i++) {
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
        var shade = 1.0;
        if (contact != null) {
          final relative = Offset(u, v) - contact!;
          final influence = math.exp(-relative.distanceSquared / .006);
          // Compression and an irregular, direction-sensitive fur ridge.
          final grain = math.sin(u * 390 + v * 74) * .0008;
          px += relative.dx * influence * -.045 + grain * influence;
          py += relative.dy * influence * -.045;
          shade -= influence * .055;
        }
        final tail = math.exp(
          -((u - .61) * (u - .61) / .02 + (v - .84) * (v - .84) / .025),
        );
        if (animate) px += math.sin(time * 1.4) * .004 * tail;
        positions[i * 2] = rect.left + px * rect.width;
        positions[i * 2 + 1] = rect.top + py * rect.height;
        texture[i * 2] = textureOrigin.dx + u * imageSize.width;
        texture[i * 2 + 1] = textureOrigin.dy + v * imageSize.height;
        final c = (255 * shade).round().clamp(0, 255);
        colors[i] = (0xFF000000 | c << 16 | c << 8 | c).toSigned(32);
      }
    }
  }
}
