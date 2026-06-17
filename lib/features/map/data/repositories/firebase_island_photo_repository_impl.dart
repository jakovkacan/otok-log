import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:exif/exif.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:otoklog/features/map/domain/entities/island_photo.dart';
import 'package:otoklog/features/map/domain/repositories/island_photo_repository.dart';
import 'package:path/path.dart' as p;

class FirebaseIslandPhotoRepositoryImpl implements IslandPhotoRepository {
  FirebaseIslandPhotoRepositoryImpl({
    required FirebaseFirestore firestore,
    required FirebaseStorage storage,
  }) : _firestore = firestore,
       _storage = storage;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  CollectionReference<Map<String, dynamic>> _photos(String userId) =>
      _firestore.collection('users').doc(userId).collection('photos');

  @override
  Future<IslandPhoto?> getPhoto({
    required String userId,
    required String islandId,
  }) async {
    final doc = await _photos(userId).doc(islandId).get();
    if (!doc.exists || doc.data() == null) return null;
    return IslandPhoto.fromFirestore(doc.data()!);
  }

  @override
  Future<IslandPhoto> uploadPhoto({
    required String userId,
    required String islandId,
    required File imageFile,
  }) async {
    final existing = await getPhoto(userId: userId, islandId: islandId);

    final gps = await _extractGps(imageFile);

    final ext = p.extension(imageFile.path);
    final storagePath =
        'users/$userId/island_photos/$islandId${ext.isEmpty ? '.jpg' : ext}';
    final ref = _storage.ref(storagePath);
    final task = await ref.putFile(imageFile);
    final photoUrl = await task.ref.getDownloadURL();

    final photo = IslandPhoto(
      islandId: islandId,
      photoUrl: photoUrl,
      storagePath: storagePath,
      uploadedAt: DateTime.now(),
      lat: gps.$1,
      lng: gps.$2,
    );
    await _photos(userId).doc(islandId).set(photo.toFirestore());

    if (existing != null && existing.storagePath != storagePath) {
      try {
        await _storage.ref(existing.storagePath).delete();
      } catch (_) {}
    }

    return photo;
  }

  @override
  Future<void> deletePhoto({
    required String userId,
    required String islandId,
    required String storagePath,
  }) async {
    await _photos(userId).doc(islandId).delete();
    try {
      await _storage.ref(storagePath).delete();
    } catch (_) {}
  }

  Future<(double?, double?)> _extractGps(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final tags = await readExifFromBytes(bytes);
      if (tags.isEmpty) return (null, null);

      final latTag = tags['GPS GPSLatitude'];
      final latRef = tags['GPS GPSLatitudeRef']?.printable.trim();
      final lngTag = tags['GPS GPSLongitude'];
      final lngRef = tags['GPS GPSLongitudeRef']?.printable.trim();

      if (latTag == null || lngTag == null) return (null, null);

      final lat = _dmsToDecimal(latTag.printable, latRef ?? 'N');
      final lng = _dmsToDecimal(lngTag.printable, lngRef ?? 'E');
      return (lat, lng);
    } catch (_) {
      return (null, null);
    }
  }

  double? _dmsToDecimal(String printable, String ref) {
    try {
      final parts =
          printable.split(',').map((s) => s.trim()).toList();
      if (parts.length < 3) return null;
      final deg = _parseRatio(parts[0]);
      final min = _parseRatio(parts[1]);
      final sec = _parseRatio(parts[2]);
      double val = deg + min / 60.0 + sec / 3600.0;
      if (ref == 'S' || ref == 'W') val = -val;
      return val;
    } catch (_) {
      return null;
    }
  }

  double _parseRatio(String s) {
    s = s.trim();
    if (s.contains('/')) {
      final f = s.split('/');
      return double.parse(f[0]) / double.parse(f[1]);
    }
    return double.parse(s);
  }
}
