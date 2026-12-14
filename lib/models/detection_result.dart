import 'bounding_box.dart';

class DetectionResult {
  final String label;
  final double confidence;
  final BoundingBox boundingBox;

  const DetectionResult({
    required this.label,
    required this.confidence,
    required this.boundingBox,
  });

  /// Grammatically natural spoken phrase with spatial orientation
  String get spokenAnnouncement {
    final article = _getArticle(label);
    final position = boundingBox.spatialDescription;
    final percentage = (confidence * 100).round();
    return '$article $label is detected $position with $percentage percent confidence.';
  }

  /// Compact phrase for rapid environment scanning
  String get shortSpokenAnnouncement {
    final article = _getArticle(label);
    return '$article $label $boundingBox.spatialDescription';
  }

  static String _getArticle(String word) {
    if (word.isEmpty) return 'A';
    final firstChar = word[0].toLowerCase();
    if (['a', 'e', 'i', 'o', 'u'].contains(firstChar)) {
      return 'An';
    }
    return 'A';
  }

  Map<String, dynamic> toMap() {
    return {
      'label': label,
      'confidence': confidence,
      'boundingBox': boundingBox.toMap(),
    };
  }

  factory DetectionResult.fromMap(Map<String, dynamic> map) {
    return DetectionResult(
      label: map['label'] as String? ?? 'Object',
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0.0,
      boundingBox: BoundingBox.fromMap(map['boundingBox'] as Map<String, dynamic>),
    );
  }
}

