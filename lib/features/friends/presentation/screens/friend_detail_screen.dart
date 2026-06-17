import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:otoklog/core/services/geojson/geojson_island_index.dart';
import 'package:otoklog/core/theme/app_theme.dart';
import 'package:otoklog/features/auth/domain/entities/user.dart';
import 'package:otoklog/features/map/domain/entities/island_summary.dart';
import 'package:otoklog/features/passport/presentation/widgets/passport_widgets.dart';
import 'package:otoklog/injection_container.dart' as di;

class FriendDetailScreen extends StatefulWidget {
  const FriendDetailScreen({super.key, required this.user});

  final User user;

  @override
  State<FriendDetailScreen> createState() => _FriendDetailScreenState();
}

class _FriendDetailScreenState extends State<FriendDetailScreen> {
  final _pageController = PageController();
  int _currentPage = 0;
  late final List<IslandSummary> _visitedIslands;
  late final GeoJsonIslandIndex _geoJsonIndex;

  @override
  void initState() {
    super.initState();
    _geoJsonIndex = di.sl<GeoJsonIslandIndex>();
    _visitedIslands = _resolveVisited(widget.user.visitedIslandIds);
  }

  List<IslandSummary> _resolveVisited(List<String> ids) {
    final result = <IslandSummary>[];
    for (final id in ids) {
      final fc = _geoJsonIndex.featureCollectionForIslandId(id);
      if (fc == null) continue;
      final features = fc['features'] as List?;
      if (features == null || features.isEmpty) continue;
      final feature = features.first as Map<String, dynamic>;
      final props = (feature['properties'] as Map<String, dynamic>?) ?? {};
      result.add(IslandSummary.fromGeoJsonProperties(
        id: id,
        properties: props,
        isVisited: true,
      ));
    }
    result.sort((a, b) => a.name.compareTo(b.name));
    return result;
  }

  List<Widget> _buildPages() {
    final pages = <Widget>[
      _FriendProfilePage(
        user: widget.user,
        visitedIslands: _visitedIslands,
        totalIslandCount: _geoJsonIndex.totalIslandCount,
        totalInhabitedCount: _geoJsonIndex.totalInhabitedCount,
        pageNumber: 1,
      ),
    ];

    if (_visitedIslands.isEmpty) {
      pages.add(const PassportEmptyStampsPage(pageNumber: 2));
    } else {
      var pageNum = 2;
      for (var i = 0; i < _visitedIslands.length; i += 6) {
        final chunk = _visitedIslands.sublist(
          i,
          min(i + 6, _visitedIslands.length),
        );
        pages.add(PassportStampPage(islands: chunk, pageNumber: pageNum++));
      }
    }

    return pages;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = _buildPages();

    return Scaffold(
      backgroundColor: AppTheme.primaryDark,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemCount: pages.length,
                itemBuilder: (_, i) => pages[i],
              ),
            ),
            PassportPageDots(count: pages.length, current: _currentPage),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

// ── Friend Profile Page ───────────────────────────────────────────────────────

class _FriendProfilePage extends StatelessWidget {
  const _FriendProfilePage({
    required this.user,
    required this.visitedIslands,
    required this.totalIslandCount,
    required this.totalInhabitedCount,
    required this.pageNumber,
  });

  final User user;
  final List<IslandSummary> visitedIslands;
  final int totalIslandCount;
  final int totalInhabitedCount;
  final int pageNumber;

  @override
  Widget build(BuildContext context) {
    final memberSince = DateFormat('MMMM yyyy').format(user.createdAt);
    final displayName = (user.displayName?.isNotEmpty == true)
        ? user.displayName!
        : user.email;
    final initials = displayName
        .trim()
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();
    final visitedCount = visitedIslands.length;
    final visitedInhabitedCount =
        visitedIslands.where((i) => (i.population ?? 0) > 0).length;

    return PassportPage(
      pageNumber: pageNumber,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Title ────────────────────────────────────────────────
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

          // ── Photo + data ─────────────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                  child: user.avatarUrl != null
                      ? Image.network(user.avatarUrl!, fit: BoxFit.cover)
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

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PassportField(
                      label: 'NAME',
                      value: displayName.toUpperCase(),
                    ),
                    PassportField(
                      label: 'ISLANDS VISITED',
                      value: visitedCount.toString(),
                    ),
                    PassportField(
                      label: 'MEMBER SINCE',
                      value: memberSince.toUpperCase(),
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
          PassportIslandProgressBar(
            label: 'INHABITED ISLANDS',
            visited: visitedInhabitedCount,
            total: totalInhabitedCount,
          ),
          const SizedBox(height: 14),
          PassportIslandProgressBar(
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
