import 'dart:math' as math;
import 'dart:ui';

/// Supported PDF annotation and measurement types (ISO 32000 / XFDF 19444).
enum AnnotationType {
  ink,
  highlight,
  underline,
  squiggly,
  strikethrough,
  stickyNote,
  callout,
  rectangle,
  ellipse,
  line,
  arrow,
  stamp,
  measureDistance,
  measurePerimeter,
  measureArea,
}

enum StampPreset {
  approved('Approved'),
  confidential('Confidential'),
  draft('Draft'),
  reviewed('Reviewed'),
  finalCopy('Final'),
  custom('Custom');

  const StampPreset(this.label);
  final String label;
}

/// Pressure & tilt-sensitive stylus/finger ink sample (Apple Pencil, S-Pen, touch).
class InkPoint {
  const InkPoint({
    required this.x,
    required this.y,
    this.pressure = 0.5,
    this.tiltX = 0.0,
    this.tiltY = 0.0,
    this.timestampMicros = 0,
  });

  final double x;
  final double y;

  /// Normalized `[0.0..1.0]` stylus/touch pressure.
  final double pressure;

  /// Stylus tilt angle in radians.
  final double tiltX;
  final double tiltY;
  final int timestampMicros;

  Offset get offset => Offset(x, y);
}

enum MeasurementUnit {
  millimeters('mm', 72.0 / 25.4),
  centimeters('cm', 72.0 / 2.54),
  inches('in', 72.0),
  feet('ft', 72.0 * 12.0),
  meters('m', 72.0 / 0.0254);

  const MeasurementUnit(this.symbol, this.pdfPointsPerUnit);
  final String symbol;
  final double pdfPointsPerUnit;
}

/// Calibrated scale for architectural/engineering distance, perimeter & area tools.
class MeasurementCalibration {
  const MeasurementCalibration({
    this.unit = MeasurementUnit.centimeters,
    this.scaleFactor = 1.0,
  });

  final MeasurementUnit unit;

  /// Real-world multiplier (e.g., `100.0` for 1:100 architectural scale).
  final double scaleFactor;

  double distanceInUnits(Offset a, Offset b) {
    final double pt = (b - a).distance;
    return (pt / unit.pdfPointsPerUnit) * scaleFactor;
  }

  double perimeterInUnits(List<Offset> vertices, {bool closed = false}) {
    if (vertices.length < 2) return 0.0;
    double total = 0.0;
    for (int i = 0; i < vertices.length - 1; i++) {
      total += distanceInUnits(vertices[i], vertices[i + 1]);
    }
    if (closed && vertices.length >= 3) {
      total += distanceInUnits(vertices.last, vertices.first);
    }
    return total;
  }

  /// Shoelace polygon area in square [unit]s.
  double areaInSquareUnits(List<Offset> vertices) {
    if (vertices.length < 3) return 0.0;
    double sum = 0.0;
    for (int i = 0; i < vertices.length; i++) {
      final Offset a = vertices[i];
      final Offset b = vertices[(i + 1) % vertices.length];
      sum += (a.dx * b.dy) - (b.dx * a.dy);
    }
    final double areaPt2 = sum.abs() * 0.5;
    final double linearFactor = scaleFactor / unit.pdfPointsPerUnit;
    return areaPt2 * linearFactor * linearFactor;
  }
}

class PdfAnnotation {
  const PdfAnnotation({
    required this.id,
    required this.pageIndex,
    required this.type,
    required this.rect,
    this.colorHex = '#38BDF8',
    this.opacity = 1.0,
    this.strokeWidth = 2.5,
    this.author = 'DocSuite User',
    this.contents = '',
    this.stampPreset,
    this.inkStrokes = const <List<InkPoint>>[],
    this.vertices = const <Offset>[],
    this.calibration,
    required this.createdAt,
  });

  final String id;
  final int pageIndex;
  final AnnotationType type;
  final Rect rect;
  final String colorHex;
  final double opacity;
  final double strokeWidth;
  final String author;
  final String contents;
  final StampPreset? stampPreset;
  final List<List<InkPoint>> inkStrokes;
  final List<Offset> vertices;
  final MeasurementCalibration? calibration;
  final DateTime createdAt;

  /// Computes formatted measurement value for distance/perimeter/area annotations.
  String? formattedMeasurement() {
    final MeasurementCalibration cal =
        calibration ?? const MeasurementCalibration();
    switch (type) {
      case AnnotationType.measureDistance:
        if (vertices.length < 2) return null;
        return '${cal.distanceInUnits(vertices.first, vertices.last).toStringAsFixed(2)} ${cal.unit.symbol}';
      case AnnotationType.measurePerimeter:
        if (vertices.length < 2) return null;
        return '${cal.perimeterInUnits(vertices, closed: true).toStringAsFixed(2)} ${cal.unit.symbol}';
      case AnnotationType.measureArea:
        if (vertices.length < 3) return null;
        return '${cal.areaInSquareUnits(vertices).toStringAsFixed(2)} ${cal.unit.symbol}²';
      default:
        return null;
    }
  }

  /// Computes bounding rect of an ink stroke collection.
  static Rect boundsOfStrokes(List<List<InkPoint>> strokes) {
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;
    for (final List<InkPoint> stroke in strokes) {
      for (final InkPoint p in stroke) {
        minX = math.min(minX, p.x);
        minY = math.min(minY, p.y);
        maxX = math.max(maxX, p.x);
        maxY = math.max(maxY, p.y);
      }
    }
    if (!minX.isFinite) return Rect.zero;
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }
}
