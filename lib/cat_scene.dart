import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'fur_simulation.dart';
import 'purr_haptics.dart';
import 'purr_audio.dart';
import 'petting_feedback.dart';

/// Ignore transparent asset margins when fitting the cat, preserving soft fur
/// edges with a small source-space gutter. Sampling still uses the original PNG.
Rect catContentBounds(int width, int height, ByteData? pixels) {
  final full = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  if (pixels == null) return full;
  var left = width;
  var top = height;
  var right = -1;
  var bottom = -1;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      if (pixels.getUint8((y * width + x) * 4 + 3) <= 16) continue;
      if (x < left) left = x;
      if (x > right) right = x;
      if (y < top) top = y;
      if (y > bottom) bottom = y;
    }
  }
  if (right < left) return full;
  return Rect.fromLTRB(
    left.toDouble(),
    top.toDouble(),
    right + 1.0,
    bottom + 1.0,
  ).inflate(18).intersect(full);
}

/// Own the texture and its shader for the entire scene, not a single frame.
/// CanvasKit in Flutter 3.47 also owns the Image handle supplied to ImageShader,
/// so give it a clone. Disposing the shader must not invalidate the source image.
class CatTexture {
  CatTexture(this.image, {Rect? sourceRect})
    : sourceRect =
          sourceRect ??
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
  final ui.Image image;
  final Rect sourceRect;
  late final ui.ImageShader shader = ui.ImageShader(
    kIsWeb ? image.clone() : image,
    TileMode.clamp,
    TileMode.clamp,
    Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
    filterQuality: FilterQuality.medium,
  );

  void dispose() {
    shader.dispose();
    image.dispose();
  }
}

class CatScene extends StatefulWidget {
  const CatScene({
    super.key,
    required this.haptics,
    required this.onContact,
    this.sound = true,
    this.audio,
    this.volume = .65,
    this.hapticStrength = .5,
  });
  final bool haptics;
  final bool sound;
  final PurrAudio? audio;
  final double volume;
  final double hapticStrength;
  final ValueChanged<bool> onContact;
  @override
  State<CatScene> createState() => _CatSceneState();
}

