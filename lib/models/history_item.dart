import 'package:intl/intl.dart';

class HistoryItem {
  final int? id;
  final String type; // 'ocr', 'object_detection', 'scene_description'
  final String title;
  final String content;
  final DateTime timestamp;

  const HistoryItem({
    this.id,
    required this.type,
    required this.title,
    required this.content,
    required this.timestamp,
  });

  String get formattedDateTime {
    return DateFormat('yyyy-MM-dd HH:mm').format(timestamp);
  }

  String get spokenSummary {
    final readableDate = DateFormat('MMMM d, h:mm a').format(timestamp);
    return '$title saved on $readableDate: $content';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'title': title,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory HistoryItem.fromMap(Map<String, dynamic> map) {
    return HistoryItem(
      id: map['id'] as int?,
      type: map['type'] as String? ?? 'general',
      title: map['title'] as String? ?? 'Result',
      content: map['content'] as String? ?? '',
      timestamp: DateTime.tryParse(map['timestamp'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

