import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:otoklog/core/routing/app_router.dart';
import 'package:otoklog/core/services/geojson/geojson_island_index.dart';
import 'package:otoklog/core/theme/app_theme.dart';
import 'package:otoklog/core/widgets/geojson_island_painter.dart';
import 'package:otoklog/features/map/domain/entities/island_summary.dart';
import 'package:otoklog/features/map/domain/repositories/island_repository.dart';
import 'package:otoklog/features/trips/domain/entities/trip.dart';
import 'package:otoklog/features/trips/presentation/bloc/trips_bloc.dart';
import 'package:otoklog/injection_container.dart' as di;

class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TripsBloc>(
      create: (_) =>
          di.sl<TripsBloc>()..add(const TripsLoadRequested()),
      child: const _TripsView(),
    );
  }
}

class _TripsView extends StatefulWidget {
  const _TripsView();

  @override
  State<_TripsView> createState() => _TripsViewState();
}

class _TripsViewState extends State<_TripsView> {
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
    return FScaffold(
      childPad: false,
      header: FHeader(
        title: const Text('My Trips'),
        suffixes: [
          FHeaderAction(
            icon: const Icon(Icons.add),
            onPress: () => _showCreateTripSheet(context),
          ),
        ],
      ),
      child: BlocBuilder<TripsBloc, TripsState>(
        builder: (context, state) {
          if (state is TripsLoadInProgress || state is TripsInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is TripsLoadFailure) {
            return _ErrorBody(message: state.message);
          }
          if (state is TripsLoadSuccess) {
            if (state.trips.isEmpty) {
              return _EmptyState(
                onCreateTap: () => _showCreateTripSheet(context),
              );
            }
            final tripsBloc = context.read<TripsBloc>();
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: state.trips.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final trip = state.trips[index];
                return _TripCard(
                  trip: trip,
                  islandMap: _islandMap,
                  onTap: () => context.push(
                    AppRoutePaths.tripDetail,
                    extra: {'trip': trip, 'tripsBloc': tripsBloc},
                  ),
                );
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  void _showCreateTripSheet(BuildContext context) {
    final tripsBloc = context.read<TripsBloc>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TripFormSheet(tripsBloc: tripsBloc),
    );
  }
}

// ── Trip Card ────────────────────────────────────────────────────────────────

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.trip,
    required this.islandMap,
    required this.onTap,
  });

