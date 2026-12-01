import 'dart:async';

import 'package:cat_petting/main.dart';
import 'package:cat_petting/cat_scene.dart';
import 'package:cat_petting/pet_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

final class DelayedStore extends InMemorySharedPreferencesAsync {
  DelayedStore() : super.empty();
  final gate = Completer<List<String>?>();
  @override
  Future<List<String>?> getStringList(
    String key,
    SharedPreferencesOptions options,
  ) => gate.future;
}

void main() {
  test(
    'Preferences survive a new model and rapid changes retain the last value',
    () async {
      final first = PetPreferences();
      await first.load();
      final changes = <Future<void>>[];
      for (var i = 0; i < 30; i++) {
        changes.add(first.update(volume: i / 30));
      }
      changes.add(
        first.update(sound: false, haptics: false, strength: .2, volume: .4),
      );
      await Future.wait(changes);
      first.dispose();
      final second = PetPreferences();
      await second.load();
      expect(second.sound, false);
      expect(second.haptics, false);
      expect(second.volume, .4);
      expect(second.strength, .2);
      second.dispose();
    },
  );

  test('A slow initial read cannot overwrite a toggle', () async {
    final store = DelayedStore();
    SharedPreferencesAsyncPlatform.instance = store;
    final preferences = PetPreferences();
    final loading = preferences.load();
    await preferences.update(sound: false);
    store.gate.complete(['true', 'true', '.1', '.1']);
    await loading;
    expect(preferences.sound, false);
    expect(preferences.volume, .65);
    preferences.dispose();
  });

  testWidgets(
    'Small settings panel updates scene levels and keeps haptics optional',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final preferences = PetPreferences();
      await tester.pumpWidget(
        MaterialApp(home: PettingScreen(preferences: preferences)),
      );
      await tester.tap(find.byKey(const ValueKey('pet-settings')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Your preferences'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final volume = tester.widget<Slider>(
        find.byKey(const ValueKey('purr-volume')),
      );
      volume.onChanged!(.3);
      final strength = tester.widget<Slider>(
        find.byKey(const ValueKey('haptic-strength')),
      );
      strength.onChanged!(.8);
      await tester.pump();
      final scene = tester.widget<CatScene>(find.byType(CatScene));
      expect(scene.volume, .3);
      expect(scene.hapticStrength, .8);
      await tester.tap(find.text('Vibration'));
      await tester.pump();
      expect(tester.widget<CatScene>(find.byType(CatScene)).haptics, false);
      expect(
        tester
            .widget<Slider>(find.byKey(const ValueKey('haptic-strength')))
            .onChanged,
        isNull,
      );
      await tester.tap(find.byTooltip('Close settings'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Your preferences'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      preferences.dispose();
    },
  );
}
