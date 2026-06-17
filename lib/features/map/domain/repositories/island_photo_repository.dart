import 'dart:io';

import 'package:otoklog/features/map/domain/entities/island_photo.dart';

abstract class IslandPhotoRepository {
  Future<IslandPhoto?> getPhoto({
    required String userId,
    required String islandId,
  });

  Future<IslandPhoto> uploadPhoto({
    required String userId,
    required String islandId,
    required File imageFile,
  });

  Future<void> deletePhoto({
    required String userId,
    required String islandId,
    required String storagePath,
  });
}
