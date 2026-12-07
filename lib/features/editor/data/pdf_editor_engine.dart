import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';


import 'package:material_ui/material_ui.dart';


import '../../../native_bridge/stage4_ffi_bindings.dart';
import '../domain/editor_models.dart';


/// Module 4: Acrobat-Grade PDF Editor, Page Organizer, Watermark/Bates
/// Generator, True Content-Stream Redaction & AES-256 Security Engine.
class PdfEditorEngine extends ChangeNotifier {
  PdfEditorEngine({
    Stage4NativeBridge? bridge,
    List<PdfPageDescriptor>? initialPages,
  })  : _bridge = bridge ?? Stage4NativeBridge.instance(),
        _pages = List<PdfPageDescriptor>.from(
          initialPages ??
              List<PdfPageDescriptor>.generate(
                4,
                (i) => PdfPageDescriptor(
                  pageId: 'page_${i + 1}',
                  sourcePageIndex: i,
                ),
              ),
        );


  final Stage4NativeBridge _bridge;
  final List<PdfPageDescriptor> _pages;
  final List<PdfTextEditBlock> _textBlocks = <PdfTextEditBlock>[];
  final List<PdfEmbeddedImage> _images = <PdfEmbeddedImage>[];
  final List<RedactionRect> _pendingRedactions = <RedactionRect>[];


  WatermarkSpec? _watermark;
  HeaderFooterBatesSpec _headerFooterBates = const HeaderFooterBatesSpec();
  PdfSecurityPolicy _securityPolicy = const PdfSecurityPolicy();
  int _syntheticCounter = 0;


  List<PdfPageDescriptor> get pages => List<PdfPageDescriptor>.unmodifiable(_pages);
  List<PdfTextEditBlock> get textBlocks =>
      List<PdfTextEditBlock>.unmodifiable(_textBlocks);
  List<PdfEmbeddedImage> get images => List<PdfEmbeddedImage>.unmodifiable(_images);
  List<RedactionRect> get pendingRedactions =>
      List<RedactionRect>.unmodifiable(_pendingRedactions);
  WatermarkSpec? get watermark => _watermark;
  HeaderFooterBatesSpec get headerFooterBates => _headerFooterBates;
  PdfSecurityPolicy get securityPolicy => _securityPolicy;


  // -------------------------------------------------------------------------
  // 1. Inline Text Editing
  // -------------------------------------------------------------------------


  void addTextBlock(PdfTextEditBlock block) {
    _textBlocks.add(block);
    notifyListeners();
  }


  void updateTextBlock(PdfTextEditBlock updated) {
    final idx = _textBlocks.indexWhere((b) => b.id == updated.id);
    if (idx != -1) {
      _textBlocks[idx] = updated;
      notifyListeners();
    }
  }


  void deleteTextBlock(String id) {
    _textBlocks.removeWhere((b) => b.id == id);
    notifyListeners();
  }


  // -------------------------------------------------------------------------
  // 2. Embedded Image Replace / Extract / Crop
  // -------------------------------------------------------------------------


  void addEmbeddedImage(PdfEmbeddedImage image) {
    _images.add(image);
    notifyListeners();
  }


  void replaceEmbeddedImage({
    required String imageId,
    required Uint8List newRgbaBytes,
    required int widthPx,
    required int heightPx,
  }) {
    final idx = _images.indexWhere((img) => img.id == imageId);
    if (idx != -1) {
      _images[idx] = _images[idx].copyWith(
        rgbaBytes: newRgbaBytes,
        widthPx: widthPx,
        heightPx: heightPx,
      );
      notifyListeners();
    }
  }


  void cropEmbeddedImage({
    required String imageId,
    required Rect normalizedCropRect,
  }) {
    final idx = _images.indexWhere((img) => img.id == imageId);
    if (idx != -1) {
      _images[idx] = _images[idx].copyWith(cropRect: normalizedCropRect);
      notifyListeners();
    }
  }


  Uint8List? extractEmbeddedImage(String imageId) {
    final idx = _images.indexWhere((img) => img.id == imageId);
    if (idx == -1) return null;
    final bytes = _images[idx].rgbaBytes;
    return bytes == null ? null : Uint8List.fromList(bytes);
  }


  // -------------------------------------------------------------------------
  // 3. Page Organizer (Reorder, Rotate, Duplicate, Delete, Insert, Merge, Split)
  // -------------------------------------------------------------------------


