import 'dart:ui' as ui;

import 'package:cat_petting/cat_scene.dart';
import 'package:cat_petting/fur_simulation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Real cat texture survives repeated paints and strokes', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final bytes = await rootBundle.load('assets/cats/black-overhead.png');
      final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      final source = catContentBounds(
        image.width,
        image.height,
        await image.toByteData(format: ui.ImageByteFormat.rawRgba),
      );
      expect(
        source.width,
        lessThan(image.width * .7),
        reason: 'Transparent side margins must not shrink the cat',
      );
      final texture = CatTexture(image, sourceRect: source);
      final fur = FurSimulation();
      for (var frame = 0; frame < 8; frame++) {
        if (frame > 0) fur.stroke(const Offset(.5, .5), const Offset(.01, .01));
        fur.advance(1 / 60);
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        RealisticCatPainter(
          texture: texture,
          rect: const Rect.fromLTWH(0, 0, 200, 300),
          fur: fur,
          animate: true,
        ).paint(canvas, const Size(200, 300));
        final picture = recorder.endRecording();
        final rendered = await picture.toImage(200, 300);
        final pixels = (await rendered.toByteData())!;
        expect(
          pixels.getUint8((150 * 200 + 100) * 4 + 3),
          greaterThan(100),
          reason: 'The cat must remain visible on frame $frame',
        );
        rendered.dispose();
        picture.dispose();
      }
      texture.dispose();
      fur.dispose();
    });
  });
}
