import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:otoklog/features/map/domain/entities/island_photo.dart';
import 'package:otoklog/features/map/presentation/bloc/island_photo_bloc.dart';
import 'package:otoklog/injection_container.dart' as di;

class IslandPhotoSection extends StatefulWidget {
  const IslandPhotoSection({
    super.key,
    required this.userId,
    required this.islandId,
  });

  final String userId;
  final String islandId;

  @override
  State<IslandPhotoSection> createState() => _IslandPhotoSectionState();
}

class _IslandPhotoSectionState extends State<IslandPhotoSection> {
  late final IslandPhotoBloc _bloc;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _bloc = di.sl<IslandPhotoBloc>();
    _bloc.add(IslandPhotoLoadRequested(
      userId: widget.userId,
      islandId: widget.islandId,
    ));
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  Future<void> _pickAndUpload() async {
    final xFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (xFile == null) return;
    if (!mounted) return;
    _bloc.add(IslandPhotoUploadRequested(
      userId: widget.userId,
      islandId: widget.islandId,
      imageFile: File(xFile.path),
    ));
  }

  Future<void> _confirmDelete(IslandPhoto photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete photo?'),
        content: const Text('This will permanently remove your visit photo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _bloc.add(IslandPhotoDeleteRequested(
        userId: widget.userId,
        islandId: widget.islandId,
        storagePath: photo.storagePath,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: BlocBuilder<IslandPhotoBloc, IslandPhotoState>(
        builder: (context, state) => _buildContent(context, state),
      ),
    );
  }

  Widget _buildContent(BuildContext context, IslandPhotoState state) {
    final theme = Theme.of(context);

    if (state is IslandPhotoLoadInProgress) {
      return AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (state is IslandPhotoUploadInProgress) {
      return AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Uploading…'),
              ],
            ),
          ),
        ),
      );
    }

    if (state is IslandPhotoFailure) {
      return _ErrorBox(
        message: state.message,
        onRetry: () => _bloc.add(IslandPhotoLoadRequested(
          userId: widget.userId,
          islandId: widget.islandId,
        )),
      );
    }

    final photo = state is IslandPhotoReady ? state.photo : null;

    if (photo != null) {
      return _PhotoDisplay(
        photo: photo,
        onReplace: _pickAndUpload,
        onDelete: () => _confirmDelete(photo),
      );
    }

    return _EmptyPhotoBox(onTap: _pickAndUpload);
  }
}

// ── Empty placeholder ──────────────────────────────────────────────────────────

class _EmptyPhotoBox extends StatelessWidget {
  const _EmptyPhotoBox({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.outlineVariant,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_a_photo_outlined, size: 36, color: muted),
              const SizedBox(height: 10),
              Text(
                'Add a photo of your visit',
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
              const SizedBox(height: 4),
              Text(
                'Tap to choose from gallery',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Photo display ──────────────────────────────────────────────────────────────

class _PhotoDisplay extends StatelessWidget {
  const _PhotoDisplay({
    required this.photo,
    required this.onReplace,
    required this.onDelete,
  });

  final IslandPhoto photo;
  final VoidCallback onReplace;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: photo.photoUrl,
              fit: BoxFit.cover,
              placeholder: (_, _) => ColoredBox(
                color: theme.colorScheme.surfaceContainerHighest,
                child: const Center(child: CircularProgressIndicator()),
              ),
              errorWidget: (_, _, _) => ColoredBox(
                color: theme.colorScheme.errorContainer,
                child: Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black54, Colors.transparent],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 32, 12, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _OverlayButton(
                        icon: Icons.swap_horiz,
                        label: 'Replace',
                        onTap: onReplace,
                      ),
                      const SizedBox(width: 8),
                      _OverlayButton(
                        icon: Icons.delete_outline,
                        label: 'Delete',
                        onTap: onDelete,
                        isDestructive: true,
                      ),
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
}

class _OverlayButton extends StatelessWidget {
  const _OverlayButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDestructive
              ? Theme.of(context).colorScheme.error.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.20),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Error state ────────────────────────────────────────────────────────────────

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              color: theme.colorScheme.onErrorContainer,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
