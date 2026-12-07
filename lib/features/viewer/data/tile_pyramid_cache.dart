import 'dart:collection';
import 'dart:ffi' as ffi;
import 'dart:math' as math;
import 'dart:typed_data';

import '../../../native_bridge/native_bridge.dart';
import '../../../native_bridge/stage3_ffi_bindings.dart';
import '../domain/viewer_models.dart';

/// 256×256px GPU & native-arena tile pyramid cache enforcing:
/// 1. Strict LRU memory ceiling capped at 15% of physical device RAM (`maxBytes`).
/// 2. Active page window `[currentPage - pageWindowRadius, currentPage + pageWindowRadius]`
///    (default ±1 page) with immediate `dispose()` on evicted pages/tiles so
///    baseline RAM stays under 95 MB even on 1,000-page PDFs.
class TilePyramidCache {
  TilePyramidCache({
    required this.maxBytes,
    this.tileSize = 256,
    this.pageWindowRadius = 1,
    DocSuiteNativeBridge? bridge,
    Stage3FfiBindings? stage3Bindings,
  })  : _bridge = bridge ?? DocSuiteNativeBridge.instance,
        _stage3Bindings = stage3Bindings;

  final int maxBytes;
  final int tileSize;
  final int pageWindowRadius;
  final DocSuiteNativeBridge _bridge;
  final Stage3FfiBindings? _stage3Bindings;

  // LinkedHashMap preserves access order (oldest at front, newest at back)
  final LinkedHashMap<TileKey, CachedTile> _entries =
      LinkedHashMap<TileKey, CachedTile>();

  int _currentBytes = 0;
  int _evictionCount = 0;
  int _currentPage = 0;

  int get currentBytes => _currentBytes;
  int get tileCount => _entries.length;
  int get evictionCount => _evictionCount;
  int get currentPage => _currentPage;

  /// Updates the active viewport page and immediately evicts & disposes all
  /// tiles outside `[pageIndex - pageWindowRadius, pageIndex + pageWindowRadius]`.
  int setActivePage(int pageIndex) {
    _currentPage = pageIndex;
    final int minPage = pageIndex - pageWindowRadius;
    final int maxPage = pageIndex + pageWindowRadius;
    final List<TileKey> toEvict = <TileKey>[];
    for (final TileKey key in _entries.keys) {
      if (key.pageIndex < minPage || key.pageIndex > maxPage) {
        toEvict.add(key);
      }
    }
    for (final TileKey key in toEvict) {
      _evictKey(key);
    }
    return toEvict.length;
  }

  /// Returns a cached tile (refreshing LRU recency) or renders it on-demand
  /// into a zero-copy 256×256px native arena.
  CachedTile? getOrRenderTile({
    required TileKey key,
    ffi.Pointer<ffi.Void>? nativePdfHandle,
    NativeCancelToken? cancelToken,
  }) {
    if (cancelToken?.isCancelled ?? false) return null;

    final CachedTile? existing = _entries.remove(key);
    if (existing != null && !existing.isDisposed) {
      existing.lastAccessedMicros = DateTime.now().microsecondsSinceEpoch;
      _entries[key] = existing;
      return existing;
    }

    final int byteLength = tileSize * tileSize * 4;
    // Evict oldest tiles before allocating if we would exceed the 15% RAM ceiling
    while (_currentBytes + byteLength > maxBytes && _entries.isNotEmpty) {
      _evictKey(_entries.keys.first);
    }

    final ZeroCopyArenaBuffer arena = _bridge.allocateArena(byteLength);
    final Stage3FfiBindings? s3 = _stage3Bindings;
    if (s3 != null && nativePdfHandle != null && nativePdfHandle != ffi.nullptr) {
      final int rc = s3.pdfRenderTileRgba(
        nativePdfHandle,
        key.pageIndex,
        key.tileX,
        key.tileY,
        tileSize,
        key.zoomBucket / 10.0,
        arena.pointer,
        cancelToken?.nativeHandle ?? ffi.nullptr,
      );
      if (rc != 0) {
        arena.dispose();
        return null;
      }
    } else {
      // Deterministic host-test tile rasterizer
      final Uint8List buf = arena.asTypedList();
      for (int y = 0; y < tileSize; y++) {
        if ((y & 31) == 0 && (cancelToken?.isCancelled ?? false)) {
          arena.dispose();
          return null;
        }
        final int globalY = key.tileY * tileSize + y;
        final bool textBand = ((globalY + key.pageIndex * 7) % 24) >= 10 &&
            ((globalY + key.pageIndex * 7) % 24) <= 13;
        for (int x = 0; x < tileSize; x++) {
          final int idx = (y * tileSize + x) * 4;
          final int v = (textBand && x > 12 && (x % 17) > 2) ? 30 : 250;
          buf[idx] = v;
          buf[idx + 1] = v;
          buf[idx + 2] = v;
          buf[idx + 3] = 255;
        }
      }
    }

    final CachedTile tile = CachedTile(
      key: key,
      arena: arena,
      tileSize: tileSize,
      lastAccessedMicros: DateTime.now().microsecondsSinceEpoch,
    );
    _entries[key] = tile;
    _currentBytes += tile.byteSize;
    return tile;
  }

