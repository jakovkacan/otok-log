/// Describes how the GeoJSON content was resolved on this startup.
enum GeoJsonSourceKind { freshDownload, cachedSameVersion, cachedOffline }

class GeoJsonLoadResult {
  /// The raw GeoJSON string, ready for parsing.
  final String content;

  /// Where the content came from this session.
  final GeoJsonSourceKind source;

  /// The version num from Firestore (or cache if offline).
  final num version;

  const GeoJsonLoadResult({
    required this.content,
    required this.source,
    required this.version,
  });

  bool get isCached =>
      source == GeoJsonSourceKind.cachedSameVersion ||
      source == GeoJsonSourceKind.cachedOffline;

  @override
  String toString() =>
      'GeoJsonLoadResult(source: $source, version: $version, bytes: ${content.length})';
}
