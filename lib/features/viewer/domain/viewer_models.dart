import 'dart:ui' as ui;

import '../../../native_bridge/native_bridge.dart';

/// Supported native viewer formats (PDFium + mmap pugixml Office/EPUB/Text).
enum DocumentFormat {
  pdf('pdf', 'PDF Document'),
  docx('docx', 'Word Document'),
  doc('doc', 'Word 97-2003'),
  xlsx('xlsx', 'Excel Spreadsheet'),
  xls('xls', 'Excel 97-2003'),
  pptx('pptx', 'PowerPoint Presentation'),
  ppt('ppt', 'PowerPoint 97-2003'),
  epub('epub', 'EPUB Book'),
  markdown('md', 'Markdown'),
  rtf('rtf', 'Rich Text'),
  txt('txt', 'Plain Text');

  const DocumentFormat(this.extension, this.displayName);

  final String extension;
  final String displayName;

  static DocumentFormat fromPath(String path) {
    final String lower = path.toLowerCase();
    for (final DocumentFormat fmt in DocumentFormat.values) {
      if (lower.endsWith('.${fmt.extension}')) return fmt;
    }
    return DocumentFormat.pdf;
  }
}

/// Unique key for a 256×256px tile in the GPU/arena tile pyramid.
class TileKey {
  const TileKey({
    required this.pageIndex,
    required this.tileX,
    required this.tileY,
    required this.zoomBucket,
  });

  final int pageIndex;
  final int tileX;
  final int tileY;

  /// Quantized zoom scale × 10 (e.g., 15 = 1.5x, 20 = 2.0x, 25 = 2.5x).
  final int zoomBucket;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TileKey &&
          pageIndex == other.pageIndex &&
          tileX == other.tileX &&
          tileY == other.tileY &&
          zoomBucket == other.zoomBucket;

  @override
  int get hashCode => Object.hash(pageIndex, tileX, tileY, zoomBucket);
}

/// A single 256×256px rendered tile backed by a zero-copy native arena and
/// optional uploaded GPU [ui.Image] that is deterministically disposed on eviction.
class CachedTile {
  CachedTile({
    required this.key,
    required this.arena,
    required this.tileSize,
    this.gpuImage,
    required this.lastAccessedMicros,
  });

  final TileKey key;
  final ZeroCopyArenaBuffer arena;
  final int tileSize;
  ui.Image? gpuImage;
  int lastAccessedMicros;
  bool _disposed = false;

  int get byteSize => arena.byteLength;
  bool get isDisposed => _disposed;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    gpuImage?.dispose();
    gpuImage = null;
    arena.dispose();
  }
}

/// Recursive outline / Table of Contents node for PDF and EPUB documents.
class OutlineNode {
  const OutlineNode({
    required this.title,
    required this.pageIndex,
    this.children = const <OutlineNode>[],
  });

  final String title;
  final int pageIndex;
  final List<OutlineNode> children;
}

class DocumentBookmark {
  const DocumentBookmark({
    required this.id,
    required this.pageIndex,
    required this.label,
    required this.createdAt,
  });

  final String id;
  final int pageIndex;
  final String label;
  final DateTime createdAt;
}

/// Liquid Mode semantic reflow block for narrow mobile viewports.
enum ReflowBlockType { heading, paragraph, bullet, tableRow, imageCaption }

class ReflowBlock {
  const ReflowBlock({
    required this.type,
    required this.text,
    required this.sourcePageIndex,
  });

  final ReflowBlockType type;
  final String text;
  final int sourcePageIndex;
}

/// Side-by-side Document Diff change type and hunk model.
enum DiffChangeKind { unchanged, added, removed, modified }

class DocumentDiffLine {
  const DocumentDiffLine({
    required this.kind,
    this.leftLineNumber,
    this.rightLineNumber,
    required this.leftText,
    required this.rightText,
  });

  final DiffChangeKind kind;
  final int? leftLineNumber;
  final int? rightLineNumber;
  final String leftText;
  final String rightText;
}

class DocumentDiffResult {
  const DocumentDiffResult({
    required this.lines,
    required this.addedCount,
    required this.removedCount,
    required this.modifiedCount,
  });

  final List<DocumentDiffLine> lines;
  final int addedCount;
  final int removedCount;
  final int modifiedCount;

  bool get hasChanges => addedCount > 0 || removedCount > 0 || modifiedCount > 0;
}
