import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/constants.dart';

class AccessibleCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;
  final String? voiceCommandTrigger;
  final Color borderColor;

  const AccessibleCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
    this.voiceCommandTrigger,
    this.borderColor = AppConstants.primary,
  });

  @override
  Widget build(BuildContext context) {
    final semanticMessage = voiceCommandTrigger != null
        ? '$title: $description. Or say "$voiceCommandTrigger". Double tap to open.'
        : '$title: $description. Double tap to open.';

    return Semantics(
      button: true,
      label: semanticMessage,
      child: Card(
        color: AppConstants.surface,
        margin: const EdgeInsets.symmetric(vertical: 8.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
          side: BorderSide(color: borderColor, width: 2.0),
        ),
        elevation: 6.0,
        child: InkWell(
          borderRadius: BorderRadius.circular(16.0),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.all(18.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(14.0),
                  decoration: BoxDecoration(
                    color: borderColor.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: borderColor, width: 2.0),
                  ),
                  child: Icon(
                    icon,
                    size: 34,
                    color: borderColor,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 22.0,
                          fontWeight: FontWeight.bold,
                          color: AppConstants.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 16.0,
                          color: AppConstants.textSecondary,
                          height: 1.3,
                        ),
                      ),
                      if (voiceCommandTrigger != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: borderColor.withOpacity(0.5)),
                          ),
                          child: Text(
                            'Say: "$voiceCommandTrigger"',
                            style: TextStyle(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w600,
                              color: borderColor,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: AppConstants.primary,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

