import 'dart:math';
import 'package:flutter/material.dart';
import 'package:otoklog/core/theme/stamp_icon_mapper.dart';
import '../models/island_stamp_config.dart';

class StampPainter extends CustomPainter {
  final IslandStampConfig config;
  final double opacity;

  StampPainter(this.config, {this.opacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;
    final color = config.color.withValues(alpha: opacity);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    switch (config.shape) {
      case StampShape.circle:
        _drawSerratedCircle(canvas, c, r * 0.9, paint);
        canvas.drawCircle(c, r * 0.8, paint);
      case StampShape.rectangle:
        _drawSerratedRect(canvas, size, paint);
        final inner = Rect.fromCenter(
          center: c,
          width: size.width * 0.8,
          height: size.height * 0.8,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(inner, const Radius.circular(8)),
          paint,
        );
      case StampShape.hexagon:
        _drawHexagon(canvas, c, r * 0.94, paint);
        _drawHexagon(canvas, c, r * 0.80, paint);
    }

    if (config.shape == StampShape.rectangle) {
      _drawStraightText(canvas, size, c, r, config.name.toUpperCase(),
          isTop: true, color: color);
      if (config.region.isNotEmpty) {
        _drawStraightText(canvas, size, c, r, config.region.toUpperCase(),
            isTop: false, color: color);
      }
      _drawIcon(canvas, c, r * 0.38, config.icon, color);
    } else {
      _drawCurvedText(canvas, size, c, r * 0.95, config.name.toUpperCase(),
          isTop: true, color: color);
      if (config.region.isNotEmpty) {
        _drawCurvedText(canvas, size, c, r * 0.95, config.region.toUpperCase(),
            isTop: false, color: color);
      }
      _drawIcon(canvas, c, r * 0.38, config.icon, color);
      _drawDecoStars(canvas, c, r * 0.6, color);
    }
  }

  // ── Serrated Circle ───────────────────────────────────────────────────────────
  void _drawSerratedCircle(Canvas c, Offset center, double r, Paint p) {
    const teeth = 36;
    final path = Path();
    for (int i = 0; i <= teeth; i++) {
      final angle = (i / teeth) * 2 * pi;
      final outerR = (i % 2 == 0) ? r : r * 0.93;
      final x = center.dx + cos(angle) * outerR;
      final y = center.dy + sin(angle) * outerR;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    path.close();
    c.drawPath(path, p);
  }

  // ── Serrated Rectangle ────────────────────────────────────────────────────────
  void _drawSerratedRect(Canvas canvas, Size size, Paint p) {
    const teeth = 14;
    final path = Path();
    final w = size.width, h = size.height;
    final tW = w / (teeth * 2), tH = h / (teeth * 2);

    path.moveTo(0, 0);
    for (int i = 0; i < teeth * 2; i++) {
      final x = i * tW;
      path.lineTo(x, i.isEven ? 0 : tH * 0.4);
    }
    path.lineTo(w, 0);
    for (int i = 0; i < teeth * 2; i++) {
      final y = i * tH;
      path.lineTo(i.isEven ? w : w - tW * 0.4, y);
    }
    path.lineTo(w, h);
    for (int i = teeth * 2; i >= 0; i--) {
      final x = i * tW;
      path.lineTo(x, i.isEven ? h : h - tH * 0.4);
    }
    path.lineTo(0, h);
    for (int i = teeth * 2; i >= 0; i--) {
      final y = i * tH;
      path.lineTo(i.isEven ? 0 : tW * 0.4, y);
    }
    path.close();
    canvas.drawPath(path, p);
  }

  // ── Hexagon ───────────────────────────────────────────────────────────────────
  void _drawHexagon(Canvas canvas, Offset c, double r, Paint p) {
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final angle = (i / 6) * 2 * pi - pi / 2;
      final x = c.dx + cos(angle) * r;
      final y = c.dy + sin(angle) * r;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    path.close();
    canvas.drawPath(path, p);
  }

  // ── Straight Text (rectangle stamps) ─────────────────────────────────────────
  void _drawStraightText(
    Canvas canvas,
    Size size,
    Offset center,
    double r,
    String text, {
    required bool isTop,
    required Color color,
  }) {
    if (text.isEmpty) return;

    // Match the font size used by curved text on other shapes (r_text=r*0.95, fontSize=r_text*0.17)
    final double fontSize = r * 0.95 * 0.17;
    final double innerHalfH = size.height * 0.4;
    const double padding = 4.0;

    final tp = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
      ),
    )..layout(maxWidth: size.width * 0.78);

    final double x = center.dx - tp.width / 2;
    final double y = isTop
        ? center.dy - innerHalfH + padding
        : center.dy + innerHalfH - padding - tp.height;

    tp.paint(canvas, Offset(x, y));
  }

