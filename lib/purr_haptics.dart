import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One start per contact and one stop per release. No tap timers or pulses.
class PurrHaptics {
  static const channel = MethodChannel('little_purr/haptics');
  bool _active = false;
  Future<void> _pending = Future<void>.value();
  double? _intensity;

  Future<void> setIntensity(double value) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      return Future<void>.value();
    }
    final level = value.clamp(0.0, 1.0);
    if (_intensity == level) return _pending;
    _intensity = level;
    _pending = _pending.then((_) async {
      try {
        await channel.invokeMethod<bool>('setIntensity', level);
      } on MissingPluginException {
        debugPrint('Vibration strength needs the updated iOS build.');
      } on PlatformException catch (error) {
        debugPrint('Haptics unavailable: ${error.code}');
      }
    });
    return _pending;
  }

  Future<void> setActive(bool active) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      return Future<void>.value();
    }
    if (_active == active) return _pending;
    _active = active;
    // Preserve ordering even if a finger lifts while the engine is starting.
    _pending = _pending.then((_) async {
      try {
        await channel.invokeMethod<bool>('setActive', active);
      } on MissingPluginException {
        debugPrint('Continuous haptics need the updated iOS build.');
      } on PlatformException catch (error) {
        debugPrint('Haptics unavailable: ${error.code}');
      }
    });
    return _pending;
  }

  Future<void> dispose() => setActive(false);
}
