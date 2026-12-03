import 'package:flutter/material.dart';

import '../model/detection_model.dart';

/// Custom painter that draws bounding boxes and labels over the camera preview.
class BoundingBoxPainter extends CustomPainter {
  final List<DetectedObject> objects;
  final Size previewSize;
  final bool isFrontCamera;

  const BoundingBoxPainter({
    required this.objects,
    required this.previewSize,
    this.isFrontCamera = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final obj in objects) {
      _drawDetection(canvas, size, obj);
    }
  }

  void _drawDetection(Canvas canvas, Size canvasSize, DetectedObject obj) {
    final rect = _scaleRect(obj.boundingBox, canvasSize);
    final color = obj.color;

    // ── Box ──────────────────────────────────────────────────────
    final boxPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    canvas.drawRect(rect, boxPaint);

    // Corner accents
    _drawCorners(canvas, rect, color);

    // ── Fill ─────────────────────────────────────────────────────
    final fillPaint = Paint()
      ..color = color.withOpacity(0.08)
      ..style = PaintingStyle.fill;
    canvas.drawRect(rect, fillPaint);

    // ── Label ────────────────────────────────────────────────────
    _drawLabel(canvas, rect, obj, color);
  }

  void _drawCorners(Canvas canvas, Rect rect, Color color) {
    const len = 14.0;
    const w = 3.5;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;

    // Top-left
    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(len, 0), paint);
    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(0, len), paint);
    // Top-right
    canvas.drawLine(rect.topRight, rect.topRight + const Offset(-len, 0), paint);
    canvas.drawLine(rect.topRight, rect.topRight + const Offset(0, len), paint);
    // Bottom-left
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(len, 0), paint);
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(0, -len), paint);
    // Bottom-right
    canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(-len, 0), paint);
    canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(0, -len), paint);
  }

  void _drawLabel(
      Canvas canvas, Rect rect, DetectedObject obj, Color color) {
    final text = '${obj.label}  ${obj.confidencePercent}';

    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    const padding = EdgeInsets.symmetric(horizontal: 6, vertical: 3);
    final labelRect = Rect.fromLTWH(
      rect.left,
      rect.top - tp.height - padding.vertical,
      tp.width + padding.horizontal,
      tp.height + padding.vertical,
    );

    // Ensure label stays in canvas
    final clampedLabelRect = Rect.fromLTWH(
      labelRect.left.clamp(0, double.infinity),
      labelRect.top.clamp(0, double.infinity),
      labelRect.width,
      labelRect.height,
    );

    // Background pill
    canvas.drawRRect(
      RRect.fromRectAndRadius(clampedLabelRect, const Radius.circular(4)),
      Paint()..color = color,
    );

    tp.paint(
      canvas,
      clampedLabelRect.topLeft + const Offset(6, 3),
    );
  }

  Rect _scaleRect(Rect normalized, Size canvasSize) {
    // normalized coords are [0,1]
    double left = normalized.left * canvasSize.width;
    double top = normalized.top * canvasSize.height;
    double right = normalized.right * canvasSize.width;
    double bottom = normalized.bottom * canvasSize.height;

    if (isFrontCamera) {
      // Mirror horizontally for front camera
      final tmp = left;
      left = canvasSize.width - right;
      right = canvasSize.width - tmp;
    }

    return Rect.fromLTRB(
      left.clamp(0, canvasSize.width),
      top.clamp(0, canvasSize.height),
      right.clamp(0, canvasSize.width),
      bottom.clamp(0, canvasSize.height),
    );
  }

  @override
  bool shouldRepaint(BoundingBoxPainter old) => old.objects != objects;
}