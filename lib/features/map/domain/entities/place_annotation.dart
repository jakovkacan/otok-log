import 'package:equatable/equatable.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

/// A plain-data descriptor for a manually placed point annotation.
/// Passed via [PlaceAnnotationsUpdated]; rendered by IslandMapControllerManager
/// using the PointAnnotationManager — entirely separate from island polygons.
class PlaceAnnotation extends Equatable {
  const PlaceAnnotation({
    required this.id,
    required this.coordinates,
    required this.label,
    this.iconImageName,
    this.iconSize = 1.0,
    this.category,
  });

  final String id;
  final Position coordinates;
  final String label;
  final String?
  iconImageName; // asset name pre-loaded in IslandMapControllerManager
  final double iconSize;
  final String? category; // arbitrary tag for your UI (e.g. "town", "beach")

  @override
  List<Object?> get props => [
    id,
    coordinates,
    label,
    iconImageName,
    iconSize,
    category,
  ];
}
