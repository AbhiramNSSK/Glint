import 'package:material_ui/material_ui.dart';

import '../../../core/haptics/haptic_controller.dart';
import '../../../core/theme/docsuite_theme.dart';
import '../domain/scanner_models.dart';

/// Interactive 8-point perspective warp overlay (4 corners + 4 edge midpoints)
/// with a 0.0° auto-straighten alignment grid and tactile haptic snap feedback.
class EightPointCropOverlay extends StatefulWidget {
  const EightPointCropOverlay({
    super.key,
    required this.quad,
    required this.onQuadChanged,
    this.showAlignmentGrid = true,
    this.deskewAngleDeg = 0.0,
    this.haptics,
  });

  final DocumentQuad quad;
  final ValueChanged<DocumentQuad> onQuadChanged;
  final bool showAlignmentGrid;
  final double deskewAngleDeg;
  final HapticController? haptics;

  @override
  State<EightPointCropOverlay> createState() => _EightPointCropOverlayState();
}

class _EightPointCropOverlayState extends State<EightPointCropOverlay> {
  int? _activeHandle;
  bool _wasAligned90 = false;

  @override
  Widget build(BuildContext context) {
    final DocSuiteTokens tokens = DocSuiteTokens.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = constraints.biggest;
        if (size.isEmpty) return const SizedBox.shrink();

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onPanStart: (DragStartDetails details) {
            final int? hit = _findNearestHandle(details.localPosition, size);
            setState(() => _activeHandle = hit);
          },
          onPanUpdate: (DragUpdateDetails details) {
            final int? idx = _activeHandle;
            if (idx == null) return;
            final Offset norm = Offset(
              (details.localPosition.dx / size.width).clamp(0.0, 1.0),
              (details.localPosition.dy / size.height).clamp(0.0, 1.0),
            );
            final DocumentQuad next = widget.quad.updateHandle(idx, norm);
            final bool alignedNow = next.isNearRightAngle();
            if (alignedNow && !_wasAligned90) {
              (widget.haptics ?? HapticController.instance).cropHandleSnap();
            }
            _wasAligned90 = alignedNow;
            widget.onQuadChanged(next);
          },
          onPanEnd: (_) => setState(() => _activeHandle = null),
          child: CustomPaint(
            painter: _CropOverlayPainter(
              quad: widget.quad,
              accentColor: tokens.accentPrimary,
              activeHandle: _activeHandle,
              showAlignmentGrid: widget.showAlignmentGrid,
              deskewAngleDeg: widget.deskewAngleDeg,
            ),
            child: const SizedBox.expand(),
          ),
        );
      },
    );
  }

  int? _findNearestHandle(Offset localPos, Size size) {
    final List<Offset> handles = widget.quad.eightPointHandles;
    int? bestIdx;
    double bestDist = 34.0;
    for (int i = 0; i < handles.length; i++) {
      final Offset px =
          Offset(handles[i].dx * size.width, handles[i].dy * size.height);
      final double d = (px - localPos).distance;
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    return bestIdx;
  }
}

class _CropOverlayPainter extends CustomPainter {
  _CropOverlayPainter({
    required this.quad,
    required this.accentColor,
    required this.activeHandle,
    required this.showAlignmentGrid,
    required this.deskewAngleDeg,
  });

  final DocumentQuad quad;
  final Color accentColor;
  final int? activeHandle;
  final bool showAlignmentGrid;
  final double deskewAngleDeg;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset tl = Offset(quad.topLeft.dx * size.width, quad.topLeft.dy * size.height);
    final Offset tr = Offset(quad.topRight.dx * size.width, quad.topRight.dy * size.height);
    final Offset br = Offset(quad.bottomRight.dx * size.width, quad.bottomRight.dy * size.height);
    final Offset bl = Offset(quad.bottomLeft.dx * size.width, quad.bottomLeft.dy * size.height);

    // 0.0° deskew alignment grid
    if (showAlignmentGrid) {
      final Paint gridPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..strokeWidth = 1.0;
      for (int i = 1; i <= 2; i++) {
        final double gx = size.width * (i / 3.0);
        final double gy = size.height * (i / 3.0);
        canvas.drawLine(Offset(gx, 0), Offset(gx, size.height), gridPaint);
        canvas.drawLine(Offset(0, gy), Offset(size.width, gy), gridPaint);
      }
    }

    // Translucent document quad highlight
    final Path quadPath = Path()
      ..moveTo(tl.dx, tl.dy)
      ..lineTo(tr.dx, tr.dy)
      ..lineTo(br.dx, br.dy)
      ..lineTo(bl.dx, bl.dy)
      ..close();

    canvas.drawPath(
      quadPath,
      Paint()
        ..color = accentColor.withValues(alpha: 0.12)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      quadPath,
      Paint()
        ..color = accentColor
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke,
    );

    // 8 interactive handles (4 larger corner circles + 4 edge midpoint pills)
    final List<Offset> handles = quad.eightPointHandles;
    for (int i = 0; i < handles.length; i++) {
      final bool isCorner = i.isEven;
      final bool isActive = activeHandle == i;
      final Offset pt =
          Offset(handles[i].dx * size.width, handles[i].dy * size.height);
      final double radius = isCorner ? (isActive ? 11.0 : 8.5) : (isActive ? 8.5 : 6.0);
      canvas.drawCircle(
        pt,
        radius,
        Paint()..color = isActive ? Colors.white : accentColor,
      );
      canvas.drawCircle(
        pt,
        radius,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CropOverlayPainter oldDelegate) {
    return oldDelegate.quad != quad ||
        oldDelegate.activeHandle != activeHandle ||
        oldDelegate.showAlignmentGrid != showAlignmentGrid ||
        oldDelegate.deskewAngleDeg != deskewAngleDeg;
  }
}
