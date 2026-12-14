import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum TtsState { playing, stopped, paused }

class TtsService with ChangeNotifier {
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;

  final FlutterTts _flutterTts = FlutterTts();

  TtsState _state = TtsState.stopped;
  String _lastSpokenText = '';
  String _currentLanguage = 'en-US';
  double _speechRate = 0.5;
  double _pitch = 1.0;
  double _volume = 1.0;

  TtsState get state => _state;
  bool get isSpeaking => _state == TtsState.playing;
  String get lastSpokenText => _lastSpokenText;
  String get currentLanguage => _currentLanguage;
  double get speechRate => _speechRate;
  double get pitch => _pitch;
  double get volume => _volume;

  VoidCallback? onSpeechStart;
  VoidCallback? onSpeechEnd;

  TtsService._internal() {
    _initTts();
  }

  Future<void> _initTts() async {
    try {
      await _flutterTts.setLanguage(_currentLanguage);
      await _flutterTts.setSpeechRate(_speechRate);
      await _flutterTts.setVolume(_volume);
      await _flutterTts.setPitch(_pitch);

      _flutterTts.setStartHandler(() {
        _state = TtsState.playing;
        notifyListeners();
        onSpeechStart?.call();
      });

      _flutterTts.setCompletionHandler(() {
        _state = TtsState.stopped;
        notifyListeners();
        onSpeechEnd?.call();
      });

      _flutterTts.setCancelHandler(() {
        _state = TtsState.stopped;
        notifyListeners();
        onSpeechEnd?.call();
      });

      _flutterTts.setPauseHandler(() {
        _state = TtsState.paused;
        notifyListeners();
      });

      _flutterTts.setContinueHandler(() {
        _state = TtsState.playing;
        notifyListeners();
      });

      _flutterTts.setErrorHandler((dynamic message) {
        debugPrint('TtsService error: $message');
        _state = TtsState.stopped;
        notifyListeners();
        onSpeechEnd?.call();
      });
    } catch (e) {
      debugPrint('Failed to initialize FlutterTts: $e');
    }
  }

  /// Speaks the given text aloud. Automatically stops any ongoing speech first.
  Future<void> speak(String text, {bool saveForRepeat = true}) async {
    if (text.trim().isEmpty) return;

    if (saveForRepeat) {
      _lastSpokenText = text;
    }

    try {
      await stop();
      _state = TtsState.playing;
      notifyListeners();
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint('Error during TTS speak: $e');
      _state = TtsState.stopped;
      notifyListeners();
      onSpeechEnd?.call();
    }
  }

  Future<void> stop() async {
    try {
      await _flutterTts.stop();
      _state = TtsState.stopped;
      notifyListeners();
      onSpeechEnd?.call();
    } catch (e) {
      debugPrint('Error stopping TTS: $e');
    }
  }

  Future<void> pause() async {
    try {
      await _flutterTts.pause();
      _state = TtsState.paused;
      notifyListeners();
    } catch (e) {
      debugPrint('Error pausing TTS: $e');
    }
  }

  Future<void> resume() async {
    if (_state == TtsState.paused && _lastSpokenText.isNotEmpty) {
      await speak(_lastSpokenText, saveForRepeat: false);
    }
  }

  Future<void> repeat() async {
    if (_lastSpokenText.isNotEmpty) {
      await speak(_lastSpokenText, saveForRepeat: false);
    } else {
      await speak('There is no previous result to repeat.');
    }
  }

  Future<void> setLanguage(String languageCode) async {
    _currentLanguage = languageCode;
    try {
      await _flutterTts.setLanguage(languageCode);
      notifyListeners();
    } catch (e) {
      debugPrint('Error setting language: $e');
    }
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate;
    try {
      await _flutterTts.setSpeechRate(rate);
      notifyListeners();
    } catch (e) {
      debugPrint('Error setting speech rate: $e');
    }
  }

  Future<void> setPitch(double pitch) async {
    _pitch = pitch;
    try {
      await _flutterTts.setPitch(pitch);
      notifyListeners();
    } catch (e) {
      debugPrint('Error setting pitch: $e');
    }
  }

  Future<void> setVolume(double volume) async {
    _volume = volume;
    try {
      await _flutterTts.setVolume(volume);
      notifyListeners();
    } catch (e) {
      debugPrint('Error setting volume: $e');
    }
  }
}

