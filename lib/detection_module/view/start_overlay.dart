import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../model/detection_model.dart';

class StatsOverlay extends StatelessWidget {
  final DetectionResult result;
  final int fps;
  final bool isProcessing;

  const StatsOverlay({
    super.key,
    required this.result,
    required this.fps,
    required this.isProcessing,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 16,
      left: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatChip(
            icon: Icons.speed_rounded,
            label: 'FPS',
            value: '$fps',
            color: _fpsColor(fps),
          ),
          const SizedBox(height: 6),
          _StatChip(
            icon: Icons.memory_rounded,
            label: 'Inference',
            value: result.inferenceTimeMs,
            color: const Color(0xFF00C8FF),
          ),
          const SizedBox(height: 6),
          _StatChip(
            icon: Icons.center_focus_strong_rounded,
            label: 'Objects',
            value: '${result.objectCount}',
            color: const Color(0xFF00FF88),
          ),
          if (isProcessing) ...[
            const SizedBox(height: 6),
            _ProcessingIndicator(),
          ],
        ],
      ).animate().fadeIn(duration: 400.ms),
    );
  }

  Color _fpsColor(int fps) {
    if (fps >= 20) return const Color(0xFF00FF88);
    if (fps >= 10) return const Color(0xFFFFCC00);
    return const Color(0xFFFF5555);
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.4), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 5),
          Text(
            '$label ',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 10,
              fontFamily: 'monospace',
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}

class _ProcessingIndicator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 10,
            height: 10,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              valueColor: AlwaysStoppedAnimation(const Color(0xFF00C8FF)),
            ),
          ),
          const SizedBox(width: 6),
          const Text(
            'Processing',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 10,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}