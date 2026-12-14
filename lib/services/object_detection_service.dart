import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/bounding_box.dart';
import '../models/detection_result.dart';
import '../utils/constants.dart';
import 'tts_service.dart';
import 'history_service.dart';

class ObjectDetectionService {
  static final ObjectDetectionService _instance = ObjectDetectionService._internal();
  factory ObjectDetectionService() => _instance;

  Interpreter? _interpreter;
  List<String> _labels = [];
  bool _isModelLoaded = false;
  bool _isProcessing = false;

  final TtsService _tts = TtsService();
  final HistoryService _history = HistoryService();

  // Cooldown cache to prevent speech bombardment of identical objects
  final Map<String, DateTime> _recentAnnouncements = {};
  static const Duration announcementCooldown = Duration(seconds: 4);

  bool get isModelLoaded => _isModelLoaded;
  bool get isProcessing => _isProcessing;

  ObjectDetectionService._internal();

  Future<bool> initialize() async {
    if (_isModelLoaded && _interpreter != null) return true;

    try {
      // Load COCO Labels
      final labelData = await rootBundle.loadString('assets/models/labels.txt');
      _labels = labelData
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();

      // Load TFLite Model
      final options = InterpreterOptions()..threads = 2;
      _interpreter = await Interpreter.fromAsset(
        'assets/models/ssd_mobilenet.tflite',
        options: options,
      );

      _isModelLoaded = true;
      debugPrint('ObjectDetectionService loaded with ${_labels.length} classes.');
      return true;
    } catch (e) {
      _isModelLoaded = false;
      debugPrint('Error loading TFLite model: $e');
      return false;
    }
  }

  /// Runs object detection on an image file and returns filtered detection results
  Future<List<DetectionResult>> detectObjects(
    String imagePath, {
    double confidenceThreshold = AppConstants.defaultDetectionConfidence,
    bool speakResult = true,
  }) async {
    if (_isProcessing) return [];
    _isProcessing = true;

    try {
      if (!_isModelLoaded) {
        final ready = await initialize();
        if (!ready) {
          if (speakResult) {
            await _tts.speak('Object detection model is initializing or unavailable.');
          }
          return [];
        }
      }

      final fileBytes = await File(imagePath).readAsBytes();
      final decodedImage = img.decodeImage(fileBytes);
      if (decodedImage == null) {
        if (speakResult) {
          await _tts.speak('Unable to process the captured image.');
        }
        return [];
      }

      // Preprocess image to 300x300 standard MobileNet input
      final resizedImage = img.copyResize(
        decodedImage,
        width: AppConstants.modelInputSize,
        height: AppConstants.modelInputSize,
      );

      // Prepare normalized input tensor [1, 300, 300, 3]
      final input = List.generate(
        1,
        (_) => List.generate(
          AppConstants.modelInputSize,
          (y) => List.generate(
            AppConstants.modelInputSize,
            (x) {
              final pixel = resizedImage.getPixel(x, y);
              return [
                pixel.rNormalized.toDouble(),
                pixel.gNormalized.toDouble(),
                pixel.bNormalized.toDouble(),
              ];
            },
          ),
        ),
      );

      // Output tensors matching SSD MobileNet PostProcess signatures:
      // 0: boxes [1, 10, 4]
      // 1: classes [1, 10]
      // 2: scores [1, 10]
      // 3: count [1]
      final outputLocations = List.generate(1, (_) => List.generate(10, (_) => List.filled(4, 0.0)));
      final outputClasses = List.generate(1, (_) => List.filled(10, 0.0));
      final outputScores = List.generate(1, (_) => List.filled(10, 0.0));
      final numDetections = List.filled(1, 0.0);

      final outputs = {
        0: outputLocations,
        1: outputClasses,
        2: outputScores,
        3: numDetections,
      };

      _interpreter!.runForMultipleInputs([input], outputs);

      final List<DetectionResult> results = [];
      final int count = (numDetections[0] as num).toInt().clamp(0, 10);

      for (int i = 0; i < count; i++) {
        final double score = (outputScores[0][i] as num).toDouble();
        if (score >= confidenceThreshold) {
          final int classIndex = (outputClasses[0][i] as num).toInt();
          final String label = (classIndex >= 0 && classIndex < _labels.length)
              ? _labels[classIndex]
              : 'object';

          final boxData = outputLocations[0][i];
          final boundingBox = BoundingBox(
            ymin: (boxData[0] as num).toDouble(),
            xmin: (boxData[1] as num).toDouble(),
            ymax: (boxData[2] as num).toDouble(),
            xmax: (boxData[3] as num).toDouble(),
          );

          results.add(DetectionResult(
            label: label,
            confidence: score,
            boundingBox: boundingBox,
          ));
        }
      }

      if (results.isEmpty) {
        if (speakResult) {
          await _tts.speak('No clear objects detected in front of the camera.');
        }
        return [];
      }

      // Voice announcements with anti-repetition cooldown
      if (speakResult) {
        await _announceDetections(results);
      }

      // Persist in history
      final historySummary = results.map((r) => '${r.label} (${r.boundingBox.spatialDescription})').join(', ');
      await _history.addItem(
        type: 'object_detection',
        title: 'Object Detection',
        content: historySummary,
      );

      return results;
    } catch (e) {
      debugPrint('Object detection error: $e');
      if (speakResult) {
        await _tts.speak('Error analyzing objects. Please try again.');
      }
      return [];
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> _announceDetections(List<DetectionResult> detections) async {
    final now = DateTime.now();
    final List<String> phrases = [];

    for (final d in detections) {
      final key = '${d.label}_${d.boundingBox.spatialDescription}';
      final lastSpoken = _recentAnnouncements[key];

      if (lastSpoken == null || now.difference(lastSpoken) > announcementCooldown) {
        _recentAnnouncements[key] = now;
        phrases.add(d.spokenAnnouncement);
      }
    }

    if (phrases.isNotEmpty) {
      await _tts.speak(phrases.join(' '));
    }
  }

  void dispose() {
    _interpreter?.close();
  }
}

