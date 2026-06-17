import 'dart:math';

import 'package:flutter/material.dart';
import 'package:otoklog/core/models/island_stamp_config.dart';
import 'package:otoklog/core/theme/app_theme.dart';
import 'package:otoklog/core/widgets/island_stamp.dart';
import 'package:otoklog/features/map/domain/entities/island_summary.dart';

// ── Passport Page Shell ───────────────────────────────────────────────────────

class PassportPage extends StatelessWidget {
  const PassportPage({super.key, required this.child, required this.pageNumber});

  final Widget child;
  final int pageNumber;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF5F0E4),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 20,
              offset: const Offset(2, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 14,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryDark.withValues(alpha: 0.25),
                    AppTheme.primaryDark.withValues(alpha: 0.08),
                    AppTheme.primaryDark.withValues(alpha: 0.18),
                  ],
                ),
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(10),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: child),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Text(
                        '$pageNumber',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.primary.withValues(alpha: 0.5),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Stamp Page ────────────────────────────────────────────────────────────────

class PassportStampPage extends StatelessWidget {
  const PassportStampPage({
    super.key,
    required this.islands,
    required this.pageNumber,
  });

  final List<IslandSummary> islands;
  final int pageNumber;

  static const _stampSize = 108.0;

  static const _anchors = [
    (0.18, 0.14),
    (0.62, 0.10),
    (0.10, 0.47),
    (0.58, 0.43),
    (0.20, 0.78),
    (0.60, 0.74),
  ];

  @override
  Widget build(BuildContext context) {
    return PassportPage(
      pageNumber: pageNumber,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;

          return Stack(
            clipBehavior: Clip.none,
            children: List.generate(islands.length, (i) {
              final island = islands[i];
              final hash = island.id.hashCode.abs();

              final rotation = passportPrng(hash, i * 4 + 0, -16.0, 16.0);
              final opacity = passportPrng(hash, i * 4 + 1, 0.60, 1.0);
              final nudgeX = passportPrng(hash, i * 4 + 2, -0.08, 0.08);
              final nudgeY = passportPrng(hash, i * 4 + 3, -0.06, 0.06);

              final anchor = _anchors[i % _anchors.length];
              final left = ((anchor.$1 + nudgeX) * w).clamp(0.0, w - _stampSize);
              final top = ((anchor.$2 + nudgeY) * h).clamp(0.0, h - _stampSize);

              return Positioned(
                left: left,
                top: top,
                child: Transform.rotate(
                  angle: rotation * pi / 180,
                  child: IslandStamp(
                    config: passportStampConfig(island),
                    size: _stampSize,
                    collected: true,
                    stampOpacity: opacity,
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

// ── Empty Stamps Page ─────────────────────────────────────────────────────────

class PassportEmptyStampsPage extends StatelessWidget {
  const PassportEmptyStampsPage({super.key, required this.pageNumber});

  final int pageNumber;

  @override
  Widget build(BuildContext context) {
    return PassportPage(
      pageNumber: pageNumber,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: 110,
            child: CustomPaint(painter: PassportEmptyStampPainter()),
          ),
          const SizedBox(height: 20),
          Text(
            'NO STAMPS YET',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 3,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary.withValues(alpha: 0.35),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Mark islands as visited\nto collect stamps',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[400],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Page Dots Indicator ───────────────────────────────────────────────────────

class PassportPageDots extends StatelessWidget {
  const PassportPageDots({
    super.key,
    required this.count,
    required this.current,
  });

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (i) {
          final active = i == current;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: active ? 20 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: active
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(3),
            ),
          );
        }),
      ),
    );
  }
}

// ── Passport Field ────────────────────────────────────────────────────────────

class PassportField extends StatelessWidget {
  const PassportField({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 7,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary.withValues(alpha: 0.45),
            ),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.primaryDark,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Island Progress Bar ───────────────────────────────────────────────────────

class PassportIslandProgressBar extends StatelessWidget {
  const PassportIslandProgressBar({
    super.key,
    required this.label,
    required this.visited,
    required this.total,
  });

  final String label;
  final int visited;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = total > 0 ? (visited / total).clamp(0.0, 1.0) : 0.0;
    final pct = (ratio * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 8,
                letterSpacing: 2,
                fontWeight: FontWeight.w700,
                color: AppTheme.primary.withValues(alpha: 0.6),
              ),
            ),
            Text(
              '$visited / $total',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: ratio),
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.easeOut,
                  builder: (context2, value, child2) => LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation(
                      AppTheme.primary.withValues(alpha: 0.65),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 30,
              child: Text(
                '$pct%',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary.withValues(alpha: 0.45),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Empty Stamp Painter ───────────────────────────────────────────────────────

class PassportEmptyStampPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 * 0.88;
    final paint = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    const dashCount = 36;
    for (int i = 0; i < dashCount; i++) {
      if (i % 2 == 0) continue;
      final a1 = (i / dashCount) * 2 * pi;
      final a2 = ((i + 0.7) / dashCount) * 2 * pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        a1,
        a2 - a1,
        false,
        paint,
      );
    }

    canvas.drawCircle(
      center,
      r * 0.82,
      Paint()
        ..color = AppTheme.primary.withValues(alpha: 0.06)
        ..style = PaintingStyle.fill,
    );

    final dotPaint = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    for (int i = -1; i <= 1; i++) {
      canvas.drawCircle(
        Offset(center.dx + i * r * 0.22, center.dy),
        r * 0.07,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(PassportEmptyStampPainter old) => false;
}

// ── Helpers ───────────────────────────────────────────────────────────────────

double passportPrng(int seed, int variation, double min, double max) {
  var s = (seed ^ (seed >> 16)) & 0x7FFFFFFF;
  s = ((s * 0x45d9f3b) ^ (variation * 0x9e3779b9)) & 0x7FFFFFFF;
  s = (s ^ (s >> 15)) & 0x7FFFFFFF;
  return min + (s % 100000) / 100000.0 * (max - min);
}

IslandStampConfig passportStampConfig(IslandSummary island) {
  const colors = [
    Color(0xFFB71C1C),
    Color(0xFF1A237E),
    Color(0xFF1B5E20),
    Color(0xFF4A148C),
    Color(0xFFBF360C),
    Color(0xFF006064),
    Color(0xFF880E4F),
    Color(0xFF37474F),
  ];
  final hash = island.id.hashCode.abs();
  final shapes = StampShape.values;
  final icons = StampIcon.values;

  return IslandStampConfig(
    id: hash,
    name: island.name,
    region: island.nameIt ?? island.nameEn ?? '',
    color: colors[hash % colors.length],
    icon: icons[hash % icons.length],
    notable: '',
    shape: shapes[hash % shapes.length],
  );
}
