import 'package:equatable/equatable.dart';

/// Lightweight model built directly from a tapped GeoJSON feature's properties.
/// Fields mirror the OSM/Overpass schema in the provided sample.
/// When Firestore integration arrives, add a factory IslandSummary.merge(
///   IslandSummary geoJsonBase, IslandFirestoreData firestoreData) to
/// layer remote data on top without restructuring this model.
class IslandSummary extends Equatable {
  const IslandSummary({
    required this.id,
    required this.name,
    this.nameIt,
    this.nameLa,
    this.nameEn,
    this.population,
    this.wikidata,
    this.wikipedia,
    this.place,
    this.isVisited = false,
    this.isWishlisted = false,
    // Firestore-owned fields — null until cloud data is merged in
    this.imageUrl,
    this.description,
    this.firestorePopulatedAt,
  });

  // ── GeoJSON-sourced ──────────────────────────────────────────────────────────
  final String id; // e.g. "relation/2853086"
  final String name; // primary Croatian name
  final String? nameIt; // Italian historical name ("Lissa" for Vis)
  final String? nameLa; // Latin name ("Issa")
  final String? nameEn;
  final int? population;
  final String? wikidata; // "Q203767"
  final String? wikipedia; // "hr:Vis"
  final String? place; // "island" | "islet" | "reef" | null

  // ── State-owned (local) ──────────────────────────────────────────────────────
  final bool isVisited;
  final bool isWishlisted;

  // ── Firestore-sourced (future) ───────────────────────────────────────────────
  final String? imageUrl;
  final String? description;
  final DateTime? firestorePopulatedAt;

  // ── Factories ────────────────────────────────────────────────────────────────

  factory IslandSummary.fromFirestore(String id, Map<String, dynamic> data) {
    final rawPop = data['population'];
    final population = rawPop is num
        ? rawPop.toInt()
        : int.tryParse(rawPop?.toString() ?? '');

    return IslandSummary(
      id: id,
      name: data['name'] as String? ?? id,
      nameIt: data['nameIt'] as String?,
      nameLa: data['nameLa'] as String?,
      nameEn: data['nameEn'] as String?,
      population: population,
      wikidata: data['wikidata'] as String?,
      wikipedia: data['wikipedia'] as String?,
      place: data['place'] as String?,
      imageUrl: data['imageUrl'] as String?,
      description: data['description'] as String?,
    );
  }

  /// Build from a raw GeoJSON properties map.
  /// [id] is the feature id string resolved by the caller.
  factory IslandSummary.fromGeoJsonProperties({
    required String id,
    required Map<String, dynamic> properties,
    bool isVisited = false,
    bool isWishlisted = false,
  }) {
    int? population;
    final rawPop = properties['population'];
    if (rawPop != null) {
      population = int.tryParse(rawPop.toString());
    }

    return IslandSummary(
      id: id,
      name: (properties['name'] as String?) ?? id,
      nameIt: properties['name:it'] as String?,
      nameLa: properties['name:la'] as String?,
      nameEn: properties['name:en'] as String?,
      population: population,
      wikidata: properties['wikidata'] as String?,
      wikipedia: properties['wikipedia'] as String?,
      place: properties['place'] as String?,
      isVisited: isVisited,
      isWishlisted: isWishlisted,
    );
  }

  IslandSummary copyWith({
    String? id,
    String? name,
    String? nameIt,
    String? nameLa,
    String? nameEn,
    int? population,
    String? wikidata,
    String? wikipedia,
    String? place,
    bool? isVisited,
    bool? isWishlisted,
    String? imageUrl,
    String? description,
    DateTime? firestorePopulatedAt,
  }) {
    return IslandSummary(
      id: id ?? this.id,
      name: name ?? this.name,
      nameIt: nameIt ?? this.nameIt,
      nameLa: nameLa ?? this.nameLa,
      nameEn: nameEn ?? this.nameEn,
      population: population ?? this.population,
      wikidata: wikidata ?? this.wikidata,
      wikipedia: wikipedia ?? this.wikipedia,
      place: place ?? this.place,
      isVisited: isVisited ?? this.isVisited,
      isWishlisted: isWishlisted ?? this.isWishlisted,
      imageUrl: imageUrl ?? this.imageUrl,
      description: description ?? this.description,
      firestorePopulatedAt: firestorePopulatedAt ?? this.firestorePopulatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    nameIt,
    nameLa,
    nameEn,
    population,
    wikidata,
    wikipedia,
    place,
    isVisited,
    isWishlisted,
    imageUrl,
    description,
    firestorePopulatedAt,
  ];
}
