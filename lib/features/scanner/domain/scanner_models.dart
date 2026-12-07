import 'dart:math' as math;
import 'dart:ui';

/// Real-time GPU & C++ strip scan filter presets matching `shaders/scan_filter.frag`
/// uniform `uMode` (0..7).
enum ScanFilterMode {
  original(0, 'Original'),
  magicColor(1, 'Magic Color'),
  bwHighContrast(2, 'B&W Crisp'),
  grayscale(3, 'Grayscale'),
  softTone(4, 'Soft Tone'),
  shadowRemoval(5, 'De-Shadow'),
  sharpen(6, 'Sharpen'),
  despeckle(7, 'Despeckle');

  const ScanFilterMode(this.shaderModeIndex, this.label);

  final int shaderModeIndex;
  final String label;
}

/// Filter preset + manual slider overrides shared between the 60fps GLSL preview
/// and the C++ full-resolution chunked strip exporter.
class ScanFilterConfig {
  const ScanFilterConfig({
    this.mode = ScanFilterMode.magicColor,
    this.brightness = 0.0,
    this.contrast = 1.0,
    this.saturation = 1.0,
  });

  final ScanFilterMode mode;

  /// Range: -0.5 .. +0.5
  final double brightness;

  /// Range: 0.5 .. 2.0
  final double contrast;

  /// Range: 0.0 .. 2.0
  final double saturation;

  ScanFilterConfig copyWith({
    ScanFilterMode? mode,
    double? brightness,
    double? contrast,
    double? saturation,
  }) {
    return ScanFilterConfig(
      mode: mode ?? this.mode,
      brightness: (brightness ?? this.brightness).clamp(-0.5, 0.5),
      contrast: (contrast ?? this.contrast).clamp(0.5, 2.0),
      saturation: (saturation ?? this.saturation).clamp(0.0, 2.0),
    );
  }
}

/// Capture workflow modes supported by Module 1.
enum ScannerCaptureMode {
  single('Single'),
  batch('Batch'),
  book('Book Flatten'),
  idDuplex('ID Duplex'),
  qr('QR & Code');

  const ScannerCaptureMode(this.label);
  final String label;
}

/// Normalized [0..1] 4-corner document quadrilateral with derived 8-point
/// manual perspective handles (4 corners + 4 edge midpoints).
class DocumentQuad {
  const DocumentQuad({
    required this.topLeft,
    required this.topRight,
    required this.bottomRight,
    required this.bottomLeft,
    this.confidence = 0.0,
    this.detectionMicros = 0,
    this.isAutoDetected = false,
  });

  static const DocumentQuad defaultInset = DocumentQuad(
    topLeft: Offset(0.08, 0.08),
    topRight: Offset(0.92, 0.08),
    bottomRight: Offset(0.92, 0.92),
    bottomLeft: Offset(0.08, 0.92),
  );

  final Offset topLeft;
  final Offset topRight;
  final Offset bottomRight;
  final Offset bottomLeft;
  final double confidence;
  final int detectionMicros;
  final bool isAutoDetected;

  Offset get topMid => Offset(
        (topLeft.dx + topRight.dx) * 0.5,
        (topLeft.dy + topRight.dy) * 0.5,
      );
  Offset get rightMid => Offset(
        (topRight.dx + bottomRight.dx) * 0.5,
        (topRight.dy + bottomRight.dy) * 0.5,
      );
  Offset get bottomMid => Offset(
        (bottomRight.dx + bottomLeft.dx) * 0.5,
        (bottomRight.dy + bottomLeft.dy) * 0.5,
      );
  Offset get leftMid => Offset(
        (bottomLeft.dx + topLeft.dx) * 0.5,
        (bottomLeft.dy + topLeft.dy) * 0.5,
      );

  /// All 8 interactive perspective handles in clockwise order:
  /// `[TL, T-Mid, TR, R-Mid, BR, B-Mid, BL, L-Mid]`.
  List<Offset> get eightPointHandles => <Offset>[
        topLeft,
        topMid,
        topRight,
        rightMid,
        bottomRight,
        bottomMid,
        bottomLeft,
        leftMid,
      ];

