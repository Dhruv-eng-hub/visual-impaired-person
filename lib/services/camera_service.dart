import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'tts_service.dart';

class CameraService with ChangeNotifier {
  static final CameraService _instance = CameraService._internal();
  factory CameraService() => _instance;

  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isInitialized = false;
  bool _isProcessingFrame = false;
  final TtsService _tts = TtsService();

  CameraController? get controller => _controller;
  bool get isInitialized => _isInitialized && _controller != null && _controller!.value.isInitialized;
  bool get isProcessingFrame => _isProcessingFrame;

  CameraService._internal();

  Future<bool> initialize() async {
    if (_isInitialized && _controller != null) {
      return true;
    }

    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        await _tts.speak('No cameras detected on this device.');
        return false;
      }

      // Default to back camera for viewing environment
      final backCamera = _cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras.first,
      );

      _controller = CameraController(
        backCamera,
        ResolutionPreset.medium, // Optimal balance of quality and ML inference speed
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _controller!.initialize();
      _isInitialized = true;
      notifyListeners();
      return true;
    } catch (e) {
      _isInitialized = false;
      debugPrint('CameraService initialization error: $e');
      await _tts.speak('Camera could not be started. Please check camera permissions.');
      return false;
    }
  }

  Future<XFile?> captureImage() async {
    if (!isInitialized) {
      final success = await initialize();
      if (!success) return null;
    }

    try {
      if (_controller!.value.isTakingPicture) {
        return null;
      }
      final file = await _controller!.takePicture();
      return file;
    } catch (e) {
      debugPrint('Error capturing photo: $e');
      await _tts.speak('Failed to capture photo. Please hold steady and try again.');
      return null;
    }
  }

  Future<void> dispose() async {
    _isInitialized = false;
    await _controller?.dispose();
    _controller = null;
    notifyListeners();
  }
}

