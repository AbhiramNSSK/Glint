import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../tiering/hardware_tier.dart';
import 'docsuite_theme.dart';
import 'gyroscope_spec_rim.dart';
import 'shader_library.dart';

/// Frosted glass surface (`GlassSurface`) implementing the 2-pass Dual-Kawase
/// blur pipeline scaled by [TierProfile.glassBlurScale] (`0.35x` / `0.25x` / `0.20x`),
/// composited with a pre-baked 64x64 2% monochrome noise PNG (`noise_64x64.png`)
/// to eliminate OLED banding, and wrapped in a 1px [GyroscopeSpecRim].
class GlassSurface extends StatefulWidget {
  const GlassSurface({
    super.key,
    required this.tierProfile,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.padding = const EdgeInsets.all(16),
    this.dense = false,
    this.tiltController,
  });

  final TierProfile tierProfile;
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final bool dense;
  final TiltVectorController? tiltController;

  @override
  State<GlassSurface> createState() => _GlassSurfaceState();
}

class _GlassSurfaceState extends State<GlassSurface> {
  ui.FragmentShader? _downShader;
  ui.FragmentShader? _upShader;
  ui.ImageFilter? _cachedFilter;
  double? _cachedScale;
  bool? _cachedDark;
  bool? _cachedDense;

  @override
  void initState() {
    super.initState();
    ShaderLibrary.instance.warmUp().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _downShader?.dispose();
    _upShader?.dispose();
    super.dispose();
  }

  ui.ImageFilter _buildFilter(DocSuiteTokens tokens, Size size) {
    final ShaderLibrary shaders = ShaderLibrary.instance;
    final bool canUseShaderFilter = ui.ImageFilter.isShaderFilterSupported &&
        shaders.dualKawaseDown != null &&
        shaders.dualKawaseUp != null &&
        shaders.noiseTexture64 != null;

    if (!canUseShaderFilter) {
      final double sigma = 14.0 * (widget.tierProfile.glassBlurScale / 0.25);
      return ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
    }

    // Tier 3 (entry-level) reuses cached filter configuration when parameters match.
    if (widget.tierProfile.useStaticGlassCache &&
        _cachedFilter != null &&
        _cachedScale == widget.tierProfile.glassBlurScale &&
        _cachedDark == tokens.isDark &&
        _cachedDense == widget.dense) {
      return _cachedFilter!;
    }

    _downShader ??= shaders.dualKawaseDown!.fragmentShader();
    _upShader ??= shaders.dualKawaseUp!.fragmentShader();

    // Scale blur stride inversely to downsample scale (0.35x/0.25x/0.20x).
    final double blurRadius = (0.35 / widget.tierProfile.glassBlurScale) * 2.2;
    final double w = size.width <= 0 ? 360.0 : size.width;
    final double h = size.height <= 0 ? 120.0 : size.height;

    _downShader!
      ..setFloat(0, w)
      ..setFloat(1, h)
      ..setFloat(2, blurRadius);

    final Color tint = widget.dense ? tokens.glassTintDense : tokens.glassTint;
    _upShader!
      ..setFloat(0, w)
      ..setFloat(1, h)
      ..setFloat(2, blurRadius * 1.15)
      ..setFloat(3, tint.r)
      ..setFloat(4, tint.g)
      ..setFloat(5, tint.b)
      ..setFloat(6, tint.a)
      ..setFloat(7, 0.02) // 2% monochrome dithering
      ..setImageSampler(1, shaders.noiseTexture64!);

    final ui.ImageFilter composed = ui.ImageFilter.compose(
      outer: ui.ImageFilter.shader(
        _upShader!,
        filterQuality: FilterQuality.low,
      ),
      inner: ui.ImageFilter.shader(
        _downShader!,
        filterQuality: FilterQuality.low,
      ),
    );

    _cachedFilter = composed;
    _cachedScale = widget.tierProfile.glassBlurScale;
    _cachedDark = tokens.isDark;
    _cachedDense = widget.dense;
    return composed;
  }

  @override
  Widget build(BuildContext context) {
    final DocSuiteTokens tokens = DocSuiteTokens.of(context);
    final Color tint = widget.dense ? tokens.glassTintDense : tokens.glassTint;
    final bool shaderBacked = ui.ImageFilter.isShaderFilterSupported &&
        ShaderLibrary.instance.isReady;

    return GyroscopeSpecRim(
      borderRadius: widget.borderRadius,
      tiltController: widget.tiltController,
      child: ClipRRect(
        borderRadius: widget.borderRadius,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size size = Size(
              constraints.hasBoundedWidth ? constraints.maxWidth : 360.0,
              constraints.hasBoundedHeight ? constraints.maxHeight : 140.0,
            );
            return BackdropFilter(
              filter: _buildFilter(tokens, size),
              child: Container(
                padding: widget.padding,
                decoration: BoxDecoration(
                  // When shader pipeline runs, dual_kawase_up already applies tint;
                  // fallback adds tint + subtle hairline cleanly.
                  color: shaderBacked ? Colors.transparent : tint,
                  borderRadius: widget.borderRadius,
                  border: Border.all(
                    color: tokens.hairlineBorder,
                    width: 0.5,
                  ),
                ),
                child: widget.child,
              ),
            );
          },
        ),
      ),
    );
  }
}
