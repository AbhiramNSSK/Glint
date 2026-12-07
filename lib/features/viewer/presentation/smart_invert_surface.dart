import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/shader_library.dart';

/// Luminance-threshold Smart Dark-Mode Inversion surface bound to
/// `shaders/smart_invert.frag`: inverts monochrome paper & dark ink while
/// preserving embedded color photographs and diagrams.
///
/// Uniform layout (matches `shaders/smart_invert.frag`):
/// - float 0, 1: `uSize`
/// - float 2: `uStrength` (`0.0..1.0`)
/// - float 3: `uChromaThreshold` (default `0.16`)
/// - sampler 0: `uTexture`
class SmartInvertSurface extends StatelessWidget {
  const SmartInvertSurface({
    super.key,
    required this.enabled,
    this.strength = 1.0,
    this.chromaThreshold = 0.16,
    this.pageImage,
    required this.child,
  });

  final bool enabled;
  final double strength;
  final double chromaThreshold;
  final ui.Image? pageImage;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    final ui.FragmentProgram? program = ShaderLibrary.instance.smartInvert;
    final ui.Image? img = pageImage;
    if (program != null && img != null) {
      return CustomPaint(
        painter: _SmartInvertPainter(
          program: program,
          image: img,
          strength: strength,
          chromaThreshold: chromaThreshold,
        ),
        child: const SizedBox.expand(),
      );
    }

    // Headless / fallback luminance inversion preserving readable contrast
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        -0.92, 0, 0, 0, 245,
        0, -0.92, 0, 0, 245,
        0, 0, -0.92, 0, 248,
        0, 0, 0, 1, 0,
      ]),
      child: child,
    );
  }
}

class _SmartInvertPainter extends CustomPainter {
  _SmartInvertPainter({
    required this.program,
    required this.image,
    required this.strength,
    required this.chromaThreshold,
  });

  final ui.FragmentProgram program;
  final ui.Image image;
  final double strength;
  final double chromaThreshold;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final ui.FragmentShader shader = program.fragmentShader();
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, strength.clamp(0.0, 1.0));
    shader.setFloat(3, chromaThreshold.clamp(0.05, 0.4));
    shader.setImageSampler(0, image);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _SmartInvertPainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.strength != strength ||
        oldDelegate.chromaThreshold != chromaThreshold;
  }
}
