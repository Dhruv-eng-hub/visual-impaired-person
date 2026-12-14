import 'package:flutter/material.dart';
import '../models/voice_command.dart';
import '../services/tts_service.dart';
import '../services/voice_service.dart';
import '../utils/constants.dart';
import '../widgets/accessible_button.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TtsService _tts = TtsService();
  final VoiceService _voice = VoiceService();

  late double _speechRate;
  late double _pitch;
  late double _volume;
  late String _selectedLanguage;

  @override
  void initState() {
    super.initState();
    _speechRate = _tts.speechRate;
    _pitch = _tts.pitch;
    _volume = _tts.volume;
    _selectedLanguage = _tts.currentLanguage;

    _voice.onCommandReceived = _handleVoiceCommand;
    _voice.startListening();

    _tts.speak('Settings screen. Adjust speech rate, pitch, volume, or speech language.');
  }

  void _handleVoiceCommand(AppCommand command, String rawText) {
    if (!mounted) return;

    switch (command) {
      case AppCommand.repeat:
        _tts.repeat();
        break;
      case AppCommand.stop:
        _tts.stop();
        break;
      case AppCommand.help:
        _tts.speak(
          'Settings voice options: Say Go Back to return. You can adjust speech rate, pitch, volume, and language here.',
        );
        break;
      case AppCommand.goBack:
        _tts.speak('Returning to main assistant.');
        Navigator.of(context).pop();
        break;
      default:
        debugPrint('SettingsScreen unhandled command: $command');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: AppConstants.surface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppConstants.primary, size: 30),
          tooltip: 'Go back to Home Assistant',
          onPressed: () {
            _tts.speak('Returning to main assistant.');
            Navigator.pop(context);
          },
        ),
        title: const Text(
          'Speech & Accessibility Settings',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppConstants.primary,
            fontSize: 20.0,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20.0),
          children: [
            // Speech Language Selection
            Semantics(
              header: true,
              child: const Text(
                'Speech Language',
                style: TextStyle(
                  fontSize: 22.0,
                  fontWeight: FontWeight.bold,
                  color: AppConstants.primary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              decoration: BoxDecoration(
                color: AppConstants.surface,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: AppConstants.primary, width: 2.0),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedLanguage,
                  isExpanded: true,
                  dropdownColor: AppConstants.surface,
                  icon: const Icon(Icons.arrow_drop_down, color: AppConstants.primary, size: 36),
                  style: const TextStyle(
                    color: AppConstants.textPrimary,
                    fontSize: 20.0,
                    fontWeight: FontWeight.w600,
                  ),
                  items: AppConstants.supportedLanguages.entries.map((entry) {
                    return DropdownMenuItem<String>(
                      value: entry.key,
                      child: Text(entry.value),
                    );
                  }).toList(),
                  onChanged: (newLang) {
                    if (newLang != null) {
                      setState(() => _selectedLanguage = newLang);
                      _tts.setLanguage(newLang);
                      _voice.setLocale(newLang);
                      _tts.speak('Language changed to ${AppConstants.supportedLanguages[newLang]}.');
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Speech Rate Control
            Semantics(
              header: true,
              child: Text(
                'Speech Speed: ${(_speechRate * 100).round()}%',
                style: const TextStyle(
                  fontSize: 22.0,
                  fontWeight: FontWeight.bold,
                  color: AppConstants.primary,
                ),
              ),
            ),
            Slider(
              value: _speechRate,
              min: 0.2,
              max: 1.0,
              divisions: 8,
              activeColor: AppConstants.primary,
              inactiveColor: Colors.grey,
              onChanged: (val) {
                setState(() => _speechRate = val);
                _tts.setSpeechRate(val);
              },
              onChangeEnd: (val) {
                _tts.speak('Speech speed set to ${(val * 100).round()} percent.');
              },
            ),
            const SizedBox(height: 24),

            // Speech Pitch Control
            Semantics(
              header: true,
              child: Text(
                'Voice Pitch: ${(_pitch * 100).round()}%',
                style: const TextStyle(
                  fontSize: 22.0,
                  fontWeight: FontWeight.bold,
                  color: AppConstants.primary,
                ),
              ),
            ),
            Slider(
              value: _pitch,
              min: 0.5,
              max: 1.5,
              divisions: 10,
              activeColor: AppConstants.accent,
              inactiveColor: Colors.grey,
              onChanged: (val) {
                setState(() => _pitch = val);
                _tts.setPitch(val);
              },
              onChangeEnd: (val) {
                _tts.speak('Voice pitch set to ${(val * 100).round()} percent.');
              },
            ),
            const SizedBox(height: 24),

            // Speech Volume Control
            Semantics(
              header: true,
              child: Text(
                'Volume: ${(_volume * 100).round()}%',
                style: const TextStyle(
                  fontSize: 22.0,
                  fontWeight: FontWeight.bold,
                  color: AppConstants.primary,
                ),
              ),
            ),
            Slider(
              value: _volume,
              min: 0.2,
              max: 1.0,
              divisions: 8,
              activeColor: AppConstants.successColor,
              inactiveColor: Colors.grey,
              onChanged: (val) {
                setState(() => _volume = val);
                _tts.setVolume(val);
              },
              onChangeEnd: (val) {
                _tts.speak('Volume set to ${(val * 100).round()} percent.');
              },
            ),
            const SizedBox(height: 32),

            // Test Voice Button
            AccessibleButton(
              label: 'Test Voice Settings',
              semanticHint: 'Double tap to hear sample speech with current settings',
              icon: Icons.volume_up,
              onPressed: () {
                _tts.speak('This is a test of your Vision Voice Assistant settings.');
              },
            ),
            const SizedBox(height: 12),

            AccessibleButton(
              label: 'Return to Main Assistant',
              semanticHint: 'Double tap or say Go Back to return',
              icon: Icons.arrow_back,
              isSecondary: true,
              onPressed: () {
                _tts.speak('Returning to main assistant.');
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

