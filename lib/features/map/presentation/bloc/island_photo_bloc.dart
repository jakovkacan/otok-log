import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:otoklog/features/map/domain/entities/island_photo.dart';
import 'package:otoklog/features/map/domain/repositories/island_photo_repository.dart';

part 'island_photo_event.dart';
part 'island_photo_state.dart';

class IslandPhotoBloc extends Bloc<IslandPhotoEvent, IslandPhotoState> {
  IslandPhotoBloc({required IslandPhotoRepository photoRepository})
      : _repo = photoRepository,
        super(IslandPhotoInitial()) {
    on<IslandPhotoLoadRequested>(_onLoad);
    on<IslandPhotoUploadRequested>(_onUpload);
    on<IslandPhotoDeleteRequested>(_onDelete);
  }

  final IslandPhotoRepository _repo;

  Future<void> _onLoad(
    IslandPhotoLoadRequested event,
    Emitter<IslandPhotoState> emit,
  ) async {
    emit(IslandPhotoLoadInProgress());
    try {
      final photo =
          await _repo.getPhoto(userId: event.userId, islandId: event.islandId);
      emit(IslandPhotoReady(photo: photo));
    } catch (_) {
      emit(const IslandPhotoFailure(message: 'Failed to load photo'));
    }
  }

  Future<void> _onUpload(
    IslandPhotoUploadRequested event,
    Emitter<IslandPhotoState> emit,
  ) async {
    emit(IslandPhotoUploadInProgress());
    try {
      final photo = await _repo.uploadPhoto(
        userId: event.userId,
        islandId: event.islandId,
        imageFile: event.imageFile,
      );
      emit(IslandPhotoReady(photo: photo));
    } catch (_) {
      emit(const IslandPhotoFailure(message: 'Upload failed. Please try again.'));
    }
  }

  Future<void> _onDelete(
    IslandPhotoDeleteRequested event,
    Emitter<IslandPhotoState> emit,
  ) async {
    emit(IslandPhotoUploadInProgress());
    try {
      await _repo.deletePhoto(
        userId: event.userId,
        islandId: event.islandId,
        storagePath: event.storagePath,
      );
      emit(const IslandPhotoReady(photo: null));
    } catch (_) {
      emit(const IslandPhotoFailure(message: 'Delete failed. Please try again.'));
    }
  }
}
