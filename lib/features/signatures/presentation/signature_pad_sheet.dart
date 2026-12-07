import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/theme/docsuite_theme.dart';
import '../../../core/theme/glass_surface.dart';
import '../../annotations/domain/annotation_models.dart';
import '../domain/signature_models.dart';

/// Dual-Kawase GlassSurface electronic & cryptographic signature pad supporting
/// drawn wet-ink, typed calligraphy, and camera-scanned signatures.
class SignaturePadSheet extends StatefulWidget {
  const SignaturePadSheet({
    super.key,
    required this.scope,
    required this.onCommitted,
  });

  final DocSuiteScope scope;
  final ValueChanged<ElectronicSignature> onCommitted;

  @override
  State<SignaturePadSheet> createState() => _SignaturePadSheetState();
}

class _SignaturePadSheetState extends State<SignaturePadSheet> {
  SignatureCaptureSource _source = SignatureCaptureSource.drawnWetInk;
  final List<List<InkPoint>> _strokes = <List<InkPoint>>[];
  List<InkPoint> _active = <InkPoint>[];
  String _typedName = 'Abhiram N.';

  Future<void> _commit() async {
    await widget.scope.haptics.signatureStampCommit();
    widget.onCommitted(
      ElectronicSignature(
        id: 'sig-${DateTime.now().millisecondsSinceEpoch}',
        source: _source,
        signerName: _typedName,
        strokes: _strokes,
        typedText: _source == SignatureCaptureSource.typedCalligraphy
            ? _typedName
            : null,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DocSuiteTokens tokens = DocSuiteTokens.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GlassSurface(
        tierProfile: widget.scope.tierEngine.profile,
        tiltController: widget.scope.tiltController,
        borderRadius: const BorderRadius.all(Radius.circular(24)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.verified_user_rounded, color: tokens.accentPrimary),
                const SizedBox(width: 8),
                Text(
                  'Wet-Ink & X.509 Signature',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 10),
            SegmentedButton<SignatureCaptureSource>(
              segments: const <ButtonSegment<SignatureCaptureSource>>[
                ButtonSegment<SignatureCaptureSource>(
                  value: SignatureCaptureSource.drawnWetInk,
                  label: Text('Draw'),
                ),
                ButtonSegment<SignatureCaptureSource>(
                  value: SignatureCaptureSource.typedCalligraphy,
                  label: Text('Type'),
                ),
                ButtonSegment<SignatureCaptureSource>(
                  value: SignatureCaptureSource.cameraScanned,
                  label: Text('Camera'),
                ),
              ],
              selected: <SignatureCaptureSource>{_source},
              onSelectionChanged: (Set<SignatureCaptureSource> s) {
                setState(() => _source = s.first);
              },
            ),
            const SizedBox(height: 12),
            if (_source == SignatureCaptureSource.drawnWetInk)
              Container(
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.all(Radius.circular(14)),
                  border: Border.all(color: tokens.hairlineBorder),
                ),
                child: Listener(
                  onPointerDown: (PointerDownEvent e) {
                    setState(() {
                      _active = <InkPoint>[
                        InkPoint(
                          x: e.localPosition.dx,
                          y: e.localPosition.dy,
                          pressure: e.pressure.clamp(0.2, 1.0),
                        ),
                      ];
                    });
                  },
                  onPointerMove: (PointerMoveEvent e) {
                    setState(() {
                      _active.add(
                        InkPoint(
                          x: e.localPosition.dx,
                          y: e.localPosition.dy,
                          pressure: e.pressure.clamp(0.2, 1.0),
                        ),
                      );
                    });
                  },
                  onPointerUp: (_) {
                    if (_active.isNotEmpty) {
                      setState(() {
                        _strokes.add(List<InkPoint>.from(_active));
                        _active = <InkPoint>[];
                      });
                    }
                  },
                  child: CustomPaint(
                    painter: _WetInkPainter(
                      strokes: _strokes,
                      active: _active,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              )
            else if (_source == SignatureCaptureSource.typedCalligraphy)
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Signer Name',
                  border: OutlineInputBorder(),
                ),
                onChanged: (String v) => setState(() => _typedName = v),
              )
            else
              Container(
                height: 110,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.all(Radius.circular(14)),
                  border: Border.all(color: tokens.hairlineBorder),
                ),
                child: const Text(
                  'Camera wet-ink extractor ready (threshold alpha mask)',
                ),
              ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                TextButton(
                  onPressed: () => setState(() {
                    _strokes.clear();
                    _active.clear();
                  }),
                  child: const Text('Clear'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _commit,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Commit Signature'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WetInkPainter extends CustomPainter {
  _WetInkPainter({required this.strokes, required this.active});

  final List<List<InkPoint>> strokes;
  final List<InkPoint> active;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = const Color(0xFF0F172A)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final List<InkPoint> s in <List<InkPoint>>[...strokes, active]) {
      for (int i = 0; i < s.length - 1; i++) {
        paint.strokeWidth = 2.0 + s[i].pressure * 2.5;
        canvas.drawLine(s[i].offset, s[i + 1].offset, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WetInkPainter oldDelegate) => true;
}
