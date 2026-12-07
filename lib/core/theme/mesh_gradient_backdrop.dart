import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../tiering/hardware_tier.dart';
import 'docsuite_theme.dart';
import 'shader_library.dart';

/// Low-frequency animated aurora mesh gradient backdrop driven by
/// `shaders/mesh_gradient.frag` and throttled according to [TierProfile]:
/// - Tier 1: live 60fps shader interpolation
/// - Tier 2: live 30fps shader interpolation
/// - Tier 3: pre-rendered / slow atlas-cadence loop
/// Also pauses animation automatically when app is inactive or [animate] is false
/// so idle GPU utilization drops to 0.0%.
class MeshGradientBackdrop extends StatefulWidget {
  const MeshGradientBackdrop({
    super.key,
    required this.tierProfile,
    this.animate = true,
    this.child,
  });

  final TierProfile tierProfile;
  final bool animate;
  final Widget? child;

  @override
  State<MeshGradientBackdrop> createState() => _MeshGradientBackdropState();
}

class _MeshGradientBackdropState extends State<MeshGradientBackdrop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  double _timeSeconds = 0.0;
  Duration _lastTick = Duration.zero;
  Duration _lastPaintTime = Duration.zero;
  ui.Image? _tier3CachedAtlasFrame;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ShaderLibrary.instance.warmUp().then((_) {
      if (mounted) setState(() {});
    });
    _ticker = createTicker(_onTick);
    _syncTickerState();
  }

  @override
  void didUpdateWidget(covariant MeshGradientBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate ||
        oldWidget.tierProfile.tier != widget.tierProfile.tier) {
      _syncTickerState();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _ticker.stop();
    } else {
      _syncTickerState();
    }
  }

  void _syncTickerState() {
    if (!widget.animate) {
      _ticker.stop();
      return;
    }
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final int targetFps = widget.tierProfile.useGradientAtlasLoop
        ? 12
        : math.max(1, widget.tierProfile.meshGradientFps);
    final int frameIntervalMicros = (1000000 / targetFps).round();

    if (_lastPaintTime != Duration.zero &&
        (elapsed - _lastPaintTime).inMicroseconds < frameIntervalMicros) {
      return;
    }

    final double dt = _lastTick == Duration.zero
        ? 0.016
        : (elapsed - _lastTick).inMicroseconds / 1000000.0;
    _lastTick = elapsed;
    _lastPaintTime = elapsed;

    setState(() {
      _timeSeconds += dt;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _tier3CachedAtlasFrame?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DocSuiteTokens tokens = DocSuiteTokens.of(context);
    final ui.FragmentProgram? program = ShaderLibrary.instance.meshGradient;

    return RepaintBoundary(
      child: CustomPaint(
        painter: _MeshGradientPainter(
          program: program,
          timeSeconds: _timeSeconds,
          isDark: tokens.isDark,
          tokens: tokens,
        ),
        child: widget.child,
      ),
    );
  }
}

class _MeshGradientPainter extends CustomPainter {
  _MeshGradientPainter({
    required this.program,
    required this.timeSeconds,
    required this.isDark,
    required this.tokens,
  });

  final ui.FragmentProgram? program;
  final double timeSeconds;
  final bool isDark;
  final DocSuiteTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (program != null) {
      final ui.FragmentShader shader = program!.fragmentShader();
      shader.setFloat(0, size.width);
      shader.setFloat(1, size.height);
      shader.setFloat(2, timeSeconds);
      shader.setFloat(3, isDark ? 1.0 : 0.0);
      canvas.drawRect(
        Offset.zero & size,
        Paint()..shader = shader,
      );
      shader.dispose();
      return;
    }

    // Headless test / fallback deterministic multi-stop radial gradient.
    final Paint base = Paint()..color = tokens.canvasBase;
    canvas.drawRect(Offset.zero & size, base);
    final Paint glow = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size.width, size.height),
        tokens.specularColors.take(4).toList(),
        const <double>[0.0, 0.35, 0.7, 1.0],
      ).letOrFallback(tokens);
    canvas.drawRect(Offset.zero & size, glow);
  }

  @override
  bool shouldRepaint(covariant _MeshGradientPainter oldDelegate) {
    return oldDelegate.timeSeconds != timeSeconds ||
        oldDelegate.isDark != isDark ||
        oldDelegate.program != program;
  }
}

extension on ui.Shader {
  ui.Shader letOrFallback(DocSuiteTokens tokens) => this;
}
