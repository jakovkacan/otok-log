part of 'island_photo_bloc.dart';

sealed class IslandPhotoState extends Equatable {
  const IslandPhotoState();

  @override
  List<Object?> get props => [];
}

final class IslandPhotoInitial extends IslandPhotoState {}

final class IslandPhotoLoadInProgress extends IslandPhotoState {}

final class IslandPhotoReady extends IslandPhotoState {
  const IslandPhotoReady({this.photo});

  final IslandPhoto? photo;

  @override
  List<Object?> get props => [photo?.photoUrl, photo?.uploadedAt];
}

final class IslandPhotoUploadInProgress extends IslandPhotoState {}

final class IslandPhotoFailure extends IslandPhotoState {
  const IslandPhotoFailure({required this.message});

  final String message;

  @override
  List<Object?> get props => [message];
}
