import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'cat_scene.dart';
import 'pet_preferences.dart';
import 'pet_settings_panel.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      ['Real cat recordings'],
      'Purring Cat — Bertie, by Jim Mowatt. Public domain.\n'
      'https://commons.wikimedia.org/wiki/File:Purring_cat_bertie.ogg\n\n'
      'Whiskers’ purr, by Adam Cuerden. Public domain.\n'
      'https://commons.wikimedia.org/wiki/File:Whiskers%27_purr.ogg\n\n'
      'Edited, filtered, looped and layered into three variations for Little Purr.',
    );
  });
  runApp(const CatPettingApp());
}

class CatPettingApp extends StatelessWidget {
  const CatPettingApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Little Purr',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF617565)),
      scaffoldBackgroundColor: const Color(0xFFF6F3ED),
    ),
    home: const PettingScreen(),
  );
}

class PettingScreen extends StatefulWidget {
  const PettingScreen({super.key, this.preferences});
  final PetPreferences? preferences;
  @override
  State<PettingScreen> createState() => _PettingScreenState();
}

class _PettingScreenState extends State<PettingScreen> {
  late final PetPreferences _preferences;
  bool get _haptics => _preferences.haptics;
  bool get _sound => _preferences.sound;
  bool _settingsOpen = false;

  @override
  void initState() {
    super.initState();
    _preferences = widget.preferences ?? PetPreferences();
    _preferences.addListener(_changed);
    _preferences.load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _preferences.removeListener(_changed);
    if (widget.preferences == null) _preferences.dispose();
    super.dispose();
  }

  Future<void> _settings() async {
    setState(() => _settingsOpen = true);
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => PetSettingsPanel(preferences: _preferences),
      );
    } finally {
      if (mounted) setState(() => _settingsOpen = false);
    }
  }

  Widget _toggle({
    required String keyName,
    required String label,
    required String tooltip,
    required bool enabled,
    required IconData icon,
    required IconData selectedIcon,
    required VoidCallback onPressed,
  }) => Semantics(
    label: label,
    toggled: enabled,
    child: IconButton(
      key: ValueKey(keyName),
      tooltip: tooltip,
      isSelected: enabled,
      icon: Icon(icon),
      selectedIcon: Icon(selectedIcon),
      onPressed: onPressed,
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: enabled
            ? const Color(0xFF365540)
            : const Color(0xFF8C8C82),
        backgroundColor: enabled ? const Color(0xFFE4EADF) : Colors.transparent,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          _preferences.setting.asset,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFF1E5D3)),
        ),
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 140,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xE6F6F1E6), Color(0x00F6F1E6)],
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 8, 2),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Little Purr',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 24,
                              color: Color(0xFF293C31),
                            ),
                          ),
                        ),
                        _toggle(
                          keyName: 'purr-sound',
                          label: 'Purring sound',
                          tooltip: _sound ? 'Mute purring' : 'Enable purring',
                          enabled: _sound,
                          icon: Icons.volume_off_outlined,
                          selectedIcon: Icons.volume_up_rounded,
                          onPressed: () => _preferences.update(sound: !_sound),
                        ),
                        const SizedBox(width: 6),
                        _toggle(
                          keyName: 'touch-feedback',
                          label: 'Vibration',
                          tooltip: _haptics
                              ? 'Disable vibration'
                              : 'Enable vibration',
                          enabled: _haptics,
                          icon: Icons.smartphone_outlined,
                          selectedIcon: Icons.vibration_rounded,
                          onPressed: () =>
                              _preferences.update(haptics: !_haptics),
                        ),
                        IconButton(
                          key: const ValueKey('pet-settings'),
                          tooltip: 'Settings',
                          onPressed: _settings,
                          icon: const Icon(Icons.tune_rounded),
                          style: IconButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TickerMode(
                      enabled: !_settingsOpen,
                      child: CatScene(
                        companion: _preferences.cat,
                        haptics: _haptics,
                        sound: _sound,
                        volume: _preferences.volume,
                        hapticStrength: _preferences.strength,
                        onContact: (_) {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
