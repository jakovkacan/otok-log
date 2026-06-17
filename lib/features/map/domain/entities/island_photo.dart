import 'package:cloud_firestore/cloud_firestore.dart';

class IslandPhoto {
  const IslandPhoto({
    required this.islandId,
    required this.photoUrl,
    required this.storagePath,
    required this.uploadedAt,
    this.lat,
    this.lng,
  });

  final String islandId;
  final String photoUrl;
  final String storagePath;
  final DateTime uploadedAt;
  final double? lat;
  final double? lng;

  factory IslandPhoto.fromFirestore(Map<String, dynamic> data) => IslandPhoto(
    islandId: data['islandId'] as String,
    photoUrl: data['photoUrl'] as String,
    storagePath: data['storagePath'] as String,
    uploadedAt: (data['uploadedAt'] as Timestamp).toDate(),
    lat: (data['lat'] as num?)?.toDouble(),
    lng: (data['lng'] as num?)?.toDouble(),
  );

  Map<String, dynamic> toFirestore() => {
    'islandId': islandId,
    'photoUrl': photoUrl,
    'storagePath': storagePath,
    'uploadedAt': Timestamp.fromDate(uploadedAt),
    if (lat != null) 'lat': lat,
    if (lng != null) 'lng': lng,
  };
}