  /// Normalized polygon area via shoelace formula `[0..1]`.
  double get normalizedArea {
    final List<Offset> pts = <Offset>[
      topLeft,
      topRight,
      bottomRight,
      bottomLeft,
    ];
    double sum = 0.0;
    for (int i = 0; i < 4; i++) {
      final Offset a = pts[i];
      final Offset b = pts[(i + 1) % 4];
      sum += (a.dx * b.dy) - (b.dx * a.dy);
    }
    return sum.abs() * 0.5;
  }

  /// Updates one of the 8 handles (`0..7`). Moving a midpoint translates its
  /// two adjacent corners along the edge normal, preserving clean geometry.
  DocumentQuad updateHandle(int handleIndex, Offset normalizedPos) {
    final Offset p = Offset(
      normalizedPos.dx.clamp(0.0, 1.0),
      normalizedPos.dy.clamp(0.0, 1.0),
    );
    switch (handleIndex) {
      case 0:
        return copyWith(topLeft: p, isAutoDetected: false);
      case 1:
        final double dy = p.dy - topMid.dy;
        return copyWith(
          topLeft: Offset(topLeft.dx, (topLeft.dy + dy).clamp(0.0, 1.0)),
          topRight: Offset(topRight.dx, (topRight.dy + dy).clamp(0.0, 1.0)),
          isAutoDetected: false,
        );
      case 2:
        return copyWith(topRight: p, isAutoDetected: false);
      case 3:
        final double dx = p.dx - rightMid.dx;
        return copyWith(
          topRight: Offset((topRight.dx + dx).clamp(0.0, 1.0), topRight.dy),
          bottomRight:
              Offset((bottomRight.dx + dx).clamp(0.0, 1.0), bottomRight.dy),
          isAutoDetected: false,
        );
      case 4:
        return copyWith(bottomRight: p, isAutoDetected: false);
      case 5:
        final double dy = p.dy - bottomMid.dy;
        return copyWith(
          bottomLeft:
              Offset(bottomLeft.dx, (bottomLeft.dy + dy).clamp(0.0, 1.0)),
          bottomRight:
              Offset(bottomRight.dx, (bottomRight.dy + dy).clamp(0.0, 1.0)),
          isAutoDetected: false,
        );
      case 6:
        return copyWith(bottomLeft: p, isAutoDetected: false);
      case 7:
        final double dx = p.dx - leftMid.dx;
        return copyWith(
          topLeft: Offset((topLeft.dx + dx).clamp(0.0, 1.0), topLeft.dy),
          bottomLeft:
              Offset((bottomLeft.dx + dx).clamp(0.0, 1.0), bottomLeft.dy),
          isAutoDetected: false,
        );
      default:
        return this;
    }
  }

  /// Returns true when the top edge is aligned within `toleranceDeg` of 0.0°
  /// (used to fire `HapticController.instance.cropHandleSnap()`).
  bool isNearRightAngle({double toleranceDeg = 1.5}) {
    final double topAngleDeg =
        math.atan2(topRight.dy - topLeft.dy, topRight.dx - topLeft.dx) *
            (180.0 / math.pi);
    final double leftAngleDeg =
        math.atan2(bottomLeft.dy - topLeft.dy, bottomLeft.dx - topLeft.dx) *
            (180.0 / math.pi);
    return topAngleDeg.abs() <= toleranceDeg &&
        (leftAngleDeg - 90.0).abs() <= toleranceDeg;
  }

