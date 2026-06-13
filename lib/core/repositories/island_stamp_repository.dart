// lib/repositories/island_repository.dart
import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/island_stamp_config.dart';

class IslandRepository {
  static List<IslandStampConfig>? _cache;

  static Future<List<IslandStampConfig>> loadAll() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/data/islands.json');
    final list = (jsonDecode(raw) as List)
        .map((j) => IslandStampConfig.fromJson(j as Map<String, dynamic>))
        .toList();
    _cache = list;
    return list;
  }

  static List<IslandStampConfig> filterByRegion(
    List<IslandStampConfig> all,
    String region,
  ) => all.where((i) => i.region == region).toList();
}
