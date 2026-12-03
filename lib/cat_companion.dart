import 'package:flutter/painting.dart';

/// Original-image attachment coordinates; fitting never changes anatomy.
class CatAnatomy {
  const CatAnatomy({
    this.leftBase = const Offset(421, 195),
    this.leftCenter = const Offset(405, 110),
    this.rightBase = const Offset(603, 195),
    this.rightCenter = const Offset(625, 108),
    this.tailRoot = const Offset(505, 1020),
    this.tailTip = const Offset(785, 1510),
  });
  final Offset leftBase, leftCenter, rightBase, rightCenter, tailRoot, tailTip;
}

enum CatCompanion {
  midnight(
    'Midnight',
    'Gentle companion',
    'assets/cats/black-overhead.png',
    settleRate: 1,
    activity: 1,
    coatGrip: 1,
    nuzzlePace: 1,
    anatomy: CatAnatomy(),
  ),
  mist(
    'Mist',
    'Curious companion',
    'assets/cats/silver-overhead.png',
    settleRate: .8,
    activity: 1.12,
    coatGrip: .88,
    nuzzlePace: .85,
    anatomy: CatAnatomy(
      leftBase: Offset(422, 198),
      leftCenter: Offset(405, 112),
      rightBase: Offset(605, 198),
      rightCenter: Offset(625, 110),
      tailRoot: Offset(510, 1025),
      tailTip: Offset(785, 1510),
    ),
  );

  const CatCompanion(
    this.label,
    this.description,
    this.asset, {
    required this.settleRate,
    required this.activity,
    required this.coatGrip,
    required this.nuzzlePace,
    required this.anatomy,
  });
  final String label, description, asset;
  final double settleRate, activity, coatGrip, nuzzlePace;
  final CatAnatomy anatomy;
}

enum PetSetting {
  home('Warm home', 'assets/backgrounds/warm-home.png'),
  sage('Sage linen', 'assets/backgrounds/sage-linen.png');

  const PetSetting(this.label, this.asset);
  final String label, asset;
}