  final Trip trip;
  final Map<String, IslandSummary> islandMap;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final geoJsonIndex = di.sl<GeoJsonIslandIndex>();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      trip.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppTheme.primary,
                    size: 20,
                  ),
                ],
              ),
              if (trip.startDate != null || trip.endDate != null) ...[
                const SizedBox(height: 4),
                Text(
                  formatDateRange(trip.startDate, trip.endDate),
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppTheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${trip.islandIds.length} island${trip.islandIds.length == 1 ? '' : 's'}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (trip.islandIds.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: trip.islandIds.take(5).length,
                          itemBuilder: (context, i) {
                            final islandId = trip.islandIds[i];
                            final summary = islandMap[islandId];
                            final lookupKeys = _lookupKeysFor(islandId, summary);
                            final canonicalId =
                                geoJsonIndex.canonicalIdForKeys(lookupKeys) ??
                                islandId;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: SizedBox(
                                width: 36,
                                height: 36,
                                child: ClipOval(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: AppTheme.primary.withValues(
                                        alpha: 0.06,
                                      ),
                                    ),
                                    child: CachedIslandOutlineWidget(
                                      islandId: canonicalId,
                                      index: geoJsonIndex,
                                      lookupKeys: lookupKeys,
                                      fillColor: AppTheme.primary.withValues(
                                        alpha: 0.15,
                                      ),
                                      strokeColor: AppTheme.primary,
                                      strokeWidth: 1.0,
                                      padding: const EdgeInsets.all(4),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Create / Edit Trip Sheet ─────────────────────────────────────────────────

class TripFormSheet extends StatefulWidget {
  const TripFormSheet({super.key, required this.tripsBloc, this.existingTrip});

  final TripsBloc tripsBloc;
  final Trip? existingTrip;

  @override
  State<TripFormSheet> createState() => _TripFormSheetState();
}

class _TripFormSheetState extends State<TripFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    final trip = widget.existingTrip;
    _nameController = TextEditingController(text: trip?.name ?? '');
    _descController = TextEditingController(text: trip?.description ?? '');
    _startDate = trip?.startDate;
    _endDate = trip?.endDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingTrip != null;
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottomPadding),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isEditing ? 'Edit Trip' : 'New Trip',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryDark,
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameController,
              autofocus: !isEditing,
              textCapitalization: TextCapitalization.sentences,
              decoration: _inputDecoration('Trip name'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a trip name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descController,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
              decoration: _inputDecoration('Description (optional)'),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _DateButton(
                    label: 'Start date',
                    date: _startDate,
                    onTap: () => _pickDate(
                      isStart: true,
                      firstDate: DateTime(2000),
                      lastDate: _endDate ?? DateTime(2100),
                    ),
                    onClear: () => setState(() => _startDate = null),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DateButton(
                    label: 'End date',
                    date: _endDate,
                    onTap: () => _pickDate(
                      isStart: false,
                      firstDate: _startDate ?? DateTime(2000),
                      lastDate: DateTime(2100),
                    ),
                    onClear: () => setState(() => _endDate = null),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  isEditing ? 'Save Changes' : 'Create Trip',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: Colors.grey[400]),
    filled: true,
    fillColor: Colors.grey[100],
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
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Colors.red),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Colors.red, width: 1.5),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );

  Future<void> _pickDate({
    required bool isStart,
    required DateTime firstDate,
    required DateTime lastDate,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart
          ? (_startDate ?? DateTime.now())
          : (_endDate ?? DateTime.now()),
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(picked)) {
            _endDate = null;
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final name = _nameController.text.trim();
    final desc = _descController.text.trim();

    final existing = widget.existingTrip;
    if (existing != null) {
      widget.tripsBloc.add(
        TripUpdated(
          trip: existing,
          name: name,
          description: desc.isEmpty ? null : desc,
          startDate: _startDate,
          endDate: _endDate,
        ),
      );
    } else {
      widget.tripsBloc.add(
        TripCreated(
          name: name,
          description: desc.isEmpty ? null : desc,
          startDate: _startDate,
          endDate: _endDate,
        ),
      );
    }
    Navigator.of(context).pop();
  }
}

// ── Date Button ──────────────────────────────────────────────────────────────

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.date,
    required this.onTap,
    required this.onClear,
  });

  final String label;
  final DateTime? date;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM y');
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: date != null ? AppTheme.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: date != null ? AppTheme.primary : Colors.grey[400],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                date != null ? fmt.format(date!) : label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      date != null ? FontWeight.w600 : FontWeight.normal,
                  color:
                      date != null ? AppTheme.primaryDark : Colors.grey[400],
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (date != null)
              GestureDetector(
                onTap: onClear,
                child: Icon(Icons.close, size: 14, color: Colors.grey[500]),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Empty State ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreateTap});

  final VoidCallback onCreateTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.luggage_outlined,
                size: 40,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No trips yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start planning your island adventure',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: onCreateTap,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Create your first trip'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Error Body ───────────────────────────────────────────────────────────────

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
            const Text(
              'Could not load trips',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────────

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

String formatDateRange(DateTime? start, DateTime? end) {
  final fmt = DateFormat('d MMM y');
  if (start != null && end != null) {
    return '${fmt.format(start)} – ${fmt.format(end)}';
  }
  if (start != null) return 'From ${fmt.format(start)}';
  if (end != null) return 'Until ${fmt.format(end)}';
  return '';
}