class _CatSceneState extends State<CatScene>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _feedback = PettingFeedback();
  late final _fur = FurSimulation(nuzzle: _feedback.nuzzle);
  final _haptics = PurrHaptics();
  late final PurrAudio _audio;
  late final Ticker _ticker;
  Duration? _lastFrame;
  CatTexture? _texture;
  ui.Image? get _image => _texture?.image;
  ByteData? _pixels;
  String? _error;
  int? _pointer;
  Offset? _previous;
  Offset? _previousScreen;
  Duration? _previousEventTime;
  double _catHeight = 1;
  double _hapticElapsed = 0;
  bool _contact = false;
  bool _animate = true;

  @override
  void initState() {
    super.initState();
    _audio = widget.audio ?? PurrAudio();
    _audio.setVolume(widget.volume);
    _haptics.setIntensity(widget.hapticStrength);
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker((elapsed) {
      final dt = _lastFrame == null
          ? 1 / 60
          : (elapsed - _lastFrame!).inMicroseconds / 1e6;
      _lastFrame = elapsed;
      _feedback.advance(dt, animate: _animate);
      _hapticElapsed += dt;
      if (_contact && widget.haptics && _hapticElapsed >= 1 / 30) {
        _hapticElapsed = 0;
        _haptics.setTexture(_feedback.texture);
      }
      _fur.advance(dt);
    });
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await rootBundle.load('assets/cats/black-overhead.png');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      codec.dispose();
      final pixels = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() {
        _texture = CatTexture(
          frame.image,
          sourceRect: catContentBounds(
            frame.image.width,
            frame.image.height,
            pixels,
          ),
        );
        _pixels = pixels;
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load your cat.');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate = !MediaQuery.disableAnimationsOf(context);
    if (TickerMode.valuesOf(context).enabled) {
      if (!_ticker.isActive) _ticker.start();
    } else {
      _ticker.stop();
      _lastFrame = null;
      _release();
      _audio.setActive(false, immediate: true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _lastFrame = null;
      if (!_ticker.isActive && TickerMode.valuesOf(context).enabled) {
        _ticker.start();
      }
    } else {
      _ticker.stop();
      _lastFrame = null;
      _release();
      _audio.setActive(false, immediate: true);
    }
  }

  void _setContact(bool value) {
    if (value == _contact) return;
    _contact = value;
    if (value) {
      _feedback.advance(0, animate: _animate);
      if (widget.haptics) _haptics.setTexture(_feedback.texture);
      _hapticElapsed = 0;
    } else {
      _feedback.release();
    }
    _haptics.setActive(value && widget.haptics);
    _audio.setActive(value && widget.sound);
    widget.onContact(value);
  }

  @override
  void didUpdateWidget(CatScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.volume != widget.volume) _audio.setVolume(widget.volume);
    if (oldWidget.hapticStrength != widget.hapticStrength) {
      _haptics.setIntensity(widget.hapticStrength);
    }
    if (oldWidget.haptics != widget.haptics) {
      if (widget.haptics && _contact) {
        _haptics.setTexture(_feedback.texture);
      }
      _haptics.setActive(_contact && widget.haptics);
    }
    if (oldWidget.sound != widget.sound) {
      _audio.setActive(_contact && widget.sound, immediate: !widget.sound);
    }
  }

  void _leaveCat() {
    _previous = null;
    _previousScreen = null;
    _previousEventTime = null;
    _fur.release();
    _setContact(false);
  }

  void _release() {
    _pointer = null;
    _leaveCat();
  }

  void _pet(PointerEvent event) {
    if (_image == null) return;
    final source = _texture!.sourceRect;
    final sample = _fur.texturePointAt(event.localPosition);
    if (sample == null) {
      _leaveCat();
      return;
    }
    final point = Offset(
      (sample.dx - source.left) / source.width,
      (sample.dy - source.top) / source.height,
    );
    var hit = point.dx > 0 && point.dx < 1 && point.dy > 0 && point.dy < 1;
    if (hit && _pixels != null) {
      final x = (source.left + point.dx * source.width).floor().clamp(
        0,
        _image!.width - 1,
      );
      final y = (source.top + point.dy * source.height).floor().clamp(
        0,
        _image!.height - 1,
      );
      hit = _pixels!.getUint8((y * _image!.width + x) * 4 + 3) > 100;
    }
    if (!hit) {
      _leaveCat();
      return;
    }
    _fur.stroke(point, _previous == null ? Offset.zero : point - _previous!);
    final seconds = _previousEventTime == null
        ? 0.0
        : (event.timeStamp - _previousEventTime!).inMicroseconds / 1e6;
    _feedback.touch(
      point,
      movement: _previousScreen == null
          ? Offset.zero
          : (event.localPosition - _previousScreen!) / _catHeight,
      seconds: seconds,
    );
    _previous = point;
    _previousScreen = event.localPosition;
    _previousEventTime = event.timeStamp;
    _setContact(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _haptics.dispose();
    _audio.dispose();
    _ticker.dispose();
    _fur.dispose();
    _texture?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final imageSize = _image == null
          ? const Size(1024, 1536)
          : _texture!.sourceRect.size;
      final fitted = applyBoxFit(
        BoxFit.contain,
        imageSize,
        bounds.biggest * .98,
      );
      final rect = Alignment.center.inscribe(
        fitted.destination,
        Offset.zero & bounds.biggest,
      );
      _catHeight = rect.height > 0 ? rect.height : 1;
      return Semantics(
        label: 'Photorealistic black cat viewed from above. Stroke the fur to pet.',
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              if (_pointer != null) return;
              _pointer = event.pointer;
              _pet(event);
            },
            onPointerMove: (event) {
              if (_pointer == event.pointer) _pet(event);
            },
            onPointerUp: (event) {
              if (_pointer == event.pointer) _release();
            },
            onPointerCancel: (event) {
              if (_pointer == event.pointer) _release();
            },
            child: RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: RealisticCatPainter(
                      texture: _texture,
                      rect: rect,
                      fur: _fur,
                      animate: _animate,
                    ),
                  ),
                  if (_image == null && _error == null)
                    const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  if (_error != null)
                    Center(
                      child: TextButton(
                        onPressed: _load,
                        child: Text('$_error Tap to retry.'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class RealisticCatPainter extends CustomPainter {
  RealisticCatPainter({
    required this.texture,
    required this.rect,
    required this.fur,
    required this.animate,
  }) : super(repaint: fur);
  final CatTexture? texture;
  final Rect rect;
  final FurSimulation fur;
  final bool animate;

  @override
  void paint(Canvas canvas, Size size) {
    if (texture == null) return;
    final source = texture!.sourceRect;
    fur.fillMesh(
      rect,
      source.size,
      animate: animate,
      textureOrigin: source.topLeft,
    );
    final mesh = ui.Vertices.raw(
      ui.VertexMode.triangles,
      fur.positions,
      textureCoordinates: fur.texture,
      colors: fur.colors,
      indices: fur.indices,
    );
    canvas.drawVertices(
      mesh,
      BlendMode.modulate,
      Paint()
        ..shader = texture!.shader
        ..isAntiAlias = true,
    );
    mesh.dispose();
  }

  @override
  bool shouldRepaint(RealisticCatPainter old) =>
      old.texture != texture || old.rect != rect || old.animate != animate;
}
