import 'dart:ffi' as ffi;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:ffi/ffi.dart' as pkg_ffi;

import '../../../native_bridge/native_bridge.dart';
import '../domain/scanner_models.dart';

/// Result of chunked high-MP strip processing.
class ChunkedStripExportResult {
  const ChunkedStripExportResult({
    required this.width,
    required this.height,
    required this.stripCount,
    required this.peakStripBytes,
    required this.cancelled,
    required this.elapsedMicros,
  });

  final int width;
  final int height;
  final int stripCount;
  final int peakStripBytes;
  final bool cancelled;
  final int elapsedMicros;
}

/// Core Module 1 & Module 2 scanner pipeline:
/// - Live 720p auto-edge detection (<4ms target) via C++ OpenCV FFI
/// - 8-point homography perspective warp & Hough-line deskew to 0.0°
/// - Curved book-page flattening & 1:1 ID card duplex compositing
/// - Chunked high-MP strip filtering so two full-res bitmaps never coexist in RAM
/// - ZXing-cpp QR / barcode decoding
/// - Simulator-compatible Photo Library / synthetic page injection fallback
class ScannerPipeline {
  ScannerPipeline({
    DocSuiteNativeBridge? bridge,
  }) : _bridge = bridge ?? DocSuiteNativeBridge.instance;

  final DocSuiteNativeBridge _bridge;

  /// Runs live 720p document edge detection on a zero-copy luma arena buffer.
  DocumentQuad detectQuadFromLumaArena(
    ZeroCopyArenaBuffer lumaArena, {
    required int width,
    required int height,
    NativeCancelToken? cancelToken,
  }) {
    final Stopwatch sw = Stopwatch()..start();
    if (cancelToken?.isCancelled ?? false) {
      return DocumentQuad.defaultInset;
    }

    final ScannerFfiBindings? b = _bridge.bindings;
    if (b != null) {
      final NativeQuadResult res = b.detectDocumentQuad(
        lumaArena.pointer,
        width,
        height,
        cancelToken?.nativeHandle ?? ffi.nullptr,
      );
      sw.stop();
      return DocumentQuad(
        topLeft: Offset(res.topLeft.x, res.topLeft.y),
        topRight: Offset(res.topRight.x, res.topRight.y),
        bottomRight: Offset(res.bottomRight.x, res.bottomRight.y),
        bottomLeft: Offset(res.bottomLeft.x, res.bottomLeft.y),
        confidence: res.confidence,
        detectionMicros: res.elapsedMicros > 0
            ? res.elapsedMicros
            : sw.elapsedMicroseconds,
        isAutoDetected: res.detected != 0,
      );
    }

    // Pure-Dart deterministic Sobel gradient fallback for headless tests
    final Uint8List luma = lumaArena.asTypedList();
    int minX = width;
    int maxX = 0;
    int minY = height;
    int maxY = 0;
    int edgeHits = 0;
    final int step = math.max(1, width ~/ 160);

    for (int y = step; y < height - step; y += step) {
      if (cancelToken?.isCancelled ?? false) {
        return DocumentQuad.defaultInset;
      }
      final int row = y * width;
      final int prev = (y - step) * width;
      final int next = (y + step) * width;
      for (int x = step; x < width - step; x += step) {
        final int gx = (luma[row + x + step] - luma[row + x - step]).abs();
        final int gy = (luma[next + x] - luma[prev + x]).abs();
        if (gx + gy > 64) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
          edgeHits++;
        }
      }
    }

    sw.stop();
    if (edgeHits > 12 && maxX > minX && maxY > minY) {
      final double invW = 1.0 / width;
      final double invH = 1.0 / height;
      final double areaRatio =
          ((maxX - minX) * (maxY - minY)) / (width * height);
      return DocumentQuad(
        topLeft: Offset(minX * invW, minY * invH),
        topRight: Offset(maxX * invW, minY * invH),
        bottomRight: Offset(maxX * invW, maxY * invH),
        bottomLeft: Offset(minX * invW, maxY * invH),
        confidence: areaRatio.clamp(0.25, 1.0),
        detectionMicros: sw.elapsedMicroseconds,
        isAutoDetected: areaRatio > 0.10,
      );
    }

