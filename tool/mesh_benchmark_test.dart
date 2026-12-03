// Run: flutter test tool/mesh_benchmark_test.dart --reporter expanded
// Host CPU comparison only; this does not measure iPhone GPU, battery or heat.
import 'dart:convert';

import 'package:cat_petting/fur_simulation.dart';
import 'package:cat_petting/petting_feedback.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Compare sustained mesh CPU work', () {
    final results = <String, Object>{};
    for (final moving in [false, true]) {
      final feedback = PettingFeedback(seed: 1);
      final fur = FurSimulation(
        idleSeed: 1,
        nuzzle: feedback.nuzzle,
        behavior: feedback.behavior,
      );
      final samples = <int>[];
      for (var i = 0; i < 660; i++) {
        final watch = Stopwatch()..start();
        if (moving) {
          final point = Offset(.5, .45 + .06 * (i % 60) / 60);
          fur.stroke(point, const Offset(0, .001));
          feedback.touch(
            point,
            movement: const Offset(0, .001),
            seconds: 1 / 60,
          );
        }
        feedback.advance(1 / 60);
        fur.advance(1 / 60);
        fur.fillMesh(
          const Rect.fromLTWH(0, 0, 220, 580),
          const Size(557, 1505),
          textureOrigin: const Offset(266, 25),
        );
        if (moving) fur.texturePointAt(const Offset(110, 280));
        watch.stop();
        if (i >= 60) samples.add(watch.elapsedMicroseconds);
      }
      samples.sort();
      results[moving ? 'stroking' : 'idle'] = {
        'frames': samples.length,
        'median_us': samples[samples.length ~/ 2],
        'p95_us': samples[(samples.length * .95).floor()],
        'total_us': samples.reduce((a, b) => a + b),
      };
      fur.dispose();
    }
    // Visible in CI/terminal, without device-specific pass/fail thresholds.
    // ignore: avoid_print
    print('MESH_BENCHMARK ${jsonEncode(results)}');
  });
}
