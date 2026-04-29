import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:otoklog/core/theme/app_theme.dart';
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

class _ExploreView extends StatelessWidget {
  const _ExploreView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocBuilder<ExploreBloc, ExploreState>(
        builder: (context, state) {
          if (state is ExploreLoadFailure) {
            return _ErrorBody(message: state.message);
          }

          final isLoading = state is! ExploreLoadSuccess;
          final featured = isLoading ? _skeletonIslands(6) : state.featured;
          final allIslands = isLoading
              ? _skeletonIslands(20)
              : state.allIslands;

          return Skeletonizer(
            enabled: isLoading,
            child: CustomScrollView(
              slivers: [
                _buildAppBar(context),
                SliverToBoxAdapter(child: _FeaturedSection(islands: featured)),
                _AllIslandsHeader(count: isLoading ? null : allIslands.length),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) =>
                        _IslandListTile(island: allIslands[index]),
                    childCount: allIslands.length,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          );
        },
      ),
    );
  }

  SliverAppBar _buildAppBar(BuildContext context) {
    return SliverAppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      pinned: true,
      expandedHeight: 96,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        title: Text(
          'Discover',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: AppTheme.primaryDark,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        background: const ColoredBox(color: Colors.white),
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

class _FeaturedSection extends StatelessWidget {
  const _FeaturedSection({required this.islands});

  final List<IslandSummary> islands;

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
            itemBuilder: (context, index) =>
                _FeaturedCard(island: islands[index], rank: index + 1),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.island, required this.rank});

  final IslandSummary island;
  final int rank;

  static const _gradients = [
    [Color(0xFF001D3D), Color(0xFF003566)],
    [Color(0xFF002952), Color(0xFF004080)],
    [Color(0xFF001830), Color(0xFF002B52)],
  ];

  @override
  Widget build(BuildContext context) {
    final gradient = _gradients[rank % _gradients.length];

    return Container(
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
                      Text(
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
    );
  }

  String _formatPopulation(int pop) {
    final formatter = NumberFormat('#,###', 'en_US');
    return '${formatter.format(pop)} residents';
  }
}

class _AllIslandsHeader extends StatelessWidget {
  const _AllIslandsHeader({required this.count});

  final int? count;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
        child: Row(
          children: [
            Text(
              'All Islands',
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
  const _IslandListTile({required this.island});

  final IslandSummary island;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
        child: Text(
          island.name.isNotEmpty ? island.name[0].toUpperCase() : '?',
          style: const TextStyle(
            color: AppTheme.primary,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      title: Text(
        island.name,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          color: AppTheme.primaryDark,
        ),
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
