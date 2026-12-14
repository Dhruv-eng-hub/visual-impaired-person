import 'package:flutter/material.dart';

class AppConstants {
  static const String appName = 'Vision Voice Assistant';
  static const String welcomeGreeting =
      'Welcome to Vision Voice Assistant. I am here to help you understand your surroundings. Say Help to hear available commands.';

  // High-Contrast Accessible Color Palette (WCAG AAA compliant: > 7:1 contrast ratio)
  static const Color background = Color(0xFF121212); // Deep Pure Charcoal
  static const Color surface = Color(0xFF1E1E1E);    // Elevated Surface
  static const Color primary = Color(0xFFFFD700);    // High-visibility Canary Yellow
  static const Color accent = Color(0xFF00E5FF);     // Electric Cyan
  static const Color textPrimary = Color(0xFFFFFFFF); // High-luminance White
  static const Color textSecondary = Color(0xFFCCCCCC);
  static const Color errorColor = Color(0xFFFF5252);   // Alert Red
  static const Color successColor = Color(0xFF00E676); // High-contrast Emerald Green
  static const Color activeListening = Color(0xFFFF1744); // Urgent/Listening Red

  // Minimum Touch Target for Accessibility (Blind/Low Vision)
  static const double minTouchTargetSize = 56.0;

  // ML & Confidence Defaults
  static const double defaultDetectionConfidence = 0.50;
  static const int modelInputSize = 300;

  // Voice Command Phrases
  static const String cmdOpenCamera = 'open camera';
  static const String cmdReadText = 'read text';
  static const String cmdIdentifyObjects = 'identify objects';
  static const String cmdDescribeSurroundings = 'describe surroundings';
  static const String cmdRepeat = 'repeat';
  static const String cmdPause = 'pause';
  static const String cmdResume = 'resume';
  static const String cmdStop = 'stop';
  static const String cmdHelp = 'help';
  static const String cmdReadHistory = 'read history';
  static const String cmdPreviousResult = 'previous result';
  static const String cmdNextResult = 'next result';
  static const String cmdWhatIsThis = 'what is this';
  static const String cmdTakePicture = 'take picture';
  static const String cmdGoBack = 'go back';
  static const String cmdExitApp = 'exit application';
  static const String cmdClearHistory = 'clear history';

  // Supported Speech & TTS Languages
  static const Map<String, String> supportedLanguages = {
    'en-US': 'English',
    'kn-IN': 'Kannada',
    'ta-IN': 'Tamil',
    'te-IN': 'Telugu',
    'ml-IN': 'Malayalam',
  };
}

