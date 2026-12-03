import 'dart:async';
import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:camera/camera.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../../helper/image_utils.dart';
import '../../helper/label_utils.dart';
import '../../helper/nms_utils.dart';
import '../model/detection_model.dart';



part 'detection_event.dart';
part 'detection_state.dart';

class DetectionBloc extends Bloc<DetectionEvent, DetectionState> {
  Interpreter? _interpreter;
  List<CameraDescription> _cameras = [];
  CameraController? _cameraController;
  int _currentCameraIndex = 0;
  bool _isDetecting = false;
  DetectionConfig _config = const DetectionConfig();

  // FPS tracking
  int _frameCount = 0;
  DateTime _fpsTimer = DateTime.now();
  int _currentFps = 0;

  // Labels
  List<String> _labels = [];

  DetectionBloc() : super(const DetectionInitial()) {
    on<InitializeDetector>(_onInitialize);
    on<StartDetection>(_onStartDetection);
    on<StopDetection>(_onStopDetection);
    on<ProcessFrame>(_onProcessFrame);
    on<SwitchCamera>(_onSwitchCamera);
    on<ToggleTorch>(_onToggleTorch);
    on<UpdateConfig>(_onUpdateConfig);
    on<CaptureSnapshot>(_onCaptureSnapshot);
    on<DisposeDetector>(_onDispose);
  }

