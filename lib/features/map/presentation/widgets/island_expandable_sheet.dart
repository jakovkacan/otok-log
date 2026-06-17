import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:otoklog/core/services/geojson/geojson_island_index.dart';
import 'package:otoklog/core/theme/app_theme.dart';
import 'package:otoklog/core/widgets/geojson_island_painter.dart';
import 'package:otoklog/features/auth/bloc/auth_bloc.dart';
import 'package:otoklog/features/map/domain/entities/island_summary.dart';
import 'package:otoklog/features/map/presentation/widgets/island_photo_section.dart';
import 'package:otoklog/injection_container.dart' as di;
import 'package:smooth_sheets/smooth_sheets.dart';

const double _kHeaderHeight = 130.0;
const double _kStatusRowHeight = 100.0;
const double _kPreviewPixels = _kHeaderHeight + _kStatusRowHeight;

class IslandExpandableSheet extends StatefulWidget {
  const IslandExpandableSheet({
    super.key,
    required this.island,
    required this.onDismissed,
    required this.onVisitedToggle,
    required this.onWishlistToggle,
  });

  final IslandSummary island;
  final VoidCallback onDismissed;
  final ValueChanged<bool> onVisitedToggle;
  final ValueChanged<bool> onWishlistToggle;

  @override
  State<IslandExpandableSheet> createState() => _IslandExpandableSheetState();
}

class _IslandExpandableSheetState extends State<IslandExpandableSheet> {
  late final SheetController _sheetController;
  bool _isDismissing = false;

  // Local optimistic state — updated immediately on tap, confirmed by stream.
  late bool _isVisited;
  late bool _isWishlisted;

  @override
  void initState() {
    super.initState();
    _isVisited = widget.island.isVisited;
    _isWishlisted = widget.island.isWishlisted;
    _sheetController = SheetController();
    _sheetController.addListener(_onSheetUpdate, fireImmediately: false);
  }

