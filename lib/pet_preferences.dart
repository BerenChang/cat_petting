import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One stored snapshot keeps rapid slider/toggle changes ordered.
class PetPreferences extends ChangeNotifier {
  PetPreferences({SharedPreferencesAsync? storage})
    : _storage = storage ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _storage;
  bool sound = true;
  bool haptics = true;
  double volume = .65;
  double strength = .5;
  int _revision = 0;
  bool _disposed = false;
  Future<void> _writes = Future<void>.value();
  String? saveError;

  Future<void> load() async {
    final revision = _revision;
    try {
      final data = await _storage.getStringList('pet.preferences.v1');
      // A slow initial read must never overwrite a new user action.
      if (_disposed ||
          revision != _revision ||
          data == null ||
          data.length != 4) {
        return;
      }
      sound = data[0] == 'true';
      haptics = data[1] == 'true';
      volume = _bounded(data[2], .65);
      strength = _bounded(data[3], .5);
      notifyListeners();
    } catch (error) {
      debugPrint('Preferences unavailable: $error');
    }
  }

  static double _bounded(String value, double fallback) {
    final parsed = double.tryParse(value);
    return parsed != null && parsed.isFinite
        ? parsed.clamp(0.0, 1.0)
        : fallback;
  }

  Future<void> update({
    bool? sound,
    bool? haptics,
    double? volume,
    double? strength,
  }) {
    this.sound = sound ?? this.sound;
    this.haptics = haptics ?? this.haptics;
    this.volume = volume?.clamp(0.0, 1.0) ?? this.volume;
    this.strength = strength?.clamp(0.0, 1.0) ?? this.strength;
    _revision++;
    saveError = null;
    final snapshot = [
      '${this.sound}',
      '${this.haptics}',
      '${this.volume}',
      '${this.strength}',
    ];
    notifyListeners();
    _writes = _writes
        .then((_) => _storage.setStringList('pet.preferences.v1', snapshot))
        .catchError((Object error) {
          debugPrint('Could not save preferences: $error');
          if (!_disposed) {
            saveError = 'Could not save settings on this device.';
            notifyListeners();
          }
        });
    return _writes;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