  void reorderPage(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _pages.length) return;
    var target = newIndex;
    if (target > oldIndex) target -= 1;
    target = target.clamp(0, _pages.length - 1);
    final moved = _pages.removeAt(oldIndex);
    _pages.insert(target, moved);
    notifyListeners();
  }


  void rotatePage(int index, {int deltaDegrees = 90}) {
    if (index < 0 || index >= _pages.length) return;
    _pages[index] = _pages[index].copyWith(
      rotationDegrees: (_pages[index].rotationDegrees + deltaDegrees) % 360,
    );
    notifyListeners();
  }


  void duplicatePage(int index) {
    if (index < 0 || index >= _pages.length) return;
    final src = _pages[index];
    _syntheticCounter++;
    _pages.insert(
      index + 1,
      src.copyWith(pageId: '${src.pageId}_copy_$_syntheticCounter'),
    );
    notifyListeners();
  }


  bool deletePage(int index) {
    if (_pages.length <= 1 || index < 0 || index >= _pages.length) {
      return false;
    }
    _pages.removeAt(index);
    notifyListeners();
    return true;
  }


  void insertBlankPage({
    required int atIndex,
    BlankPageTemplate template = BlankPageTemplate.blank,
  }) {
    _syntheticCounter++;
    final clamped = atIndex.clamp(0, _pages.length);
    _pages.insert(
      clamped,
      PdfPageDescriptor(
        pageId: 'blank_${template.name}_$_syntheticCounter',
        sourcePageIndex: -1,
        isSynthetic: true,
        template: template,
      ),
    );
    notifyListeners();
  }


  /// Appends pages from another document into this organizer.
  void mergeDocumentPages(List<PdfPageDescriptor> incomingPages) {
    for (final p in incomingPages) {
      _syntheticCounter++;
      _pages.add(p.copyWith(pageId: 'merged_${_syntheticCounter}_${p.pageId}'));
    }
    notifyListeners();
  }


  /// Splits the document into two page lists at [splitAfterIndex] (inclusive).
  (List<PdfPageDescriptor>, List<PdfPageDescriptor>) splitAt(
    int splitAfterIndex,
  ) {
    final cut = (splitAfterIndex + 1).clamp(1, _pages.length);
    return (
      List<PdfPageDescriptor>.unmodifiable(_pages.sublist(0, cut)),
      List<PdfPageDescriptor>.unmodifiable(_pages.sublist(cut)),
    );
  }


  // -------------------------------------------------------------------------
  // 4. Single-Pass Vector XObject Watermarks & Dynamic Headers/Footers/Bates
  // -------------------------------------------------------------------------


  void setWatermark(WatermarkSpec? spec) {
    _watermark = spec;
    notifyListeners();
  }


  void setHeaderFooterBates(HeaderFooterBatesSpec spec) {
    _headerFooterBates = spec;
    notifyListeners();
  }


  /// Emits a single reusable PDF Form XObject (`/Wm0`) so watermarking a
  /// 1,000-page PDF adds O(1) vector bytes instead of duplicating streams.
  String generateWatermarkXObjectOps(WatermarkSpec spec) {
    final rad = spec.rotationDegrees * math.pi / 180.0;
    final cosA = math.cos(rad).toStringAsFixed(4);
    final sinA = math.sin(rad).toStringAsFixed(4);
    final negSinA = (-math.sin(rad)).toStringAsFixed(4);
    final r = (spec.color.r).toStringAsFixed(3);
    final g = (spec.color.g).toStringAsFixed(3);
    final b = (spec.color.b).toStringAsFixed(3);
    final escaped = _escapePdfString(spec.text);


    return '''
% Single-pass reusable Form XObject /Wm0
q
/GS_WM gs % ca=${spec.opacity.toStringAsFixed(2)}
$r $g $b rg
BT
/F1 ${spec.fontSizePt.toStringAsFixed(1)} Tf
$cosA $sinA $negSinA $cosA 120 360 Tm
($escaped) Tj
ET
Q
''';
  }


  /// Generates dynamic header, footer, and legal Bates PDF content operators
  /// for [pageIndex] out of [totalPages].
  String generateHeaderFooterBatesOps({
    required int pageIndex,
    required int totalPages,
    double pageWidthPt = 612.0,
    double pageHeightPt = 792.0,
  }) {
    final spec = _headerFooterBates;
    final buf = StringBuffer()
      ..writeln('q')
      ..writeln('0.2 0.2 0.2 rg')
      ..writeln('BT')
      ..writeln('/F1 ${spec.fontSizePt.toStringAsFixed(1)} Tf');


    void drawText(String raw, double x, double y) {
      final resolved = spec.resolveTemplate(raw, pageIndex, totalPages).trim();
      if (resolved.isEmpty) return;
      buf.writeln(
        '1 0 0 1 ${x.toStringAsFixed(1)} ${y.toStringAsFixed(1)} Tm '
        '(${_escapePdfString(resolved)}) Tj',
      );
    }


    final topY = pageHeightPt - 28.0;
    const bottomY = 22.0;


    drawText(spec.headerLeft, 36.0, topY);
    drawText(spec.headerCenter, pageWidthPt * 0.42, topY);
    drawText(spec.headerRight, pageWidthPt - 140.0, topY);


    drawText(spec.footerLeft, 36.0, bottomY);
    drawText(spec.footerCenter, pageWidthPt * 0.42, bottomY);
    final bates = spec.formatBates(pageIndex);
    final rightFooter = spec.footerRight.isNotEmpty ? spec.footerRight : bates;
    drawText(rightFooter, pageWidthPt - 160.0, bottomY);


    buf
      ..writeln('ET')
      ..writeln('Q');
    return buf.toString();
  }


  // -------------------------------------------------------------------------
  // 5. True Content-Stream Redaction (Irreversible)
  // -------------------------------------------------------------------------


  void addRedactionRect(RedactionRect rect) {
    _pendingRedactions.add(rect);
    notifyListeners();
  }


  void clearPendingRedactions() {
    _pendingRedactions.clear();
    notifyListeners();
  }


  /// Permanently excises underlying `Tj`/`TJ` glyph operators intersecting
  /// every redaction box for [pageIndex] via `Stage4NativeBridge`.
  RedactionResult applyRedactions({
    required int pageIndex,
    required Uint8List pageContentStream,
  }) {
    final targets =
        _pendingRedactions.where((r) => r.pageIndex == pageIndex).toList();
    var current = pageContentStream;
    var totalExcised = 0;


    for (final rect in targets) {
      final res = _bridge.redactContentStream(
        contentStream: current,
        x0: rect.xPt,
        y0: rect.yPt,
        x1: rect.xPt + rect.widthPt,
        y1: rect.yPt + rect.heightPt,
      );
      current = res.streamBytes;
      totalExcised += res.excisedGlyphOps;
    }


    _pendingRedactions.removeWhere((r) => r.pageIndex == pageIndex);
    notifyListeners();


    return RedactionResult(
      redactedStream: current,
      excisedGlyphOps: totalExcised,
      appliedRectCount: targets.length,
    );
  }


  // -------------------------------------------------------------------------
  // 6. Security: AES-256-CBC Encryption, Permission Stripping & Metadata Scrub
  // -------------------------------------------------------------------------


  void updateSecurityPolicy(PdfSecurityPolicy policy) {
    _securityPolicy = policy;
    notifyListeners();
  }


  Uint8List scrubMetadata(Uint8List rawPdfBytes) {
    return _bridge.scrubPdfMetadata(rawPdfBytes);
  }


  /// Derives a deterministic 32-byte key from a user passphrase (local offline)
  /// and encrypts [pdfBytes] via AES-256-CBC.
  Uint8List encryptPdfPayload({
    required Uint8List pdfBytes,
    required String passphrase,
    required Uint8List iv16,
  }) {
    final key32 = deriveKey32(passphrase);
    final prepared =
        _securityPolicy.scrubMetadata ? scrubMetadata(pdfBytes) : pdfBytes;
    return _bridge.aes256CbcEncrypt(
      key32: key32,
      iv16: iv16,
      plaintext: prepared,
    );
  }


  Uint8List decryptPdfPayload({
    required Uint8List encryptedBytes,
    required String passphrase,
    required Uint8List iv16,
  }) {
    final key32 = deriveKey32(passphrase);
    return _bridge.aes256CbcDecrypt(
      key32: key32,
      iv16: iv16,
      ciphertext: encryptedBytes,
    );
  }


  /// Expands an arbitrary UTF-8 passphrase into a 32-byte key material buffer.
  static Uint8List deriveKey32(String passphrase) {
    final bytes = utf8.encode(passphrase);
    final key = Uint8List(32);
    int acc = 0x9E3779B9;
    for (int i = 0; i < 32; i++) {
      final b = bytes.isEmpty ? i : bytes[i % bytes.length];
      acc = ((acc * 31) ^ b ^ (i * 17)) & 0xFFFFFFFF;
      key[i] = (acc ^ (acc >> 8)) & 0xFF;
    }
    return key;
  }


  static String _escapePdfString(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('(', r'\(')
        .replaceAll(')', r'\)');
  }
}