  void _onSheetUpdate() {
    final metrics = _sheetController.value;
    if (metrics == null) return;
    if (metrics < 100 && !_isDismissing) {
      _isDismissing = true;
      widget.onDismissed();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) GoRouter.of(context).pop();
      });
    }
  }

  void _dismiss() {
    if (_isDismissing) return;
    _isDismissing = true;
    widget.onDismissed();
    _sheetController
        .animateTo(const SheetOffset(0.0))
        .then((_) {
          if (mounted) GoRouter.of(context).pop();
        });
  }

  Future<void> _onPopInvoked(bool didPop, SheetOffset minOffset) async {
    if (didPop) return;
    final metrics = _sheetController.value;
    final isExpanded = metrics != null && metrics > _kPreviewPixels + 50;
    if (isExpanded) {
      await _sheetController.animateTo(minOffset);
    } else {
      _dismiss();
    }
  }

  @override
  void dispose() {
    _sheetController.removeListener(_onSheetUpdate);
    _sheetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final systemBottom = MediaQuery.of(context).padding.bottom;

    return LayoutBuilder(
      builder: (context, constraints) {
        final parentHeight = constraints.maxHeight;
        final minOffset =
            SheetOffset.absolute(_kPreviewPixels + systemBottom);
        final sheetHeight = parentHeight + _kPreviewPixels;

        final expandAnim = SheetOffsetDrivenAnimation(
          controller: _sheetController,
          initialValue: 0.0,
          startOffset: minOffset,
          endOffset: null,
        );

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) =>
              _onPopInvoked(didPop, minOffset),
          child: Sheet(
            controller: _sheetController,
            scrollConfiguration: const SheetScrollConfiguration(),
            physics: ClampingSheetPhysics(),
            snapGrid: SheetSnapGrid(
              snaps: [
                const SheetOffset(0.0),
                minOffset,
                const SheetOffset(1.0),
              ],
            ),
            initialOffset: minOffset,
            decoration: const MaterialSheetDecoration(
              size: SheetSize.fit,
              color: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(20)),
              ),
            ),
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              child: SizedBox(
                height: sheetHeight,
                child: _SheetBody(
                  island: widget.island,
                  isVisited: _isVisited,
                  isWishlisted: _isWishlisted,
                  expandAnim: expandAnim,
                  onDismiss: _dismiss,
                  onVisitedToggle: () {
                    final wasVisited = _isVisited;
                    setState(() => _isVisited = !_isVisited);
                    widget.onVisitedToggle(wasVisited);
                  },
                  onWishlistToggle: () {
                    final wasWishlisted = _isWishlisted;
                    setState(() => _isWishlisted = !_isWishlisted);
                    widget.onWishlistToggle(wasWishlisted);
                  },
                  onExpand: () => _sheetController.animateTo(
                    const SheetOffset(1.0),
                    duration: const Duration(milliseconds: 400),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Sheet body ────────────────────────────────────────────────────────────────

class _SheetBody extends StatelessWidget {
  const _SheetBody({
    required this.island,
    required this.isVisited,
    required this.isWishlisted,
    required this.expandAnim,
    required this.onDismiss,
    required this.onVisitedToggle,
    required this.onWishlistToggle,
    required this.onExpand,
  });

  final IslandSummary island;
  final bool isVisited;
  final bool isWishlisted;
  final Animation<double> expandAnim;
  final VoidCallback onDismiss;
  final VoidCallback onVisitedToggle;
  final VoidCallback onWishlistToggle;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header — transparent when no image, letting the map show through
        GestureDetector(
          onTap: onExpand,
          child: _Header(island: island, expandAnim: expandAnim),
        ),
        // Surface-colored area: always visible status row + fading details
        Expanded(
          child: ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StatusRow(
                  island: island,
                  isVisited: isVisited,
                  isWishlisted: isWishlisted,
                  onVisitedToggle: onVisitedToggle,
                  onWishlistToggle: onWishlistToggle,
                ),
                Expanded(
                  child: FadeTransition(
                    opacity: CurvedAnimation(
                      parent: expandAnim,
                      curve: Curves.easeOutCubic,
                    ),
                    child: _ExpandedDetails(
                      island: island,
                      isVisited: isVisited,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Header (image or placeholder + name overlay) ──────────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.island, required this.expandAnim});

  final IslandSummary island;
  final Animation<double> expandAnim;

  static final _bgTween = ColorTween(
    begin: Colors.transparent,
    end: AppTheme.primary,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      height: _kHeaderHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background: animates from transparent (collapsed) to AppTheme.primary
          // (expanded). When an image is present it sits on top of this layer.
          AnimatedBuilder(
            animation: expandAnim,
            builder: (context, child) => ColoredBox(
              color: _bgTween.evaluate(expandAnim) ?? Colors.transparent,
            ),
          ),

          // Cover image — rendered above the animated background
          if (island.imageUrl != null)
            CachedNetworkImage(
              imageUrl: island.imageUrl!,
              fit: BoxFit.cover,
              placeholder: (_, url) => const SizedBox.shrink(),
              errorWidget: (_, url, error) => const SizedBox.shrink(),
            ),

          // Bottom gradient keeps the name legible in all states
          const Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 110,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black54],
                ),
              ),
            ),
          ),

          // Drag handle
          const Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: Center(child: _DragHandle()),
          ),

          // Island name
          Positioned(
            bottom: 12,
            left: 16,
            right: 16,
            child: Text(
              island.name.toUpperCase(),
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                shadows: const [Shadow(blurRadius: 8, color: Colors.black87)],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.white60,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

// ── Status panel (always visible below the header) ───────────────────────────

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.island,
    required this.isVisited,
    required this.isWishlisted,
    required this.onVisitedToggle,
    required this.onWishlistToggle,
  });

  final IslandSummary island;
  final bool isVisited;
  final bool isWishlisted;
  final VoidCallback onVisitedToggle;
  final VoidCallback onWishlistToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    final altNames = [
      if (island.nameEn != null) island.nameEn!,
      if (island.nameIt != null) island.nameIt!,
      if (island.nameLa != null) island.nameLa!,
    ];

    return SizedBox(
      height: _kStatusRowHeight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top row: alternate names
            if (altNames.isNotEmpty)
              Text(
                altNames.join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: muted,
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            // Bottom row: type chip + population + visited button
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (island.place != null) ...[
                    Chip(
                      label: Text(
                        _capitalize(island.place!),
                        style: theme.textTheme.labelSmall,
                      ),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                    ),
                    const SizedBox(width: 10),
                  ],
                  if (island.population != null) ...[
                    Icon(Icons.people_outline, size: 14, color: muted),
                    const SizedBox(width: 4),
                    Text(
                      _formatPopulation(island.population!),
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                  ],
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: onVisitedToggle,
                    icon: Icon(
                      isVisited
                          ? Icons.check_circle_outline
                          : Icons.radio_button_unchecked,
                      size: 16,
                    ),
                    label: Text(isVisited ? 'Visited' : 'Mark visited'),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: isVisited
                          ? AppTheme.primary
                          : theme.colorScheme.surfaceContainerHighest,
                      foregroundColor: isVisited
                          ? theme.colorScheme.onPrimary
                          : muted,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: onWishlistToggle,
                    icon: Icon(
                      isWishlisted ? Icons.bookmark : Icons.bookmark_border,
                      size: 20,
                      color: isWishlisted ? const Color(0xFFf59e0b) : muted,
                    ),
                    visualDensity: VisualDensity.compact,
                    tooltip: isWishlisted ? 'Remove from wishlist' : 'Add to wishlist',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static String _formatPopulation(int pop) {
    if (pop >= 1000) {
      final k = pop / 1000;
      return '${k % 1 == 0 ? k.toInt() : k.toStringAsFixed(1)}k';
    }
    return pop.toString();
  }
}

// ── Expanded details (fades in on expand) ─────────────────────────────────────

class _ExpandedDetails extends StatelessWidget {
  const _ExpandedDetails({required this.island, required this.isVisited});

  final IslandSummary island;
  final bool isVisited;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final geoJsonIndex = di.sl<GeoJsonIslandIndex>();
    final lookupKeys = _buildGeoJsonLookupKeys(island);

    final altNames = [
      if (island.nameEn != null) island.nameEn!,
      if (island.nameIt != null) island.nameIt!,
      if (island.nameLa != null) island.nameLa!,
    ];

    final authState = di.sl<AuthBloc>().state;
    final userId =
        authState is AuthAuthenticated ? authState.user.id : null;

    return ListView(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 8,
        bottom: MediaQuery.of(context).padding.bottom + 32,
      ),
      children: [
        if (altNames.isNotEmpty) ...[
          Text(
            altNames.join(' · '),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 16),
        ],
        Center(
          child: SizedBox(
            width: double.infinity,
            height: 300,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: CachedIslandOutlineWidget(
                islandId: island.id,
                index: geoJsonIndex,
                lookupKeys: lookupKeys,
                fillColor: AppTheme.primary.withValues(alpha: 0.15),
                strokeColor: AppTheme.primary,
                strokeWidth: 1.2,
                padding: const EdgeInsets.all(28),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (island.population != null) ...[
          _InfoRow(
            icon: Icons.people_outline,
            label: 'Population',
            value: island.population!.toString(),
          ),
          const SizedBox(height: 12),
        ],
        if (island.description != null) ...[
          Text(
            island.description!,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
        ],
        if (isVisited && userId != null) ...[
          Text(
            'Your visit photo',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 10),
          IslandPhotoSection(userId: userId, islandId: island.id),
        ],
      ],
    );
  }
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

// ── Info row (icon + label + value) ───────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        Text(value, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}
