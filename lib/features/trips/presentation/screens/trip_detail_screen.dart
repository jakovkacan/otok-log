import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:otoklog/core/routing/app_router.dart';
import 'package:otoklog/core/services/geojson/geojson_island_index.dart';
import 'package:otoklog/core/theme/app_theme.dart';
import 'package:otoklog/core/widgets/geojson_island_painter.dart';
import 'package:otoklog/features/map/domain/entities/island_summary.dart';
import 'package:otoklog/features/map/domain/repositories/island_repository.dart';
import 'package:otoklog/features/map/presentation/bloc/map_bloc.dart';
import 'package:otoklog/features/trips/domain/entities/trip.dart';
import 'package:otoklog/features/trips/presentation/bloc/trips_bloc.dart';
import 'package:otoklog/features/trips/presentation/screens/trips_screen.dart'
    show TripFormSheet, formatDateRange;
import 'package:otoklog/injection_container.dart' as di;

class TripDetailScreen extends StatelessWidget {
  const TripDetailScreen({super.key, required this.initialTrip});

  final Trip initialTrip;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TripsBloc, TripsState>(
      builder: (context, state) {
        // Stay in sync with Firestore: find the latest version of this trip.
        Trip trip = initialTrip;
        if (state is TripsLoadSuccess) {
          final found = state.trips
              .where((t) => t.id == initialTrip.id)
              .firstOrNull;
          if (found != null) trip = found;
        }

        return _TripDetailView(trip: trip);
      },
    );
  }
}

class _TripDetailView extends StatefulWidget {
  const _TripDetailView({required this.trip});

  final Trip trip;

  @override
  State<_TripDetailView> createState() => _TripDetailViewState();
}

class _TripDetailViewState extends State<_TripDetailView> {
  Map<String, IslandSummary> _islandMap = {};

  @override
  void initState() {
    super.initState();
    _loadIslands();
  }

  Future<void> _loadIslands() async {
    final islands = await di.sl<IslandRepository>().getIslands();
    if (mounted) {
      setState(() {
        _islandMap = {for (final i in islands) i.id: i};
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final tripsBloc = context.read<TripsBloc>();
    final geoJsonIndex = di.sl<GeoJsonIslandIndex>();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.primaryDark),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          trip.name,
          style: const TextStyle(
            color: AppTheme.primaryDark,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: AppTheme.primary),
            onPressed: () => _showEditSheet(context, tripsBloc, trip),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () => _confirmDelete(context, tripsBloc, trip),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _TripHeader(trip: trip),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                children: [
                  const Text(
                    'Islands',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${trip.islandIds.length}',
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () =>
                        _showAddIslandSheet(context, tripsBloc, trip),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (trip.islandIds.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyIslandsHint(),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final islandId = trip.islandIds[index];
                  return _IslandRow(
                    islandId: islandId,
                    summary: _islandMap[islandId],
                    index: geoJsonIndex,
                    onRemove: () => tripsBloc.add(
                      TripIslandRemoved(
                        tripId: trip.id,
                        islandId: islandId,
                      ),
                    ),
                  );
                },
                childCount: trip.islandIds.length,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
      bottomNavigationBar: trip.islandIds.isEmpty
          ? null
          : _MapButton(
              onTap: () {
                final firstId = trip.islandIds.first;
                final summary = _islandMap[firstId];
                final keys = _lookupKeysFor(firstId, summary);
                final canonicalId =
                    geoJsonIndex.canonicalIdForKeys(keys) ?? firstId;
                try {
                  context.read<MapBloc>().add(FlyToIsland(canonicalId));
                } catch (_) {}
                Navigator.of(context).pop();
                context.go(AppRoutePaths.map);
              },
            ),
    );
  }

  void _showEditSheet(BuildContext context, TripsBloc tripsBloc, Trip trip) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TripFormSheet(
        tripsBloc: tripsBloc,
        existingTrip: trip,
      ),
    );
  }

  void _confirmDelete(BuildContext context, TripsBloc tripsBloc, Trip trip) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Trip'),
        content: Text('Delete "${trip.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              tripsBloc.add(TripDeleted(tripId: trip.id));
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showAddIslandSheet(
    BuildContext context,
    TripsBloc tripsBloc,
    Trip trip,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddIslandSheet(
        tripsBloc: tripsBloc,
        tripId: trip.id,
        existingIslandIds: trip.islandIds.toSet(),
      ),
    );
  }
}

// ── Trip Header ──────────────────────────────────────────────────────────────

class _TripHeader extends StatelessWidget {
  const _TripHeader({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final hasDate = trip.startDate != null || trip.endDate != null;
    final hasDesc = trip.description != null && trip.description!.isNotEmpty;

    if (!hasDate && !hasDesc) return const SizedBox(height: 8);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasDate) ...[
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: AppTheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  formatDateRange(trip.startDate, trip.endDate),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryDark,
                  ),
                ),
              ],
            ),
          ],
          if (hasDate && hasDesc) const SizedBox(height: 10),
          if (hasDesc)
            Text(
              trip.description!,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
        ],
      ),
    );
  }
}

