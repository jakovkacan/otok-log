import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../models/island_stamp_config.dart';

abstract final class StampIconMapper {
  static IconData iconFor(StampIcon stamp) => switch (stamp) {
    StampIcon.lighthouse => PhosphorIconsLight.lighthouse,
    StampIcon.anchor     => PhosphorIconsLight.anchor,
    StampIcon.castle     => PhosphorIconsLight.castleTurret,
    StampIcon.church     => PhosphorIconsLight.church,
    StampIcon.cave       => PhosphorIconsLight.caretCircleDoubleDown,
    StampIcon.beach      => PhosphorIconsLight.treePalm,
    StampIcon.olive      => PhosphorIconsLight.orange,
    StampIcon.vineyard   => PhosphorIconsLight.wine,
    StampIcon.ruins      => PhosphorIconsLight.bank,
    StampIcon.pine       => PhosphorIconsLight.treeEvergreen,
    StampIcon.salt       => PhosphorIconsLight.sailboat,
    StampIcon.generic    => PhosphorIconsLight.waves,
  };
}