  // ─── Initialize ───────────────────────────────────────────────
  Future<void> _onInitialize(
      InitializeDetector event,
      Emitter<DetectionState> emit,
      ) async {
    emit(const DetectionLoading(message: 'Loading ML model...'));

    try {
      // Load TFLite model
      _interpreter = await Interpreter.fromAsset(
        'assets/models/detect.tflite',
        options: InterpreterOptions()..threads = 4,
      );

      emit(const DetectionLoading(message: 'Loading labels...'));

      // Load labels
      _labels = await LabelUtils.loadLabels('assets/labels/labelmap.txt');

      emit(const DetectionLoading(message: 'Setting up camera...'));

      // Get available cameras
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        emit(const DetectionError(message: 'No cameras found on device'));
        return;
      }

      // Initialize camera
      await _initCamera(_cameras[_currentCameraIndex]);

      if (_cameraController == null) return;

      emit(DetectionRunning(
        cameraController: _cameraController!,
        result: DetectionResult.empty(),
        config: _config,
      ));

      // Start detection automatically
      add(const StartDetection());
    } catch (e) {
      emit(DetectionError(
        message: 'Failed to initialize: ${e.toString()}',
        error: e,
      ));
    }
  }

  // ─── Start Detection ──────────────────────────────────────────
  Future<void> _onStartDetection(
      StartDetection event,
      Emitter<DetectionState> emit,
      ) async {
    final currentState = state;
    if (currentState is! DetectionRunning &&
        currentState is! DetectionPaused) {
      return;
    }

    final controller = currentState is DetectionRunning
        ? currentState.cameraController
        : (currentState as DetectionPaused).cameraController;

    try {
      await controller.startImageStream((CameraImage image) {
        if (!_isDetecting) {
          add(ProcessFrame(image));
        }
      });
    } catch (e) {
      debugPrint('Error starting image stream: $e');
    }
  }

  // ─── Stop Detection ───────────────────────────────────────────
  Future<void> _onStopDetection(
      StopDetection event,
      Emitter<DetectionState> emit,
      ) async {
    if (state is DetectionRunning) {
      final s = state as DetectionRunning;
      try {
        await s.cameraController.stopImageStream();
      } catch (_) {}
      emit(DetectionPaused(
        cameraController: s.cameraController,
        lastResult: s.result,
        config: s.config,
      ));
    }
  }

  // ─── Process Frame ────────────────────────────────────────────
  Future<void> _onProcessFrame(
      ProcessFrame event,
      Emitter<DetectionState> emit,
      ) async {
    if (_interpreter == null || state is! DetectionRunning) return;
    if (_isDetecting) return;

    _isDetecting = true;
    final s = state as DetectionRunning;
    final stopwatch = Stopwatch()..start();

    try {
      // Run inference in compute isolate to avoid jank
      final result = await compute(
        _runInference,
        _InferenceInput(
          cameraImage: event.image,
          interpreterAddress: _interpreter!.address,
          inputSize: _config.inputSize,
          confidenceThreshold: _config.confidenceThreshold,
          labels: _labels.isEmpty ? cocoLabels : _labels,
        ),
      );

      stopwatch.stop();

      // FPS tracking
      _frameCount++;
      final elapsed = DateTime.now().difference(_fpsTimer).inSeconds;
      if (elapsed >= 1) {
        _currentFps = _frameCount;
        _frameCount = 0;
        _fpsTimer = DateTime.now();
      }

      if (!isClosed) {
        emit(s.copyWith(
          result: DetectionResult(
            objects: result,
            inferenceTime: stopwatch.elapsed,
            timestamp: DateTime.now(),
          ),
          fps: _currentFps,
          isProcessing: false,
        ));
      }
    } catch (e) {
      debugPrint('Inference error: $e');
    } finally {
      _isDetecting = false;
    }
  }

  // ─── Switch Camera ────────────────────────────────────────────
  Future<void> _onSwitchCamera(
      SwitchCamera event,
      Emitter<DetectionState> emit,
      ) async {
    if (_cameras.length < 2) return;
    emit(const DetectionLoading(message: 'Switching camera...'));

    try {
      await _cameraController?.stopImageStream();
      await _cameraController?.dispose();

      _currentCameraIndex = (_currentCameraIndex + 1) % _cameras.length;
      await _initCamera(_cameras[_currentCameraIndex]);

      if (_cameraController != null) {
        emit(DetectionRunning(
          cameraController: _cameraController!,
          result: DetectionResult.empty(),
          config: _config,
        ));
        add(const StartDetection());
      }
    } catch (e) {
      emit(DetectionError(message: 'Camera switch failed: $e'));
    }
  }

  // ─── Toggle Torch ─────────────────────────────────────────────
  Future<void> _onToggleTorch(
      ToggleTorch event,
      Emitter<DetectionState> emit,
      ) async {
    if (state is DetectionRunning) {
      final s = state as DetectionRunning;
      final newTorchState = !s.isTorchOn;
      try {
        await _cameraController?.setFlashMode(
          newTorchState ? FlashMode.torch : FlashMode.off,
        );
        emit(s.copyWith(isTorchOn: newTorchState));
      } catch (e) {
        debugPrint('Torch error: $e');
      }
    }
  }

  // ─── Update Config ────────────────────────────────────────────
  Future<void> _onUpdateConfig(
      UpdateConfig event,
      Emitter<DetectionState> emit,
      ) async {
    _config = event.config;
    if (state is DetectionRunning) {
      final s = state as DetectionRunning;
      emit(s.copyWith(config: event.config));
    }
  }

  // ─── Capture Snapshot ─────────────────────────────────────────
  Future<void> _onCaptureSnapshot(
      CaptureSnapshot event,
      Emitter<DetectionState> emit,
      ) async {
    if (state is! DetectionRunning) return;
    final s = state as DetectionRunning;

    try {
      await s.cameraController.stopImageStream();
      final file = await s.cameraController.takePicture();
      await s.cameraController.startImageStream((_) {});
      add(const StartDetection());

      emit(SnapshotCaptured(imagePath: file.path, result: s.result));
      await Future.delayed(const Duration(seconds: 2));
      emit(s);
    } catch (e) {
      debugPrint('Snapshot error: $e');
    }
  }

  // ─── Dispose ──────────────────────────────────────────────────
  Future<void> _onDispose(
      DisposeDetector event,
      Emitter<DetectionState> emit,
      ) async {
    await _cleanup();
    emit(const DetectionInitial());
  }

  // ─── Helpers ──────────────────────────────────────────────────
  Future<void> _initCamera(CameraDescription camera) async {
    _cameraController = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    await _cameraController!.initialize();
  }

  Future<void> _cleanup() async {
    _isDetecting = false;
    try {
      await _cameraController?.stopImageStream();
    } catch (_) {}
    _cameraController?.dispose();
    _interpreter?.close();
    _interpreter = null;
    _cameraController = null;
  }

  @override
  Future<void> close() async {
    await _cleanup();
    return super.close();
  }
}

// ─── Isolate inference ───────────────────────────────────────────────────────

class _InferenceInput {
  final CameraImage cameraImage;
  final int interpreterAddress;
  final int inputSize;
  final double confidenceThreshold;
  final List<String> labels;

  const _InferenceInput({
    required this.cameraImage,
    required this.interpreterAddress,
    required this.inputSize,
    required this.confidenceThreshold,
    required this.labels,
  });
}

