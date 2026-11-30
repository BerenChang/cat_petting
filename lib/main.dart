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
  bool _contact = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'A LITTLE MOMENT OF CALM',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 2.5,
                    color: Color(0xFF687466),
                  ),
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Little Purr',
                          style: TextStyle(
                            fontFamily: 'Georgia',
                            fontSize: 36,
                            color: Color(0xFF293C31),
                          ),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.spa_outlined,
                      color: Color(0xFF85917D),
                      size: 24,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Slow down. Stay a little.',
                  style: TextStyle(color: Color(0xFF797B71), fontSize: 14),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      gradient: const RadialGradient(
                        radius: .85,
                        colors: [Color(0xFFECE6DA), Color(0xFFF2EEE6)],
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: CatScene(
                        haptics: _haptics,
                        sound: _sound,
                        onContact: (value) {
                          if (mounted) setState(() => _contact = value);
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    _contact ? 'That feels lovely.' : 'Gently stroke the fur',
                    style: const TextStyle(
                      color: Color(0xFF617565),
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Center(
                  child: Text(
                    'A soft coat. A slower moment.',
                    style: TextStyle(color: Color(0xFF969388), fontSize: 11),
                  ),
                ),
                SwitchListTile.adaptive(
                  key: const ValueKey('purr-sound'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Purring sound',
                    style: TextStyle(fontSize: 14),
                  ),
                  value: _sound,
                  onChanged: (value) => setState(() => _sound = value),
                ),
                SwitchListTile.adaptive(
                  key: const ValueKey('touch-feedback'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Touch feedback',
                    style: TextStyle(fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Continuous vibration while petting',
                    style: TextStyle(fontSize: 11),
                  ),
                  value: _haptics,
                  onChanged: (value) => setState(() => _haptics = value),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
