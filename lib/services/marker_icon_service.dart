import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MarkerIconService {
  static final Map<String, BitmapDescriptor> _cache = {};

  static Future<BitmapDescriptor> fromEmoji(
    String emoji, {
    Color color = const Color(0xFF7C3AED),
  }) async {
    final cacheKey = '$emoji-${color.value}';
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey]!;

    const size = 120.0;
    const pinWidth = 72.0;
    const pinHeight = 90.0;
    const circleR = 28.0;
    const circleX = pinWidth / 2;
    const circleY = circleR + 4;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, size, size),
    );

    final offsetX = (size - pinWidth) / 2;
    final offsetY = (size - pinHeight) / 2;
    canvas.translate(offsetX, offsetY);

    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    final shadowPath = _buildTearPath(
      circleX: circleX,
      circleY: circleY,
      circleR: circleR,
      pinHeight: pinHeight,
      pinWidth: pinWidth,
    );
    canvas.save();
    canvas.translate(2, 4);
    canvas.drawPath(shadowPath, shadowPaint);
    canvas.restore();

    final fillPaint = Paint()..color = color;
    final tearPath = _buildTearPath(
      circleX: circleX,
      circleY: circleY,
      circleR: circleR,
      pinHeight: pinHeight,
      pinWidth: pinWidth,
    );
    canvas.drawPath(tearPath, fillPaint);

    canvas.drawCircle(
      Offset(circleX, circleY),
      circleR - 4,
      Paint()..color = Colors.white,
    );

    const emojiSize = 28.0;
    final tp = TextPainter(
      text: TextSpan(
        text: emoji,
        style: const TextStyle(fontSize: emojiSize, height: 1),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();

    tp.paint(
      canvas,
      Offset(
        circleX - tp.width / 2,
        circleY - tp.height / 2,
      ),
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    final descriptor = BitmapDescriptor.bytes(
      byteData!.buffer.asUint8List(),
    );
    _cache[cacheKey] = descriptor;
    return descriptor;
  }

  static Path _buildTearPath({
    required double circleX,
    required double circleY,
    required double circleR,
    required double pinHeight,
    required double pinWidth,
  }) {
    final path = Path();

    final tipX = circleX;
    final tipY = pinHeight;

    final leftTangentX = circleX - circleR * 0.75;
    final leftTangentY = circleY + circleR * 0.65;
    final rightTangentX = circleX + circleR * 0.75;
    final rightTangentY = circleY + circleR * 0.65;

    path.addArc(
      Rect.fromCircle(center: Offset(circleX, circleY), radius: circleR),
      0,
      2 * 3.141592653589793,
    );

    final tail = Path();
    tail.moveTo(leftTangentX, leftTangentY);
    tail.quadraticBezierTo(
      tipX - pinWidth * 0.08,
      tipY - pinHeight * 0.08,
      tipX,
      tipY,
    );
    tail.quadraticBezierTo(
      tipX + pinWidth * 0.08,
      tipY - pinHeight * 0.08,
      rightTangentX,
      rightTangentY,
    );
    tail.close();

    return Path.combine(PathOperation.union, path, tail);
  }
}
