part of 'detection_bloc.dart';

abstract class DetectionEvent extends Equatable {
  const DetectionEvent();

  @override
  List<Object?> get props => [];
}

/// Initialize camera and load the ML model
class InitializeDetector extends DetectionEvent {
  const InitializeDetector();
}

/// Start continuous object detection stream
class StartDetection extends DetectionEvent {
  const StartDetection();
}

/// Stop the detection stream
class StopDetection extends DetectionEvent {
  const StopDetection();
}

/// Process a single camera frame
class ProcessFrame extends DetectionEvent {
  final CameraImage image;
  const ProcessFrame(this.image);

  @override
  List<Object?> get props => [image];
}

/// Switch between front and back camera
class SwitchCamera extends DetectionEvent {
  const SwitchCamera();
}

/// Toggle flashlight/torch
class ToggleTorch extends DetectionEvent {
  const ToggleTorch();
}

/// Update detection config (threshold, etc.)
class UpdateConfig extends DetectionEvent {
  final DetectionConfig config;
  const UpdateConfig(this.config);

  @override
  List<Object?> get props => [config];
}

/// Capture a still photo with detections overlaid
class CaptureSnapshot extends DetectionEvent {
  const CaptureSnapshot();
}

/// Dispose resources
class DisposeDetector extends DetectionEvent {
  const DisposeDetector();
}