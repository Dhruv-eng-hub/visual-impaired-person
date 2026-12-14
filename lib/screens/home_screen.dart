import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/voice_command.dart';
import '../services/history_service.dart';
import '../services/tts_service.dart';
import '../services/voice_service.dart';
import '../utils/constants.dart';
import '../widgets/accessible_card.dart';
import '../widgets/listening_visualizer.dart';
import 'camera_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TtsService _tts = TtsService();
  final VoiceService _voice = VoiceService();
  final HistoryService _history = HistoryService();

  @override
  void initState() {
    super.initState();
    _initHome();
  }

  Future<void> _initHome() async {
    await _history.initialize();
    _voice.onCommandReceived = _handleVoiceCommand;
    _voice.startListening();
  }

  void _handleVoiceCommand(AppCommand command, String rawText) {
    if (!mounted) return;

    switch (command) {
      case AppCommand.openCamera:
        _openCamera('none');
        break;

      case AppCommand.readText:
        _openCamera('read_text');
        break;

      case AppCommand.identifyObjects:
      case AppCommand.whatIsThis:
        _openCamera('identify_objects');
        break;

      case AppCommand.describeSurroundings:
        _openCamera('describe_surroundings');
        break;

      case AppCommand.takePicture:
        _openCamera('take_picture');
        break;

      case AppCommand.repeat:
        _tts.repeat();
        break;

      case AppCommand.pause:
        _tts.pause();
        break;

      case AppCommand.resume:
        _tts.resume();
        break;

      case AppCommand.stop:
        _tts.stop();
        break;

      case AppCommand.help:
        _speakHelpMenu();
        break;

      case AppCommand.readHistory:
        _openHistory();
        break;

      case AppCommand.previousResult:
        final prev = _history.getPreviousItem();
        if (prev != null) {
          _tts.speak('Previous result: ${prev.spokenSummary}');
        } else {
          _tts.speak('No earlier result found in history.');
        }
        break;

      case AppCommand.nextResult:
        final next = _history.getNextItem();
        if (next != null) {
          _tts.speak('Next result: ${next.spokenSummary}');
        } else {
          _tts.speak('No next result found in history.');
        }
        break;

      case AppCommand.goBack:
        _tts.speak('You are currently on the Home Assistant screen.');
        break;

      case AppCommand.exitApp:
        _tts.speak('Closing Vision Voice Assistant. Goodbye.');
        Future.delayed(const Duration(seconds: 2), () {
          SystemNavigator.pop();
        });
        break;

      default:
        debugPrint('Unknown command received: $rawText');
    }
  }

  void _openCamera(String initialAction) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CameraScreen(initialAction: initialAction),
      ),
    ).then((_) {
      // Re-attach voice callback to home screen when returning
      _voice.onCommandReceived = _handleVoiceCommand;
      _voice.startListening();
    });
  }

  void _openHistory() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const HistoryScreen(),
      ),
    ).then((_) {
      _voice.onCommandReceived = _handleVoiceCommand;
      _voice.startListening();
    });
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SettingsScreen(),
      ),
    ).then((_) {
      _voice.onCommandReceived = _handleVoiceCommand;
      _voice.startListening();
    });
  }

  Future<void> _speakHelpMenu() async {
    const helpText =
        'Available voice commands: '
        'Say Open Camera to start the camera. '
        'Say Read Text to scan and read text from documents or signs. '
        'Say Identify Objects or What is this to detect objects and hear their positions. '
        'Say Describe Surroundings for a full scene description. '
        'Say Repeat to hear the last result again. '
        'Say Pause or Resume to control speech. '
        'Say Stop to halt speech immediately. '
        'Say Read History, Next Result, or Previous Result to browse history. '
        'Say Exit Application to close the assistant.';

    await _tts.speak(helpText);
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
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline, color: AppConstants.primary, size: 30),
            tooltip: 'Hear available commands',
            onPressed: _speakHelpMenu,
          ),
          IconButton(
            icon: const Icon(Icons.stop_circle, color: AppConstants.errorColor, size: 32),
            tooltip: 'Emergency Stop Voice Output',
            onPressed: () {
              _tts.stop();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge([_voice, _tts]),
          builder: (context, child) {
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              children: [
                // Real-time Voice Recognition Visualizer
                ListeningVisualizer(
                  isListening: _voice.isListening,
                  recognizedText: _voice.lastWords,
                  onToggle: () {
                    if (_voice.isListening) {
                      _voice.stopListening();
                      _tts.speak('Speech recognition paused.');
                    } else {
                      _voice.startListening();
                      _tts.speak('Speech recognition resumed. Listening.');
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Primary Voice Assistant Features
                AccessibleCard(
                  title: 'Read Text',
                  description: 'Scan books, documents, notices, labels, or signboards.',
                  icon: Icons.menu_book,
                  voiceCommandTrigger: 'Read Text',
                  borderColor: AppConstants.primary,
                  onTap: () => _openCamera('read_text'),
                ),

                AccessibleCard(
                  title: 'Identify Objects',
                  description: 'Detect nearby objects with left, centre, and right positions.',
                  icon: Icons.view_in_ar,
                  voiceCommandTrigger: 'Identify Objects',
                  borderColor: AppConstants.accent,
                  onTap: () => _openCamera('identify_objects'),
                ),

                AccessibleCard(
                  title: 'Describe Surroundings',
                  description: 'Hear a complete description of your surroundings.',
                  icon: Icons.wb_sunny_outlined,
                  voiceCommandTrigger: 'Describe Surroundings',
                  borderColor: AppConstants.successColor,
                  onTap: () => _openCamera('describe_surroundings'),
                ),

                AccessibleCard(
                  title: 'Open Camera',
                  description: 'Access the full camera viewfinder with voice controls.',
                  icon: Icons.camera_alt,
                  voiceCommandTrigger: 'Open Camera',
                  borderColor: Colors.amber,
                  onTap: () => _openCamera('none'),
                ),

                AccessibleCard(
                  title: 'Read History',
                  description: 'Review saved text scans and object detection records.',
                  icon: Icons.history,
                  voiceCommandTrigger: 'Read History',
                  borderColor: Colors.tealAccent,
                  onTap: _openHistory,
                ),

                AccessibleCard(
                  title: 'Settings',
                  description: 'Adjust speech rate, pitch, volume, and language.',
                  icon: Icons.settings,
                  voiceCommandTrigger: 'Settings',
                  borderColor: Colors.purpleAccent,
                  onTap: _openSettings,
                ),

                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }
}

