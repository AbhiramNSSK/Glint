import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/shader_library.dart';
import '../domain/scanner_models.dart';

/// Real-time 60fps GPU scan filter preview backed by `shaders/scan_filter.frag`.
///
/// Uniform layout (must match `shaders/scan_filter.frag`):
/// - float 0, 1: `uSize` (vec2)
/// - float 2: `uMode` (0..7)
/// - float 3: `uBrightness` (-0.5..+0.5)
/// - float 4: `uContrast` (0.5..2.0)
/// - float 5: `uSaturation` (0.0..2.0)
/// - sampler 0: `uTexture`
class GpuScanFilterPreview extends StatelessWidget {
  const GpuScanFilterPreview({
    super.key,
    required this.filterConfig,
    this.textureImage,
    required this.fallbackChild,
  });

  final ScanFilterConfig filterConfig;
  final ui.Image? textureImage;
  final Widget fallbackChild;

  @override
  Widget build(BuildContext context) {
    final ui.FragmentProgram? program = ShaderLibrary.instance.scanFilter;
    final ui.Image? img = textureImage;

    if (program != null && img != null) {
      return CustomPaint(
        painter: _ScanFilterShaderPainter(
          program: program,
          image: img,
          config: filterConfig,
        ),
        child: const SizedBox.expand(),
      );
    }

    // Headless / Simulator fallback preserving live visual response to sliders
    return ColorFiltered(
      colorFilter: ColorFilter.matrix(_buildFallbackMatrix(filterConfig)),
      child: fallbackChild,
    );
  }

  List<double> _buildFallbackMatrix(ScanFilterConfig cfg) {
    final double c = cfg.contrast;
    final double b = cfg.brightness * 255.0;
    final double s =
        (cfg.mode == ScanFilterMode.bwHighContrast ||
                cfg.mode == ScanFilterMode.grayscale)
            ? 0.0
            : cfg.saturation;
    final double invS = 1.0 - s;
    const double lr = 0.299;
    const double lg = 0.587;
    const double lb = 0.114;
    final double t = (1.0 - c) * 128.0 + b;

    return <double>[
      (invS * lr + s) * c, invS * lg * c, invS * lb * c, 0, t,
      invS * lr * c, (invS * lg + s) * c, invS * lb * c, 0, t,
      invS * lr * c, invS * lg * c, (invS * lb + s) * c, 0, t,
      0, 0, 0, 1, 0,
    ];
  }
}

class _ScanFilterShaderPainter extends CustomPainter {
  _ScanFilterShaderPainter({
    required this.program,
    required this.image,
    required this.config,
  });

  final ui.FragmentProgram program;
  final ui.Image image;
  final ScanFilterConfig config;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final ui.FragmentShader shader = program.fragmentShader();
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, config.mode.shaderModeIndex.toDouble());
    shader.setFloat(3, config.brightness);
    shader.setFloat(4, config.contrast);
    shader.setFloat(5, config.saturation);
    shader.setImageSampler(0, image);

    final Paint paint = Paint()..shader = shader;
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _ScanFilterShaderPainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.config.mode != config.mode ||
        oldDelegate.config.brightness != config.brightness ||
        oldDelegate.config.contrast != config.contrast ||
        oldDelegate.config.saturation != config.saturation;
  }
}
