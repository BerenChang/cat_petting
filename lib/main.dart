import 'package:flutter/material.dart';

import 'cat_scene.dart';

void main() => runApp(const CatPettingApp());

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
  const PettingScreen({super.key});
  @override
  State<PettingScreen> createState() => _PettingScreenState();
}

class _PettingScreenState extends State<PettingScreen> {
  bool _haptics = true;
  bool _sound = true;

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
    body: SafeArea(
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
                      onPressed: () => setState(() => _sound = !_sound),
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
                      onPressed: () => setState(() => _haptics = !_haptics),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: CatScene(
                  haptics: _haptics,
                  sound: _sound,
                  onContact: (_) {},
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
