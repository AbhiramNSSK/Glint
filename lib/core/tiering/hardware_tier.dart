import 'package:flutter/foundation.dart';

/// Automatic hardware capability tier assigned by the 15ms first-launch
/// GPU/RAM benchmark. Visual layout stays identical across all tiers while
/// rendering parameters scale smoothly from 3GB entry devices to 16GB flagships.
enum HardwareTier {
  flagship,
  midRange,
  entryLevel,
}

/// Adaptive quality parameters per [HardwareTier] (Spec Section 5).
@immutable
class TierProfile {
  const TierProfile({
    required this.tier,
    required this.glassBlurScale,
    required this.useStaticGlassCache,
    required this.targetRefreshHz,
    required this.meshGradientFps,
    required this.useGradientAtlasLoop,
    required this.pdfRenderDpiScale,
    required this.zoomUpgradePdfDpiScale,
    required this.prefetchWindowRadius,
    required this.prefetchLowResProxy,
    required this.motionBlurTaps,
    required this.cppWorkerThreads,
    required this.physicalRamBytes,
    required this.gpuRenderer,
    required this.benchmarkDurationMicros,
  });

  final HardwareTier tier;
  final double glassBlurScale;
  final bool useStaticGlassCache;
  final int targetRefreshHz;
  final int meshGradientFps;
  final bool useGradientAtlasLoop;
  final double pdfRenderDpiScale;
  final double zoomUpgradePdfDpiScale;
  final int prefetchWindowRadius;
  final bool prefetchLowResProxy;
  final int motionBlurTaps;
  final int cppWorkerThreads;
  final int physicalRamBytes;
  final String gpuRenderer;
  final int benchmarkDurationMicros;

  /// Strict 15% physical device RAM ceiling for the 256x256px LRU tile cache.
  int get maxTileCacheBytes => (physicalRamBytes * 0.15).floor();

  static TierProfile forTier(
    HardwareTier tier, {
    required int physicalRamBytes,
    required String gpuRenderer,
    required int benchmarkDurationMicros,
  }) {
    return switch (tier) {
      HardwareTier.flagship => TierProfile(
          tier: tier,
          glassBlurScale: 0.35,
          useStaticGlassCache: false,
          targetRefreshHz: 120,
          meshGradientFps: 60,
          useGradientAtlasLoop: false,
          pdfRenderDpiScale: 2.75,
          zoomUpgradePdfDpiScale: 3.0,
          prefetchWindowRadius: 2,
          prefetchLowResProxy: false,
          motionBlurTaps: 5,
          cppWorkerThreads: 4,
          physicalRamBytes: physicalRamBytes,
          gpuRenderer: gpuRenderer,
          benchmarkDurationMicros: benchmarkDurationMicros,
        ),
      HardwareTier.midRange => TierProfile(
          tier: tier,
          glassBlurScale: 0.25,
          useStaticGlassCache: false,
          targetRefreshHz: 60,
          meshGradientFps: 30,
          useGradientAtlasLoop: false,
          pdfRenderDpiScale: 2.0,
          zoomUpgradePdfDpiScale: 2.5,
          prefetchWindowRadius: 1,
          prefetchLowResProxy: false,
          motionBlurTaps: 3,
          cppWorkerThreads: 3,
          physicalRamBytes: physicalRamBytes,
          gpuRenderer: gpuRenderer,
          benchmarkDurationMicros: benchmarkDurationMicros,
        ),
      HardwareTier.entryLevel => TierProfile(
          tier: tier,
          glassBlurScale: 0.20,
          useStaticGlassCache: true,
          targetRefreshHz: 60,
          meshGradientFps: 30,
          useGradientAtlasLoop: true,
          pdfRenderDpiScale: 1.5,
          zoomUpgradePdfDpiScale: 2.5,
          prefetchWindowRadius: 1,
          prefetchLowResProxy: true,
          motionBlurTaps: 2,
          cppWorkerThreads: 2,
          physicalRamBytes: physicalRamBytes,
          gpuRenderer: gpuRenderer,
          benchmarkDurationMicros: benchmarkDurationMicros,
        ),
    };
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'tier': tier.name,
        'physicalRamBytes': physicalRamBytes,
        'gpuRenderer': gpuRenderer,
        'benchmarkDurationMicros': benchmarkDurationMicros,
      };

  static HardwareTier tierFromName(String? name) {
    return HardwareTier.values.firstWhere(
      (HardwareTier t) => t.name == name,
      orElse: () => HardwareTier.midRange,
    );
  }
}