  DocumentQuad copyWith({
    Offset? topLeft,
    Offset? topRight,
    Offset? bottomRight,
    Offset? bottomLeft,
    double? confidence,
    int? detectionMicros,
    bool? isAutoDetected,
  }) {
    return DocumentQuad(
      topLeft: topLeft ?? this.topLeft,
      topRight: topRight ?? this.topRight,
      bottomRight: bottomRight ?? this.bottomRight,
      bottomLeft: bottomLeft ?? this.bottomLeft,
      confidence: confidence ?? this.confidence,
      detectionMicros: detectionMicros ?? this.detectionMicros,
      isAutoDetected: isAutoDetected ?? this.isAutoDetected,
    );
  }
}

/// Structured QR/Barcode payload categories parsed natively without ML/OCR.
enum QrPayloadType {
  url,
  wifi,
  upi,
  isbn,
  text,
}

class DetectedBarcode {
  const DetectedBarcode({
    required this.rawValue,
    required this.format,
    required this.type,
    this.metadata = const <String, String>{},
  });

  final String rawValue;
  final String format;
  final QrPayloadType type;
  final Map<String, String> metadata;

  /// Parses raw ZXing-cpp or camera ISP metadata string into a structured payload.
  factory DetectedBarcode.parse(String raw, {String format = 'QR_CODE'}) {
    final String trimmed = raw.trim();
    final String lower = trimmed.toLowerCase();

    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return DetectedBarcode(
        rawValue: trimmed,
        format: format,
        type: QrPayloadType.url,
        metadata: <String, String>{'url': trimmed},
      );
    }

    if (trimmed.startsWith('WIFI:')) {
      final Map<String, String> fields = <String, String>{};
      final String body = trimmed.substring(5);
      for (final String token in body.split(';')) {
        final int sep = token.indexOf(':');
        if (sep > 0) {
          final String k = token.substring(0, sep);
          final String v = token.substring(sep + 1);
          if (k == 'S') fields['ssid'] = v;
          if (k == 'T') fields['security'] = v;
          if (k == 'P') fields['password'] = v;
        }
      }
      return DetectedBarcode(
        rawValue: trimmed,
        format: format,
        type: QrPayloadType.wifi,
        metadata: fields,
      );
    }

    if (lower.startsWith('upi://pay')) {
      final Uri? uri = Uri.tryParse(trimmed);
      final Map<String, String> params =
          uri?.queryParameters ?? const <String, String>{};
      return DetectedBarcode(
        rawValue: trimmed,
        format: format,
        type: QrPayloadType.upi,
        metadata: <String, String>{
          if (params.containsKey('pa')) 'payeeVpa': params['pa']!,
          if (params.containsKey('pn')) 'payeeName': params['pn']!,
          if (params.containsKey('am')) 'amount': params['am']!,
          if (params.containsKey('cu')) 'currency': params['cu']!,
        },
      );
    }

    final String digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9Xx]'), '');
    if ((digitsOnly.length == 13 &&
            (digitsOnly.startsWith('978') || digitsOnly.startsWith('979'))) ||
        digitsOnly.length == 10) {
      return DetectedBarcode(
        rawValue: trimmed,
        format: format == 'QR_CODE' ? 'EAN_13' : format,
        type: QrPayloadType.isbn,
        metadata: <String, String>{'isbn': digitsOnly},
      );
    }

    return DetectedBarcode(
      rawValue: trimmed,
      format: format,
      type: QrPayloadType.text,
    );
  }
}

/// Metadata & processed output summary for a captured scan page.
class ScannedPage {
  const ScannedPage({
    required this.id,
    required this.title,
    required this.width,
    required this.height,
    required this.quad,
    required this.filterConfig,
    required this.deskewAngleDeg,
    required this.stripCountProcessed,
    required this.peakStripWorkingBytes,
    this.isBookFlattened = false,
    this.isDuplexComposite = false,
    required this.capturedAt,
  });

  final String id;
  final String title;
  final int width;
  final int height;
  final DocumentQuad quad;
  final ScanFilterConfig filterConfig;
  final double deskewAngleDeg;
  final int stripCountProcessed;
  final int peakStripWorkingBytes;
  final bool isBookFlattened;
  final bool isDuplexComposite;
  final DateTime capturedAt;
}
