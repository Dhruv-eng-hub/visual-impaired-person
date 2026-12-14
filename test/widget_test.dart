import 'package:flutter_test/flutter_test.dart';
import 'package:vision_voice_assistant/models/bounding_box.dart';
import 'package:vision_voice_assistant/models/detection_result.dart';
import 'package:vision_voice_assistant/models/history_item.dart';
import 'package:vision_voice_assistant/models/voice_command.dart';

void main() {
  group('VoiceCommandParser Tests', () {
    test('Parses all mandatory voice commands accurately', () {
      expect(VoiceCommandParser.parse('Open Camera'), AppCommand.openCamera);
      expect(VoiceCommandParser.parse('Read Text'), AppCommand.readText);
      expect(VoiceCommandParser.parse('Identify Objects'), AppCommand.identifyObjects);
      expect(VoiceCommandParser.parse('Describe Surroundings'), AppCommand.describeSurroundings);
      expect(VoiceCommandParser.parse('Repeat'), AppCommand.repeat);
      expect(VoiceCommandParser.parse('Pause'), AppCommand.pause);
      expect(VoiceCommandParser.parse('Resume'), AppCommand.resume);
      expect(VoiceCommandParser.parse('Stop'), AppCommand.stop);
      expect(VoiceCommandParser.parse('Help'), AppCommand.help);
      expect(VoiceCommandParser.parse('Read History'), AppCommand.readHistory);
      expect(VoiceCommandParser.parse('Previous Result'), AppCommand.previousResult);
      expect(VoiceCommandParser.parse('Next Result'), AppCommand.nextResult);
      expect(VoiceCommandParser.parse('What is this?'), AppCommand.whatIsThis);
      expect(VoiceCommandParser.parse('Take Picture'), AppCommand.takePicture);
      expect(VoiceCommandParser.parse('Go Back'), AppCommand.goBack);
      expect(VoiceCommandParser.parse('Exit Application'), AppCommand.exitApp);
      expect(VoiceCommandParser.parse('Clear History'), AppCommand.clearHistory);
    });

    test('Handles punctuation, casing, and spoken variations', () {
      expect(VoiceCommandParser.parse('  what is this???  '), AppCommand.whatIsThis);
      expect(VoiceCommandParser.parse('PLEASE READ DOCUMENT'), AppCommand.readText);
      expect(VoiceCommandParser.parse('shut up'), AppCommand.stop);
      expect(VoiceCommandParser.parse('what is around me'), AppCommand.describeSurroundings);
    });
  });

  group('BoundingBox Spatial Analysis Tests', () {
    test('Identifies left, center, and right orientation correctly', () {
      const leftBox = BoundingBox(ymin: 0.1, xmin: 0.05, ymax: 0.8, xmax: 0.25);
      expect(leftBox.spatialDescription, 'on your left');

      const centerBox = BoundingBox(ymin: 0.2, xmin: 0.40, ymax: 0.8, xmax: 0.60);
      expect(centerBox.spatialDescription, 'in front of you');

      const rightBox = BoundingBox(ymin: 0.1, xmin: 0.70, ymax: 0.8, xmax: 0.95);
      expect(rightBox.spatialDescription, 'on your right');
    });
  });

  group('DetectionResult Formatting Tests', () {
    test('Generates natural spoken sentence with confidence and spatial location', () {
      const result = DetectionResult(
        label: 'chair',
        confidence: 0.88,
        boundingBox: BoundingBox(ymin: 0.2, xmin: 0.05, ymax: 0.8, xmax: 0.25),
      );

      expect(
        result.spokenAnnouncement,
        'A chair is detected on your left with 88 percent confidence.',
      );
    });

    test('Uses correct grammatical article for vowels', () {
      const result = DetectionResult(
        label: 'apple',
        confidence: 0.92,
        boundingBox: BoundingBox(ymin: 0.2, xmin: 0.4, ymax: 0.5, xmax: 0.6),
      );

      expect(
        result.spokenAnnouncement,
        'An apple is detected in front of you with 92 percent confidence.',
      );
    });
  });

  group('HistoryItem Model Tests', () {
    test('Serializes and deserializes correctly', () {
      final now = DateTime.now();
      final item = HistoryItem(
        type: 'ocr',
        title: 'Text Recognition',
        content: 'Exit sign on door',
        timestamp: now,
      );

      final map = item.toMap();
      final reconstructed = HistoryItem.fromMap(map);

      expect(reconstructed.type, 'ocr');
      expect(reconstructed.title, 'Text Recognition');
      expect(reconstructed.content, 'Exit sign on door');
    });
  });
}

