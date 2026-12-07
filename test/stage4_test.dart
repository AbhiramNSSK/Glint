import 'dart:convert';
import 'dart:typed_data';


import 'package:docsuite/app.dart';
import 'package:docsuite/core/haptics/haptic_controller.dart';
import 'package:docsuite/core/security/vault_key_manager.dart';
import 'package:docsuite/core/theme/docsuite_theme.dart';
import 'package:docsuite/core/theme/shader_library.dart';
import 'package:docsuite/core/tiering/hardware_tier_engine.dart';
import 'package:docsuite/features/editor/data/pdf_editor_engine.dart';
import 'package:docsuite/features/editor/domain/editor_models.dart';
import 'package:docsuite/features/editor/presentation/pdf_editor_screen.dart';
import 'package:docsuite/features/office_suite/data/conversion_compression_engine.dart';
import 'package:docsuite/features/office_suite/domain/converter_models.dart';
import 'package:docsuite/native_bridge/stage4_ffi_bindings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';


void main() {
  group('Stage 4 — Module 4: Acrobat-Grade PDF Editor & True Redaction', () {
    test('Inline text edit CRUD & embedded image replace/crop/extract', () {
      final engine = PdfEditorEngine();
      engine.addTextBlock(
        const PdfTextEditBlock(
          id: 't1',
          pageIndex: 0,
          bounds: Rect.fromLTWH(0.1, 0.1, 0.5, 0.06),
          text: 'Initial Heading',
          fontSizePt: 14,
          weight: PdfFontWeight.regular,
        ),
      );
      expect(engine.textBlocks.length, 1);


      engine.updateTextBlock(
        engine.textBlocks.first.copyWith(
          text: 'Updated Heading',
          weight: PdfFontWeight.bold,
          alignment: PdfTextAlignment.center,
        ),
      );
      expect(engine.textBlocks.first.text, 'Updated Heading');
      expect(engine.textBlocks.first.weight, PdfFontWeight.bold);


      final imgBytes = Uint8List.fromList(<int>[255, 0, 0, 255]);
      engine.addEmbeddedImage(
        PdfEmbeddedImage(
          id: 'img1',
          pageIndex: 0,
          bounds: const Rect.fromLTWH(0.2, 0.2, 0.4, 0.3),
          widthPx: 1,
          heightPx: 1,
          rgbaBytes: imgBytes,
        ),
      );
      engine.cropEmbeddedImage(
        imageId: 'img1',
        normalizedCropRect: const Rect.fromLTWH(0.1, 0.1, 0.8, 0.8),
      );
      expect(engine.images.first.cropRect.width, closeTo(0.8, 0.001));


      final replacement = Uint8List.fromList(<int>[0, 255, 0, 255]);
      engine.replaceEmbeddedImage(
        imageId: 'img1',
        newRgbaBytes: replacement,
        widthPx: 1,
        heightPx: 1,
      );
      expect(engine.extractEmbeddedImage('img1'), replacement);
      engine.deleteTextBlock('t1');
      expect(engine.textBlocks, isEmpty);
    });


    test('Page organizer reorder, rotate, duplicate, insert, merge, split, delete', () {
      final engine = PdfEditorEngine();
      expect(engine.pages.length, 4);


      engine.reorderPage(0, 3);
      expect(engine.pages[2].pageId, 'page_1');


      engine.rotatePage(0, deltaDegrees: 90);
      expect(engine.pages[0].rotationDegrees, 90);


      engine.duplicatePage(0);
      expect(engine.pages.length, 5);


      engine.insertBlankPage(atIndex: 2, template: BlankPageTemplate.lined);
      expect(engine.pages[2].isSynthetic, isTrue);
      expect(engine.pages[2].template, BlankPageTemplate.lined);


      engine.mergeDocumentPages(const <PdfPageDescriptor>[
        PdfPageDescriptor(pageId: 'ext_1', sourcePageIndex: 0),
        PdfPageDescriptor(pageId: 'ext_2', sourcePageIndex: 1),
      ]);
      expect(engine.pages.length, 8);


      final (partA, partB) = engine.splitAt(3);
      expect(partA.length, 4);
      expect(partB.length, 4);


      expect(engine.deletePage(0), isTrue);
      expect(engine.pages.length, 7);
    });


    test('Single-pass vector XObject watermark & legal Bates numbering', () {
      final engine = PdfEditorEngine();
      const wm = WatermarkSpec(text: 'CONFIDENTIAL DRAFT', opacity: 0.25);
      final wmOps = engine.generateWatermarkXObjectOps(wm);
      expect(wmOps, contains('/Wm0'));
      expect(wmOps, contains('(CONFIDENTIAL DRAFT) Tj'));


      engine.setHeaderFooterBates(
        const HeaderFooterBatesSpec(
          headerLeft: 'Case File',
          footerCenter: 'Page {page} of {total}',
          batesPrefix: 'LEGAL-',
          batesStartNumber: 42,
          batesDigits: 6,
        ),
      );
      final opsPage0 = engine.generateHeaderFooterBatesOps(
        pageIndex: 0,
        totalPages: 10,
      );
      expect(opsPage0, contains('(Case File) Tj'));
      expect(opsPage0, contains('(Page 1 of 10) Tj'));
      expect(opsPage0, contains('(LEGAL-000042) Tj'));
    });


    test('True content-stream redaction permanently excises underlying Tj ops', () {
      final engine = PdfEditorEngine();
      engine.addRedactionRect(
        const RedactionRect(
          id: 'r1',
          pageIndex: 0,
          xPt: 95,
          yPt: 690,
          widthPt: 200,
          heightPt: 20,
        ),
      );


      final stream = Uint8List.fromList(
        utf8.encode(
          'BT\n'
          '/F1 12 Tf\n'
          '100 700 Td\n'
          '(Confidential Record 9941) Tj\n'
          '0 -80 Td\n'
          '(Public Unredacted Line) Tj\n'
          'ET\n',
        ),
      );


      final result = engine.applyRedactions(
        pageIndex: 0,
        pageContentStream: stream,
      );
      final redactedText = utf8.decode(result.redactedStream);
      expect(result.excisedGlyphOps, 1);
      expect(redactedText, isNot(contains('Confidential Record 9941')));
      expect(redactedText, contains('Public Unredacted Line'));
      expect(redactedText, contains('0 0 0 rg'));
    });


    test('Metadata scrubbing, permission bitmask & AES-256-CBC round-trip', () {
      final engine = PdfEditorEngine();
      final rawPdf = Uint8List.fromList(
        latin1.encode(
          '%PDF-1.7\n'
          '<< /Author (Sample Author) /Producer (Old Tool) >>\n'
          '<x:xmpmeta>private-metadata</x:xmpmeta>\n'
          '%%EOF\n',
        ),
      );


      final scrubbed = engine.scrubMetadata(rawPdf);
      final scrubbedStr = latin1.decode(scrubbed);
      expect(scrubbedStr, isNot(contains('Sample Author')));
      expect(scrubbedStr, isNot(contains('private-metadata')));


      final iv = Uint8List.fromList(List<int>.generate(16, (i) => i + 1));
      final encrypted = engine.encryptPdfPayload(
        pdfBytes: rawPdf,
        passphrase: 'demo_vault_key_2026',
        iv16: iv,
      );
      expect(encrypted, isNot(equals(scrubbed)));


      final decrypted = engine.decryptPdfPayload(
        encryptedBytes: encrypted,
        passphrase: 'demo_vault_key_2026',
        iv16: iv,
      );
      expect(decrypted, equals(scrubbed));


      const policy = PdfSecurityPolicy(allowPrint: true, allowCopy: false);
      expect(policy.toPermissionBitmask() & (1 << 2), isNonZero);
      expect(policy.toPermissionBitmask() & (1 << 4), isZero);
    });
  });


  group('Stage 4 — Module 7: Bi-Directional Converter & Smart Compressor', () {
    test('Offline conversion across PDF, PDF/A-2b, DOCX, XLSX, PPTX, HTML, MD, PNG', () {
      final converter = ConversionCompressionEngine();
      final mdBytes = Uint8List.fromList(
        utf8.encode('# Quarterly Report\nOffline conversion check.'),
      );


      final toPdfA = converter.convert(
        sourceBytes: mdBytes,
        sourceFormat: DocumentFormat.markdown,
        targetFormat: DocumentFormat.pdfA,
        baseFileName: 'report',
      );
      final pdfAStr = utf8.decode(toPdfA.outputBytes);
      expect(pdfAStr, contains('%PDF-1.7'));
      expect(pdfAStr, contains('/GTS_PDFA1'));
      expect(pdfAStr, contains('<pdfaid:part>2</pdfaid:part>'));


      final toDocx = converter.convert(
        sourceBytes: toPdfA.outputBytes,
        sourceFormat: DocumentFormat.pdfA,
        targetFormat: DocumentFormat.docx,
        baseFileName: 'report',
      );
      expect(utf8.decode(toDocx.outputBytes), contains('<w:document'));


      final toXlsx = converter.convert(
        sourceBytes: mdBytes,
        sourceFormat: DocumentFormat.markdown,
        targetFormat: DocumentFormat.xlsx,
      );
      expect(utf8.decode(toXlsx.outputBytes), contains('<worksheet'));


      final toPptx = converter.convert(
        sourceBytes: mdBytes,
        sourceFormat: DocumentFormat.markdown,
        targetFormat: DocumentFormat.pptx,
      );
      expect(utf8.decode(toPptx.outputBytes), contains('<p:sld'));


      final toPng = converter.convert(
        sourceBytes: mdBytes,
        sourceFormat: DocumentFormat.pdf,
        targetFormat: DocumentFormat.png,
      );
      expect(toPng.outputBytes.sublist(0, 4), <int>[0x89, 0x50, 0x4E, 0x47]);
    });


    test('Smart PDF Compressor deduplicates XObjects, fonts & downsamples RGBA', () {
      final bridge = Stage4NativeBridge.instance();
      final compressor = ConversionCompressionEngine(bridge: bridge);


      // Repetitive PDF payload simulating uncompressed streams.
      final rawPdf = Uint8List.fromList(
        List<int>.generate(48 * 1024, (i) => 65 + (i % 26)),
      );
      final rgba = Uint8List.fromList(List<int>.filled(8 * 8 * 4, 180));


      final result = compressor.compressPdf(
        pdfBytes: rawPdf,
        preset: CompressionPreset.ultraCompact,
        embeddedRgbaImages: <Uint8List>[rgba],
        imageWidth: 8,
        imageHeight: 8,
        xObjectStreamHashes: const <int>[101, 202, 101, 101, 303],
        xObjectStreamSizes: const <int>[4096, 2048, 4096, 4096, 1024],
        embeddedFontSubsets: const <String>[
          'ABCDEF+Helvetica',
          'GHIJKL+Helvetica',
          'MNOPQR+Times',
        ],
      );


      expect(result.compressedBytes, lessThan(result.originalBytes));
      expect(result.reductionPercent, greaterThan(80.0));
      expect(result.deduplicatedStreams, 2);
      expect(result.removedDuplicateFonts, 1);
      expect(result.downsampledImages, 1);


      final downsampled = bridge.downsampleRgba(
        srcRgba: rgba,
        srcWidth: 8,
        srcHeight: 8,
        scaleDivisor: 2,
      );
      expect(downsampled.length, 4 * 4 * 4);
      expect(downsampled.first, 180);
    });
  });


  testWidgets('Stage 4 PdfEditorScreen renders and switches modes cleanly', (
    tester,
  ) async {
    final tierEngine = HardwareTierEngine();
    final tilt = TiltVectorController();
    final keyManager = VaultKeyManager();


    await tester.pumpWidget(
      DocSuiteScope(
        tierEngine: tierEngine,
        tiltController: tilt,
        haptics: HapticController.instance,
        keyManager: keyManager,
        child: MaterialApp(
          theme: DocSuiteTheme.light(),
          home: const PdfEditorScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();


    expect(find.text('PDF Editor & Office Studio'), findsOneWidget);


    await tester.tap(find.text('True Redact'));
    await tester.pumpAndSettle();
    expect(find.text('Run True Content-Stream Redaction'), findsOneWidget);


    await tester.tap(find.text('Convert & Compress'));
    await tester.pumpAndSettle();
    expect(find.text('Smart PDF Compressor'), findsOneWidget);


    tilt.dispose();
  });
}