// ── Island Row ───────────────────────────────────────────────────────────────

class _IslandRow extends StatelessWidget {
  const _IslandRow({
    required this.islandId,
    required this.index,
    required this.onRemove,
    this.summary,
  });

  final String islandId;
  final GeoJsonIslandIndex index;
  final VoidCallback onRemove;
  final IslandSummary? summary;

  @override
  Widget build(BuildContext context) {
    final String name;
    final String? place;
    final int? population;
    final List<String> lookupKeys;

    if (summary != null) {
      name = summary!.name;
      place = summary!.place;
      population = summary!.population;
      lookupKeys = _lookupKeysFor(islandId, summary);
    } else {
      final info = _islandInfo(islandId, index);
      name = info.name;
      place = info.place;
      population = info.population;
      lookupKeys = [islandId];
    }

    final canonicalId = index.canonicalIdForKeys(lookupKeys) ?? islandId;
    final subtitleParts = <String>[];
    if (population != null && population > 0) {
      subtitleParts.add(NumberFormat('#,###', 'en_US').format(population));
    }
    if (place != null) subtitleParts.add(place);

    return Dismissible(
      key: Key(islandId),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red.shade50,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete_outline, color: Colors.red),
      ),
      onDismissed: (_) => onRemove(),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
        dense: true,
        leading: SizedBox(
          width: 40,
          height: 40,
          child: ClipOval(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
              ),
              child: CachedIslandOutlineWidget(
                islandId: canonicalId,
                index: index,
                lookupKeys: lookupKeys,
                fillColor: AppTheme.primary.withValues(alpha: 0.2),
                strokeColor: AppTheme.primary,
                strokeWidth: 1.0,
                padding: const EdgeInsets.all(6),
              ),
            ),
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: AppTheme.primaryDark,
          ),
        ),
        subtitle: subtitleParts.isEmpty
            ? null
            : Text(
                subtitleParts.join(' · '),
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
        trailing: GestureDetector(
          onTap: onRemove,
          child: Icon(Icons.remove_circle_outline, color: Colors.grey[400]),
        ),
      ),
    );
  }
}

List<String> _lookupKeysFor(String islandId, IslandSummary? summary) {
  if (summary == null) return [islandId];
  return [
    summary.id,
    if (summary.wikidata != null) summary.wikidata!,
    if (summary.wikipedia != null) summary.wikipedia!,
    if (summary.name.isNotEmpty) summary.name,
    if (summary.nameEn != null) summary.nameEn!,
    if (summary.nameIt != null) summary.nameIt!,
    if (summary.nameLa != null) summary.nameLa!,
  ];
}

({String name, String? place, int? population}) _islandInfo(
  String islandId,
  GeoJsonIslandIndex index,
) {
  final fc = index.featureCollectionForIslandId(islandId) ??
      index.featureCollectionForKeys([islandId]);
  if (fc == null) return (name: islandId, place: null, population: null);
  final features = fc['features'] as List?;
  if (features == null || features.isEmpty) {
    return (name: islandId, place: null, population: null);
  }
  final props = (features.first as Map<String, dynamic>)['properties']
      as Map<String, dynamic>?;
  return (
    name: props?['name'] as String? ?? islandId,
    place: props?['place'] as String?,
    population: int.tryParse(props?['population']?.toString() ?? ''),
  );
}

