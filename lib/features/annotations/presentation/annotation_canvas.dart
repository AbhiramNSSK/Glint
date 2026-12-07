import 'package:material_ui/material_ui.dart';

import '../domain/annotation_models.dart';

/// Pressure- and tilt-sensitive freehand ink & PDF annotation overlay
/// supporting Apple Pencil, S-Pen, and finger input.
class AnnotationCanvas extends StatefulWidget {
  const AnnotationCanvas({
    super.key,
    required this.pageIndex,
    required this.annotations,
    required this.onAnnotationAdded,
    this.activeColorHex = '#38BDF8',
    this.baseStrokeWidth = 2.8,
  });

  final int pageIndex;
  final List<PdfAnnotation> annotations;
  final ValueChanged<PdfAnnotation> onAnnotationAdded;
  final String activeColorHex;
  final double baseStrokeWidth;

  @override
  State<AnnotationCanvas> createState() => _AnnotationCanvasState();
}

class _AnnotationCanvasState extends State<AnnotationCanvas> {
  final List<InkPoint> _activeStroke = <InkPoint>[];

  void _recordPoint(PointerEvent event) {
    final double p = event.pressureMax > event.pressureMin
        ? ((event.pressure - event.pressureMin) /
                (event.pressureMax - event.pressureMin))
            .clamp(0.15, 1.0)
        : 0.5;
    setState(() {
      _activeStroke.add(
        InkPoint(
          x: event.localPosition.dx,
          y: event.localPosition.dy,
          pressure: p,
          tiltX: event.tilt,
          tiltY: event.orientation,
          timestampMicros: DateTime.now().microsecondsSinceEpoch,
        ),
      );
    });
  }

  void _finishStroke() {
    if (_activeStroke.length < 2) {
      setState(_activeStroke.clear);
      return;
    }
    final List<InkPoint> committed = List<InkPoint>.from(_activeStroke);
    setState(_activeStroke.clear);

    widget.onAnnotationAdded(
      PdfAnnotation(
        id: 'ink-${DateTime.now().microsecondsSinceEpoch}',
        pageIndex: widget.pageIndex,
        type: AnnotationType.ink,
        rect: PdfAnnotation.boundsOfStrokes(<List<InkPoint>>[committed]),
        colorHex: widget.activeColorHex,
        strokeWidth: widget.baseStrokeWidth,
        inkStrokes: <List<InkPoint>>[committed],
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<PdfAnnotation> pageAnnots = widget.annotations
        .where((PdfAnnotation a) => a.pageIndex == widget.pageIndex)
        .toList();

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _recordPoint,
      onPointerMove: _recordPoint,
      onPointerUp: (_) => _finishStroke(),
      onPointerCancel: (_) => _finishStroke(),
      child: CustomPaint(
        painter: _AnnotationOverlayPainter(
          annotations: pageAnnots,
          activeStroke: _activeStroke,
          baseStrokeWidth: widget.baseStrokeWidth,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _AnnotationOverlayPainter extends CustomPainter {
  _AnnotationOverlayPainter({
    required this.annotations,
    required this.activeStroke,
    required this.baseStrokeWidth,
  });

  final List<PdfAnnotation> annotations;
  final List<InkPoint> activeStroke;
  final double baseStrokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    for (final PdfAnnotation a in annotations) {
      final Color color = _parseHex(a.colorHex).withValues(alpha: a.opacity);
      if (a.type == AnnotationType.ink) {
        for (final List<InkPoint> stroke in a.inkStrokes) {
          _drawPressureStroke(canvas, stroke, color, a.strokeWidth);
        }
      } else if (a.type == AnnotationType.highlight) {
        canvas.drawRect(
          a.rect,
          Paint()..color = color.withValues(alpha: 0.35),
        );
      } else if (a.type == AnnotationType.rectangle) {
        canvas.drawRect(
          a.rect,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = a.strokeWidth,
        );
      } else if (a.type == AnnotationType.ellipse) {
        canvas.drawOval(
          a.rect,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = a.strokeWidth,
        );
      }
    }

    if (activeStroke.length >= 2) {
      _drawPressureStroke(
        canvas,
        activeStroke,
        const Color(0xFF38BDF8),
        baseStrokeWidth,
      );
    }
  }

  void _drawPressureStroke(
    Canvas canvas,
    List<InkPoint> stroke,
    Color color,
    double baseWidth,
  ) {
    final Paint paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (int i = 0; i < stroke.length - 1; i++) {
      final InkPoint a = stroke[i];
      final InkPoint b = stroke[i + 1];
      paint.strokeWidth = baseWidth * (0.55 + ((a.pressure + b.pressure) * 0.65));
      canvas.drawLine(a.offset, b.offset, paint);
    }
  }

  Color _parseHex(String hex) {
    final String cleaned = hex.replaceFirst('#', '');
    final int? val = int.tryParse(cleaned, radix: 16);
    if (val == null) return const Color(0xFF38BDF8);
    return Color(cleaned.length == 6 ? (0xFF000000 | val) : val);
  }

  @override
  bool shouldRepaint(covariant _AnnotationOverlayPainter oldDelegate) => true;
}
