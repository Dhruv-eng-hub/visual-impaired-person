import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../models/voice_command.dart';
import 'tts_service.dart';

class VoiceService with ChangeNotifier {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;

  final stt.SpeechToText _speech = stt.SpeechToText();
  final TtsService _tts = TtsService();

  bool _isAvailable = false;
  bool _isListening = false;
  bool _isManualStop = false;
  bool _isTtsActive = false;
  String _lastWords = '';
  String _currentLocaleId = 'en_US';
  Timer? _restartTimer;

  Function(AppCommand command, String rawText)? onCommandReceived;

  bool get isAvailable => _isAvailable;
  bool get isListening => _isListening;
  String get lastWords => _lastWords;

  VoiceService._internal() {
    // Interlock speech recognition with TTS to prevent acoustic feedback loop
    _tts.onSpeechStart = () {
      _isTtsActive = true;
      pauseListening();
    };

    _tts.onSpeechEnd = () {
      _isTtsActive = false;
      if (!_isManualStop) {
        // Small delay to let speaker audio settle before opening microphone
        Future.delayed(const Duration(milliseconds: 400), () {
          if (!_isTtsActive && !_isManualStop) {
            startListening();
          }
        });
      }
    };
  }

  /// Initializes the Android Speech Recognizer with appropriate error handlers
  Future<bool> initialize() async {
    try {
      _isAvailable = await _speech.initialize(
        onError: _handleError,
        onStatus: _handleStatus,
        debugLogging: false,
      );

      if (_isAvailable) {
        final locales = await _speech.locales();
        final systemLocale = await _speech.systemLocale();
        _currentLocaleId = systemLocale?.localeId ?? 'en_US';
        debugPrint('VoiceService initialized. Default locale: $_currentLocaleId, Locales: ${locales.length}');
      } else {
        debugPrint('VoiceService: speech_to_text returned unavailable');
      }
    } catch (e) {
      _isAvailable = false;
      debugPrint('VoiceService init error: $e');
    }

    notifyListeners();
    return _isAvailable;
  }

  /// Starts listening for voice commands with continuous recovery
  Future<void> startListening() async {
    if (_isTtsActive) {
      debugPrint('VoiceService: Suppressing startListening while TTS is active');
      return;
    }

    _isManualStop = false;

    if (!_isAvailable) {
      final initialized = await initialize();
      if (!initialized) {
        debugPrint('Speech recognition service is not available on this device');
        return;
      }
    }

    if (_speech.isListening) {
      return;
    }

    try {
      await _speech.listen(
        onResult: (result) {
          _lastWords = result.recognizedWords;
          notifyListeners();

          if (result.finalResult || result.confidence > 0.6) {
            _processVoiceInput(_lastWords);
          }
        },
        localeId: _currentLocaleId,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: false,
        listenMode: stt.ListenMode.confirmation,
      );

      _isListening = true;
      notifyListeners();
    } catch (e) {
      debugPrint('VoiceService listen exception: $e');
      _scheduleAutoRestart();
    }
  }

  void _handleStatus(String status) {
    debugPrint('VoiceService status: $status');
    if (status == 'listening') {
      _isListening = true;
      notifyListeners();
    } else if (status == 'notListening' || status == 'done') {
      _isListening = false;
      notifyListeners();

      // Automatically restart listening if not intentionally stopped or TTS speaking
      if (!_isManualStop && !_isTtsActive) {
        _scheduleAutoRestart();
      }
    }
  }

  void _handleError(SpeechRecognitionError error) {
    debugPrint('VoiceService error: ${error.errorMsg} (permanent: ${error.permanent})');
    _isListening = false;
    notifyListeners();

    // Silently restart after standard non-fatal timeouts
    if (!_isManualStop && !_isTtsActive) {
      _scheduleAutoRestart();
    }
  }

  void _scheduleAutoRestart() {
    _restartTimer?.cancel();
    _restartTimer = Timer(const Duration(milliseconds: 600), () {
      if (!_isManualStop && !_isTtsActive && !_speech.isListening) {
        startListening();
      }
    });
  }

  /// Parses voice input and triggers commands
  void _processVoiceInput(String spokenWords) {
    final command = VoiceCommandParser.parse(spokenWords);
    if (command != AppCommand.unknown) {
      debugPrint('Recognized command: $command from "$spokenWords"');
      onCommandReceived?.call(command, spokenWords);
    }
  }

  /// Pauses listening temporarily (e.g. while speaking or processing intensive ML)
  Future<void> pauseListening() async {
    _restartTimer?.cancel();
    if (_speech.isListening) {
      await _speech.stop();
    }
    _isListening = false;
    notifyListeners();
  }

  /// Resumes listening after pause
  Future<void> resumeListening() async {
    _isManualStop = false;
    await startListening();
  }

  /// Manually stops listening until explicitly restarted
  Future<void> stopListening() async {
    _isManualStop = true;
    _restartTimer?.cancel();
    if (_speech.isListening) {
      await _speech.stop();
    }
    _isListening = false;
    notifyListeners();
  }

  void setLocale(String localeId) {
    _currentLocaleId = localeId;
    if (_isListening) {
      stopListening().then((_) => startListening());
    }
  }

  @override
  void dispose() {
    _restartTimer?.cancel();
    _speech.stop();
    super.dispose();
  }
}

