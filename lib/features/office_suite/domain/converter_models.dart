import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';


/// Supported bi-directional offline document formats (Module 7).
enum DocumentFormat {
  pdf('PDF', 'pdf', 'application/pdf'),
  pdfA('PDF/A-2b', 'pdf', 'application/pdf'),
  docx('Word (DOCX)', 'docx', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'),
  xlsx('Excel (XLSX)', 'xlsx', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'),
  pptx('PowerPoint (PPTX)', 'pptx', 'application/vnd.openxmlformats-officedocument.presentationml.presentation'),
  png('PNG Image', 'png', 'image/png'),
  jpg('JPEG Image', 'jpg', 'image/jpeg'),
  webp('WebP Image', 'webp', 'image/webp'),
  heic('HEIC Image', 'heic', 'image/heic'),
  html('HTML', 'html', 'text/html'),
  markdown('Markdown', 'md', 'text/markdown');


  const DocumentFormat(this.label, this.extension, this.mimeType);


  final String label;
  final String extension;
  final String mimeType;
}


/// Smart PDF compression presets.
enum CompressionPreset {
  lossless(
    label: 'Lossless',
    targetDpi: 300,
    jpegQuality: 95,
    deduplicateXObjects: true,
    stripUnusedFonts: true,
    targetReductionHint: '15–35%',
  ),
  balanced(
    label: 'Balanced',
    targetDpi: 150,
    jpegQuality: 78,
    deduplicateXObjects: true,
    stripUnusedFonts: true,
    targetReductionHint: '45–70%',
  ),
  ultraCompact(
    label: 'Ultra-Compact',
    targetDpi: 96,
    jpegQuality: 58,
    deduplicateXObjects: true,
    stripUnusedFonts: true,
    targetReductionHint: '70–90%',
  );


  const CompressionPreset({
    required this.label,
    required this.targetDpi,
    required this.jpegQuality,
    required this.deduplicateXObjects,
    required this.stripUnusedFonts,
    required this.targetReductionHint,
  });


  final String label;
  final int targetDpi;
  final int jpegQuality;
  final bool deduplicateXObjects;
  final bool stripUnusedFonts;
  final String targetReductionHint;
}


/// Output of an offline bi-directional conversion.
@immutable
class ConversionResult {
  const ConversionResult({
    required this.sourceFormat,
    required this.targetFormat,
    required this.outputBytes,
    required this.suggestedFileName,
    required this.elapsedMs,
    this.warnings = const <String>[],
  });


  final DocumentFormat sourceFormat;
  final DocumentFormat targetFormat;
  final Uint8List outputBytes;
  final String suggestedFileName;
  final int elapsedMs;
  final List<String> warnings;
}


/// Output of the Smart PDF Compressor.
@immutable
class CompressionResult {
  const CompressionResult({
    required this.preset,
    required this.originalBytes,
    required this.compressedBytes,
    required this.outputData,
    required this.deduplicatedStreams,
    required this.removedDuplicateFonts,
    required this.downsampledImages,
    required this.elapsedMs,
  });


  final CompressionPreset preset;
  final int originalBytes;
  final int compressedBytes;
  final Uint8List outputData;
  final int deduplicatedStreams;
  final int removedDuplicateFonts;
  final int downsampledImages;
  final int elapsedMs;


  double get reductionPercent {
    if (originalBytes <= 0) return 0.0;
    return ((originalBytes - compressedBytes) / originalBytes * 100.0)
        .clamp(0.0, 100.0);
  }
}