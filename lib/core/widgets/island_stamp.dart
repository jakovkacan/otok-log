import 'package:flutter/material.dart';
import '../models/island_stamp_config.dart';
import 'stamp_painter.dart';

class IslandStamp extends StatelessWidget {
  final IslandStampConfig config;
  final double size;
  final bool collected;
  // When set, overrides the collected/uncollected opacity logic.
  final double? stampOpacity;

  const IslandStamp({
    super.key,
    required this.config,
    this.size = 160,
    this.collected = false,
    this.stampOpacity,
  });

  @override
  Widget build(BuildContext context) {
    final opacity = stampOpacity ?? (collected ? 1.0 : 0.25);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: StampPainter(config, opacity: opacity),
      ),
    );
  }
}
