import 'package:flutter/material.dart';
import '../services/tts_service.dart';
import '../services/voice_service.dart';
import '../utils/constants.dart';
import '../utils/permissions_helper.dart';
import '../widgets/accessible_button.dart';
import 'home_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final TtsService _tts = TtsService();
  final VoiceService _voice = VoiceService();
  bool _isInitializing = true;

  @override
  void initState() {
    super.initState();
    _startOnboarding();
  }

  Future<void> _startOnboarding() async {
    // Brief settling delay before starting accessibility voice greeting
    await Future.delayed(const Duration(milliseconds: 600));

    // Mandatory introductory greeting
    await _tts.speak(AppConstants.welcomeGreeting);

    // Ensure permissions
    final permissionsGranted = await PermissionsHelper.ensureRequiredPermissions();
    if (!permissionsGranted) {
      await _tts.speak('Please grant camera and microphone permissions to proceed.');
    }

    // Initialize speech recognizer
    await _voice.initialize();

    if (mounted) {
      setState(() {
        _isInitializing = false;
      });

      // Automatically transition to Home Assistant screen
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          _navigateToHome();
        }
      });
    }
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surface,
        title: const Text(
          'Vision Voice Assistant',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppConstants.primary,
            fontSize: 22.0,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.visibility,
                size: 96,
                color: AppConstants.primary,
              ),
              const SizedBox(height: 24),
              const Text(
                'Vision Voice Assistant',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28.0,
                  fontWeight: FontWeight.bold,
                  color: AppConstants.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'AI-Powered Assistant for Visually Impaired and Blind Users',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18.0,
                  color: AppConstants.textSecondary,
                  height: 1.4,
                ),
              ),
              const Spacer(),
              if (_isInitializing)
                const Column(
                  children: [
                    CircularProgressIndicator(
                      color: AppConstants.primary,
                      strokeWidth: 4,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Starting voice engine...',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                )
              else
                AccessibleButton(
                  label: 'Enter Voice Assistant',
                  semanticHint: 'Double tap to proceed to the main assistant',
                  icon: Icons.mic,
                  onPressed: _navigateToHome,
                ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

