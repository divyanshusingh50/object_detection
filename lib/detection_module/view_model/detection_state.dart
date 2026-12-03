part of 'detection_bloc.dart';

abstract class DetectionState extends Equatable {
  const DetectionState();

  @override
  List<Object?> get props => [];
}

/// Initial state before anything is set up
class DetectionInitial extends DetectionState {
  const DetectionInitial();
}

/// Loading model and camera
class DetectionLoading extends DetectionState {
  final String message;
  const DetectionLoading({this.message = 'Initializing...'});

  @override
  List<Object?> get props => [message];
}

/// Camera ready, detection active
class DetectionRunning extends DetectionState {
  final CameraController cameraController;
  final DetectionResult result;
  final DetectionConfig config;
  final bool isTorchOn;
  final bool isProcessing;
  final int fps;

  const DetectionRunning({
    required this.cameraController,
    required this.result,
    required this.config,
    this.isTorchOn = false,
    this.isProcessing = false,
    this.fps = 0,
  });

  DetectionRunning copyWith({
    CameraController? cameraController,
    DetectionResult? result,
    DetectionConfig? config,
    bool? isTorchOn,
    bool? isProcessing,
    int? fps,
  }) {
    return DetectionRunning(
      cameraController: cameraController ?? this.cameraController,
      result: result ?? this.result,
      config: config ?? this.config,
      isTorchOn: isTorchOn ?? this.isTorchOn,
      isProcessing: isProcessing ?? this.isProcessing,
      fps: fps ?? this.fps,
    );
  }

  @override
  List<Object?> get props =>
      [cameraController, result, config, isTorchOn, isProcessing, fps];
}

/// Detection paused
class DetectionPaused extends DetectionState {
  final CameraController cameraController;
  final DetectionResult lastResult;
  final DetectionConfig config;

  const DetectionPaused({
    required this.cameraController,
    required this.lastResult,
    required this.config,
  });

  @override
  List<Object?> get props => [cameraController, lastResult, config];
}

/// Snapshot captured
class SnapshotCaptured extends DetectionState {
  final String imagePath;
  final DetectionResult result;

  const SnapshotCaptured({required this.imagePath, required this.result});

  @override
  List<Object?> get props => [imagePath, result];
}

/// Error state
class DetectionError extends DetectionState {
  final String message;
  final Object? error;

  const DetectionError({required this.message, this.error});

  @override
  List<Object?> get props => [message, error];
}