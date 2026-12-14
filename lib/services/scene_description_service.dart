import 'package:flutter/foundation.dart';
import '../models/detection_result.dart';
import 'object_detection_service.dart';
import 'tts_service.dart';
import 'history_service.dart';

class SceneDescriptionService {
  static final SceneDescriptionService _instance = SceneDescriptionService._internal();
  factory SceneDescriptionService() => _instance;

  final ObjectDetectionService _detectionService = ObjectDetectionService();
  final TtsService _tts = TtsService();
  final HistoryService _history = HistoryService();

  bool _isDescribing = false;
  bool get isDescribing => _isDescribing;

  SceneDescriptionService._internal();

  /// Captures and interprets scene topology from an image path
  Future<String?> describeScene(String imagePath) async {
    if (_isDescribing) return null;
    _isDescribing = true;

    try {
      await _tts.speak('Observing your surroundings. Please hold the phone steady.');

      // Perform object detection without individual announcements
      final List<DetectionResult> detections = await _detectionService.detectObjects(
        imagePath,
        confidenceThreshold: 0.45,
        speakResult: false,
      );

      if (detections.isEmpty) {
        const fallback = 'The immediate area in front of the camera appears clear, or lighting is too dim to detect distinct objects.';
        await _tts.speak(fallback);
        return fallback;
      }

      // Group objects spatially
      final List<String> leftObjects = [];
      final List<String> centerObjects = [];
      final List<String> rightObjects = [];

      for (final d in detections) {
        final pos = d.boundingBox.spatialDescription;
        if (pos == 'on your left') {
          leftObjects.add(d.label);
        } else if (pos == 'on your right') {
          rightObjects.add(d.label);
        } else {
          centerObjects.add(d.label);
        }
      }

      final List<String> scenePhrases = [];

      if (centerObjects.isNotEmpty) {
        final centerGroup = _formatObjectList(centerObjects);
        scenePhrases.add('There is $centerGroup in front of you');
      }

      if (leftObjects.isNotEmpty) {
        final leftGroup = _formatObjectList(leftObjects);
        scenePhrases.add('$leftGroup on your left');
      }

      if (rightObjects.isNotEmpty) {
        final rightGroup = _formatObjectList(rightObjects);
        scenePhrases.add('$rightGroup on your right');
      }

      final sceneDescription = '${scenePhrases.join(', and ')}.';

      // Persist in history
      await _history.addItem(
        type: 'scene_description',
        title: 'Scene Description',
        content: sceneDescription,
      );

      // Announce the synthesized scene
      await _tts.speak(sceneDescription);
      return sceneDescription;
    } catch (e) {
      debugPrint('Scene description error: $e');
      await _tts.speak('Unable to describe surroundings right now. Please try again.');
      return null;
    } finally {
      _isDescribing = false;
    }
  }

  String _formatObjectList(List<String> items) {
    if (items.isEmpty) return '';
    // De-duplicate within the same spatial zone
    final uniqueItems = items.toSet().toList();

    if (uniqueItems.length == 1) {
      return '${_getIndefiniteArticle(uniqueItems[0])} ${uniqueItems[0]}';
    } else if (uniqueItems.length == 2) {
      return '${_getIndefiniteArticle(uniqueItems[0])} ${uniqueItems[0]} and ${_getIndefiniteArticle(uniqueItems[1])} ${uniqueItems[1]}';
    } else {
      final formatted = uniqueItems
          .take(3)
          .map((i) => '${_getIndefiniteArticle(i)} $i')
          .join(', ');
      return formatted;
    }
  }

  String _getIndefiniteArticle(String word) {
    if (word.isEmpty) return 'a';
    final firstChar = word[0].toLowerCase();
    return ['a', 'e', 'i', 'o', 'u'].contains(firstChar) ? 'an' : 'a';
  }
}

