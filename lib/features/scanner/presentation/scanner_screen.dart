import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/theme/docsuite_theme.dart';
import '../../../core/theme/glass_surface.dart';
import '../../../native_bridge/native_bridge.dart';
import '../data/scanner_pipeline.dart';
import '../domain/scanner_models.dart';
import 'eight_point_crop_overlay.dart';
import 'gpu_scan_filter_preview.dart';

/// Module 1 & Module 2: Smart Scanner, 8-Point Crop, QR/ISP & Real-Time GPU
/// Filter Studio with Dual-Kawase GlassSurface controls and Simulator
/// Photo Library / synthetic page injection fallback.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    super.key,
    required this.scope,
    this.pipeline,
  });

  final DocSuiteScope scope;
  final ScannerPipeline? pipeline;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  late final ScannerPipeline _pipeline;
  ScannerCaptureMode _captureMode = ScannerCaptureMode.single;
  DocumentQuad _quad = DocumentQuad.defaultInset;
  ScanFilterConfig _filterConfig = const ScanFilterConfig();
  DetectedBarcode? _detectedBarcode;
  double _deskewAngleDeg = 0.0;
  bool _showSliders = false;
  bool _showAlignmentGrid = true;
  bool _isProcessing = false;
  final List<ScannedPage> _batchPages = <ScannedPage>[];

  @override
  void initState() {
    super.initState();
    _pipeline = widget.pipeline ?? ScannerPipeline();
  }

  /// Simulator-safe Photo Library / synthetic 720p document injection.
  Future<void> _injectSimulatorTestFrame() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    final ZeroCopyArenaBuffer luma =
        _pipeline.generateSimulatorDocumentLuma(width: 1280, height: 720);
    final NativeCancelToken token = DocSuiteNativeBridge.instance.createCancelToken();
    try {
      final DocumentQuad detected = _pipeline.detectQuadFromLumaArena(
        luma,
        width: 1280,
        height: 720,
        cancelToken: token,
      );
      final double skew =
          _pipeline.estimateDeskewAngle(luma, width: 1280, height: 720);
      final DetectedBarcode? code = _captureMode == ScannerCaptureMode.qr
          ? _pipeline.scanBarcodeFromLuma(
              luma,
              width: 1280,
              height: 720,
              ispMetadataPayload: 'upi://pay?pa=docsuite@upi&pn=DocSuite&am=499&cu=INR',
            )
          : null;

      if (detected.isAutoDetected) {
        await widget.scope.haptics.cameraDocumentLock();
      }

      if (!mounted) return;
      setState(() {
        _quad = detected;
        _deskewAngleDeg = skew;
        _detectedBarcode = code;
      });
    } finally {
      token.dispose();
      luma.dispose();
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _capturePage() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    const int w = 640;
    const int h = 480;
    final ZeroCopyArenaBuffer arena =
        DocSuiteNativeBridge.instance.allocateArena(w * h * 4);
    try {
      arena.asTypedList().fillRange(0, w * h * 4, 232);
      final ChunkedStripExportResult exportRes = _pipeline.processHighResInStrips(
        imageRgbaArena: arena,
        width: w,
        height: h,
        config: _filterConfig,
        stripHeight: 128,
      );

      final int nextIndex = _batchPages.length + 1;
      final ScannedPage page = ScannedPage(
        id: 'scan-${DateTime.now().millisecondsSinceEpoch}-$nextIndex',
        title: 'Scan Page $nextIndex',
        width: exportRes.width,
        height: exportRes.height,
        quad: _quad,
        filterConfig: _filterConfig,
        deskewAngleDeg: _deskewAngleDeg,
        stripCountProcessed: exportRes.stripCount,
        peakStripWorkingBytes: exportRes.peakStripBytes,
        isBookFlattened: _captureMode == ScannerCaptureMode.book,
        isDuplexComposite: _captureMode == ScannerCaptureMode.idDuplex,
        capturedAt: DateTime.now(),
      );

      await widget.scope.haptics.signatureStampCommit();
      if (!mounted) return;
      setState(() => _batchPages.add(page));
    } finally {
      arena.dispose();
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.scope.tierEngine.profile;
    final DocSuiteTokens tokens = DocSuiteTokens.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: <Widget>[
          // Capture mode pill bar
          GlassSurface(
            tierProfile: profile,
            tiltController: widget.scope.tiltController,
            dense: true,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ScannerCaptureMode.values.map((ScannerCaptureMode m) {
                  final bool selected = m == _captureMode;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(m.label),
                      selected: selected,
                      onSelected: (_) {
                        widget.scope.haptics.cropHandleSnap();
                        setState(() => _captureMode = m);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Live viewfinder + 60fps GLSL preview + 8-point crop overlay
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(22)),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  GpuScanFilterPreview(
                    filterConfig: _filterConfig,
                    fallbackChild: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            tokens.canvasBase,
                            tokens.accentPrimary.withValues(alpha: 0.14),
                          ],
                        ),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.document_scanner_rounded,
                              size: 46,
                              color: tokens.accentPrimary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _quad.isAutoDetected
                                  ? 'Document Locked (${(_quad.confidence * 100).round()}%)'
                                  : '720p Viewfinder Ready',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Skew: ${_deskewAngleDeg.toStringAsFixed(1)}° · Filter: ${_filterConfig.mode.label}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  EightPointCropOverlay(
                    quad: _quad,
                    showAlignmentGrid: _showAlignmentGrid,
                    deskewAngleDeg: _deskewAngleDeg,
                    haptics: widget.scope.haptics,
                    onQuadChanged: (DocumentQuad updated) {
                      setState(() => _quad = updated);
                    },
                  ),
                  if (_detectedBarcode != null)
                    Positioned(
                      top: 12,
                      left: 12,
                      right: 12,
                      child: GlassSurface(
                        tierProfile: profile,
                        tiltController: widget.scope.tiltController,
                        dense: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        borderRadius:
                            const BorderRadius.all(Radius.circular(14)),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.qr_code_scanner_rounded,
                              color: tokens.accentPrimary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${_detectedBarcode!.type.name.toUpperCase()}: ${_detectedBarcode!.rawValue}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Filter presets carousel + optional manual sliders
          GlassSurface(
            tierProfile: profile,
            tiltController: widget.scope.tiltController,
            dense: true,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ScanFilterMode.values.map((ScanFilterMode mode) {
                      final bool active = _filterConfig.mode == mode;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FilterChip(
                          label: Text(mode.label),
                          selected: active,
                          onSelected: (_) {
                            widget.scope.haptics.cropHandleSnap();
                            setState(() {
                              _filterConfig =
                                  _filterConfig.copyWith(mode: mode);
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                if (_showSliders) ...<Widget>[
                  _SliderRow(
                    label: 'Bright',
                    value: _filterConfig.brightness,
                    min: -0.5,
                    max: 0.5,
                    onChanged: (double v) => setState(
                      () => _filterConfig =
                          _filterConfig.copyWith(brightness: v),
                    ),
                  ),
                  _SliderRow(
                    label: 'Contrast',
                    value: _filterConfig.contrast,
                    min: 0.5,
                    max: 2.0,
                    onChanged: (double v) => setState(
                      () => _filterConfig = _filterConfig.copyWith(contrast: v),
                    ),
                  ),
                  _SliderRow(
                    label: 'Saturate',
                    value: _filterConfig.saturation,
                    min: 0.0,
                    max: 2.0,
                    onChanged: (double v) => setState(
                      () =>
                          _filterConfig = _filterConfig.copyWith(saturation: v),
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    IconButton(
                      tooltip: 'Simulator Photo Inject',
                      onPressed: _injectSimulatorTestFrame,
                      icon: const Icon(Icons.photo_library_rounded),
                    ),
                    IconButton(
                      tooltip: 'Toggle Alignment Grid',
                      onPressed: () => setState(
                        () => _showAlignmentGrid = !_showAlignmentGrid,
                      ),
                      icon: Icon(
                        _showAlignmentGrid
                            ? Icons.grid_on_rounded
                            : Icons.grid_off_rounded,
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _isProcessing ? null : _capturePage,
                      icon: const Icon(Icons.camera_alt_rounded),
                      label: Text(
                        _batchPages.isEmpty
                            ? 'Capture'
                            : 'Capture (${_batchPages.length})',
                      ),
                    ),
                    IconButton(
                      tooltip: 'Manual Filter Sliders',
                      onPressed: () =>
                          setState(() => _showSliders = !_showSliders),
                      icon: Icon(
                        _showSliders
                            ? Icons.tune_rounded
                            : Icons.tune_outlined,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 62,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
