import 'package:flutter/material.dart';

import 'pet_preferences.dart';

class PetSettingsPanel extends StatelessWidget {
  const PetSettingsPanel({super.key, required this.preferences});
  final PetPreferences preferences;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: preferences,
    builder: (context, _) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Your preferences',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Close settings',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Purring sound'),
              secondary: const Icon(Icons.volume_up_outlined),
              value: preferences.sound,
              onChanged: (value) => preferences.update(sound: value),
            ),
            _level(
              'Volume',
              'purr-volume',
              preferences.volume,
              preferences.sound,
              (value) => preferences.update(volume: value),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Vibration'),
              secondary: const Icon(Icons.vibration),
              value: preferences.haptics,
              onChanged: (value) => preferences.update(haptics: value),
            ),
            _level(
              'Vibration strength',
              'haptic-strength',
              preferences.strength,
              preferences.haptics,
              (value) => preferences.update(strength: value),
            ),
            const Text(
              'Vibration works on supported iPhones. Sound follows Silent Mode.',
              style: TextStyle(fontSize: 12),
            ),
            if (preferences.saveError != null)
              Text(
                preferences.saveError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            TextButton(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: 'Little Purr',
              ),
              child: const Text('Sound credits & licenses'),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _level(
    String label,
    String keyName,
    double value,
    bool enabled,
    ValueChanged<double> changed,
  ) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          Expanded(child: Text(label)),
          Text('${(value * 100).round()}%'),
        ],
      ),
      Slider(
        key: ValueKey(keyName),
        value: value,
        onChanged: enabled ? changed : null,
        label: '${(value * 100).round()}%',
        semanticFormatterCallback: (v) => '$label ${(v * 100).round()} percent',
      ),
    ],
  );
}
