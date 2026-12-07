import 'dart:typed_data';
import 'dart:ui';

import 'package:docsuite/app.dart';
import 'package:docsuite/core/haptics/haptic_controller.dart';
import 'package:docsuite/core/security/vault_key_manager.dart';
import 'package:docsuite/core/theme/gyroscope_spec_rim.dart';
import 'package:docsuite/core/tiering/hardware_tier.dart';
import 'package:docsuite/core/tiering/hardware_tier_engine.dart';
import 'package:docsuite/features/scanner/data/scanner_pipeline.dart';
import 'package:docsuite/features/scanner/domain/scanner_models.dart';
import 'package:docsuite/features/scanner/presentation/eight_point_crop_overlay.dart';
import 'package:docsuite/features/scanner/presentation/gpu_scan_filter_preview.dart';
import 'package:docsuite/features/scanner/presentation/scanner_screen.dart';
import 'package:docsuite/native_bridge/native_bridge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Stage 2 — Zero-Copy Native Arena & Cooperative Cancellation', () {
    test('allocates aligned arena, exposes zero-copy Uint8List, and guards double-dispose', () {
      final ZeroCopyArenaBuffer arena =
          DocSuiteNativeBridge.instance.allocateArena(4096, alignment: 64);
      expect(arena.isDisposed, isFalse);
      expect(arena.nativeAddress, isNonZero);

      final Uint8List view = arena.asTypedList();
      expect(view.length, 4096);
      view[0] = 0xAB;
      view[4095] = 0xCD;
      expect(arena.asTypedList()[0], 0xAB);
      expect(arena.asTypedList()[4095], 0xCD);

      arena.dispose();
      expect(arena.isDisposed, isTrue);
      arena.dispose();
      expect(() => arena.asTypedList(), throwsStateError);
    });

    test('cooperative NativeCancelToken aborts in-flight strip export immediately', () {
      final ScannerPipeline pipeline = ScannerPipeline();
      final ZeroCopyArenaBuffer img =
          DocSuiteNativeBridge.instance.allocateArena(128 * 128 * 4);
      final NativeCancelToken token =
          DocSuiteNativeBridge.instance.createCancelToken();
      try {
        token.cancel();
        expect(token.isCancelled, isTrue);

        final ChunkedStripExportResult res = pipeline.processHighResInStrips(
          imageRgbaArena: img,
          width: 128,
          height: 128,
          config: const ScanFilterConfig(mode: ScanFilterMode.magicColor),
          stripHeight: 32,
          cancelToken: token,
        );
        expect(res.cancelled, isTrue);
        expect(res.stripCount, 0);
      } finally {
        token.dispose();
        img.dispose();
      }
    });
  });

  group('Stage 2 — Module 1: 720p Edge Detection, 8-Point Warp, Deskew, Book & ID Duplex', () {
    final ScannerPipeline pipeline = ScannerPipeline();

    test('detects document quad on synthetic 720p Simulator frame accurately', () {
      final ZeroCopyArenaBuffer luma =
          pipeline.generateSimulatorDocumentLuma(width: 1280, height: 720);
      try {
        final DocumentQuad quad = pipeline.detectQuadFromLumaArena(
          luma,
          width: 1280,
          height: 720,
        );
        expect(quad.isAutoDetected, isTrue);
        expect(quad.confidence, greaterThan(0.4));
        expect(quad.topLeft.dx, closeTo(0.15, 0.05));
        expect(quad.bottomRight.dx, closeTo(0.85, 0.05));
        expect(quad.eightPointHandles.length, 8);
        expect(quad.isNearRightAngle(), isTrue);
      } finally {
        luma.dispose();
      }
    });

    test('8-point handle drag updates corner & midpoint geometry cleanly', () {
      const DocumentQuad initial = DocumentQuad.defaultInset;
      final DocumentQuad cornerMoved =
          initial.updateHandle(0, const Offset(0.12, 0.14));
      expect(cornerMoved.topLeft, const Offset(0.12, 0.14));

      final DocumentQuad topEdgeMoved =
          initial.updateHandle(1, const Offset(0.50, 0.20));
      expect(topEdgeMoved.topLeft.dy, closeTo(0.20, 0.001));
      expect(topEdgeMoved.topRight.dy, closeTo(0.20, 0.001));
    });

    test('executes perspective warp, deskew estimation, book flatten & ID duplex composite', () {
      const int w = 64;
      const int h = 64;
      final ZeroCopyArenaBuffer src =
          DocSuiteNativeBridge.instance.allocateArena(w * h * 4);
      final ZeroCopyArenaBuffer dst =
          DocSuiteNativeBridge.instance.allocateArena(w * h * 4);
      final ZeroCopyArenaBuffer duplexCanvas =
          DocSuiteNativeBridge.instance.allocateArena(128 * 160 * 4);
      final ZeroCopyArenaBuffer luma =
          pipeline.generateSimulatorDocumentLuma(width: 320, height: 180);

      try {
        src.asTypedList().fillRange(0, w * h * 4, 200);
        expect(
          pipeline.perspectiveWarpRgba(
            srcRgba: src,
            srcWidth: w,
            srcHeight: h,
            quad: DocumentQuad.defaultInset,
            dstRgba: dst,
            dstWidth: w,
            dstHeight: h,
          ),
          isTrue,
        );
        expect(dst.asTypedList()[0], 200);

        final double skew =
            pipeline.estimateDeskewAngle(luma, width: 320, height: 180);
        expect(skew.abs(), lessThanOrEqualTo(15.0));

        expect(
          pipeline.flattenBookPageRgba(
            srcRgba: src,
            dstRgba: dst,
            width: w,
            height: h,
            curvatureStrength: 0.20,
          ),
          isTrue,
        );

        expect(
          pipeline.compositeIdDuplexRgba(
            frontRgba: src,
            frontWidth: w,
            frontHeight: h,
            backRgba: dst,
            backWidth: w,
            backHeight: h,
            canvasRgba: duplexCanvas,
            canvasWidth: 128,
            canvasHeight: 160,
          ),
          isTrue,
        );
        expect(duplexCanvas.asTypedList()[0], 255);
      } finally {
        src.dispose();
        dst.dispose();
        duplexCanvas.dispose();
        luma.dispose();
      }
    });

    test('parses URL, Wi-Fi, UPI payment, and ISBN-13 QR/barcode payloads', () {
      final DetectedBarcode url =
          DetectedBarcode.parse('https://example.com/doc/42');
      expect(url.type, QrPayloadType.url);

      final DetectedBarcode wifi =
          DetectedBarcode.parse('WIFI:T:nopass;S:StudioGuest;;');
      expect(wifi.type, QrPayloadType.wifi);
      expect(wifi.metadata['ssid'], 'StudioGuest');

      final DetectedBarcode upi = DetectedBarcode.parse(
        'upi://pay?pa=demo&pn=DocSuite&am=250.00&cu=INR',
      );
      expect(upi.type, QrPayloadType.upi);
      expect(upi.metadata['payeeVpa'], 'demo');
      expect(upi.metadata['amount'], '250.00');

      final DetectedBarcode isbn = DetectedBarcode.parse('9780000000001');
      expect(isbn.type, QrPayloadType.isbn);
      expect(isbn.metadata['isbn'], '9780000000001');
    });
  });

  group('Stage 2 — Module 2: Chunked Strip Filters & ScannerScreen UI', () {
    test('processes all 8 ScanFilterMode presets in bounded horizontal strips', () {
      final ScannerPipeline pipeline = ScannerPipeline();
      const int w = 128;
      const int h = 200;
      const int stripH = 64;

      for (final ScanFilterMode mode in ScanFilterMode.values) {
        final ZeroCopyArenaBuffer img =
            DocSuiteNativeBridge.instance.allocateArena(w * h * 4);
        try {
          final Uint8List buf = img.asTypedList();
          for (int i = 0; i < w * h; i++) {
            final int p = i * 4;
            buf[p] = (i % 2 == 0) ? 235 : 40;
            buf[p + 1] = (i % 2 == 0) ? 230 : 45;
            buf[p + 2] = (i % 2 == 0) ? 225 : 50;
            buf[p + 3] = 255;
          }

          final ChunkedStripExportResult res = pipeline.processHighResInStrips(
            imageRgbaArena: img,
            width: w,
            height: h,
            config: ScanFilterConfig(
              mode: mode,
              brightness: 0.05,
              contrast: 1.1,
              saturation: 1.0,
            ),
            stripHeight: stripH,
          );

          expect(res.cancelled, isFalse);
          expect(res.stripCount, 4);
          expect(res.peakStripBytes, w * stripH * 4);
        } finally {
          img.dispose();
        }
      }
    });

    testWidgets('renders ScannerScreen with GlassSurface, 8-Point Crop & Simulator Inject', (
      WidgetTester tester,
    ) async {
      final HardwareTierEngine engine = HardwareTierEngine(
        customProbe: () async => const DeviceHardwareInfo(
          physicalRamBytes: 8 * 1024 * 1024 * 1024,
          gpuRenderer: 'Adreno 740',
          refreshRateHz: 120.0,
          nativeProbeMicros: 350,
        ),
      );
      await engine.run15msBenchmark();
      final DocSuiteScope scope = DocSuiteScope(
        tierEngine: engine,
        tiltController: TiltVectorController(),
        haptics: HapticController(supportsHapticsOverride: false),
        keyManager: VaultKeyManager(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ScannerScreen(scope: scope)),
        ),
      );
      await tester.pump();

      expect(find.byType(GpuScanFilterPreview), findsOneWidget);
      expect(find.byType(EightPointCropOverlay), findsOneWidget);
      expect(find.text('Magic Color'), findsOneWidget);

      await tester.tap(find.byTooltip('Simulator Photo Inject'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Document Locked'), findsOneWidget);

      await tester.tap(find.text('Capture'));
      await tester.pumpAndSettle();
      expect(find.text('Capture (1)'), findsOneWidget);
    });
  });
}
