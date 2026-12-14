import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../models/detection_result.dart';
import '../models/voice_command.dart';
import '../services/camera_service.dart';
import '../services/ocr_service.dart';
import '../services/object_detection_service.dart';
import '../services/scene_description_service.dart';
import '../services/tts_service.dart';
import '../services/voice_service.dart';
import '../utils/constants.dart';
import '../widgets/accessible_button.dart';

class CameraScreen extends StatefulWidget {
  final String initialAction; // 'read_text', 'identify_objects', 'describe_surroundings', 'none'

  const CameraScreen({
    super.key,
    this.initialAction = 'none',
  });

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  final CameraService _cameraService = CameraService();
  final OcrService _ocrService = OcrService();
  final ObjectDetectionService _objectService = ObjectDetectionService();
  final SceneDescriptionService _sceneService = SceneDescriptionService();
  final TtsService _tts = TtsService();
  final VoiceService _voice = VoiceService();

  bool _isBusy = false;
  String _statusMessage = 'Point the camera at an object or document';
  List<DetectionResult> _detectedBoxes = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCameraAndVoice();
  }

  Future<void> _initializeCameraAndVoice() async {
    final success = await _cameraService.initialize();
    if (!mounted) return;

    if (success) {
      // Connect voice handler to this screen
      _voice.onCommandReceived = _handleVoiceCommand;
      _voice.startListening();

      // Execute requested initial action once camera is ready
      if (widget.initialAction == 'read_text') {
        Future.delayed(const Duration(milliseconds: 500), _performReadText);
      } else if (widget.initialAction == 'identify_objects') {
        Future.delayed(const Duration(milliseconds: 500), _performIdentifyObjects);
      } else if (widget.initialAction == 'describe_surroundings') {
        Future.delayed(const Duration(milliseconds: 500), _performDescribeSurroundings);
      } else {
        await _tts.speak('Camera opened. Say Read Text, Identify Objects, or Describe Surroundings.');
      }
    } else {
      await _tts.speak('Failed to initialize camera. Returning to home.');
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      _cameraService.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _cameraService.initialize();
    }
  }

  void _handleVoiceCommand(AppCommand command, String rawText) {
    if (!mounted) return;

    switch (command) {
      case AppCommand.readText:
        _performReadText();
        break;
      case AppCommand.identifyObjects:
      case AppCommand.whatIsThis:
        _performIdentifyObjects();
        break;
      case AppCommand.describeSurroundings:
        _performDescribeSurroundings();
        break;
      case AppCommand.takePicture:
        _performTakePictureOnly();
        break;
      case AppCommand.repeat:
        _tts.repeat();
        break;
      case AppCommand.pause:
        _tts.pause();
        break;
      case AppCommand.resume:
        _tts.resume();
        break;
      case AppCommand.stop:
        _tts.stop();
        setState(() {
          _isBusy = false;
          _statusMessage = 'Stopped. Say a command to continue.';
        });
        break;
      case AppCommand.help:
        _tts.speak(
          'Camera commands: Say Read Text to scan documents. Say Identify Objects or What is this to detect objects. Say Describe Surroundings for a full scene description. Say Take Picture to capture photo. Say Go Back to return.',
        );
        break;
      case AppCommand.goBack:
        _tts.speak('Closing camera.');
        Navigator.of(context).pop();
        break;
      default:
        debugPrint('CameraScreen received unhandled command: $command');
    }
  }

  Future<void> _performReadText() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _statusMessage = 'Reading text from camera view...';
    });

    final photo = await _cameraService.captureImage();
    if (photo != null) {
      await _ocrService.processImage(photo.path);
    }

    if (mounted) {
      setState(() {
        _isBusy = false;
        _statusMessage = 'Text read complete. Say a command.';
      });
    }
  }

  Future<void> _performIdentifyObjects() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _statusMessage = 'Identifying objects in view...';
    });

    final photo = await _cameraService.captureImage();
    if (photo != null) {
      final results = await _objectService.detectObjects(photo.path);
      if (mounted) {
        setState(() {
          _detectedBoxes = results;
        });
      }
    }

    if (mounted) {
      setState(() {
        _isBusy = false;
        _statusMessage = 'Identification complete. Say a command.';
      });
    }
  }

  Future<void> _performDescribeSurroundings() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _statusMessage = 'Describing surroundings...';
    });

    final photo = await _cameraService.captureImage();
    if (photo != null) {
      await _sceneService.describeScene(photo.path);
    }

    if (mounted) {
      setState(() {
        _isBusy = false;
        _statusMessage = 'Scene described. Say a command.';
      });
    }
  }

  Future<void> _performTakePictureOnly() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _statusMessage = 'Capturing photo...';
    });

    final photo = await _cameraService.captureImage();
    if (photo != null) {
      await _tts.speak('Picture captured successfully.');
    }

    if (mounted) {
      setState(() {
        _isBusy = false;
        _statusMessage = 'Photo taken. Say a command.';
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cameraReady = _cameraService.isInitialized;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: AppConstants.surface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppConstants.primary, size: 30),
          tooltip: 'Go back to Home Assistant',
          onPressed: () {
            _tts.speak('Closing camera.');
            Navigator.pop(context);
          },
        ),
        title: const Text(
          'Live Camera Assistant',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppConstants.primary,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.stop_circle, color: AppConstants.errorColor, size: 32),
            tooltip: 'Emergency Stop',
            onPressed: () {
              _tts.stop();
              setState(() => _isBusy = false);
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Viewfinder Preview
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (cameraReady)
                    CameraPreview(_cameraService.controller!)
                  else
                    const Center(
                      child: CircularProgressIndicator(color: AppConstants.primary),
                    ),

                  // Overlay bounding boxes for sighted companions or accessibility testing
                  if (_detectedBoxes.isNotEmpty)
                    CustomPaint(
                      painter: _BoundingBoxPainter(_detectedBoxes),
                    ),

                  // Status Banner
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppConstants.primary, width: 2),
                      ),
                      child: Text(
                        _statusMessage,
                        style: const TextStyle(
                          color: AppConstants.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),

                  if (_isBusy)
                    Container(
                      color: Colors.black54,
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: AppConstants.primary,
                          strokeWidth: 4,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Accessible Controls for Manual Taps
            Container(
              color: AppConstants.surface,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AccessibleButton(
                          label: 'Read Text',
                          semanticHint: 'Say Read Text or tap to scan document',
                          icon: Icons.text_fields,
                          onPressed: _performReadText,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AccessibleButton(
                          label: 'Identify',
                          semanticHint: 'Say Identify Objects or tap to detect objects',
                          icon: Icons.center_focus_strong,
                          onPressed: _performIdentifyObjects,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: AccessibleButton(
                          label: 'Describe',
                          semanticHint: 'Say Describe Surroundings or tap for scene summary',
                          icon: Icons.wb_sunny,
                          isSecondary: true,
                          onPressed: _performDescribeSurroundings,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AccessibleButton(
                          label: 'Take Picture',
                          semanticHint: 'Say Take Picture or tap to snap photo',
                          icon: Icons.camera_alt,
                          isSecondary: true,
                          onPressed: _performTakePictureOnly,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoundingBoxPainter extends CustomPainter {
  final List<DetectionResult> boxes;
  _BoundingBoxPainter(this.boxes);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppConstants.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    for (final box in boxes) {
      final rect = Rect.fromLTRB(
        box.boundingBox.xmin * size.width,
        box.boundingBox.ymin * size.height,
        box.boundingBox.xmax * size.width,
        box.boundingBox.ymax * size.height,
      );
      canvas.drawRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BoundingBoxPainter oldDelegate) => true;
}

