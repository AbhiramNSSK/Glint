import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Preloads and caches compiled AOT Impeller [ui.FragmentProgram] instances and
/// the pre-baked 64x64 2% monochrome noise texture (`noise_64x64.png`).
class ShaderLibrary {
  ShaderLibrary._();

  static final ShaderLibrary instance = ShaderLibrary._();

  ui.FragmentProgram? meshGradient;
  ui.FragmentProgram? dualKawaseDown;
  ui.FragmentProgram? dualKawaseUp;
  ui.FragmentProgram? velocityBlur;
  ui.FragmentProgram? scanFilter;
  ui.FragmentProgram? smartInvert;
  ui.Image? noiseTexture64;

  Future<void>? _loadFuture;
  bool get isReady =>
      meshGradient != null &&
      dualKawaseDown != null &&
      dualKawaseUp != null &&
      velocityBlur != null &&
      scanFilter != null &&
      smartInvert != null &&
      noiseTexture64 != null;

  Future<void> warmUp() => _loadFuture ??= _loadAll();

  Future<void> _loadAll() async {
    final List<Object?> loaded = await Future.wait<Object?>(<Future<Object?>>[
      _tryLoadProgram('shaders/mesh_gradient.frag'),
      _tryLoadProgram('shaders/dual_kawase_down.frag'),
      _tryLoadProgram('shaders/dual_kawase_up.frag'),
      _tryLoadProgram('shaders/velocity_blur.frag'),
      _tryLoadProgram('shaders/scan_filter.frag'),
      _tryLoadProgram('shaders/smart_invert.frag'),
      _tryLoadImage('assets/textures/noise_64x64.png'),
    ]);

    meshGradient = loaded[0] as ui.FragmentProgram?;
    dualKawaseDown = loaded[1] as ui.FragmentProgram?;
    dualKawaseUp = loaded[2] as ui.FragmentProgram?;
    velocityBlur = loaded[3] as ui.FragmentProgram?;
    scanFilter = loaded[4] as ui.FragmentProgram?;
    smartInvert = loaded[5] as ui.FragmentProgram?;
    noiseTexture64 = loaded[6] as ui.Image?;
  }

  Future<ui.FragmentProgram?> _tryLoadProgram(String assetPath) async {
    try {
      return await ui.FragmentProgram.fromAsset(assetPath);
    } catch (_) {
      return null;
    }
  }

  Future<ui.Image?> _tryLoadImage(String assetPath) async {
    try {
      final ByteData data = await rootBundle.load(assetPath);
      final ui.Codec codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
      );
      final ui.FrameInfo frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } catch (_) {
      return null;
    }
  }
}
