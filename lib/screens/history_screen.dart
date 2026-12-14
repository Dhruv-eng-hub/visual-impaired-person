import 'package:flutter/material.dart';
import '../models/history_item.dart';
import '../models/voice_command.dart';
import '../services/history_service.dart';
import '../services/tts_service.dart';
import '../services/voice_service.dart';
import '../utils/constants.dart';
import '../widgets/accessible_button.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final HistoryService _history = HistoryService();
  final TtsService _tts = TtsService();
  final VoiceService _voice = VoiceService();

  @override
  void initState() {
    super.initState();
    _initHistoryScreen();
  }

  Future<void> _initHistoryScreen() async {
    await _history.loadHistory();
    _voice.onCommandReceived = _handleVoiceCommand;
    _voice.startListening();

    if (_history.count == 0) {
      await _tts.speak('History is currently empty. Scan documents or identify objects to save results.');
    } else {
      final current = _history.getCurrentItem();
      await _tts.speak(
        'Showing ${_history.count} saved results. Latest result: ${current?.spokenSummary}. Say Next Result or Previous Result to navigate.',
      );
    }
  }

  void _handleVoiceCommand(AppCommand command, String rawText) {
    if (!mounted) return;

    switch (command) {
      case AppCommand.readHistory:
        final item = _history.getCurrentItem();
        if (item != null) {
          _tts.speak('Current result: ${item.spokenSummary}');
        } else {
          _tts.speak('History is empty.');
        }
        break;

      case AppCommand.nextResult:
        _readNextResult();
        break;

      case AppCommand.previousResult:
        _readPreviousResult();
        break;

      case AppCommand.clearHistory:
        _confirmAndClearHistory();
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
        _tts.speak(
          'History commands: Say Read History to hear current item. Say Next Result to move forward. Say Previous Result to move back. Say Clear History to erase all saved entries. Say Go Back to return.',
        );
        break;

      case AppCommand.goBack:
        _tts.speak('Returning to main assistant.');
        Navigator.of(context).pop();
        break;

      default:
        debugPrint('HistoryScreen unhandled command: $command');
    }
  }

  Future<void> _readNextResult() async {
    final next = _history.getNextItem();
    if (next != null) {
      setState(() {});
      await _tts.speak('Next result: ${next.spokenSummary}');
    } else {
      await _tts.speak('You have reached the end of your history records.');
    }
  }

  Future<void> _readPreviousResult() async {
    final prev = _history.getPreviousItem();
    if (prev != null) {
      setState(() {});
      await _tts.speak('Previous result: ${prev.spokenSummary}');
    } else {
      await _tts.speak('You are already at the newest record.');
    }
  }

  Future<void> _confirmAndClearHistory() async {
    await _tts.speak('Clearing all saved history records.');
    await _history.clearAll();
    setState(() {});
    await _tts.speak('History has been successfully cleared.');
  }

  @override
  Widget build(BuildContext context) {
    final items = _history.items;
    final activeIndex = _history.currentIndex;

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
          'Saved History',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppConstants.primary,
            fontSize: 22.0,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever, color: AppConstants.errorColor, size: 30),
            tooltip: 'Clear history',
            onPressed: _confirmAndClearHistory,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Text(
                          'No history entries found.\nSay "Read Text" or "Identify Objects" to create records.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20.0,
                            color: AppConstants.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final isSelected = index == activeIndex;

                        return Semantics(
                          button: true,
                          label: item.spokenSummary,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 8.0),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppConstants.primary.withOpacity(0.2)
                                  : AppConstants.surface,
                              borderRadius: BorderRadius.circular(16.0),
                              border: Border.all(
                                color: isSelected
                                    ? AppConstants.primary
                                    : Colors.white24,
                                width: isSelected ? 3.0 : 1.5,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16.0),
                              leading: Icon(
                                _getIconForType(item.type),
                                size: 36,
                                color: isSelected ? AppConstants.primary : AppConstants.accent,
                              ),
                              title: Text(
                                item.title,
                                style: const TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                  color: AppConstants.textPrimary,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 6),
                                  Text(
                                    item.content,
                                    style: const TextStyle(
                                      fontSize: 16.0,
                                      color: Colors.white70,
                                      height: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    item.formattedDateTime,
                                    style: TextStyle(
                                      fontSize: 14.0,
                                      color: isSelected ? AppConstants.primary : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                              onTap: () {
                                _tts.speak(item.spokenSummary);
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Voice Navigation Helper Bar
            Container(
              color: AppConstants.surface,
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Row(
                children: [
                  Expanded(
                    child: AccessibleButton(
                      label: 'Previous',
                      semanticHint: 'Say Previous Result or tap to move back',
                      icon: Icons.skip_previous,
                      isSecondary: true,
                      onPressed: _readPreviousResult,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AccessibleButton(
                      label: 'Next',
                      semanticHint: 'Say Next Result or tap to move forward',
                      icon: Icons.skip_next,
                      onPressed: _readNextResult,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'ocr':
        return Icons.text_snippet;
      case 'object_detection':
        return Icons.category;
      case 'scene_description':
        return Icons.wb_sunny;
      default:
        return Icons.history;
    }
  }
}

