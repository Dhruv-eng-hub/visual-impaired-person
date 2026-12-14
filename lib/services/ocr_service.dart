import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'tts_service.dart';
import 'history_service.dart';

class OcrService {
  static final OcrService _instance = OcrService._internal();
  factory OcrService() => _instance;

  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
  final TtsService _tts = TtsService();
  final HistoryService _history = HistoryService();

  bool _isProcessing = false;
  bool get isProcessing => _isProcessing;

  OcrService._internal();

  /// Processes an image from file path, extracts recognized text, announces it, and persists in history
  Future<String?> processImage(String imagePath) async {
    if (_isProcessing) return null;
    _isProcessing = true;

    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      await _tts.speak('Analyzing text. Please wait a moment.');

      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
      final rawText = recognizedText.text.trim();

      if (rawText.isEmpty) {
        final guidance =
            'No text was detected. Try holding the camera closer to the document, holding the phone steady, or ensuring better lighting.';
        await _tts.speak(guidance);
        return null;
      }

      // Filter and clean lines for optimal pronunciation
      final cleanedText = _cleanTextForSpeech(rawText);

      // Save to SQLite History
      await _history.addItem(
        type: 'ocr',
        title: 'Text Recognition',
        content: cleanedText,
      );

      // Announce recognized text aloud
      await _tts.speak('Recognized text: $cleanedText');
      return cleanedText;
    } catch (e) {
      debugPrint('OcrService error: $e');
      await _tts.speak('An error occurred while recognizing text. Please try again.');
      return null;
    } finally {
      _isProcessing = false;
    }
  }

  String _cleanTextForSpeech(String text) {
    // Replace multiple newlines or irregular spacing with coherent pauses
    return text
        .replaceAll(RegExp(r'\n+'), '. ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  void dispose() {
    _textRecognizer.close();
  }
}