Future<List<DetectedObject>> _runInference(_InferenceInput input) async {
  final interpreter = Interpreter.fromAddress(input.interpreterAddress);

  // ── Inspect input tensor to detect quantized (uint8) vs float32 ──────────
  final inputTensorInfo = interpreter.getInputTensor(0);
  final isQuantized = inputTensorInfo.type == TensorType.uint8;

  // ── Convert YUV420 → RGB Uint8List ────────────────────────────────────────
  final rgbBytes = ImageUtils.convertYUV420ToRGB(
    input.cameraImage,
    input.inputSize,
  );

  // ── Build the correctly-typed input tensor ────────────────────────────────
  // Quantized models: raw uint8 [0–255]
  // Float32 models:   normalized float [0.0–1.0]
  dynamic inputTensor;
  if (isQuantized) {
    // uint8 — use the bytes directly, reshaped
    inputTensor = rgbBytes.reshape([1, input.inputSize, input.inputSize, 3]);
  } else {
    // float32 — normalize to [0.0, 1.0]
    final floatPixels = Float32List(input.inputSize * input.inputSize * 3);
    for (int i = 0; i < rgbBytes.length; i++) {
      floatPixels[i] = rgbBytes[i] / 255.0;
    }
    inputTensor = floatPixels.reshape([1, input.inputSize, input.inputSize, 3]);
  }

  // ── Inspect output tensors to get actual max-detection count ─────────────
  // SSD MobileNet output layout (standard TFLite):
  //   index 0 → boxes   [1, num_detections, 4]   float32
  //   index 1 → classes [1, num_detections]       float32
  //   index 2 → scores  [1, num_detections]       float32
  //   index 3 → count   [1]                       float32
  final numDetections = interpreter.getOutputTensor(0).shape[1]; // e.g. 10

  final outputBoxes   = List.generate(1, (_) => List.generate(numDetections, (_) => List.filled(4, 0.0)));
  final outputClasses = List.generate(1, (_) => List.filled(numDetections, 0.0));
  final outputScores  = List.generate(1, (_) => List.filled(numDetections, 0.0));
  final outputCount   = List.filled(1, 0.0);

  final outputs = {
    0: outputBoxes,
    1: outputClasses,
    2: outputScores,
    3: outputCount,
  };

  interpreter.runForMultipleInputs([inputTensor], outputs);

  // Use model-reported count; clamp to numDetections for safety
  final count = outputCount[0].toInt().clamp(0, numDetections);

  const colors = [
    Color(0xFF00FF88),
    Color(0xFF00C8FF),
    Color(0xFFFF5555),
    Color(0xFFFFCC00),
    Color(0xFFFF69B4),
    Color(0xFF9B59B6),
    Color(0xFF1ABC9C),
    Color(0xFFE67E22),
  ];

  final List<DetectedObject> detections = [];

  for (int i = 0; i < count; i++) {
    final score = outputScores[0][i];
    if (score < input.confidenceThreshold) continue;

    // ── FIX: Label index off-by-one ──────────────────────────────────────────
    // The COCO labelmap.txt has a dummy '???' at index 0. The model's class
    // output is 0-indexed starting at 'person'. After stripping '???' in
    // LabelUtils the list starts at index 0 = 'person', so no adjustment
    // is needed IF the label file was stripped correctly. But as a safety
    // net we also try classIndex+1 when classIndex hits 'unknown'.
    final rawClassIndex = outputClasses[0][i].toInt();

    String label;
    if (rawClassIndex < input.labels.length) {
      label = input.labels[rawClassIndex];
      // If we hit the dummy '???' entry, try the next index
      if (label == '???' && rawClassIndex + 1 < input.labels.length) {
        label = input.labels[rawClassIndex + 1];
      }
    } else {
      label = 'unknown';
    }

    final box = outputBoxes[0][i];
    // SSD output order: [top, left, bottom, right] — all normalized [0,1]
    final rect = Rect.fromLTRB(
      box[1].clamp(0.0, 1.0), // left
      box[0].clamp(0.0, 1.0), // top
      box[3].clamp(0.0, 1.0), // right
      box[2].clamp(0.0, 1.0), // bottom
    );

    detections.add(DetectedObject(
      label: label,
      confidence: score,
      boundingBox: rect,
      color: colors[rawClassIndex % colors.length],
    ));
  }

  return NMSUtils.applyNMS(detections, 0.5);
}