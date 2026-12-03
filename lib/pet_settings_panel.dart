import 'package:flutter/material.dart';

import 'pet_preferences.dart';
import 'cat_companion.dart';

class PetSettingsPanel extends StatelessWidget {
  const PetSettingsPanel({super.key, required this.preferences});
  final PetPreferences preferences;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: preferences,
    builder: (context, _) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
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
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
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
                    const SizedBox(height: 24),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Your cat',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final cat in CatCompanion.values) ...[
                          if (cat.index > 0) const SizedBox(width: 10),
                          Expanded(
                            child: _choice(
                              context,
                              keyName: 'cat-${cat.name}',
                              label: cat.label,
                              description: cat.description,
                              asset: cat.asset,
                              selected: preferences.cat == cat,
                              cat: true,
                              onTap: () => preferences.update(cat: cat),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 22),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Favorite spot',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final setting in PetSetting.values) ...[
                          if (setting.index > 0) const SizedBox(width: 10),
                          Expanded(
                            child: _choice(
                              context,
                              keyName: 'setting-${setting.name}',
                              label: setting.label,
                              asset: setting.asset,
                              selected: preferences.setting == setting,
                              onTap: () => preferences.update(setting: setting),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (preferences.saveError != null)
                      Text(
                        preferences.saveError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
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
          ],
        ),
      ),
    ),
  );

  Widget _choice(
    BuildContext context, {
    required String keyName,
    required String label,
    required String asset,
    required bool selected,
    required VoidCallback onTap,
    String? description,
    bool cat = false,
  }) => Semantics(
    button: true,
    selected: selected,
    label: '$label${description == null ? '' : ', $description'}',
    child: Material(
      color: selected ? const Color(0xFFE4EADF) : const Color(0xFFF4F1EA),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? const Color(0xFF617565) : const Color(0xFFD6D6CB),
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey(keyName),
        onTap: onTap,
        child: ExcludeSemantics(
          child: Column(
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: cat ? 110 : 70,
                    width: double.infinity,
                    child: Image.asset(
                      asset,
                      fit: cat ? BoxFit.contain : BoxFit.cover,
                      cacheHeight:
                          ((cat ? 110 : 70) *
                                  MediaQuery.devicePixelRatioOf(context))
                              .round(),
                      errorBuilder: (_, _, _) =>
                          Icon(cat ? Icons.pets : Icons.spa_outlined),
                    ),
                  ),
                  if (selected)
                    const Positioned(
                      top: 7,
                      right: 7,
                      child: Icon(
                        Icons.check_circle,
                        size: 21,
                        color: Color(0xFF365540),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
                child: Column(
                  children: [
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (description != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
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
