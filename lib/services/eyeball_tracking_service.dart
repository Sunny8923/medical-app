// lib/services/eyeball_tracking_service.dart

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';

class EyeballTrackingService {
  CameraController? _camera;
  late FaceDetector _detector;

  bool _busy = false;
  bool _initialized = false;

  /// Live stream to UI
  final StreamController<Map<String, dynamic>> _stream =
      StreamController.broadcast();
  Stream<Map<String, dynamic>> get stream => _stream.stream;

  /// UI values
  int _currentlyWatching = 0;
  int _totalViews = 0;

  /// Session tracking
  final Map<int, DateTime> _activeSessions = {}; // trackingId -> watchStart
  final Set<int> _countedSessions = {}; // trackingId already counted

  /// CONFIG
  final Duration viewDuration; // minimum watch time to count a view
  final Duration disappearDuration; // must disappear to count a new session
  final double eyeOpenThreshold;
  final double yawTolerance;

  EyeballTrackingService({
    this.viewDuration = const Duration(seconds: 2),
    this.disappearDuration = const Duration(seconds: 2),
    this.eyeOpenThreshold = 0.3,
    this.yawTolerance = 25,
  });

  Future<void> initialize() async {
    if (_initialized) return;

    _detector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        enableTracking: true, // important for tracking multiple users
        performanceMode: FaceDetectorMode.fast,
      ),
    );

    final cams = await availableCameras();
    final front = cams.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cams.first,
    );

    _camera = CameraController(
      front,
      ResolutionPreset.low,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    await _camera!.initialize();
    _camera!.startImageStream((img) => _process(img, front));

    _initialized = true;
  }

  Future<void> _process(CameraImage image, CameraDescription cam) async {
    if (_busy) return;
    _busy = true;

    try {
      final meta = InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: InputImageRotationValue.fromRawValue(cam.sensorOrientation) ??
            InputImageRotation.rotation0deg,
        format: InputImageFormat.nv21,
        bytesPerRow: image.width,
      );

      final bytes = _convertToNV21(image);
      final input = InputImage.fromBytes(bytes: bytes, metadata: meta);

      final faces = await _detector.processImage(input);

      _handleFaces(faces);
    } catch (_) {}

    _busy = false;
  }

  Uint8List _convertToNV21(CameraImage image) {
    final width = image.width;
    final height = image.height;

    final ySize = width * height;
    final uvSize = width * height ~/ 2;

    final out = Uint8List(ySize + uvSize);
    out.setRange(0, ySize, image.planes[0].bytes);

    int uvIndex = ySize;
    final u = image.planes[1];
    final v = image.planes[2];
    final rowStride = v.bytesPerRow;
    final pixelStride = v.bytesPerPixel!;

    for (int y = 0; y < height ~/ 2; y++) {
      for (int x = 0; x < width ~/ 2; x++) {
        final off = y * rowStride + x * pixelStride;
        out[uvIndex++] = v.bytes[off];
        out[uvIndex++] = u.bytes[off];
      }
    }

    return out;
  }

  void _handleFaces(List<Face> faces) {
    final now = DateTime.now();

    // Update currently watching count
    _currentlyWatching = faces.length;

    // Remove faces that disappeared too long
    final disappearedIds = _activeSessions.keys
        .where((id) => faces.every((f) => (f.trackingId ?? f.hashCode) != id))
        .toList();

    for (var id in disappearedIds) {
      final start = _activeSessions[id]!;
      if (now.difference(start) >= disappearDuration) {
        _activeSessions.remove(id);
        _countedSessions.remove(id); // allow counting again next time
      }
    }

    for (var face in faces) {
      final id = face.trackingId ?? face.hashCode;

      double left = face.leftEyeOpenProbability ?? 0;
      double right = face.rightEyeOpenProbability ?? 0;
      final eyesOpen = left > eyeOpenThreshold || right > eyeOpenThreshold;

      final yaw = face.headEulerAngleY ?? 0;
      final facing = yaw.abs() < yawTolerance;

      if (!eyesOpen || !facing) continue;

      // Start session if not already started
      _activeSessions[id] ??= now;

      // Count view if watched long enough and not counted yet
      final start = _activeSessions[id]!;
      if (now.difference(start) >= viewDuration &&
          !_countedSessions.contains(id)) {
        _totalViews++;
        _countedSessions.add(id); // mark as counted
      }
    }

    _pushUpdate();
  }

  void _pushUpdate() {
    _stream.add({
      "watching": _currentlyWatching,
      "totalViews": _totalViews,
    });
  }

  Future<void> dispose() async {
    try {
      await _camera?.stopImageStream();
    } catch (_) {}

    await _camera?.dispose();
    await _detector.close();
    await _stream.close();
  }
}
