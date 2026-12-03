import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Represents a single detected object with its bounding box and confidence
class DetectedObject extends Equatable {
  final String label;
  final double confidence;
  final Rect boundingBox;
  final Color color;

  const DetectedObject({
    required this.label,
    required this.confidence,
    required this.boundingBox,
    required this.color,
  });

  /// Confidence as a percentage string
  String get confidencePercent => '${(confidence * 100).toStringAsFixed(1)}%';

  @override
  List<Object?> get props => [label, confidence, boundingBox];

  @override
  String toString() =>
      'DetectedObject(label: $label, confidence: $confidencePercent)';
}

/// Model inference result containing all detected objects and timing
class DetectionResult extends Equatable {
  final List<DetectedObject> objects;
  final Duration inferenceTime;
  final DateTime timestamp;

  const DetectionResult({
    required this.objects,
    required this.inferenceTime,
    required this.timestamp,
  });

  int get objectCount => objects.length;

  String get inferenceTimeMs => '${inferenceTime.inMilliseconds}ms';

  static DetectionResult empty() => DetectionResult(
    objects: const [],
    inferenceTime: Duration.zero,
    timestamp: DateTime.now(),
  );

  @override
  List<Object?> get props => [objects, inferenceTime, timestamp];
}

/// Configuration for the object detection model
class DetectionConfig {
  final double confidenceThreshold;
  final double iouThreshold;
  final int maxDetections;
  final int inputSize;

  const DetectionConfig({
    this.confidenceThreshold = 0.5,
    this.iouThreshold = 0.5,
    this.maxDetections = 10,
    this.inputSize = 300,
  });

  DetectionConfig copyWith({
    double? confidenceThreshold,
    double? iouThreshold,
    int? maxDetections,
    int? inputSize,
  }) {
    return DetectionConfig(
      confidenceThreshold: confidenceThreshold ?? this.confidenceThreshold,
      iouThreshold: iouThreshold ?? this.iouThreshold,
      maxDetections: maxDetections ?? this.maxDetections,
      inputSize: inputSize ?? this.inputSize,
    );
  }
}

/// Camera state
enum CameraStatus { uninitialized, initializing, ready, error }

/// All 80 COCO class labels used by SSD MobileNet
const List<String> cocoLabels = [
  'person', 'bicycle', 'car', 'motorcycle', 'airplane', 'bus', 'train',
  'truck', 'boat', 'traffic light', 'fire hydrant', 'stop sign',
  'parking meter', 'bench', 'bird', 'cat', 'dog', 'horse', 'sheep', 'cow',
  'elephant', 'bear', 'zebra', 'giraffe', 'backpack', 'umbrella', 'handbag',
  'tie', 'suitcase', 'frisbee', 'skis', 'snowboard', 'sports ball', 'kite',
  'baseball bat', 'baseball glove', 'skateboard', 'surfboard', 'tennis racket',
  'bottle', 'wine glass', 'cup', 'fork', 'knife', 'spoon', 'bowl', 'banana',
  'apple', 'sandwich', 'orange', 'broccoli', 'carrot', 'hot dog', 'pizza',
  'donut', 'cake', 'chair', 'couch', 'potted plant', 'bed', 'dining table',
  'toilet', 'tv', 'laptop', 'mouse', 'remote', 'keyboard', 'cell phone',
  'microwave', 'oven', 'toaster', 'sink', 'refrigerator', 'book', 'clock',
  'vase', 'scissors', 'teddy bear', 'hair drier', 'toothbrush',
];