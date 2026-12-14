import 'package:flutter/material.dart';
import '../utils/constants.dart';

class ListeningVisualizer extends StatefulWidget {
  final bool isListening;
  final String recognizedText;
  final VoidCallback onToggle;

  const ListeningVisualizer({
    super.key,
    required this.isListening,
    required this.recognizedText,
    required this.onToggle,
  });

  @override
  State<ListeningVisualizer> createState() => _ListeningVisualizerState();
}

class _ListeningVisualizerState extends State<ListeningVisualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final statusText = widget.isListening
        ? 'Listening for voice commands...'
        : 'Microphone paused. Tap to listen.';
    final hint = widget.recognizedText.isNotEmpty
        ? 'Heard: "${widget.recognizedText}"'
        : 'Say "Help" to hear commands';

    return Semantics(
      label: '$statusText. $hint',
      button: true,
      onTap: widget.onToggle,
      child: GestureDetector(
        onTap: widget.onToggle,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 16.0),
          decoration: BoxDecoration(
            color: AppConstants.surface,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(
              color: widget.isListening ? AppConstants.primary : Colors.grey,
              width: 3.0,
            ),
          ),
          child: Column(
            children: [
              AnimatedBuilder(
                animation: _animController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: widget.isListening ? _scaleAnimation.value : 1.0,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: widget.isListening
                            ? AppConstants.primary
                            : Colors.grey.shade800,
                        shape: BoxShape.circle,
                        boxShadow: widget.isListening
                            ? [
                                BoxShadow(
                                  color: AppConstants.primary.withOpacity(0.5),
                                  blurRadius: 20.0,
                                  spreadRadius: 4.0,
                                )
                              ]
                            : [],
                      ),
                      child: Icon(
                        widget.isListening ? Icons.mic : Icons.mic_off,
                        size: 40,
                        color: widget.isListening ? Colors.black : Colors.white70,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              Text(
                statusText,
                style: TextStyle(
                  fontSize: 20.0,
                  fontWeight: FontWeight.bold,
                  color: widget.isListening ? AppConstants.primary : Colors.white70,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                hint,
                style: const TextStyle(
                  fontSize: 16.0,
                  color: AppConstants.accent,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

