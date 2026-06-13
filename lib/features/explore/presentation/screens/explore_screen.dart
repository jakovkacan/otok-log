import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:otoklog/core/routing/app_router.dart';
import 'package:otoklog/core/services/geojson/geojson_island_index.dart';
import 'package:otoklog/core/theme/app_theme.dart';
import 'package:otoklog/core/widgets/geojson_island_painter.dart';
import 'package:otoklog/features/auth/bloc/auth_bloc.dart';
import 'package:otoklog/features/explore/presentation/bloc/explore_bloc.dart';
import 'package:otoklog/features/map/domain/entities/island_summary.dart';
import 'package:otoklog/injection_container.dart' as di;
import 'package:skeletonizer/skeletonizer.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ExploreBloc>(
      create: (_) => di.sl<ExploreBloc>()..add(const ExploreLoadRequested()),
      child: const _ExploreView(),
    );
  }
}

class _ExploreView extends StatefulWidget {
  const _ExploreView();

  @override
  State<_ExploreView> createState() => _ExploreViewState();
}

class _ExploreViewState extends State<_ExploreView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final geoJsonIndex = di.sl<GeoJsonIslandIndex>();
    final authState = context.watch<AuthBloc>().state;
    final visitedIds = authState is AuthAuthenticated
        ? authState.user.visitedIslandIds.toSet()
        : <String>{};
    final wishlistedIds = authState is AuthAuthenticated
        ? authState.user.wishlistedIslandIds.toSet()
        : <String>{};
    final exploreBloc = context.read<ExploreBloc>();

    return FScaffold(
      childPad: false,
      header: FHeader(title: const Text('Discover')),
      child: Column(
        children: [
          _SearchBar(
            controller: _searchController,
            onChanged: (q) =>
                exploreBloc.add(ExploreSearchQueryChanged(query: q)),
            onClear: () {
              _searchController.clear();
              exploreBloc.add(const ExploreSearchQueryChanged(query: ''));
            },
          ),
          Expanded(
            child: BlocBuilder<ExploreBloc, ExploreState>(
              builder: (context, state) {
                if (state is ExploreLoadFailure) {
                  return _ErrorBody(message: state.message);
                }

                final isLoading = state is! ExploreLoadSuccess;
                final isSearching = !isLoading && state.isSearching;
                final canToggle = authState is AuthAuthenticated && !isLoading;
                final featured =
                    isLoading ? _skeletonIslands(6) : state.featured;
                final displayedIslands = isLoading
                    ? _skeletonIslands(20)
                    : (isSearching ? state.filteredIslands : state.allIslands);
                final onToggleVisited = canToggle
                    ? (IslandSummary island, bool isVisited) {
                        final id =
                            geoJsonIndex.canonicalIdForKeys(
                              _buildGeoJsonLookupKeys(island),
                            ) ??
                            island.id;
                        exploreBloc.add(
                          ExploreVisitedToggled(
                            islandId: id,
                            isVisited: isVisited,
                          ),
                        );
                      }
                    : null;
                final onToggleWishlisted = canToggle
                    ? (IslandSummary island, bool isWishlisted) {
                        final id =
                            geoJsonIndex.canonicalIdForKeys(
                              _buildGeoJsonLookupKeys(island),
                            ) ??
                            island.id;
                        exploreBloc.add(
                          ExploreWishlistedToggled(
                            islandId: id,
                            isWishlisted: isWishlisted,
                          ),
                        );
                      }
                    : null;
                final onIslandTap = isLoading
                    ? null
                    : (IslandSummary island) {
                        context.push(
                          AppRoutePaths.exploreIslandPreview,
                          extra: {
                            'island': island,
                            'exploreBloc': exploreBloc,
                          },
                        );
                      };

                return Skeletonizer(
                  enabled: isLoading,
                  child: CustomScrollView(
                    slivers: [
                      if (!isSearching)
                        SliverToBoxAdapter(
                          child: _FeaturedSection(
                            islands: featured,
                            geoJsonIndex: geoJsonIndex,
                            visitedIds: visitedIds,
                            wishlistedIds: wishlistedIds,
                            showInactiveStatus: !isLoading,
                            onToggleVisited: onToggleVisited,
                            onToggleWishlisted: onToggleWishlisted,
                            onIslandTap: onIslandTap,
                          ),
                        ),
                      _AllIslandsHeader(
                        count: isLoading ? null : displayedIslands.length,
                        isSearching: isSearching,
                      ),
                      if (isSearching && displayedIslands.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: _EmptySearchResult(),
                        )
                      else
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final island = displayedIslands[index];
                              final canonicalId =
                                  geoJsonIndex.canonicalIdForKeys(
                                    _buildGeoJsonLookupKeys(island),
                                  ) ??
                                  island.id;
                              return _IslandListTile(
                                island: island,
                                geoJsonIndex: geoJsonIndex,
                                isVisited: visitedIds.contains(canonicalId),
                                isWishlisted: wishlistedIds.contains(canonicalId),
                                showInactiveStatus: !isLoading,
                                onToggleVisited: onToggleVisited,
                                onToggleWishlisted: onToggleWishlisted,
                                onTap: onIslandTap == null
                                    ? null
                                    : () => onIslandTap(island),
                              );
                            },
                            childCount: displayedIslands.length,
                          ),
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<IslandSummary> _skeletonIslands(int count) => List.generate(
    count,
    (i) => IslandSummary(
      id: 'skeleton-$i',
      name: 'Island Name',
      population: 12345,
      place: 'island',
    ),
  );
}

List<String> _buildGeoJsonLookupKeys(IslandSummary island) {
  final keys = <String>[];

  keys.add(island.id);
  if (island.wikidata != null) keys.add(island.wikidata!);
  if (island.wikipedia != null) {
    keys.add(island.wikipedia!);
    final parts = island.wikipedia!.split(':');
    if (parts.length > 1) keys.add(parts.sublist(1).join(':'));
  }
  if (island.name.isNotEmpty) keys.add(island.name);
  if (island.nameEn != null) keys.add(island.nameEn!);
  if (island.nameIt != null) keys.add(island.nameIt!);
  if (island.nameLa != null) keys.add(island.nameLa!);

  return keys;
}

class _FeaturedSection extends StatelessWidget {
  const _FeaturedSection({
    required this.islands,
    required this.geoJsonIndex,
    required this.visitedIds,
    required this.wishlistedIds,
    required this.showInactiveStatus,
    required this.onToggleVisited,
    required this.onToggleWishlisted,
    required this.onIslandTap,
  });

  final List<IslandSummary> islands;
  final GeoJsonIslandIndex geoJsonIndex;
  final Set<String> visitedIds;
  final Set<String> wishlistedIds;
  final bool showInactiveStatus;
  final void Function(IslandSummary island, bool isVisited)? onToggleVisited;
  final void Function(IslandSummary island, bool isWishlisted)?
      onToggleWishlisted;
  final void Function(IslandSummary island)? onIslandTap;

  @override
  Widget build(BuildContext context) {
    if (islands.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Text(
            'Top Islands',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.primaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(
          height: 200,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: islands.length,
            itemBuilder: (context, index) {
              final island = islands[index];
              final canonicalId =
                  geoJsonIndex.canonicalIdForKeys(
                    _buildGeoJsonLookupKeys(island),
                  ) ??
                  island.id;
              final isVisited = visitedIds.contains(canonicalId);
              final isWishlisted = wishlistedIds.contains(canonicalId);
              return _FeaturedCard(
                island: island,
                rank: index + 1,
                geoJsonIndex: geoJsonIndex,
                isVisited: isVisited,
                isWishlisted: isWishlisted,
                showInactiveStatus: showInactiveStatus,
                onToggleVisited: onToggleVisited == null
                    ? null
                    : () => onToggleVisited!(island, isVisited),
                onToggleWishlisted: onToggleWishlisted == null
                    ? null
                    : () => onToggleWishlisted!(island, isWishlisted),
                onTap: onIslandTap == null ? null : () => onIslandTap!(island),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({
    required this.island,
    required this.rank,
    required this.geoJsonIndex,
    required this.isVisited,
    required this.isWishlisted,
    required this.showInactiveStatus,
    required this.onToggleVisited,
    required this.onToggleWishlisted,
    required this.onTap,
  });

  final IslandSummary island;
  final int rank;
  final GeoJsonIslandIndex geoJsonIndex;
  final bool isVisited;
  final bool isWishlisted;
  final bool showInactiveStatus;
  final VoidCallback? onToggleVisited;
  final VoidCallback? onToggleWishlisted;
  final VoidCallback? onTap;

  static const _gradients = [
    [Color(0xFF001D3D), Color(0xFF003566)],
    [Color(0xFF002952), Color(0xFF004080)],
    [Color(0xFF001830), Color(0xFF002B52)],
  ];

  @override
  Widget build(BuildContext context) {
    final gradient = _gradients[rank % _gradients.length];
    final lookupKeys = _buildGeoJsonLookupKeys(island);
    final statusColor = _statusColor(
      isVisited: isVisited,
      isWishlisted: isWishlisted,
    );

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 152,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradient,
                  ),
                ),
              ),
              Positioned(
                top: -20,
                right: -20,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
              ),
              Positioned(
                bottom: -30,
                left: -30,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.04),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.secondary.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#$rank',
                    style: const TextStyle(
                      color: AppTheme.primaryDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 36),
                  child: CachedIslandOutlineWidget(
                    islandId: island.id,
                    index: geoJsonIndex,
                    lookupKeys: lookupKeys,
                    fillColor: Colors.white.withValues(alpha: 0.12),
                    strokeColor: Colors.white.withValues(alpha: 0.7),
                    strokeWidth: 1.1,
                    padding: const EdgeInsets.all(8),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.5),
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                island.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  height: 1.1,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _StatusIcons(
                              isVisited: isVisited,
                              isWishlisted: isWishlisted,
                              activeColor: statusColor ?? Colors.white,
                              inactiveColor: Colors.white70,
                              size: 16,
                              showInactive: showInactiveStatus,
                              onVisitedTap: onToggleVisited,
                              onWishlistedTap: onToggleWishlisted,
                            ),
                          ],
                        ),
                        if (island.population != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _formatPopulation(island.population!),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPopulation(int pop) {
    final formatter = NumberFormat('#,###', 'en_US');
    return '${formatter.format(pop)} residents';
  }
}

class _AllIslandsHeader extends StatelessWidget {
  const _AllIslandsHeader({required this.count, this.isSearching = false});

  final int? count;
  final bool isSearching;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
        child: Row(
          children: [
            Text(
              isSearching ? 'Results' : 'All Islands',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppTheme.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    color: AppTheme.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _IslandListTile extends StatelessWidget {
  const _IslandListTile({
    required this.island,
    required this.geoJsonIndex,
    required this.isVisited,
    required this.isWishlisted,
    required this.showInactiveStatus,
    required this.onToggleVisited,
    required this.onToggleWishlisted,
    required this.onTap,
  });

  final IslandSummary island;
  final GeoJsonIslandIndex geoJsonIndex;
  final bool isVisited;
  final bool isWishlisted;
  final bool showInactiveStatus;
  final void Function(IslandSummary island, bool isVisited)? onToggleVisited;
  final void Function(IslandSummary island, bool isWishlisted)?
      onToggleWishlisted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final lookupKeys = _buildGeoJsonLookupKeys(island);
    final statusColor = _statusColor(
      isVisited: isVisited,
      isWishlisted: isWishlisted,
    );

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      onTap: onTap,
      leading: SizedBox(
        width: 40,
        height: 40,
        child: ClipOval(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
            ),
            child: CachedIslandOutlineWidget(
              islandId: island.id,
              index: geoJsonIndex,
              lookupKeys: lookupKeys,
              fillColor: AppTheme.primary.withValues(alpha: 0.2),
              strokeColor: AppTheme.primary,
              strokeWidth: 1.0,
              padding: const EdgeInsets.all(6),
            ),
          ),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              island.name,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: AppTheme.primaryDark,
              ),
            ),
          ),
          _StatusIcons(
            isVisited: isVisited,
            isWishlisted: isWishlisted,
            activeColor: statusColor ?? AppTheme.primary,
            inactiveColor: Colors.grey[400] ?? Colors.grey,
            size: 18,
            showInactive: showInactiveStatus,
            onVisitedTap: onToggleVisited == null
                ? null
                : () => onToggleVisited!(island, isVisited),
            onWishlistedTap: onToggleWishlisted == null
                ? null
                : () => onToggleWishlisted!(island, isWishlisted),
          ),
        ],
      ),
      subtitle: _buildSubtitle(),
      dense: true,
    );
  }

  Widget? _buildSubtitle() {
    final parts = <String>[];
    if (island.population != null && island.population! > 0) {
      parts.add(NumberFormat('#,###', 'en_US').format(island.population!));
    }
    if (island.place != null) {
      parts.add(island.place!);
    }
    if (parts.isEmpty) return null;

    return Text(
      parts.join(' · '),
      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Could not load islands',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

const _wishlistedColor = Color(0xFFf59e0b);

Color? _statusColor({required bool isVisited, required bool isWishlisted}) {
  if (isVisited) return AppTheme.primary;
  if (isWishlisted) return _wishlistedColor;
  return null;
}

class _StatusIcons extends StatelessWidget {
  const _StatusIcons({
    required this.isVisited,
    required this.isWishlisted,
    required this.activeColor,
    required this.inactiveColor,
    required this.size,
    required this.showInactive,
    required this.onVisitedTap,
    required this.onWishlistedTap,
  });

  final bool isVisited;
  final bool isWishlisted;
  final Color activeColor;
  final Color inactiveColor;
  final double size;
  final bool showInactive;
  final VoidCallback? onVisitedTap;
  final VoidCallback? onWishlistedTap;

  @override
  Widget build(BuildContext context) {
    final showVisited = showInactive || isVisited;
    final showWishlisted = showInactive || isWishlisted;

    if (!showVisited && !showWishlisted) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showVisited)
          _TappableIcon(
            icon: isVisited
                ? Icons.check_circle_outline
                : Icons.radio_button_unchecked,
            color: isVisited ? activeColor : inactiveColor,
            size: size,
            onTap: onVisitedTap,
          ),
        if (showVisited && showWishlisted) const SizedBox(width: 4),
        if (showWishlisted)
          _TappableIcon(
            icon: isWishlisted ? Icons.bookmark : Icons.bookmark_border,
            color: isWishlisted ? _wishlistedColor : inactiveColor,
            size: size,
            onTap: onWishlistedTap,
          ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search islands…',
          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
          prefixIcon: Icon(Icons.search, color: Colors.grey[400], size: 20),
          suffixIcon: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => controller.text.isEmpty
                ? const SizedBox.shrink()
                : GestureDetector(
                    onTap: onClear,
                    child: Icon(
                      Icons.close,
                      size: 18,
                      color: Colors.grey[500],
                    ),
                  ),
          ),
          filled: true,
          fillColor: Colors.grey[100],
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _EmptySearchResult extends StatelessWidget {
  const _EmptySearchResult();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 48, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No islands found',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppTheme.primaryDark,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Try a different name or spelling',
              style: TextStyle(fontSize: 13, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }
}

class _TappableIcon extends StatelessWidget {
  const _TappableIcon({
    required this.icon,
    required this.color,
    required this.size,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: size + 8,
        height: size + 8,
        child: Center(
          child: Icon(icon, size: size, color: color),
        ),
      ),
    );
  }
}

