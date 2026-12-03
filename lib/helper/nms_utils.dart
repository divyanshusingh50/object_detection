import 'package:flutter/material.dart';

import '../detection_module/model/detection_model.dart';

class NMSUtils {
  /// Apply Non-Maximum Suppression to remove overlapping bounding boxes.
  /// [iouThreshold] — boxes with IoU > threshold are suppressed.
  static List<DetectedObject> applyNMS(
      List<DetectedObject> detections,
      double iouThreshold,
      ) {
    if (detections.isEmpty) return [];

    // Sort by confidence descending
    final sorted = List<DetectedObject>.from(detections)
      ..sort((a, b) => b.confidence.compareTo(a.confidence));

    final kept = <DetectedObject>[];
    final suppressed = <int>{};

    for (int i = 0; i < sorted.length; i++) {
      if (suppressed.contains(i)) continue;
      kept.add(sorted[i]);

      for (int j = i + 1; j < sorted.length; j++) {
        if (suppressed.contains(j)) continue;
        // Only suppress if same label
        if (sorted[i].label == sorted[j].label) {
          final iou = _computeIoU(sorted[i].boundingBox, sorted[j].boundingBox);
          if (iou > iouThreshold) {
            suppressed.add(j);
          }
        }
      }
    }

    return kept;
  }

  static double _computeIoU(Rect a, Rect b) {
    final intersection = a.intersect(b);
    if (intersection.isEmpty) return 0.0;

    final intersectionArea = intersection.width * intersection.height;
    final unionArea =
        (a.width * a.height) + (b.width * b.height) - intersectionArea;

    if (unionArea <= 0) return 0.0;
    return intersectionArea / unionArea;
  }
}