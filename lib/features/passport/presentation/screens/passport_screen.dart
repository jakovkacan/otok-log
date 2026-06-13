import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:otoklog/core/models/island_stamp_config.dart';
import 'package:otoklog/core/theme/app_theme.dart';
import 'package:otoklog/core/widgets/island_stamp.dart';
import 'package:otoklog/features/map/domain/entities/island_summary.dart';
import 'package:otoklog/features/passport/presentation/bloc/passport_bloc.dart';
import 'package:otoklog/injection_container.dart' as di;

class PassportScreen extends StatelessWidget {
  const PassportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PassportBloc>(
      create: (_) => di.sl<PassportBloc>()..add(const PassportLoadRequested()),
      child: const _PassportView(),
    );
  }
}

class _PassportView extends StatefulWidget {
  const _PassportView();

  @override
  State<_PassportView> createState() => _PassportViewState();
}

class _PassportViewState extends State<_PassportView> {
  final _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryDark,
      body: SafeArea(
        child: BlocBuilder<PassportBloc, PassportState>(
          builder: (context, state) {
            if (state is PassportInitial || state is PassportLoadInProgress) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            }
            if (state is PassportLoadFailure) {
              return Center(
                child: Text(
                  state.message,
                  style: const TextStyle(color: Colors.white70),
                ),
              );
            }
            if (state is PassportLoadSuccess) {
              final pages = _buildPages(state);
              return Column(
                children: [
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (i) => setState(() => _currentPage = i),
                      itemCount: pages.length,
                      itemBuilder: (_, i) => pages[i],
                    ),
                  ),
                  _PageDots(count: pages.length, current: _currentPage),
                  const SizedBox(height: 12),
                ],
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  List<Widget> _buildPages(PassportLoadSuccess state) {
    final pages = <Widget>[
      _ProfilePage(
        user: state.user,
        visitedCount: state.visitedIslands.length,
        visitedInhabitedCount: state.visitedInhabitedCount,
        totalIslandCount: state.totalIslandCount,
        totalInhabitedCount: state.totalInhabitedCount,
        pageNumber: 1,
      ),
    ];

    if (state.visitedIslands.isEmpty) {
      pages.add(const _EmptyStampsPage(pageNumber: 2));
    } else {
      var pageNum = 2;
      for (var i = 0; i < state.visitedIslands.length; i += 6) {
        final chunk = state.visitedIslands.sublist(
          i,
          min(i + 6, state.visitedIslands.length),
        );
        pages.add(_StampPage(islands: chunk, pageNumber: pageNum++));
      }
    }

    return pages;
  }
}

// ── Passport Page Shell ───────────────────────────────────────────────────────

class _PassportPage extends StatelessWidget {
  const _PassportPage({required this.child, required this.pageNumber});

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
            // Binding spine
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
            // Page content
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

// ── Profile Page ─────────────────────────────────────────────────────────────

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({
    required this.user,
    required this.visitedCount,
    required this.visitedInhabitedCount,
    required this.totalIslandCount,
    required this.totalInhabitedCount,
    required this.pageNumber,
  });

  final dynamic user;
  final int visitedCount;
  final int visitedInhabitedCount;
  final int totalIslandCount;
  final int totalInhabitedCount;
  final int pageNumber;

  // Placeholder data — replace once user model has personal fields
  static const _surname = 'KAčAN';
  static const _givenName = 'JAKOV';
  static const _nationality = 'CROATIA';
  static const _sex = 'M';
  static const _favouriteIsland = 'HVAR';

  @override
  Widget build(BuildContext context) {
    final memberSince = DateFormat('MMMM yyyy').format(user.createdAt);
    final initials = ((user.displayName as String?) ?? user.email as String)
        .trim()
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();

    return _PassportPage(
      pageNumber: pageNumber,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Passport title ───────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 20,
                height: 1,
                color: AppTheme.primary.withValues(alpha: 0.4),
              ),
              const SizedBox(width: 8),
              Text(
                'ISLAND PASSPORT',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 3,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 20,
                height: 1,
                color: AppTheme.primary.withValues(alpha: 0.4),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'REPUBLIKA HRVATSKA',
              style: TextStyle(
                fontSize: 8,
                letterSpacing: 2.5,
                color: AppTheme.primary.withValues(alpha: 0.45),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // ── Photo + personal data ────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Passport-style portrait photo
              Container(
                width: 76,
                height: 98,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppTheme.primary.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 6,
                      offset: const Offset(1, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: (user.avatarUrl as String?) != null
                      ? Image.network(
                          user.avatarUrl as String,
                          fit: BoxFit.cover,
                        )
                      : ColoredBox(
                          color: AppTheme.primary.withValues(alpha: 0.07),
                          child: Center(
                            child: Text(
                              initials,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),

              // Personal data fields
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    // Row 1: name | surname
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _PassportField(
                              label: 'NAME',
                              value: _givenName,
                            ),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: _PassportField(
                              label: 'SURNAME',
                              value: _surname,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Row 2: sex | nationality
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _PassportField(
                              label: 'SEX',
                              value: _sex,
                            ),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: _PassportField(
                              label: 'NATIONALITY',
                              value: _nationality,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Row 3: favourite island
                    _PassportField(
                      label: 'FAVOURITE ISLAND',
                      value: _favouriteIsland,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Divider ──────────────────────────────────────────────
          Divider(color: AppTheme.primary.withValues(alpha: 0.15), height: 1),
          const SizedBox(height: 16),

          // ── Progress bars ────────────────────────────────────────
          _IslandProgressBar(
            label: 'INHABITED ISLANDS',
            visited: visitedInhabitedCount,
            total: totalInhabitedCount,
          ),
          const SizedBox(height: 14),
          _IslandProgressBar(
            label: 'ALL ISLANDS',
            visited: visitedCount,
            total: totalIslandCount,
          ),

          const Spacer(),

          // ── Member since ─────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 11,
                color: Colors.grey[400],
              ),
              const SizedBox(width: 5),
              Text(
                'Member since $memberSince',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[400],
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Passport field (label + value pair) ──────────────────────────────────────

class _PassportField extends StatelessWidget {
  const _PassportField({required this.label, required this.value});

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

// ── Animated island progress bar ─────────────────────────────────────────────

class _IslandProgressBar extends StatelessWidget {
  const _IslandProgressBar({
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

// ── Stamp Page ────────────────────────────────────────────────────────────────

class _StampPage extends StatelessWidget {
  const _StampPage({required this.islands, required this.pageNumber});

  final List<IslandSummary> islands;
  final int pageNumber;

  static const _stampSize = 108.0;

  // 6 base anchor points (col, row) in a loose 2×3 grid expressed as fractions
  // of the available area.  Each stamp is then nudged randomly from its anchor
  // so the result looks hand-stamped rather than aligned.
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
    return _PassportPage(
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

              final rotation = _prng(hash, i * 4 + 0, -16.0, 16.0);
              final opacity = _prng(hash, i * 4 + 1, 0.60, 1.0);
              final nudgeX = _prng(hash, i * 4 + 2, -0.08, 0.08);
              final nudgeY = _prng(hash, i * 4 + 3, -0.06, 0.06);

              final anchor = _anchors[i % _anchors.length];
              final left = ((anchor.$1 + nudgeX) * w).clamp(
                0.0,
                w - _stampSize,
              );
              final top = ((anchor.$2 + nudgeY) * h).clamp(0.0, h - _stampSize);

              return Positioned(
                left: left,
                top: top,
                child: Transform.rotate(
                  angle: rotation * pi / 180,
                  child: IslandStamp(
                    config: _stampConfigFor(island),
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

class _EmptyStampsPage extends StatelessWidget {
  const _EmptyStampsPage({required this.pageNumber});

  final int pageNumber;

  @override
  Widget build(BuildContext context) {
    return _PassportPage(
      pageNumber: pageNumber,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Faded empty stamp placeholder
          SizedBox.square(
            dimension: 110,
            child: CustomPaint(painter: _EmptyStampPainter()),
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

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.current});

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

// ── Empty stamp placeholder painter ──────────────────────────────────────────

class _EmptyStampPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 * 0.88;
    final paint = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    // Dashed outer circle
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

    // Inner circle (fill)
    canvas.drawCircle(
      center,
      r * 0.82,
      Paint()
        ..color = AppTheme.primary.withValues(alpha: 0.06)
        ..style = PaintingStyle.fill,
    );

    // Three small dots in the centre hinting at missing content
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
  bool shouldRepaint(_EmptyStampPainter old) => false;
}

// ── Deterministic pseudo-random helper ───────────────────────────────────────

/// Returns a value in [min, max] derived deterministically from [seed] and
/// [variation].  Same inputs always produce the same output — suitable for
/// laying out stamps reproducibly without storing any state.
double _prng(int seed, int variation, double min, double max) {
  // Avalanche mix so neighbouring variation indices diverge quickly.
  var s = (seed ^ (seed >> 16)) & 0x7FFFFFFF;
  s = ((s * 0x45d9f3b) ^ (variation * 0x9e3779b9)) & 0x7FFFFFFF;
  s = (s ^ (s >> 15)) & 0x7FFFFFFF;
  return min + (s % 100000) / 100000.0 * (max - min);
}

// ── Stamp config factory ──────────────────────────────────────────────────────

IslandStampConfig _stampConfigFor(IslandSummary island) {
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
