import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Unified tactile haptic controller abstracting Android `VibrationEffect`
/// primitives and iOS `CHHapticEngine` (guarded by `supportsHaptics` for
/// Simulator safety) behind a single API (Spec Section 2.3).
class HapticController {
  HapticController({
    MethodChannel? channel,
    this.supportsHapticsOverride,
  }) : _channel = channel ?? const MethodChannel('com.adoberival.docsuite/haptics');

  static final HapticController instance = HapticController();

  final MethodChannel _channel;
  final bool? supportsHapticsOverride;
  bool? _cachedSupportsHaptics;
  int _lastScrubberMicros = 0;

  Future<bool> supportsHaptics() async {
    if (supportsHapticsOverride != null) return supportsHapticsOverride!;
    if (_cachedSupportsHaptics != null) return _cachedSupportsHaptics!;
    try {
      final bool? res = await _channel.invokeMethod<bool>('supportsHaptics');
      _cachedSupportsHaptics = res ?? !kIsWeb;
    } catch (_) {
      _cachedSupportsHaptics = false;
    }
    return _cachedSupportsHaptics!;
  }

  /// Crisp double-tap transient pulse when auto-edge detection locks onto corners.
  Future<void> cameraDocumentLock() async {
    if (!await supportsHaptics()) return;
    try {
      await _channel.invokeMethod<void>('cameraDocumentLock');
    } catch (_) {
      await HapticFeedback.mediumImpact();
    }
  }

  /// Subtle `selectionClick` micro-tick when dragging handles near 90° angles/edges.
  Future<void> cropHandleSnap() async {
    if (!await supportsHaptics()) return;
    try {
      await _channel.invokeMethod<void>('cropHandleSnap');
    } catch (_) {
      await HapticFeedback.selectionClick();
    }
  }

  /// Continuous velocity-scaled micro-ticks while scrubbing the page timeline.
  Future<void> thumbnailScrubberTick(double velocityPxPerSec) async {
    final int now = DateTime.now().microsecondsSinceEpoch;
    final int minIntervalMicros =
        velocityPxPerSec.abs() > 1400 ? 22000 : 45000;
    if (now - _lastScrubberMicros < minIntervalMicros) return;
    _lastScrubberMicros = now;

    if (!await supportsHaptics()) return;
    final double normalizedIntensity =
        (velocityPxPerSec.abs() / 2400.0).clamp(0.18, 0.90);
    try {
      await _channel.invokeMethod<void>('thumbnailScrubberTick', <String, dynamic>{
        'intensity': normalizedIntensity,
      });
    } catch (_) {
      await HapticFeedback.selectionClick();
    }
  }

  /// Heavy low-frequency impact thud (`HEAVY_IMPACT` with decay) simulating an
  /// ink stamp pressing onto paper on signature/stamp commit.
  Future<void> signatureStampCommit() async {
    if (!await supportsHaptics()) return;
    try {
      await _channel.invokeMethod<void>('signatureStampCommit');
    } catch (_) {
      await HapticFeedback.heavyImpact();
    }
  }
}
