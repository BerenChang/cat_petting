// Run with: flutter build web -t tool/browser_smoke.dart --output build/browser-check
// Browser-visible integration checks, independent of the legacy Chrome test runner.
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:cat_petting/cat_scene.dart';
import 'package:cat_petting/fur_simulation.dart';

void main() => runApp(const MaterialApp(home: BrowserSmoke()));

class BrowserSmoke extends StatefulWidget {
  const BrowserSmoke({super.key});
  @override
  State<BrowserSmoke> createState() => _BrowserSmokeState();
}

class _BrowserSmokeState extends State<BrowserSmoke> {
  final _scene = GlobalKey();
  bool _contact = false;
  String _status = 'Running browser checks...';
  final _errors = <String>[];
  final _passed = <String>[];
  void Function(FlutterErrorDetails)? _previousError;

  @override
  void initState() {
    super.initState();
    _previousError = FlutterError.onError;
    FlutterError.onError = (details) {
      _errors.add(details.exceptionAsString());
    };
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  void _check(bool result, String message) {
    if (!result) throw StateError(message);
    _passed.add(message);
  }

  Future<void> _frame() async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<void> _run() async {
    CatTexture? texture;
    try {
      final data = await rootBundle.load('assets/cats/black-overhead.png');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      texture = CatTexture((await codec.getNextFrame()).image);
      codec.dispose();
      final fur = FurSimulation();
      int? initialColor;
      var changed = false;
      for (var i = 0; i < 60; i++) {
        if (i > 0) fur.stroke(const Offset(.5, .5), const Offset(.008, .008));
        fur.advance(1 / 60);
        final recorder = ui.PictureRecorder();
        RealisticCatPainter(
          texture: texture,
          rect: const Rect.fromLTWH(0, 0, 200, 300),
          fur: fur,
          animate: true,
        ).paint(Canvas(recorder), const Size(200, 300));
        final picture = recorder.endRecording();
        final rendered = await picture.toImage(200, 300);
        final pixels = (await rendered.toByteData())!;
        final center = (150 * 200 + 100) * 4;
        if (pixels.getUint8(center + 3) < 100) {
          throw StateError('Cat invisible on frame $i');
        }
        initialColor ??= pixels.getUint32(center);
        changed = changed || pixels.getUint32(center) != initialColor;
        rendered.dispose();
        picture.dispose();
      }
      _check(true, '60 consecutive textured frames remain visible');
      _check(changed, 'Stroking changes rendered pixels');
      _check(texture.image.width == 1024, 'Shader keeps source image alive');
      texture.dispose();
      texture = null;
      fur.dispose();

      RenderCustomPaint? catPaint;
      for (var attempt = 0; attempt < 150; attempt++) {
        void visit(RenderObject object) {
          if (object is RenderCustomPaint &&
              object.painter is RealisticCatPainter &&
              (object.painter! as RealisticCatPainter).texture != null) {
            catPaint = object;
          }
          object.visitChildren(visit);
        }

        visit(_scene.currentContext!.findRenderObject()!);
        if (catPaint != null) break;
        await _frame();
      }
      _check(catPaint != null, 'Scene loads the bundled cat');
      final paint = catPaint!.painter! as RealisticCatPainter;
      final origin = catPaint!.localToGlobal(Offset.zero);
      final center = origin + paint.rect.center;
      final outside = origin + const Offset(1, 1);
      final binding = GestureBinding.instance;
      binding.handlePointerEvent(
        PointerDownEvent(pointer: 7, position: outside),
      );
      await _frame();
      _check(!_contact, 'Transparent background ignores contact');
      binding.handlePointerEvent(PointerUpEvent(pointer: 7, position: outside));
      binding.handlePointerEvent(
        PointerDownEvent(pointer: 8, position: center),
      );
      await _frame();
      _check(_contact, 'Touching real fur starts petting');
      for (var i = 1; i <= 12; i++) {
        binding.handlePointerEvent(
          PointerMoveEvent(
            pointer: 8,
            position: center + Offset(i.toDouble() * 2, i.toDouble()),
            delta: const Offset(2, 1),
            timeStamp: Duration(milliseconds: i * 30),
          ),
        );
        await _frame();
      }
      _check(
        paint.fur.dx.any((value) => value.abs() > .0001),
        'Dragging deforms the live mesh',
      );
      binding.handlePointerEvent(
        PointerCancelEvent(pointer: 8, position: center),
      );
      await _frame();
      _check(
        !_contact && paint.fur.contact == null,
        'Pointer cancellation releases contact',
      );
      binding.handlePointerEvent(
        PointerDownEvent(pointer: 9, position: center),
      );
      await _frame();
      if (!mounted) return;
      final reducedMotion = MediaQuery.disableAnimationsOf(context);
      var nuzzled = false;
      for (var i = 0; i < 140; i++) {
        await _frame();
        if (paint.fur.nuzzle!.amount > .12) {
          nuzzled = true;
          break;
        }
      }
      _check(
        reducedMotion ? !nuzzled : nuzzled,
        reducedMotion
            ? 'Reduced motion suppresses nuzzling'
            : 'Held contact animates a nuzzle',
      );
      binding.handlePointerEvent(PointerUpEvent(pointer: 9, position: center));
      await _frame();
      _check(
        !_contact && paint.fur.nuzzle!.amount == 0,
        'Pointer release ends petting and nuzzling',
      );
      for (var i = 0; i < 20; i++) {
        await _frame();
      }
      _check(_errors.isEmpty, 'No Flutter rendering exceptions');
      if (mounted) {
        setState(() => _status = 'PASS: ${_passed.length} browser checks');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _status = 'FAIL: $error\n${_errors.take(2).join('\n')}');
      }
    } finally {
      texture?.dispose();
    }
  }

  @override
  void dispose() {
    FlutterError.onError = _previousError;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF6F3ED),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Text(
              _status,
              style: TextStyle(
                fontSize: 16,
                color: _status.startsWith('FAIL') ? Colors.red : Colors.green,
              ),
            ),
          ),
          Expanded(
            child: CatScene(
              key: _scene,
              haptics: false,
              onContact: (value) {
                _contact = value;
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              _passed.join(' | '),
              style: const TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    ),
  );
}
