import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';


/// Font weight options for inline PDF text editing.
enum PdfFontWeight { regular, medium, semiBold, bold }


/// Text alignment options for inline PDF text blocks.
enum PdfTextAlignment { left, center, right, justify }


/// Editable inline text span on a PDF page (normalized 0.0–1.0 page coordinates).
@immutable
class PdfTextEditBlock {
  const PdfTextEditBlock({
    required this.id,
    required this.pageIndex,
    required this.bounds,
    required this.text,
    this.fontFamily = 'Helvetica',
    this.fontSizePt = 12.0,
    this.weight = PdfFontWeight.regular,
    this.color = const Color(0xFF111827),
    this.alignment = PdfTextAlignment.left,
  });


  final String id;
  final int pageIndex;
  final Rect bounds;
  final String text;
  final String fontFamily;
  final double fontSizePt;
  final PdfFontWeight weight;
  final Color color;
  final PdfTextAlignment alignment;


  PdfTextEditBlock copyWith({
    Rect? bounds,
    String? text,
    String? fontFamily,
    double? fontSizePt,
    PdfFontWeight? weight,
    Color? color,
    PdfTextAlignment? alignment,
  }) {
    return PdfTextEditBlock(
      id: id,
      pageIndex: pageIndex,
      bounds: bounds ?? this.bounds,
      text: text ?? this.text,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSizePt: fontSizePt ?? this.fontSizePt,
      weight: weight ?? this.weight,
      color: color ?? this.color,
      alignment: alignment ?? this.alignment,
    );
  }
}


/// Embedded raster image object inside a PDF page.
@immutable
class PdfEmbeddedImage {
  const PdfEmbeddedImage({
    required this.id,
    required this.pageIndex,
    required this.bounds,
    required this.widthPx,
    required this.heightPx,
    this.cropRect = const Rect.fromLTWH(0, 0, 1, 1),
    this.rgbaBytes,
  });


  final String id;
  final int pageIndex;
  final Rect bounds;
  final int widthPx;
  final int heightPx;
  final Rect cropRect;
  final Uint8List? rgbaBytes;


  PdfEmbeddedImage copyWith({
    Rect? bounds,
    int? widthPx,
    int? heightPx,
    Rect? cropRect,
    Uint8List? rgbaBytes,
  }) {
    return PdfEmbeddedImage(
      id: id,
      pageIndex: pageIndex,
      bounds: bounds ?? this.bounds,
      widthPx: widthPx ?? this.widthPx,
      heightPx: heightPx ?? this.heightPx,
      cropRect: cropRect ?? this.cropRect,
      rgbaBytes: rgbaBytes ?? this.rgbaBytes,
    );
  }
}


/// Template for inserting a new page in the organizer.
enum BlankPageTemplate { blank, lined, grid, dotted }


/// Page entry tracked by the drag-and-drop PDF page organizer.
@immutable
class PdfPageDescriptor {
  const PdfPageDescriptor({
    required this.pageId,
    required this.sourcePageIndex,
    this.rotationDegrees = 0,
    this.widthPt = 612.0,
    this.heightPt = 792.0,
    this.isSynthetic = false,
    this.template = BlankPageTemplate.blank,
  });


  final String pageId;
  final int sourcePageIndex;
  final int rotationDegrees;
  final double widthPt;
  final double heightPt;
  final bool isSynthetic;
  final BlankPageTemplate template;


  PdfPageDescriptor copyWith({
    String? pageId,
    int? sourcePageIndex,
    int? rotationDegrees,
    double? widthPt,
    double? heightPt,
    bool? isSynthetic,
    BlankPageTemplate? template,
  }) {
    return PdfPageDescriptor(
      pageId: pageId ?? this.pageId,
      sourcePageIndex: sourcePageIndex ?? this.sourcePageIndex,
      rotationDegrees: (rotationDegrees ?? this.rotationDegrees) % 360,
      widthPt: widthPt ?? this.widthPt,
      heightPt: heightPt ?? this.heightPt,
      isSynthetic: isSynthetic ?? this.isSynthetic,
      template: template ?? this.template,
    );
  }
}


