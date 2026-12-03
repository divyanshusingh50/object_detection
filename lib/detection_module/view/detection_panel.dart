import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../model/detection_model.dart';

class DetectionPanel extends StatelessWidget {
  final List<DetectedObject> objects;

  const DetectionPanel({super.key, required this.objects});

  @override
  Widget build(BuildContext context) {
    if (objects.isEmpty) {
      return Positioned(
        bottom: 120,
        left: 16,
        right: 16,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white12),
            ),
            child: const Text(
              'Point camera at objects',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ),
        ).animate().fadeIn(),
      );
    }

    return Positioned(
      bottom: 120,
      left: 16,
      right: 16,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: objects
              .map((obj) => _ObjectChip(object: obj))
              .toList(),
        ),
      ),
    );
  }
}

class _ObjectChip extends StatelessWidget {
  final DetectedObject object;

  const _ObjectChip({required this.object});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: object.color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: object.color.withOpacity(0.6), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: object.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            object.label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            object.confidencePercent,
            style: TextStyle(
              color: object.color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    ).animate().slideX(begin: 0.3, duration: 250.ms).fadeIn(duration: 250.ms);
  }
}