  // ── Curved Text ───────────────────────────────────────────────────────────────
  void _drawCurvedText(
    Canvas canvas,
    Size size,
    Offset center,
    double r,
    String text, {
    required bool isTop,
    required Color color,
  }) {
    if (text.isEmpty) return;

    final chars = isTop ? text.split('') : text.split('').reversed.toList();

    const double maxAngle = pi * 0.80;
    const double letterGapPx = 2.5;
    final double fontSize = r * 0.17;

    final List<double> charWidths = chars.map((ch) {
      return (TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: ch,
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700),
        ),
      )..layout()).width;
    }).toList();

    final double totalTextPx = charWidths.fold(0.0, (a, b) => a + b);
    final double totalGapPx = (chars.length - 1) * letterGapPx;
    final double naturalPx = totalTextPx + totalGapPx;
    final double naturalAngle = naturalPx / r;
    final double totalAngle = naturalAngle.clamp(0.0, maxAngle);
    final double compressionScale = totalAngle / naturalAngle;
    final double drawFontSize =
        (fontSize * compressionScale).clamp(r * 0.10, r * 0.17);

    final double midAngle = isTop ? -pi / 2 : pi / 2;
    double currentAngle = midAngle - totalAngle / 2;

    for (int i = 0; i < chars.length; i++) {
      final double scaledWidth = charWidths[i] * compressionScale;
      final double charAngle = currentAngle + (scaledWidth / 2) / r;

      canvas.save();
      canvas.translate(
        center.dx + cos(charAngle) * r,
        center.dy + sin(charAngle) * r,
      );
      canvas.rotate(charAngle + (isTop ? pi / 2 : -pi / 2));

      final tp = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: chars[i],
          style: TextStyle(
            color: color,
            fontSize: drawFontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
      )..layout();

      tp.paint(canvas, Offset(-tp.width / 2, isTop ? -tp.height : 0));
      canvas.restore();

      currentAngle += (scaledWidth + letterGapPx * compressionScale) / r;
    }
  }

  // ── Decorative dots ───────────────────────────────────────────────────────────
  void _drawDecoStars(Canvas canvas, Offset center, double r, Color color) {
    final paint = Paint()..color = color;
    for (final angle in [
      -pi / 2 + 0.1,
      -pi / 2 - 0.1,
      pi / 2 + 0.1,
      pi / 2 - 0.1,
    ]) {
      canvas.drawCircle(
        Offset(center.dx + cos(angle) * r, center.dy + sin(angle) * r),
        2.5,
        paint,
      );
    }
  }

  // ── Icon ──────────────────────────────────────────────────────────────────────
  void _drawIcon(Canvas canvas, Offset c, double r, StampIcon stamp, Color color) {
    _paintIconData(canvas, c, r * 2, StampIconMapper.iconFor(stamp), color);
  }

  void _paintIconData(
    Canvas canvas,
    Offset center,
    double size,
    IconData icon,
    Color color,
  ) {
    final tp = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: size,
          color: color,
        ),
      ),
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(StampPainter old) =>
      old.config != config || old.opacity != opacity;
}
