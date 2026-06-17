part of 'island_photo_bloc.dart';

sealed class IslandPhotoEvent extends Equatable {
  const IslandPhotoEvent();

  @override
  List<Object?> get props => [];
}

final class IslandPhotoLoadRequested extends IslandPhotoEvent {
  const IslandPhotoLoadRequested({
    required this.userId,
    required this.islandId,
  });

  final String userId;
  final String islandId;

  @override
  List<Object?> get props => [userId, islandId];
}

final class IslandPhotoUploadRequested extends IslandPhotoEvent {
  const IslandPhotoUploadRequested({
    required this.userId,
    required this.islandId,
    required this.imageFile,
  });

  final String userId;
  final String islandId;
  final File imageFile;

  @override
  List<Object?> get props => [userId, islandId, imageFile.path];
}

final class IslandPhotoDeleteRequested extends IslandPhotoEvent {
  const IslandPhotoDeleteRequested({
    required this.userId,
    required this.islandId,
    required this.storagePath,
  });

  final String userId;
  final String islandId;
  final String storagePath;

  @override
  List<Object?> get props => [userId, islandId, storagePath];
}
