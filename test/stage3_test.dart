import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:docsuite/app.dart';
import 'package:docsuite/core/haptics/haptic_controller.dart';
import 'package:docsuite/core/security/vault_key_manager.dart';
import 'package:docsuite/core/theme/gyroscope_spec_rim.dart';
import 'package:docsuite/core/tiering/hardware_tier.dart';
import 'package:docsuite/core/tiering/hardware_tier_engine.dart';
import 'package:docsuite/features/annotations/data/xfdf_serializer.dart';
import 'package:docsuite/features/annotations/domain/annotation_models.dart';
import 'package:docsuite/features/signatures/data/crypto_signing_service.dart';
import 'package:docsuite/features/signatures/domain/signature_models.dart';
import 'package:docsuite/features/viewer/data/tile_pyramid_cache.dart';
import 'package:docsuite/features/viewer/domain/viewer_models.dart';
import 'package:docsuite/features/viewer/presentation/document_viewer_screen.dart';
import 'package:docsuite/features/viewer/presentation/smart_invert_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Stage 3 — Module 3: 256px LRU Tile Pyramid, Liquid Mode & Document Diff', () {
    test('enforces [currentPage ± 1] window and immediate dispose() across 1,000-page PDF', () {
      const int tileBytes = 256 * 256 * 4; // 256 KB per tile
      // Strict cap: allow at most 4 tiles (~1 MB)
      final TilePyramidCache cache = TilePyramidCache(
        maxBytes: tileBytes * 4,
        tileSize: 256,
        pageWindowRadius: 1,
      );

      final CachedTile? p0 = cache.getOrRenderTile(
        key: const TileKey(pageIndex: 0, tileX: 0, tileY: 0, zoomBucket: 20),
      );
      expect(p0, isNotNull);
      expect(p0!.isDisposed, isFalse);

      // Jump to page 500 of a 1,000-page PDF -> page 0 must be evicted & disposed immediately
      final int evicted = cache.setActivePage(500);
      expect(evicted, 1);
      expect(p0.isDisposed, isTrue);
      expect(cache.currentBytes, 0);

      // Render 6 tiles on pages 499..501 -> LRU ceiling must keep <= 4 tiles in RAM
      for (int i = 0; i < 6; i++) {
        cache.getOrRenderTile(
          key: TileKey(pageIndex: 500, tileX: i, tileY: 0, zoomBucket: 20),
        );
      }
      expect(cache.tileCount, lessThanOrEqualTo(4));
      expect(cache.currentBytes, lessThanOrEqualTo(tileBytes * 4));
      expect(cache.evictionCount, greaterThanOrEqualTo(3));

      cache.clear();
      expect(cache.currentBytes, 0);
    });

    test('identifies all Office, EPUB, Text, and PDF formats and runs Liquid Mode + Diff', () {
      expect(DocumentFormat.fromPath('report.docx'), DocumentFormat.docx);
      expect(DocumentFormat.fromPath('sheet.xlsx'), DocumentFormat.xlsx);
      expect(DocumentFormat.fromPath('deck.pptx'), DocumentFormat.pptx);
      expect(DocumentFormat.fromPath('book.epub'), DocumentFormat.epub);
      expect(DocumentFormat.fromPath('notes.md'), DocumentFormat.markdown);
      expect(DocumentFormat.fromPath('memo.rtf'), DocumentFormat.rtf);

      final List<ReflowBlock> blocks = LiquidModeReflowEngine.reflowPageText(
        rawText: '# SUMMARY\n\n- First point\n\nBody paragraph text here.',
        pageIndex: 0,
      );
      expect(blocks.length, 3);
      expect(blocks[0].type, ReflowBlockType.heading);
      expect(blocks[1].type, ReflowBlockType.bullet);
      expect(blocks[2].type, ReflowBlockType.paragraph);

      final DocumentDiffResult diff = DocumentDiffEngine.compare(
        'Line 1\nLine 2\nLine 3',
        'Line 1\nLine 2 Modified\nLine 3\nLine 4',
      );
      expect(diff.hasChanges, isTrue);
      expect(diff.modifiedCount, 1);
      expect(diff.addedCount, 1);
    });
  });

  group('Stage 3 — Module 5: Pressure Ink, Measurement & ISO XFDF Round-Trip', () {
    test('calculates calibrated distance, perimeter, and area accurately', () {
      const MeasurementCalibration cal = MeasurementCalibration(
        unit: MeasurementUnit.inches,
        scaleFactor: 1.0,
      );
      // 72 PDF points == 1.0 inch
      expect(
        cal.distanceInUnits(Offset.zero, const Offset(72, 0)),
        closeTo(1.0, 0.001),
      );
      const List<Offset> square = <Offset>[
        Offset(0, 0),
        Offset(144, 0),
        Offset(144, 144),
        Offset(0, 144),
      ];
      expect(cal.perimeterInUnits(square, closed: true), closeTo(8.0, 0.001));
      expect(cal.areaInSquareUnits(square), closeTo(4.0, 0.001));
    });

    test('exports and re-imports Adobe Acrobat ISO XFDF annotations losslessly', () {
      final List<PdfAnnotation> original = <PdfAnnotation>[
        PdfAnnotation(
          id: 'ink-1',
          pageIndex: 0,
          type: AnnotationType.ink,
          rect: const Rect.fromLTRB(10, 10, 120, 60),
          colorHex: '#38BDF8',
          inkStrokes: const <List<InkPoint>>[
            <InkPoint>[
              InkPoint(x: 10, y: 10, pressure: 0.4),
              InkPoint(x: 120, y: 60, pressure: 0.9),
            ],
          ],
          createdAt: DateTime(2026, 12, 4),
        ),
        PdfAnnotation(
          id: 'note-1',
          pageIndex: 1,
          type: AnnotationType.stickyNote,
          rect: const Rect.fromLTRB(40, 50, 80, 90),
          contents: 'Verify Q4 margin & tax clause',
          createdAt: DateTime(2026, 12, 4),
        ),
        PdfAnnotation(
          id: 'stamp-1',
          pageIndex: 1,
          type: AnnotationType.stamp,
          rect: const Rect.fromLTRB(200, 100, 340, 150),
          stampPreset: StampPreset.approved,
          createdAt: DateTime(2026, 12, 4),
        ),
        PdfAnnotation(
          id: 'area-1',
          pageIndex: 2,
          type: AnnotationType.measureArea,
          rect: const Rect.fromLTRB(0, 0, 144, 144),
          vertices: const <Offset>[
            Offset(0, 0),
            Offset(144, 0),
            Offset(144, 144),
            Offset(0, 144),
          ],
          calibration: const MeasurementCalibration(unit: MeasurementUnit.inches),
          createdAt: DateTime(2026, 12, 4),
        ),
      ];

      final String xfdf = XfdfSerializer.exportAnnotations(
        original,
        documentHref: 'contract.pdf',
      );
      expect(xfdf, contains('xmlns="http://ns.adobe.com/xfdf/"'));
      expect(xfdf, contains('<inklist>'));
      expect(xfdf, contains('icon="Approved"'));
      expect(xfdf, contains('measure="4.00 in²"'));

      final List<PdfAnnotation> imported = XfdfSerializer.importAnnotations(xfdf);
      expect(imported.length, 4);
      expect(imported[0].type, AnnotationType.ink);
      expect(imported[0].inkStrokes.first.length, 2);
      expect(imported[1].contents, 'Verify Q4 margin & tax clause');
      expect(imported[2].stampPreset, StampPreset.approved);
      expect(imported[3].vertices.length, 4);
    });
  });

  group('Stage 3 — Module 6: AcroForms, PKCS#12 /ByteRange SHA-256 & RFC 3161', () {
    test('matches NIST FIPS 180-4 SHA-256 test vector and detects PDF tampering', () {
      final CryptoSigningService crypto = CryptoSigningService();

      // NIST SHA-256("abc") test vector split across /ByteRange
      final Uint8List abc = Uint8List.fromList(utf8.encode('abXXXXc'));
      final Uint8List digest = crypto.computeByteRangeSha256(
        abc,
        const PdfByteRange(offset1: 0, length1: 2, offset2: 6, length2: 1),
      );
      expect(
        CryptoSigningService.toHex(digest),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );

      final Uint8List pdf = Uint8List.fromList(
        utf8.encode('%PDF-1.7\n1 0 obj<<>>endobj\n/Contents <00000000>\n%%EOF'),
      );
      final PdfByteRange range = PdfByteRange(
        offset1: 0,
        length1: 27,
        offset2: 39,
        length2: pdf.length - 39,
      );
      final Pkcs12CertificateInfo cert = Pkcs12CertificateInfo(
        subjectCommonName: 'DocSuite Signer',
        issuerCommonName: 'DocSuite Root CA',
        serialHex: '01A2B3C4',
        fingerprintSha256: 'deadbeef',
        validFrom: DateTime(2026, 1, 1),
        validTo: DateTime(2028, 1, 1),
        algorithm: SigningAlgorithm.rsa4096Sha256,
      );

      final CryptographicSignatureResult sig = crypto.signPdfByteRange(
        pdfBytes: pdf,
        byteRange: range,
        certificate: cert,
        privateKeyDer: Uint8List.fromList(<int>[1, 2, 3, 4, 5]),
        rfc3161TsaUrl: 'https://tsa.example.com/rfc3161',
      );
      expect(sig.cmsSignatureBytes.length, 256);
      expect(sig.timestampToken, isNotNull);
      expect(sig.timestampToken!.requestDerBytes.first, 0x30); // ASN.1 SEQUENCE
      expect(crypto.verifyByteRangeIntegrity(pdfBytes: pdf, signature: sig), isTrue);

      // Tamper 1 byte outside /Contents -> integrity check MUST fail
      final Uint8List tampered = Uint8List.fromList(pdf);
      tampered[5] = 0x39;
      expect(
        crypto.verifyByteRangeIntegrity(pdfBytes: tampered, signature: sig),
        isFalse,
      );
    });

    test('supports interactive AcroForm & dynamic XFA field updates', () {
      const PdfFormField field = PdfFormField(
        name: 'applicant_name',
        type: PdfFormFieldType.xfaDynamic,
        pageIndex: 0,
        requiredField: true,
      );
      final PdfFormField filled = field.copyWith(value: 'Abhiram N.');
      expect(filled.value, 'Abhiram N.');
      expect(filled.requiredField, isTrue);
    });
  });

  group('Stage 3 — DocumentViewerScreen UI', () {
    testWidgets('renders viewer controls, Liquid Mode, Smart Invert, and Diff view', (
      WidgetTester tester,
    ) async {
      final HardwareTierEngine engine = HardwareTierEngine(
        customProbe: () async => const DeviceHardwareInfo(
          physicalRamBytes: 8 * 1024 * 1024 * 1024,
          gpuRenderer: 'Adreno 740',
          refreshRateHz: 120.0,
          nativeProbeMicros: 300,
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
          home: Scaffold(body: DocumentViewerScreen(scope: scope)),
        ),
      );
      await tester.pump();

      expect(find.byType(SmartInvertSurface), findsOneWidget);
      expect(find.text('Liquid Mode'), findsOneWidget);
      expect(find.text('Smart Invert'), findsOneWidget);

      await tester.tap(find.text('Liquid Mode'));
      await tester.pump();
      expect(find.text('EXECUTIVE OVERVIEW'), findsOneWidget);

      await tester.tap(find.text('Diff'));
      await tester.pump();
      expect(find.textContaining('120Hz Impeller'), findsOneWidget);
    });
  });
}
