class BoundingBox {
  final double ymin;
  final double xmin;
  final double ymax;
  final double xmax;

  const BoundingBox({
    required this.ymin,
    required this.xmin,
    required this.ymax,
    required this.xmax,
  });

  double get centerX => (xmin + xmax) / 2.0;
  double get centerY => (ymin + ymax) / 2.0;
  double get width => (xmax - xmin).abs();
  double get height => (ymax - ymin).abs();

  /// Computes spatial location relative to user's point of view
  String get spatialDescription {
    if (centerX < 0.35) {
      return 'on your left';
    } else if (centerX > 0.65) {
      return 'on your right';
    } else {
      return 'in front of you';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'ymin': ymin,
      'xmin': xmin,
      'ymax': ymax,
      'xmax': xmax,
    };
  }

  factory BoundingBox.fromMap(Map<String, dynamic> map) {
    return BoundingBox(
      ymin: (map['ymin'] as num).toDouble(),
      xmin: (map['xmin'] as num).toDouble(),
      ymax: (map['ymax'] as num).toDouble(),
      xmax: (map['xmax'] as num).toDouble(),
    );
  }
}