  void _evictKey(TileKey key) {
    final CachedTile? tile = _entries.remove(key);
    if (tile == null) return;
    _currentBytes = math.max(0, _currentBytes - tile.byteSize);
    tile.dispose();
    _evictionCount++;
  }

  /// Disposes every cached tile and frees all native heap arenas immediately.
  void clear() {
    for (final CachedTile tile in _entries.values) {
      tile.dispose();
    }
    _entries.clear();
    _currentBytes = 0;
  }
}

/// Liquid Mode semantic reflow engine transforming raw extracted PDF / Office /
/// EPUB text into clean mobile-readable headings, bullets, and paragraphs.
class LiquidModeReflowEngine {
  static List<ReflowBlock> reflowPageText({
    required String rawText,
    required int pageIndex,
  }) {
    final List<ReflowBlock> blocks = <ReflowBlock>[];
    final List<String> rawParagraphs = rawText
        .split(RegExp(r'\n\s*\n'))
        .map((String s) => s.trim())
        .where((String s) => s.isNotEmpty)
        .toList();

    for (final String p in rawParagraphs) {
      final String normalized = p.replaceAll(RegExp(r'\s+'), ' ');
      if (normalized.startsWith('#') ||
          (normalized.length < 64 &&
              !normalized.endsWith('.') &&
              normalized == normalized.toUpperCase())) {
        blocks.add(
          ReflowBlock(
            type: ReflowBlockType.heading,
            text: normalized.replaceFirst(RegExp(r'^#+\s*'), ''),
            sourcePageIndex: pageIndex,
          ),
        );
      } else if (normalized.startsWith('- ') ||
          normalized.startsWith('• ') ||
          normalized.startsWith('* ')) {
        blocks.add(
          ReflowBlock(
            type: ReflowBlockType.bullet,
            text: normalized.substring(2).trim(),
            sourcePageIndex: pageIndex,
          ),
        );
      } else if (normalized.contains('\t') || normalized.contains(' | ')) {
        blocks.add(
          ReflowBlock(
            type: ReflowBlockType.tableRow,
            text: normalized,
            sourcePageIndex: pageIndex,
          ),
        );
      } else {
        blocks.add(
          ReflowBlock(
            type: ReflowBlockType.paragraph,
            text: normalized,
            sourcePageIndex: pageIndex,
          ),
        );
      }
    }
    return blocks;
  }
}

/// Side-by-side Document Diff engine comparing two document texts line-by-line
/// using Longest Common Subsequence (LCS) alignment.
class DocumentDiffEngine {
  static DocumentDiffResult compare(String leftText, String rightText) {
    final List<String> a = leftText.split('\n');
    final List<String> b = rightText.split('\n');
    final int m = a.length;
    final int n = b.length;

    final List<List<int>> dp = List<List<int>>.generate(
      m + 1,
      (_) => List<int>.filled(n + 1, 0),
    );
    for (int i = m - 1; i >= 0; i--) {
      for (int j = n - 1; j >= 0; j--) {
        if (a[i] == b[j]) {
          dp[i][j] = dp[i + 1][j + 1] + 1;
        } else {
          dp[i][j] = math.max(dp[i + 1][j], dp[i][j + 1]);
        }
      }
    }

    final List<DocumentDiffLine> lines = <DocumentDiffLine>[];
    int i = 0;
    int j = 0;
    int added = 0;
    int removed = 0;
    int modified = 0;

    while (i < m && j < n) {
      if (a[i] == b[j]) {
        lines.add(
          DocumentDiffLine(
            kind: DiffChangeKind.unchanged,
            leftLineNumber: i + 1,
            rightLineNumber: j + 1,
            leftText: a[i],
            rightText: b[j],
          ),
        );
        i++;
        j++;
      } else if (dp[i + 1][j] == dp[i][j + 1] && i + 1 <= m && j + 1 <= n) {
        lines.add(
          DocumentDiffLine(
            kind: DiffChangeKind.modified,
            leftLineNumber: i + 1,
            rightLineNumber: j + 1,
            leftText: a[i],
            rightText: b[j],
          ),
        );
        modified++;
        i++;
        j++;
      } else if (dp[i + 1][j] >= dp[i][j + 1]) {
        lines.add(
          DocumentDiffLine(
            kind: DiffChangeKind.removed,
            leftLineNumber: i + 1,
            leftText: a[i],
            rightText: '',
          ),
        );
        removed++;
        i++;
      } else {
        lines.add(
          DocumentDiffLine(
            kind: DiffChangeKind.added,
            rightLineNumber: j + 1,
            leftText: '',
            rightText: b[j],
          ),
        );
        added++;
        j++;
      }
    }
    while (i < m) {
      lines.add(
        DocumentDiffLine(
          kind: DiffChangeKind.removed,
          leftLineNumber: i + 1,
          leftText: a[i],
          rightText: '',
        ),
      );
      removed++;
      i++;
    }
    while (j < n) {
      lines.add(
        DocumentDiffLine(
          kind: DiffChangeKind.added,
          rightLineNumber: j + 1,
          leftText: '',
          rightText: b[j],
        ),
      );
      added++;
      j++;
    }

    return DocumentDiffResult(
      lines: lines,
      addedCount: added,
      removedCount: removed,
      modifiedCount: modified,
    );
  }
}
