import 'dart:convert';

import 'geojson_config_service.dart';
import 'geojson_load_result.dart';

/// Example repository that consumes [GeoJsonConfigService].
/// Inject this into your map BLoC / cubit.
class GeoJsonRepository {
  final GeoJsonConfigService _configService;

  const GeoJsonRepository(this._configService);

  /// Returns the parsed GeoJSON as a [Map]. The service must be initialized.
  Map<String, dynamic> getIslandsGeoJson() {
    final raw = _configService.requireContent();
    return json.decode(raw) as Map<String, dynamic>;
  }

  /// Exposes load metadata (source, version) for logging / UI hints.
  GeoJsonLoadResult? get loadResult => _configService.result;
}