    return DocumentQuad.defaultInset.copyWith(
      detectionMicros: sw.elapsedMicroseconds,
      isAutoDetected: false,
    );
  }

  /// Warps [srcRgba] from arbitrary [quad] corners into pre-allocated [dstRgba].
  bool perspectiveWarpRgba({
    required ZeroCopyArenaBuffer srcRgba,
    required int srcWidth,
    required int srcHeight,
    required DocumentQuad quad,
    required ZeroCopyArenaBuffer dstRgba,
    required int dstWidth,
    required int dstHeight,
    NativeCancelToken? cancelToken,
  }) {
    if (cancelToken?.isCancelled ?? false) return false;

    final ScannerFfiBindings? b = _bridge.bindings;
    if (b != null) {
      final ffi.Pointer<NativePoint2F> cornersPtr =
          pkg_ffi.calloc<NativePoint2F>(4);
      try {
        cornersPtr[0]
          ..x = quad.topLeft.dx
          ..y = quad.topLeft.dy;
        cornersPtr[1]
          ..x = quad.topRight.dx
          ..y = quad.topRight.dy;
        cornersPtr[2]
          ..x = quad.bottomRight.dx
          ..y = quad.bottomRight.dy;
        cornersPtr[3]
          ..x = quad.bottomLeft.dx
          ..y = quad.bottomLeft.dy;

        final int rc = b.perspectiveWarpRgba(
          srcRgba.pointer,
          srcWidth,
          srcHeight,
          cornersPtr,
          dstRgba.pointer,
          dstWidth,
          dstHeight,
          cancelToken?.nativeHandle ?? ffi.nullptr,
        );
        return rc == 0;
      } finally {
        pkg_ffi.calloc.free(cornersPtr);
      }
    }

    // Bilinear quad-to-rect fallback for headless Dart tests
    final Uint8List src = srcRgba.asTypedList();
    final Uint8List dst = dstRgba.asTypedList();
    for (int y = 0; y < dstHeight; y++) {
      if ((y & 31) == 0 && (cancelToken?.isCancelled ?? false)) return false;
      final double v = dstHeight > 1 ? y / (dstHeight - 1) : 0.0;
      for (int x = 0; x < dstWidth; x++) {
        final double u = dstWidth > 1 ? x / (dstWidth - 1) : 0.0;
        final double topX =
            quad.topLeft.dx + (quad.topRight.dx - quad.topLeft.dx) * u;
        final double topY =
            quad.topLeft.dy + (quad.topRight.dy - quad.topLeft.dy) * u;
        final double botX =
            quad.bottomLeft.dx + (quad.bottomRight.dx - quad.bottomLeft.dx) * u;
        final double botY =
            quad.bottomLeft.dy + (quad.bottomRight.dy - quad.bottomLeft.dy) * u;
        final double nx = topX + (botX - topX) * v;
        final double ny = topY + (botY - topY) * v;

        final int sx = (nx * (srcWidth - 1)).round().clamp(0, srcWidth - 1);
        final int sy = (ny * (srcHeight - 1)).round().clamp(0, srcHeight - 1);
        final int sIdx = (sy * srcWidth + sx) * 4;
        final int dIdx = (y * dstWidth + x) * 4;
        dst[dIdx] = src[sIdx];
        dst[dIdx + 1] = src[sIdx + 1];
        dst[dIdx + 2] = src[sIdx + 2];
        dst[dIdx + 3] = src[sIdx + 3];
      }
    }
    return true;
  }

  /// Estimates skew angle in degrees (`[-15°, +15°]`) for auto-straighten to `0.0°`.
  double estimateDeskewAngle(
    ZeroCopyArenaBuffer lumaArena, {
    required int width,
    required int height,
  }) {
    final ScannerFfiBindings? b = _bridge.bindings;
    if (b != null) {
      return b.estimateDeskewAngle(lumaArena.pointer, width, height);
    }

    final Uint8List luma = lumaArena.asTypedList();
    double weightedAngle = 0.0;
    double totalWeight = 0.0;
    final int step = math.max(1, width ~/ 128);
    for (int y = step; y < height - step; y += step) {
      for (int x = step; x < width - step; x += step) {
        final double gx =
            (luma[y * width + x + step] - luma[y * width + x - step])
                .toDouble();
        final double gy =
            (luma[(y + step) * width + x] - luma[(y - step) * width + x])
                .toDouble();
        final double mag = math.sqrt(gx * gx + gy * gy);
        if (mag > 40.0) {
          double deg = math.atan2(-gx, gy) * (180.0 / math.pi);
          while (deg > 90.0) {
            deg -= 180.0;
          }
          while (deg < -90.0) {
            deg += 180.0;
          }
          if (deg.abs() <= 15.0) {
            weightedAngle += deg * mag;
            totalWeight += mag;
          }
        }
      }
    }
    return totalWeight > 0.0 ? weightedAngle / totalWeight : 0.0;
  }

  /// Flattens curved book-page distortion into [dstRgba].
  bool flattenBookPageRgba({
    required ZeroCopyArenaBuffer srcRgba,
    required ZeroCopyArenaBuffer dstRgba,
    required int width,
    required int height,
    double curvatureStrength = 0.18,
    NativeCancelToken? cancelToken,
  }) {
    if (cancelToken?.isCancelled ?? false) return false;

    final ScannerFfiBindings? b = _bridge.bindings;
    if (b != null) {
      return b.flattenBookPageRgba(
            srcRgba.pointer,
            width,
            height,
            curvatureStrength,
            dstRgba.pointer,
            cancelToken?.nativeHandle ?? ffi.nullptr,
          ) ==
          0;
    }

    final Uint8List src = srcRgba.asTypedList();
    final Uint8List dst = dstRgba.asTypedList();
    final double k = curvatureStrength.clamp(0.0, 0.35);
    final double halfW = width * 0.5;
    for (int y = 0; y < height; y++) {
      if ((y & 31) == 0 && (cancelToken?.isCancelled ?? false)) return false;
      final double ny = height > 1 ? y / (height - 1) : 0.0;
      for (int x = 0; x < width; x++) {
        final double dx = (x - halfW) / math.max(1.0, halfW);
        final double spine = 1.0 - dx * dx;
        final double sy =
            (ny - k * 0.25 * spine * math.sin(ny * math.pi)) * (height - 1);
        final int iy = sy.round().clamp(0, height - 1);
        final int sIdx = (iy * width + x) * 4;
        final int dIdx = (y * width + x) * 4;
        dst[dIdx] = src[sIdx];
        dst[dIdx + 1] = src[sIdx + 1];
        dst[dIdx + 2] = src[sIdx + 2];
        dst[dIdx + 3] = src[sIdx + 3];
      }
    }
    return true;
  }

  /// Composites front & back ID card/passport captures at 1:1 scale onto [canvasRgba].
  bool compositeIdDuplexRgba({
    required ZeroCopyArenaBuffer frontRgba,
    required int frontWidth,
    required int frontHeight,
    required ZeroCopyArenaBuffer backRgba,
    required int backWidth,
    required int backHeight,
    required ZeroCopyArenaBuffer canvasRgba,
    required int canvasWidth,
    required int canvasHeight,
  }) {
    final ScannerFfiBindings? b = _bridge.bindings;
    if (b != null) {
      return b.compositeIdDuplexRgba(
            frontRgba.pointer,
            frontWidth,
            frontHeight,
            backRgba.pointer,
            backWidth,
            backHeight,
            canvasRgba.pointer,
            canvasWidth,
            canvasHeight,
          ) ==
          0;
    }

    final Uint8List canvas = canvasRgba.asTypedList();
    canvas.fillRange(0, canvas.length, 255);

    void blitCentered(
      Uint8List src,
      int sw,
      int sh,
      int slotY,
      int slotH,
    ) {
      final int marginX = canvasWidth ~/ 10;
      final int targetW = math.min(sw, canvasWidth - 2 * marginX);
      final int targetH = math.min(sh, slotH - 16);
      final int ox = (canvasWidth - targetW) ~/ 2;
      final int oy = slotY + (slotH - targetH) ~/ 2;
      for (int y = 0; y < targetH; y++) {
        final int sy = (y * sh) ~/ math.max(1, targetH);
        for (int x = 0; x < targetW; x++) {
          final int sx = (x * sw) ~/ math.max(1, targetW);
          final int sIdx = (sy * sw + sx) * 4;
          final int dIdx = ((oy + y) * canvasWidth + (ox + x)) * 4;
          canvas[dIdx] = src[sIdx];
          canvas[dIdx + 1] = src[sIdx + 1];
          canvas[dIdx + 2] = src[sIdx + 2];
          canvas[dIdx + 3] = src[sIdx + 3];
        }
      }
    }

    final int halfH = canvasHeight ~/ 2;
    blitCentered(frontRgba.asTypedList(), frontWidth, frontHeight, 0, halfH);
    blitCentered(
      backRgba.asTypedList(),
      backWidth,
      backHeight,
      halfH,
      canvasHeight - halfH,
    );
    return true;
  }

  /// Processes a high-resolution (12MP–50MP) RGBA image in-place using tiled
  /// horizontal strips so two uncompressed full-res bitmaps NEVER coexist in RAM.
  ChunkedStripExportResult processHighResInStrips({
    required ZeroCopyArenaBuffer imageRgbaArena,
    required int width,
    required int height,
    required ScanFilterConfig config,
    int stripHeight = 256,
    NativeCancelToken? cancelToken,
  }) {
    final Stopwatch sw = Stopwatch()..start();
    final int clampedStripH = stripHeight.clamp(16, height);
    final int rowBytes = width * 4;
    final int stripBufferBytes = clampedStripH * rowBytes;

    // Single reusable working strip arena (bounded peak RAM)
    final ZeroCopyArenaBuffer stripScratch =
        _bridge.allocateArena(stripBufferBytes);
    final ScannerFfiBindings? b = _bridge.bindings;
    int stripCount = 0;

    try {
      final Uint8List fullView = imageRgbaArena.asTypedList();
      final Uint8List scratchView = stripScratch.asTypedList();

      for (int y = 0; y < height; y += clampedStripH) {
        if (cancelToken?.isCancelled ?? false) {
          sw.stop();
          return ChunkedStripExportResult(
            width: width,
            height: height,
            stripCount: stripCount,
            peakStripBytes: stripBufferBytes,
            cancelled: true,
            elapsedMicros: sw.elapsedMicroseconds,
          );
        }

        final int currentH = math.min(clampedStripH, height - y);
        final int offsetBytes = y * rowBytes;
        final int currentBytes = currentH * rowBytes;

        if (b != null) {
          final ffi.Pointer<NativeFilterParams> paramsPtr =
              pkg_ffi.calloc<NativeFilterParams>();
          try {
            paramsPtr.ref
              ..mode = config.mode.shaderModeIndex
              ..brightness = config.brightness
              ..contrast = config.contrast
              ..saturation = config.saturation;

            final ffi.Pointer<ffi.Uint8> srcStripPtr =
                ffi.Pointer<ffi.Uint8>.fromAddress(
              imageRgbaArena.nativeAddress + offsetBytes,
            );
            final int rc = b.applyScanFilterStripRgba(
              srcStripPtr,
              stripScratch.pointer,
              width,
              currentH,
              paramsPtr.ref,
              cancelToken?.nativeHandle ?? ffi.nullptr,
            );
            if (rc == -2) {
              sw.stop();
              return ChunkedStripExportResult(
                width: width,
                height: height,
                stripCount: stripCount,
                peakStripBytes: stripBufferBytes,
                cancelled: true,
                elapsedMicros: sw.elapsedMicroseconds,
              );
            }
          } finally {
            pkg_ffi.calloc.free(paramsPtr);
          }
          fullView.setRange(
            offsetBytes,
            offsetBytes + currentBytes,
            scratchView,
          );
        } else {
          _applyScanFilterStripDart(
            src: fullView,
            srcOffset: offsetBytes,
            dst: scratchView,
            width: width,
            stripHeight: currentH,
            config: config,
          );
          fullView.setRange(
            offsetBytes,
            offsetBytes + currentBytes,
            scratchView,
          );
        }
        stripCount++;
      }
    } finally {
      stripScratch.dispose();
    }

    sw.stop();
    return ChunkedStripExportResult(
      width: width,
      height: height,
      stripCount: stripCount,
      peakStripBytes: stripBufferBytes,
      cancelled: false,
      elapsedMicros: sw.elapsedMicroseconds,
    );
  }

  /// Decodes QR/Barcode from luma arena via ZXing-cpp (or ISP metadata override).
  DetectedBarcode? scanBarcodeFromLuma(
    ZeroCopyArenaBuffer lumaArena, {
    required int width,
    required int height,
    String? ispMetadataPayload,
  }) {
    if (ispMetadataPayload != null && ispMetadataPayload.trim().isNotEmpty) {
      return DetectedBarcode.parse(ispMetadataPayload);
    }

    final ScannerFfiBindings? b = _bridge.bindings;
    if (b == null) return null;

    final NativeBarcodeResult res =
        b.scanBarcodeLuma(lumaArena.pointer, width, height);
    if (res.found == 0 || res.textLength <= 0) return null;

    final List<int> bytes = <int>[];
    for (int i = 0; i < res.textLength && i < 1024; i++) {
      bytes.add(res.text[i]);
    }
    final String raw = String.fromCharCodes(bytes);
    final String format = switch (res.formatCode) {
      1 => 'QR_CODE',
      2 => 'EAN_13',
      3 => 'CODE_128',
      4 => 'PDF_417',
      _ => 'UNKNOWN',
    };
    return DetectedBarcode.parse(raw, format: format);
  }

  /// Generates a synthetic 720p document test frame in a zero-copy arena for
  /// iOS Simulator testing (where no physical `AVCaptureSession` exists) and CI.
  ZeroCopyArenaBuffer generateSimulatorDocumentLuma({
    int width = 1280,
    int height = 720,
  }) {
    final ZeroCopyArenaBuffer arena = _bridge.allocateArena(width * height);
    final Uint8List buf = arena.asTypedList();
    // Dark desk background (luma = 32), crisp white paper sheet inset [15%..85%]
    buf.fillRange(0, buf.length, 32);
    final int left = (width * 0.15).round();
    final int right = (width * 0.85).round();
    final int top = (height * 0.12).round();
    final int bottom = (height * 0.88).round();
    for (int y = top; y < bottom; y++) {
      final int row = y * width;
      for (int x = left; x < right; x++) {
        // Horizontal text-like dark lines on bright paper
        final bool isRuleLine =
            (y - top) % 48 >= 12 && (y - top) % 48 <= 16 && x > left + 40 && x < right - 40;
        buf[row + x] = isRuleLine ? 55 : 236;
      }
    }
    return arena;
  }

  void _applyScanFilterStripDart({
    required Uint8List src,
    required int srcOffset,
    required Uint8List dst,
    required int width,
    required int stripHeight,
    required ScanFilterConfig config,
  }) {
    final int totalPx = width * stripHeight;
    double sumLuma = 0.0;
    for (int i = 0; i < totalPx; i++) {
      final int idx = srcOffset + i * 4;
      sumLuma += 0.299 * src[idx] + 0.587 * src[idx + 1] + 0.114 * src[idx + 2];
    }
    final double stripMean = sumLuma / math.max(1, totalPx);
    final double bgEst = math.max(46.0, stripMean);
    final int mode = config.mode.shaderModeIndex;

    for (int y = 0; y < stripHeight; y++) {
      for (int x = 0; x < width; x++) {
        final int rel = (y * width + x) * 4;
        final int sIdx = srcOffset + rel;
        double r = src[sIdx] / 255.0;
        double g = src[sIdx + 1] / 255.0;
        double b = src[sIdx + 2] / 255.0;
        final int a = src[sIdx + 3];

        switch (mode) {
          case 1: // Magic Color
            final double scale = 255.0 / math.max(64.0, bgEst);
            r = ((r * scale - 0.5) * 1.45 + 0.55).clamp(0.0, 1.0);
            g = ((g * scale - 0.5) * 1.45 + 0.55).clamp(0.0, 1.0);
            b = ((b * scale - 0.5) * 1.45 + 0.55).clamp(0.0, 1.0);
          case 2: // B&W High-Contrast
            final double lum = 0.299 * r + 0.587 * g + 0.114 * b;
            final double thresh = (stripMean / 255.0) - 0.04;
            final double bw = lum >= thresh ? 1.0 : 0.0;
            r = g = b = bw;
          case 3: // Grayscale
            final double lum =
                ((0.299 * r + 0.587 * g + 0.114 * b - 0.5) * 1.18 + 0.52)
                    .clamp(0.0, 1.0);
            r = g = b = lum;
          case 4: // Soft Tone
            final double lum = 0.299 * r + 0.587 * g + 0.114 * b;
            r = (lum + (r - lum) * 0.72) * 1.02;
            g = (lum + (g - lum) * 0.72) * 1.00;
            b = (lum + (b - lum) * 0.72) * 0.96;
          case 5: // Illumination / Shadow & Finger Removal
            final double invBg = 240.0 / math.max(46.0, bgEst);
            r = (r * invBg).clamp(0.0, 1.0);
            g = (g * invBg).clamp(0.0, 1.0);
            b = (b * invBg).clamp(0.0, 1.0);
          case 6: // Sharpen
            final int xm = math.max(0, x - 1);
            final int xp = math.min(width - 1, x + 1);
            final int ym = math.max(0, y - 1);
            final int yp = math.min(stripHeight - 1, y + 1);
            final int n = srcOffset + (ym * width + x) * 4;
            final int s = srcOffset + (yp * width + x) * 4;
            final int w = srcOffset + (y * width + xm) * 4;
            final int e = srcOffset + (y * width + xp) * 4;
            r = r * 2.2 - ((src[n] + src[s] + src[w] + src[e]) / 255.0) * 0.3;
            g = g * 2.2 -
                ((src[n + 1] + src[s + 1] + src[w + 1] + src[e + 1]) / 255.0) *
                    0.3;
            b = b * 2.2 -
                ((src[n + 2] + src[s + 2] + src[w + 2] + src[e + 2]) / 255.0) *
                    0.3;
          case 7: // Despeckle
            final int xm = math.max(0, x - 1);
            final int xp = math.min(width - 1, x + 1);
            final int ym = math.max(0, y - 1);
            final int yp = math.min(stripHeight - 1, y + 1);
            final int n = srcOffset + (ym * width + x) * 4;
            final int s = srcOffset + (yp * width + x) * 4;
            final int w = srcOffset + (y * width + xm) * 4;
            final int e = srcOffset + (y * width + xp) * 4;
            final double ar = (src[n] + src[s] + src[w] + src[e]) / (4.0 * 255.0);
            final double ag =
                (src[n + 1] + src[s + 1] + src[w + 1] + src[e + 1]) /
                    (4.0 * 255.0);
            final double ab =
                (src[n + 2] + src[s + 2] + src[w + 2] + src[e + 2]) /
                    (4.0 * 255.0);
            final double diff = math.sqrt(
              (r - ar) * (r - ar) + (g - ag) * (g - ag) + (b - ab) * (b - ab),
            );
            if (diff > 0.14) {
              r = ar;
              g = ag;
              b = ab;
            }
          default:
            break;
        }

        r = (r - 0.5) * config.contrast + 0.5 + config.brightness;
        g = (g - 0.5) * config.contrast + 0.5 + config.brightness;
        b = (b - 0.5) * config.contrast + 0.5 + config.brightness;
        final double lum = 0.299 * r + 0.587 * g + 0.114 * b;
        r = lum + (r - lum) * config.saturation;
        g = lum + (g - lum) * config.saturation;
        b = lum + (b - lum) * config.saturation;

        dst[rel] = (r * 255.0).round().clamp(0, 255);
        dst[rel + 1] = (g * 255.0).round().clamp(0, 255);
        dst[rel + 2] = (b * 255.0).round().clamp(0, 255);
        dst[rel + 3] = a;
      }
    }
  }
}
