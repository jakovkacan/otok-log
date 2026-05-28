// // lib/services/stamp_cache_service.dart
// import 'dart:io';
// import 'dart:ui' as ui;
// import 'package:flutter/material.dart';
// import 'package:flutter/rendering.dart';
// import 'package:path_provider/path_provider.dart';
// import '../models/island_stamp_config.dart';
// import '../widgets/stamp_painter.dart';
//
// class StampCacheService {
//   static final StampCacheService _i = StampCacheService._();
//   StampCacheService._();
//   factory StampCacheService() => _i;
//
//   late Directory _cacheDir;
//
//   Future<void> init() async {
//     final base = await getApplicationCacheDirectory();
//     _cacheDir = Directory('${base.path}/stamps');
//     await _cacheDir.create(recursive: true);
//   }
//
//   String _cachePath(int islandId) => '${_cacheDir.path}/stamp_$islandId.png';
//
//   Future<File?> getOrRender(
//     IslandStampConfig config, {
//     double size = 320,
//   }) async {
//     final file = File(_cachePath(config.id));
//     if (await file.exists()) return file;
//
//     // Off-screen rendering via PictureRecorder
//     final recorder = ui.PictureRecorder();
//     final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, size, size));
//     StampPainter(config).paint(canvas, Size(size, size));
//     final picture = recorder.endRecording();
//     final image = await picture.toImage(size.toInt(), size.toInt());
//     final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
//
//     if (bytes == null) return null;
//     await file.writeAsBytes(bytes.buffer.asUint8List());
//     return file;
//   }
//
//   /// Pre-generate stamps for a list (run in an Isolate for large batches)
//   Future<void> preGenerateBatch(
//     List<IslandStampConfig> configs, {
//     void Function(int done, int total)? onProgress,
//   }) async {
//     for (int i = 0; i < configs.length; i++) {
//       await getOrRender(configs[i]);
//       onProgress?.call(i + 1, configs.length);
//     }
//   }
// }
