// usage_example.dart — drop-in usage reference

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'geojson_island_painter.dart';

// ─── Option A: hard-coded map (handy during development) ───────────────────

class IslandPageHardCoded extends StatelessWidget {
  const IslandPageHardCoded({super.key});

  // Paste your decoded GeoJSON directly, or build it programmatically.
  static const Map<String, dynamic> _geoJson = {
    "type": "FeatureCollection",
    "features": [
      {
        "type": "Feature",
        "properties": {"name": "Vis"},
        "geometry": {
          "type": "Polygon",
          "coordinates": [
            [
              [16.165246, 43.079254],
              [16.165098, 43.079409],
              [16.164723, 43.079441],
              [16.164119, 43.079394],
              [16.163231, 43.07942],
              [16.16261, 43.07948],
              [16.162213, 43.079548],
              [16.161496, 43.079609],
              [16.159808, 43.079837],
              [16.159469, 43.079945],
              [16.159403, 43.080162],
              [16.159113, 43.080283],
              [16.158776, 43.080264],
              [16.158501, 43.080376],
              [16.15815, 43.080396],
              [16.157696, 43.080262],
              [16.156887, 43.080317],
              [16.15643, 43.080293],
              [16.155653, 43.080129],
              [16.155303, 43.079877],
              [16.155011, 43.079667],
              [16.154792, 43.079579],
              [16.154634, 43.079586],
              [16.154356, 43.079409],
              [16.153076, 43.079547],
              [16.152702, 43.079654],
              [16.152632, 43.079729],
              [16.152219, 43.079761],
              [16.165246, 43.079254], // close the ring
            ],
          ],
        },
      },
    ],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vis – hard-coded')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: IslandOutlineWidget(geoJson: _geoJson, strokeWidth: 2),
        ),
      ),
    );
  }
}

// ─── Option B: load from a JSON asset at runtime ───────────────────────────
// Add the file to pubspec.yaml:
//   flutter:
//     assets:
//       - assets/vis.geojson

class IslandPageFromAsset extends StatefulWidget {
  const IslandPageFromAsset({super.key});

  @override
  State<IslandPageFromAsset> createState() => _IslandPageFromAssetState();
}

class _IslandPageFromAssetState extends State<IslandPageFromAsset> {
  Map<String, dynamic>? _geoJson;

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/vis.geojson').then((raw) {
      setState(() => _geoJson = jsonDecode(raw) as Map<String, dynamic>);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vis – from asset')),
      body: _geoJson == null
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: IslandOutlineWidget(
                geoJson: _geoJson!,
                fillColor: const Color(0x55006994),
                strokeColor: const Color(0xFF004466),
                strokeWidth: 1.5,
                padding: const EdgeInsets.all(32),
              ),
            ),
    );
  }
}

// ─── Option C: use the painter directly for full control ───────────────────

class IslandPageRawPainter extends StatelessWidget {
  const IslandPageRawPainter({super.key, required this.geoJson});

  final Map<String, dynamic> geoJson;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: GeoJsonIslandPainter(
        geoJson: geoJson,
        fillColor: Colors.teal.withAlpha(60),
        strokeColor: Colors.teal.shade800,
        strokeWidth: 2.0,
        padding: const EdgeInsets.all(12),
        correctAspectRatio: true, // set false to compare distorted version
      ),
      // Give the painter explicit dimensions; or use SizedBox.expand() inside
      // a parent that already has a size constraint.
      size: const Size(400, 300),
    );
  }
}
