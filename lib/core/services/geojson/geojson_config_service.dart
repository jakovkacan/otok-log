import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:otoklog/core/config/islands_geojson_config.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'geojson_load_result.dart';

/// Manages fetching, caching, and version-tracking of the islands GeoJSON file.
///
/// Usage (typically called once from your app startup / splash repository):
/// ```dart
/// await geoJsonConfigService.initialize();
/// final geojson = geoJsonConfigService.requireContent();
/// ```
///
/// Other repositories can inject this service and call [requireContent] or
/// read [result] at any time after initialization.
class GeoJsonConfigService {
  // ── Firestore & Storage ───────────────────────────────────────────────────
  static const _firestoreDocPath = 'config/islands_geojson';

  // ── SharedPreferences keys ────────────────────────────────────────────────
  static const _prefVersion = 'islands_geojson_version';

  // ── Local file name (inside getApplicationDocumentsDirectory) ─────────────
  static const _localFileName = 'islands_geojson_cache.geojson';

  // ── Dependencies ──────────────────────────────────────────────────────────
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  GeoJsonConfigService({FirebaseFirestore? firestore, FirebaseStorage? storage})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _storage = storage ?? FirebaseStorage.instance;

  // ── State ─────────────────────────────────────────────────────────────────
  GeoJsonLoadResult? _result;

  /// The result of the last [initialize] call. Null before initialization.
  GeoJsonLoadResult? get result => _result;

  /// Returns the loaded GeoJSON string. Throws if [initialize] hasn't been
  /// called successfully yet.
  String requireContent() {
    assert(
      _result != null,
      'GeoJsonConfigService.initialize() must complete before calling requireContent().',
    );
    return _result!.content;
  }

  // ── Public API ────────────────────────────────────────────────────────────

  /// Initializes the service. Call this once during app startup (e.g. in a
  /// SplashBloc or an AppRepository.init() method) and await its completion
  /// before navigating to content screens.
  ///
  /// Strategy:
  ///  1. Fetch latest config from Firestore (with timeout).
  ///  2a. If reachable & version differs  → download from Storage, update cache.
  ///  2b. If reachable & version matches  → load from local cache.
  ///  2c. If offline / timeout            → load from local cache (if available).
  ///
  /// Throws [GeoJsonInitException] only when no network AND no local cache exist.
  Future<void> initialize() async {
    final localFile = await _localFile();
    final prefs = await SharedPreferences.getInstance();
    final cachedVersion = prefs.getInt(_prefVersion);

    IslandsGeoJsonConfig? remoteConfig;
    try {
      remoteConfig = await _fetchRemoteConfig();
      debugPrint('[GeoJsonConfigService] Remote config: $remoteConfig');
    } catch (e) {
      debugPrint('[GeoJsonConfigService] Firestore unreachable: $e');
    }

    if (remoteConfig != null) {
      final fileExists = localFile.existsSync();
      final versionMatches = cachedVersion == remoteConfig.version;

      if (!fileExists || !versionMatches) {
        debugPrint(
          '[GeoJsonConfigService] Downloading v${remoteConfig.version}…',
        );
        await _downloadAndCache(remoteConfig, localFile, prefs);
        _result = GeoJsonLoadResult(
          content: await localFile.readAsString(),
          source: GeoJsonSourceKind.freshDownload,
          version: remoteConfig.version,
        );
        debugPrint('[GeoJsonConfigService] Download complete.');
      } else {
        debugPrint(
          '[GeoJsonConfigService] Cache up-to-date (v$cachedVersion).',
        );
        _result = GeoJsonLoadResult(
          content: await localFile.readAsString(),
          source: GeoJsonSourceKind.cachedSameVersion,
          version: cachedVersion!,
        );
      }
    } else {
      // Offline path
      if (!localFile.existsSync() || cachedVersion == null) {
        throw GeoJsonInitException(
          'No internet connection and no cached GeoJSON file found. '
          'An initial network connection is required.',
        );
      }
      debugPrint(
        '[GeoJsonConfigService] Offline – using cached v$cachedVersion.',
      );
      _result = GeoJsonLoadResult(
        content: await localFile.readAsString(),
        source: GeoJsonSourceKind.cachedOffline,
        version: cachedVersion,
      );
    }
  }

  /// Clears the local cache and version record. Useful for debugging or logout.
  Future<void> clearCache() async {
    final file = await _localFile();
    if (file.existsSync()) file.deleteSync();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefVersion);
    _result = null;
    debugPrint('[GeoJsonConfigService] Cache cleared.');
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  Future<IslandsGeoJsonConfig> _fetchRemoteConfig() async {
    final snapshot = await _firestore
        .doc(_firestoreDocPath)
        .get()
        .timeout(const Duration(seconds: 8));

    if (!snapshot.exists || snapshot.data() == null) {
      throw const GeoJsonInitException(
        'Config document not found in Firestore.',
      );
    }
    return IslandsGeoJsonConfig.fromFirestore(snapshot.data()!);
  }

  Future<void> _downloadAndCache(
    IslandsGeoJsonConfig config,
    File localFile,
    SharedPreferences prefs,
  ) async {
    final ref = _storage.ref(config.filePath);

    // Ensure parent directory exists
    await localFile.parent.create(recursive: true);

    // Download directly to disk – avoids loading large files into memory
    final downloadTask = ref.writeToFile(localFile);

    downloadTask.snapshotEvents.listen((snapshot) {
      if (snapshot.totalBytes > 0) {
        final progress = (snapshot.bytesTransferred / snapshot.totalBytes * 100)
            .toInt();
        debugPrint('[GeoJsonConfigService] Download progress: $progress%');
      }
    });

    await downloadTask;
    await prefs.setInt(_prefVersion, config.version);
  }

  Future<File> _localFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_localFileName');
  }
}

/// Thrown when GeoJSON cannot be loaded from network or cache.
class GeoJsonInitException implements Exception {
  final String message;
  const GeoJsonInitException(this.message);

  @override
  String toString() => 'GeoJsonInitException: $message';
}