// ── Add Island Sheet ─────────────────────────────────────────────────────────

class _AddIslandSheet extends StatefulWidget {
  const _AddIslandSheet({
    required this.tripsBloc,
    required this.tripId,
    required this.existingIslandIds,
  });

  final TripsBloc tripsBloc;
  final String tripId;
  final Set<String> existingIslandIds;

  @override
  State<_AddIslandSheet> createState() => _AddIslandSheetState();
}

class _AddIslandSheetState extends State<_AddIslandSheet> {
  final TextEditingController _search = TextEditingController();
  List<IslandSummary>? _islands;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadIslands();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadIslands() async {
    final repo = di.sl<IslandRepository>();
    final islands = await repo.getIslands();
    if (mounted) {
      setState(() {
        _islands = islands..sort((a, b) => a.name.compareTo(b.name));
      });
    }
  }

  List<IslandSummary> get _filtered {
    final all = _islands ?? [];
    final q = _query.toLowerCase().trim();
    final available =
        all.where((i) => !widget.existingIslandIds.contains(i.id)).toList();
    if (q.isEmpty) return available;
    return available.where((i) {
      return i.name.toLowerCase().contains(q) ||
          (i.nameEn?.toLowerCase().contains(q) ?? false) ||
          (i.nameIt?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final geoJsonIndex = di.sl<GeoJsonIslandIndex>();
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                const Text(
                  'Add Islands',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryDark,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (q) => setState(() => _query = q),
              decoration: InputDecoration(
                hintText: 'Search islands…',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                prefixIcon:
                    Icon(Icons.search, color: Colors.grey[400], size: 20),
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
                  borderSide: const BorderSide(
                    color: AppTheme.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _islands == null
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? Center(
                    child: Text(
                      'No islands found',
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.only(bottom: bottomPadding + 16),
                    itemCount: _filtered.length,
                    itemBuilder: (context, index) {
                      final island = _filtered[index];
                      final lookupKeys = [
                        island.id,
                        if (island.wikidata != null) island.wikidata!,
                        if (island.wikipedia != null) island.wikipedia!,
                        if (island.name.isNotEmpty) island.name,
                        if (island.nameEn != null) island.nameEn!,
                        if (island.nameIt != null) island.nameIt!,
                        if (island.nameLa != null) island.nameLa!,
                      ];
                      final canonicalId =
                          geoJsonIndex.canonicalIdForKeys(lookupKeys) ??
                          island.id;
                      final subtitleParts = <String>[];
                      if (island.population != null && island.population! > 0) {
                        subtitleParts.add(
                          NumberFormat('#,###', 'en_US')
                              .format(island.population!),
                        );
                      }
                      if (island.place != null) subtitleParts.add(island.place!);
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 2,
                        ),
                        dense: true,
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
                                fillColor: AppTheme.primary.withValues(
                                  alpha: 0.2,
                                ),
                                strokeColor: AppTheme.primary,
                                strokeWidth: 1.0,
                                padding: const EdgeInsets.all(6),
                              ),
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
                        subtitle: subtitleParts.isEmpty
                            ? null
                            : Text(
                                subtitleParts.join(' · '),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                        trailing: const Icon(
                          Icons.add_circle_outline,
                          color: AppTheme.primary,
                        ),
                        onTap: () {
                          widget.tripsBloc.add(
                            TripIslandAdded(
                              tripId: widget.tripId,
                              islandId: canonicalId,
                            ),
                          );
                          Navigator.of(context).pop();
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Map Action Button ────────────────────────────────────────────────────────

class _MapButton extends StatelessWidget {
  const _MapButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.map_outlined, size: 18),
            label: const Text('View on Map'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primary,
              side: const BorderSide(color: AppTheme.primary, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Empty Islands Hint ───────────────────────────────────────────────────────

class _EmptyIslandsHint extends StatelessWidget {
  const _EmptyIslandsHint();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_location_alt_outlined, size: 48, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No islands added yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap "Add" to include islands in this trip',
              style: TextStyle(fontSize: 13, color: Colors.grey[400]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
