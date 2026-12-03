import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:object_detection_app/detection_module/view/settings_sheet.dart';
import 'package:object_detection_app/detection_module/view/start_overlay.dart';

import '../view_model/detection_bloc.dart';
import 'bounding_box_painter.dart';
import 'detection_panel.dart';


class DetectionScreen extends StatefulWidget {
  const DetectionScreen({super.key});

  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    context.read<DetectionBloc>().add(const InitializeDetector());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      context.read<DetectionBloc>().add(const StopDetection());
    } else if (state == AppLifecycleState.resumed) {
      context.read<DetectionBloc>().add(const StartDetection());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: BlocConsumer<DetectionBloc, DetectionState>(
        listener: (context, state) {
          if (state is DetectionError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: const Color(0xFFFF5555),
              ),
            );
          }
          if (state is SnapshotCaptured) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('📸 Snapshot saved!'),
                backgroundColor: Color(0xFF00FF88),
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is DetectionLoading) {
            return _LoadingView(message: state.message);
          }

          if (state is DetectionError) {
            return _ErrorView(message: state.message);
          }

          if (state is DetectionRunning) {
            return _DetectionView(state: state);
          }

          if (state is DetectionPaused) {
            return _PausedView(state: state);
          }

          return _LoadingView(message: 'Starting...');
        },
      ),
    );
  }
}

// ─── Loading ──────────────────────────────────────────────────────────────────
class _LoadingView extends StatelessWidget {
  final String message;
  const _LoadingView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF080B10),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Animated logo
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF00FF88), width: 2),
              ),
              child: const Icon(
                Icons.center_focus_strong_rounded,
                color: Color(0xFF00FF88),
                size: 40,
              ),
            )
                .animate(onPlay: (c) => c.repeat())
                .shimmer(duration: 1500.ms, color: const Color(0xFF00FF88)),
            const SizedBox(height: 24),
            Text(
              message,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 16),
            const SizedBox(
              width: 120,
              child: LinearProgressIndicator(
                backgroundColor: Color(0xFF1A2030),
                valueColor: AlwaysStoppedAnimation(Color(0xFF00FF88)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Error ────────────────────────────────────────────────────────────────────
class _ErrorView extends StatelessWidget {
  final String message;
  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF080B10),
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Color(0xFFFF5555), size: 56),
            const SizedBox(height: 16),
            const Text(
              'Initialization Failed',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00FF88),
                foregroundColor: Colors.black,
              ),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              onPressed: () {
                context.read<DetectionBloc>().add(const InitializeDetector());
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Paused ───────────────────────────────────────────────────────────────────
class _PausedView extends StatelessWidget {
  final DetectionPaused state;
  const _PausedView({required this.state});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(state.cameraController),
        Container(color: Colors.black45),
        Center(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00FF88),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Resume Detection', style: TextStyle(fontWeight: FontWeight.w700)),
            onPressed: () {
              context.read<DetectionBloc>().add(const StartDetection());
            },
          ),
        ),
      ],
    );
  }
}

// ─── Main Detection View ──────────────────────────────────────────────────────
class _DetectionView extends StatelessWidget {
  final DetectionRunning state;
  const _DetectionView({required this.state});

  @override
  Widget build(BuildContext context) {
    final controller = state.cameraController;
    final previewSize = controller.value.previewSize ?? const Size(640, 480);

    return Stack(
      fit: StackFit.expand,
      children: [
        // ── Camera preview ────────────────────────────────────────
        CameraPreview(controller),

        // ── Bounding box overlay ──────────────────────────────────
        CustomPaint(
          painter: BoundingBoxPainter(
            objects: state.result.objects,
            previewSize: previewSize,
            isFrontCamera:
            controller.description.lensDirection == CameraLensDirection.front,
          ),
        ),

        // ── Scan line animation ───────────────────────────────────
        const _ScanLineEffect(),

        // ── Stats HUD ─────────────────────────────────────────────
        StatsOverlay(
          result: state.result,
          fps: state.fps,
          isProcessing: state.isProcessing,
        ),

        // ── Detected labels panel ─────────────────────────────────
        DetectionPanel(objects: state.result.objects),

        // ── App bar ───────────────────────────────────────────────
        _TopBar(state: state),

        // ── Bottom controls ───────────────────────────────────────
        _BottomControls(state: state),
      ],
    );
  }
}

// ─── Scan Line Effect ─────────────────────────────────────────────────────────
class _ScanLineEffect extends StatelessWidget {
  const _ScanLineEffect();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.4),
              Colors.transparent,
              Colors.transparent,
              Colors.black.withOpacity(0.5),
            ],
            stops: const [0, 0.15, 0.85, 1],
          ),
        ),
      ),
    );
  }
}

// ─── Top Bar ──────────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final DetectionRunning state;
  const _TopBar({required this.state});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              // Title
              const Text(
                'OBJECT\nDETECTOR',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),

              // Torch toggle
              _CircleButton(
                icon: state.isTorchOn
                    ? Icons.flash_on_rounded
                    : Icons.flash_off_rounded,
                color: state.isTorchOn
                    ? const Color(0xFFFFCC00)
                    : Colors.white54,
                onTap: () =>
                    context.read<DetectionBloc>().add(const ToggleTorch()),
              ),
              const SizedBox(width: 8),

              // Settings
              _CircleButton(
                icon: Icons.tune_rounded,
                color: Colors.white70,
                onTap: () => showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  builder: (_) => BlocProvider.value(
                    value: context.read<DetectionBloc>(),
                    child: SettingsSheet(config: state.config),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Bottom Controls ──────────────────────────────────────────────────────────
class _BottomControls extends StatelessWidget {
  final DetectionRunning state;
  const _BottomControls({required this.state});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Switch camera
              _CircleButton(
                icon: Icons.flip_camera_ios_rounded,
                color: Colors.white70,
                size: 50,
                onTap: () =>
                    context.read<DetectionBloc>().add(const SwitchCamera()),
              ),

              // Capture snapshot
              GestureDetector(
                onTap: () =>
                    context.read<DetectionBloc>().add(const CaptureSnapshot()),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: const Color(0xFF00FF88), width: 3),
                    color: Colors.black38,
                  ),
                  child: const Icon(
                    Icons.camera_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ).animate(onPlay: (c) => c.repeat(reverse: true))
                  .scaleXY(begin: 1, end: 1.04, duration: 1200.ms),

              // Pause/resume toggle
              _CircleButton(
                icon: Icons.pause_rounded,
                color: Colors.white70,
                size: 50,
                onTap: () =>
                    context.read<DetectionBloc>().add(const StopDetection()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final double size;

  const _CircleButton({
    required this.icon,
    required this.color,
    required this.onTap,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black38,
          border: Border.all(color: Colors.white12),
        ),
        child: Icon(icon, color: color, size: size * 0.48),
      ),
    );
  }
}