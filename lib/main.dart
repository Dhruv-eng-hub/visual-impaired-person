import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/welcome_screen.dart';
import 'utils/constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Force dark system navigation and status bars for high contrast
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppConstants.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const VisionVoiceAssistantApp());
}

class VisionVoiceAssistantApp extends StatelessWidget {
  const VisionVoiceAssistantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppConstants.background,
        primaryColor: AppConstants.primary,
        colorScheme: const ColorScheme.dark(
          primary: AppConstants.primary,
          secondary: AppConstants.accent,
          surface: AppConstants.surface,
          error: AppConstants.errorColor,
          onPrimary: Colors.black,
          onSecondary: Colors.black,
          onSurface: AppConstants.textPrimary,
          onError: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppConstants.surface,
          foregroundColor: AppConstants.primary,
          elevation: 4.0,
          titleTextStyle: TextStyle(
            color: AppConstants.primary,
            fontSize: 22.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppConstants.primary,
            foregroundColor: Colors.black,
            minimumSize: const Size(double.infinity, AppConstants.minTouchTargetSize),
            textStyle: const TextStyle(
              fontSize: 20.0,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        useMaterial3: true,
      ),
      home: const WelcomeScreen(),
    );
  }
}

