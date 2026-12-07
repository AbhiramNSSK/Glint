import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/shader_library.dart';
import '../tiering/hardware_tier.dart';

/// Monitors scroll/gesture velocity on carousels, drawers, and page stacks.
/// Activates the 1D directional `velocity_blur.frag` shader ONLY when fling
/// speed exceeds `1800 px/s`, and unmounts immediately upon deceleration so
/// idle GPU cost is 0.0% (Spec Section 2.2).
class VelocityBlurLayer extends StatefulWidget {
  const VelocityBlurLayer({
    super.key,
    required this.tierProfile,
    required this.child,
    this.activationSpeedPxPerSec = 1800.0,
  });

  final TierProfile tierProfile;
  final Widget child;
  final double activationSpeedPxPerSec;

  @override
  State<VelocityBlurLayer> createState() => _VelocityBlurLayerState();
}

class _VelocityBlurLayerState extends State<VelocityBlurLayer>
    with SingleTickerProviderStateMixin {
  Ticker? _decayTicker;
  ui.FragmentShader? _blurShader;
  Offset _velocityPxPerSec = Offset.zero;
  int _lastEventMicros = 0;
  bool _shaderActive = false;

  double get _speed => _velocityPxPerSec.distance;

  @override
  void initState() {
    super.initState();
    ShaderLibrary.instance.warmUp();
  }

  @override
  void dispose() {
    _decayTicker?.dispose();
    _blurShader?.dispose();
    super.dispose();
  }

  void _onScrollUpdate(ScrollUpdateNotification notification) {
    final int now = DateTime.now().microsecondsSinceEpoch;
    final double delta = notification.scrollDelta ?? 0.0;
    if (_lastEventMicros == 0 || delta == 0.0) {
      _lastEventMicros = now;
      return;
    }

    final double dtSec = math.max((now - _lastEventMicros) / 1000000.0, 0.004);
    _lastEventMicros = now;
    final double instantPxPerSec = delta / dtSec;
    final Axis axis = notification.metrics.axis;
    final Offset nextVel = axis == Axis.vertical
        ? Offset(0.0, instantPxPerSec)
        : Offset(instantPxPerSec, 0.0);

    _updateVelocity(nextVel);
  }

  void _onScrollEnd(ScrollEndNotification notification) {
    _unmountImmediately();
  }

  void _updateVelocity(Offset vel) {
    _velocityPxPerSec = Offset.lerp(_velocityPxPerSec, vel, 0.5) ?? vel;
    final bool shouldActivate = _speed > widget.activationSpeedPxPerSec;
    if (shouldActivate) {
      _ensureDecayTicker();
      if (!_shaderActive) {
        setState(() => _shaderActive = true);
      } else {
        setState(() {});
      }
    } else if (_shaderActive) {
      _unmountImmediately();
    }
  }

  void _ensureDecayTicker() {
    _decayTicker ??= createTicker((_) {
      final int elapsedMicros =
          DateTime.now().microsecondsSinceEpoch - _lastEventMicros;
      if (elapsedMicros > 90000) {
        _unmountImmediately();
      }
    });
    if (!_decayTicker!.isActive) {
      _decayTicker!.start();
    }
  }

  void _unmountImmediately() {
    _decayTicker?.stop();
    _velocityPxPerSec = Offset.zero;
    if (_shaderActive) {
      _blurShader?.dispose();
      _blurShader = null;
      if (mounted) {
        setState(() => _shaderActive = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui.FragmentProgram? program = ShaderLibrary.instance.velocityBlur;

    Widget content = widget.child;
    if (_shaderActive && program != null && ui.ImageFilter.isShaderFilterSupported) {
      content = LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double w =
              constraints.hasBoundedWidth ? constraints.maxWidth : 360.0;
          final double h =
              constraints.hasBoundedHeight ? constraints.maxHeight : 640.0;
          _blurShader ??= program.fragmentShader();
          // Scale px/s to subtle 6..24px directional smear vector.
          final Offset blurVec = Offset(
            (_velocityPxPerSec.dx / 220.0).clamp(-22.0, 22.0),
            (_velocityPxPerSec.dy / 220.0).clamp(-22.0, 22.0),
          );
          _blurShader!
            ..setFloat(0, w)
            ..setFloat(1, h)
            ..setFloat(2, blurVec.dx)
            ..setFloat(3, blurVec.dy)
            ..setFloat(4, widget.tierProfile.motionBlurTaps.toDouble());

          return ImageFiltered(
            imageFilter: ui.ImageFilter.shader(
              _blurShader!,
              filterQuality: FilterQuality.low,
            ),
            child: widget.child,
          );
        },
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification n) {
        if (n is ScrollUpdateNotification) {
          _onScrollUpdate(n);
        } else if (n is ScrollEndNotification) {
          _onScrollEnd(n);
        }
        return false;
      },
      child: content,
    );
  }
}