/// Single-pass vector XObject watermark specification.
@immutable
class WatermarkSpec {
  const WatermarkSpec({
    required this.text,
    this.opacity = 0.22,
    this.rotationDegrees = -35.0,
    this.fontSizePt = 48.0,
    this.color = const Color(0xFF475569),
    this.tilePattern = false,
  });


  final String text;
  final double opacity;
  final double rotationDegrees;
  final double fontSizePt;
  final Color color;
  final bool tilePattern;
}


/// Dynamic header, footer, and legal Bates numbering specification.
@immutable
class HeaderFooterBatesSpec {
  const HeaderFooterBatesSpec({
    this.headerLeft = '',
    this.headerCenter = '',
    this.headerRight = '',
    this.footerLeft = '',
    this.footerCenter = 'Page {page} of {total}',
    this.footerRight = '',
    this.batesPrefix = '',
    this.batesStartNumber = 1,
    this.batesDigits = 6,
    this.batesSuffix = '',
    this.fontSizePt = 9.0,
  });


  final String headerLeft;
  final String headerCenter;
  final String headerRight;
  final String footerLeft;
  final String footerCenter;
  final String footerRight;
  final String batesPrefix;
  final int batesStartNumber;
  final int batesDigits;
  final String batesSuffix;
  final double fontSizePt;


  /// Formats the Bates stamp for a 0-based page index.
  String formatBates(int pageIndex) {
    if (batesPrefix.isEmpty && batesSuffix.isEmpty) return '';
    final numStr = (batesStartNumber + pageIndex).toString().padLeft(
      batesDigits,
      '0',
    );
    return '$batesPrefix$numStr$batesSuffix';
  }


  /// Resolves `{page}`, `{total}`, and `{bates}` tokens for a page.
  String resolveTemplate(String template, int pageIndex, int totalPages) {
    return template
        .replaceAll('{page}', '${pageIndex + 1}')
        .replaceAll('{total}', '$totalPages')
        .replaceAll('{bates}', formatBates(pageIndex));
  }
}


/// True content-stream redaction region in PDF user-space points.
@immutable
class RedactionRect {
  const RedactionRect({
    required this.id,
    required this.pageIndex,
    required this.xPt,
    required this.yPt,
    required this.widthPt,
    required this.heightPt,
    this.overlayLabel = 'REDACTED',
  });


  final String id;
  final int pageIndex;
  final double xPt;
  final double yPt;
  final double widthPt;
  final double heightPt;
  final String overlayLabel;
}


/// Result returned by true content-stream redaction.
@immutable
class RedactionResult {
  const RedactionResult({
    required this.redactedStream,
    required this.excisedGlyphOps,
    required this.appliedRectCount,
  });


  final Uint8List redactedStream;
  final int excisedGlyphOps;
  final int appliedRectCount;
}


/// PDF security permissions and AES-256 protection flags.
@immutable
class PdfSecurityPolicy {
  const PdfSecurityPolicy({
    this.allowPrint = true,
    this.allowCopy = false,
    this.allowModify = false,
    this.allowAnnotations = true,
    this.scrubMetadata = true,
    this.aes256Encrypt = true,
  });


  final bool allowPrint;
  final bool allowCopy;
  final bool allowModify;
  final bool allowAnnotations;
  final bool scrubMetadata;
  final bool aes256Encrypt;


  /// Encodes standard PDF `/P` permission bitmask (ISO 32000-2 Table 22).
  int toPermissionBitmask() {
    var mask = 0;
    if (allowPrint) mask |= (1 << 2) | (1 << 11);
    if (allowModify) mask |= (1 << 3);
    if (allowCopy) mask |= (1 << 4) | (1 << 9);
    if (allowAnnotations) mask |= (1 << 5);
    return mask;
  }
}