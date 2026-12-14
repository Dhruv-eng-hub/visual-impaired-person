import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/constants.dart';

class AccessibleButton extends StatelessWidget {
  final String label;
  final String? semanticHint;
  final IconData? icon;
  final VoidCallback onPressed;
  final Color backgroundColor;
  final Color textColor;
  final double height;
  final bool isSecondary;

  const AccessibleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.semanticHint,
    this.icon,
    this.backgroundColor = AppConstants.primary,
    this.textColor = Colors.black,
    this.height = AppConstants.minTouchTargetSize,
    this.isSecondary = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBg = isSecondary ? AppConstants.surface : backgroundColor;
    final effectiveText = isSecondary ? AppConstants.textPrimary : textColor;
    final borderSide = isSecondary
        ? const BorderSide(color: AppConstants.primary, width: 2.5)
        : BorderSide.none;

    return Semantics(
      button: true,
      enabled: true,
      label: label,
      hint: semanticHint ?? 'Double tap to activate $label',
      child: Container(
        height: height,
        margin: const EdgeInsets.symmetric(vertical: 8.0),
        width: double.infinity,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: effectiveBg,
            foregroundColor: effectiveText,
            side: borderSide,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.0),
            ),
            elevation: 4.0,
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          ),
          onPressed: () {
            HapticFeedback.mediumImpact();
            onPressed();
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 28, color: effectiveText),
                const SizedBox(width: 14),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20.0,
                    fontWeight: FontWeight.bold,
                    color: effectiveText,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

