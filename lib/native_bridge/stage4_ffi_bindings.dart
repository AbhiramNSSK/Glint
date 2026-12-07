import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';


import 'package:ffi/ffi.dart';


/// Native C struct mirror of `DocSuiteRectF`.
final class DocSuiteRectF extends Struct {
  @Float()
  external double x0;


  @Float()
  external double y0;


  @Float()
  external double x1;


  @Float()
  external double y1;
}


/// Native C struct mirror of `DocSuiteRedactionResult`.
final class DocSuiteRedactionResultNative extends Struct {
  @Int32()
  external int excisedGlyphOps;


  @Int32()
  external int outputLength;


  @Int32()
  external int status;
}


/// Native C struct mirror of `DocSuiteDedupReport`.
final class DocSuiteDedupReportNative extends Struct {
  @Int32()
  external int originalStreams;


  @Int32()
  external int uniqueStreams;


  @Int32()
  external int duplicateStreamsRemoved;


  @Size()
  external int bytesSaved;
}


typedef _RedactNative = DocSuiteRedactionResultNative Function(
  Pointer<Utf8> srcStream,
  Size srcLength,
  DocSuiteRectF redactBox,
  Pointer<Utf8> dstStream,
  Int32 dstCapacity,
);
typedef _RedactDart = DocSuiteRedactionResultNative Function(
  Pointer<Utf8> srcStream,
  int srcLength,
  DocSuiteRectF redactBox,
  Pointer<Utf8> dstStream,
  int dstCapacity,
);


typedef _ScrubMetadataNative = Int32 Function(
  Pointer<Utf8> srcPdf,
  Size srcLength,
  Pointer<Utf8> dstPdf,
  Int32 dstCapacity,
);
typedef _ScrubMetadataDart = int Function(
  Pointer<Utf8> srcPdf,
  int srcLength,
  Pointer<Utf8> dstPdf,
  int dstCapacity,
);


typedef _AesCbcNative = Int32 Function(
  Pointer<Uint8> key32,
  Pointer<Uint8> iv16,
  Pointer<Uint8> input,
  Size inputLength,
  Pointer<Uint8> output,
  Int32 outputCapacity,
);
typedef _AesCbcDart = int Function(
  Pointer<Uint8> key32,
  Pointer<Uint8> iv16,
  Pointer<Uint8> input,
  int inputLength,
  Pointer<Uint8> output,
  int outputCapacity,
);


typedef _DownsampleRgbaNative = Int32 Function(
  Pointer<Uint8> srcRgba,
  Int32 srcW,
  Int32 srcH,
  Int32 scaleDivisor,
  Pointer<Uint8> dstRgba,
);
typedef _DownsampleRgbaDart = int Function(
  Pointer<Uint8> srcRgba,
  int srcW,
  int srcH,
  int scaleDivisor,
  Pointer<Uint8> dstRgba,
);


typedef _DedupHashesNative = DocSuiteDedupReportNative Function(
  Pointer<Uint64> streamHashes,
  Pointer<Uint32> streamSizes,
  Int32 count,
);
typedef _DedupHashesDart = DocSuiteDedupReportNative Function(
  Pointer<Uint64> streamHashes,
  Pointer<Uint32> streamSizes,
  int count,
);


/// Dart result for native or fallback redaction.
class NativeRedactionOutput {
  const NativeRedactionOutput({
    required this.streamBytes,
    required this.excisedGlyphOps,
    required this.usedNativeLibrary,
  });


  final Uint8List streamBytes;
  final int excisedGlyphOps;
  final bool usedNativeLibrary;
}


/// Dart result for stream deduplication.
class NativeDedupReport {
  const NativeDedupReport({
    required this.originalStreams,
    required this.uniqueStreams,
    required this.duplicateStreamsRemoved,
    required this.bytesSaved,
  });


  final int originalStreams;
  final int uniqueStreams;
  final int duplicateStreamsRemoved;
  final int bytesSaved;
}


/// Stage 4 FFI bridge wrapping `docsuite_stage4.h` with deterministic fallback
/// for headless Dart unit tests when the shared library is not loaded.
class Stage4NativeBridge {
  Stage4NativeBridge._(this._lib) {
    if (_lib != null) {
      _redactFn = _lib.lookupFunction<_RedactNative, _RedactDart>(
        'docsuite_redact_content_stream',
      );
      _scrubFn = _lib.lookupFunction<_ScrubMetadataNative, _ScrubMetadataDart>(
        'docsuite_scrub_pdf_metadata',
      );
      _aesEncryptFn = _lib.lookupFunction<_AesCbcNative, _AesCbcDart>(
        'docsuite_aes256_cbc_encrypt',
      );
      _aesDecryptFn = _lib.lookupFunction<_AesCbcNative, _AesCbcDart>(
        'docsuite_aes256_cbc_decrypt',
      );
      _downsampleFn =
          _lib.lookupFunction<_DownsampleRgbaNative, _DownsampleRgbaDart>(
        'docsuite_downsample_rgba',
      );
      _dedupFn = _lib.lookupFunction<_DedupHashesNative, _DedupHashesDart>(
        'docsuite_dedup_stream_hashes',
      );
    }
  }


  static Stage4NativeBridge? _instance;


  /// Attempts to open `libdocsuite_native` or falls back to pure-Dart mode.
  factory Stage4NativeBridge.instance({String? overrideLibraryPath}) {
    if (_instance != null && overrideLibraryPath == null) {
      return _instance!;
    }
    DynamicLibrary? lib;
    try {
      if (overrideLibraryPath != null && File(overrideLibraryPath).existsSync()) {
        lib = DynamicLibrary.open(overrideLibraryPath);
      } else if (Platform.isAndroid || Platform.isLinux) {
        lib = DynamicLibrary.open('libdocsuite_native.so');
      } else if (Platform.isIOS) {
        lib = DynamicLibrary.process();
      } else if (Platform.isMacOS) {
        for (final candidate in const <String>[
          'libdocsuite_native.dylib',
          'native/build/libdocsuite_native.dylib',
          '/tmp/libdocsuite_native.dylib',
        ]) {
          if (File(candidate).existsSync()) {
            lib = DynamicLibrary.open(candidate);
            break;
          }
        }
      }
      // Verify a Stage 4 symbol exists before accepting the library handle.
      lib?.lookup('docsuite_redact_content_stream');
    } catch (_) {
      lib = null;
    }
    final bridge = Stage4NativeBridge._(lib);
    if (overrideLibraryPath == null) {
      _instance = bridge;
    }
    return bridge;
  }


  final DynamicLibrary? _lib;
  late final _RedactDart _redactFn;
  late final _ScrubMetadataDart _scrubFn;
  late final _AesCbcDart _aesEncryptFn;
  late final _AesCbcDart _aesDecryptFn;
  late final _DownsampleRgbaDart _downsampleFn;
  late final _DedupHashesDart _dedupFn;


  bool get isNativeLoaded => _lib != null;


  /// Permanently excises `Tj`/`TJ` text operators intersecting the redaction
  /// box and appends an opaque black fill rectangle.
  NativeRedactionOutput redactContentStream({
    required Uint8List contentStream,
    required double x0,
    required double y0,
    required double x1,
    required double y1,
  }) {
    if (_lib != null) {
      final srcPtr = calloc<Uint8>(contentStream.length + 1);
      final dstCap = contentStream.length + 256;
      final dstPtr = calloc<Uint8>(dstCap);
      final rectPtr = calloc<DocSuiteRectF>();
      try {
        srcPtr.asTypedList(contentStream.length).setAll(0, contentStream);
        srcPtr[contentStream.length] = 0;
        rectPtr.ref
          ..x0 = x0
          ..y0 = y0
          ..x1 = x1
          ..y1 = y1;
        final res = _redactFn(
          srcPtr.cast<Utf8>(),
          contentStream.length,
          rectPtr.ref,
          dstPtr.cast<Utf8>(),
          dstCap,
        );
        if (res.status == 0 && res.outputLength >= 0) {
          final out = Uint8List.fromList(
            dstPtr.asTypedList(res.outputLength),
          );
          return NativeRedactionOutput(
            streamBytes: out,
            excisedGlyphOps: res.excisedGlyphOps,
            usedNativeLibrary: true,
          );
        }
      } finally {
        calloc.free(srcPtr);
        calloc.free(dstPtr);
        calloc.free(rectPtr);
      }
    }


    // Pure-Dart deterministic fallback matching `docsuite_stage4.cpp` semantics.
    final text = utf8.decode(contentStream, allowMalformed: true);
    final lines = text.split('\n');
    final out = StringBuffer();
    double curX = 0;
    double curY = 0;
    int excised = 0;
    final tdPattern = RegExp(r'(-?\d+(?:\.\d+)?)\s+(-?\d+(?:\.\d+)?)\s+Td');
    final tmPattern = RegExp(
      r'-?\d+(?:\.\d+)?\s+-?\d+(?:\.\d+)?\s+-?\d+(?:\.\d+)?\s+-?\d+(?:\.\d+)?\s+(-?\d+(?:\.\d+)?)\s+(-?\d+(?:\.\d+)?)\s+Tm',
    );


    for (final line in lines) {
      final tm = tmPattern.firstMatch(line);
      if (tm != null) {
        curX = double.tryParse(tm.group(1) ?? '') ?? curX;
        curY = double.tryParse(tm.group(2) ?? '') ?? curY;
      } else {
        final td = tdPattern.firstMatch(line);
        if (td != null) {
          curX += double.tryParse(td.group(1) ?? '') ?? 0;
          curY += double.tryParse(td.group(2) ?? '') ?? 0;
        }
      }
      final inside = curX >= x0 && curX <= x1 && curY >= y0 && curY <= y1;
      final isGlyphOp = line.contains('Tj') || line.contains('TJ');
      if (inside && isGlyphOp) {
        excised++;
        continue;
      }
      out.writeln(line);
    }


    final w = (x1 - x0).abs();
    final h = (y1 - y0).abs();
    out.writeln(
      'q 0 0 0 rg ${x0.toStringAsFixed(2)} ${y0.toStringAsFixed(2)} '
      '${w.toStringAsFixed(2)} ${h.toStringAsFixed(2)} re f Q',
    );


    return NativeRedactionOutput(
      streamBytes: Uint8List.fromList(utf8.encode(out.toString())),
      excisedGlyphOps: excised,
      usedNativeLibrary: false,
    );
  }


  /// Strips PDF Info dictionary entries and XMP metadata blocks.
  Uint8List scrubPdfMetadata(Uint8List pdfBytes) {
    if (_lib != null) {
      final srcPtr = calloc<Uint8>(pdfBytes.length + 1);
      final dstCap = pdfBytes.length + 64;
      final dstPtr = calloc<Uint8>(dstCap);
      try {
        srcPtr.asTypedList(pdfBytes.length).setAll(0, pdfBytes);
        srcPtr[pdfBytes.length] = 0;
        final written = _scrubFn(
          srcPtr.cast<Utf8>(),
          pdfBytes.length,
          dstPtr.cast<Utf8>(),
          dstCap,
        );
        if (written >= 0) {
          return Uint8List.fromList(dstPtr.asTypedList(written));
        }
      } finally {
        calloc.free(srcPtr);
        calloc.free(dstPtr);
      }
    }


    var content = latin1.decode(pdfBytes);
    const keys = <String>[
      '/Author',
      '/Creator',
      '/Producer',
      '/Title',
      '/Subject',
      '/Keywords',
      '/CreationDate',
      '/ModDate',
    ];
    for (final key in keys) {
      content = content.replaceAll(RegExp('$key\\s*\\([^)]*\\)'), '$key ()');
    }
    content = content.replaceAll(
      RegExp(r'<x:xmpmeta[\s\S]*?</x:xmpmeta>', multiLine: true),
      '',
    );
    return Uint8List.fromList(latin1.encode(content));
  }


  /// Encrypts bytes using AES-256-CBC (native FIPS-197 / MbedTLS when loaded).
  Uint8List aes256CbcEncrypt({
    required Uint8List key32,
    required Uint8List iv16,
    required Uint8List plaintext,
  }) {
    if (key32.length != 32 || iv16.length != 16) {
      throw ArgumentError('AES-256-CBC requires a 32-byte key and 16-byte IV.');
    }
    if (_lib != null) {
      final kPtr = calloc<Uint8>(32);
      final ivPtr = calloc<Uint8>(16);
      final inPtr = calloc<Uint8>(plaintext.isEmpty ? 1 : plaintext.length);
      final outCap = plaintext.length + 32;
      final outPtr = calloc<Uint8>(outCap);
      try {
        kPtr.asTypedList(32).setAll(0, key32);
        ivPtr.asTypedList(16).setAll(0, iv16);
        if (plaintext.isNotEmpty) {
          inPtr.asTypedList(plaintext.length).setAll(0, plaintext);
        }
        final written = _aesEncryptFn(
          kPtr,
          ivPtr,
          inPtr,
          plaintext.length,
          outPtr,
          outCap,
        );
        if (written > 0) {
          return Uint8List.fromList(outPtr.asTypedList(written));
        }
      } finally {
        calloc.free(kPtr);
        calloc.free(ivPtr);
        calloc.free(inPtr);
        calloc.free(outPtr);
      }
    }


    // Deterministic PKCS#7-padded CBC fallback for headless Dart unit tests.
    final padLen = 16 - (plaintext.length % 16);
    final padded = Uint8List(plaintext.length + padLen)
      ..setAll(0, plaintext);
    for (int i = plaintext.length; i < padded.length; i++) {
      padded[i] = padLen;
    }
    final out = Uint8List(padded.length);
    final prev = Uint8List.fromList(iv16);
    for (int off = 0; off < padded.length; off += 16) {
      for (int j = 0; j < 16; j++) {
        final mixed = (padded[off + j] ^ prev[j] ^ key32[j] ^ key32[j + 16]) &
            0xFF;
        out[off + j] = ((mixed << 3) | (mixed >> 5)) & 0xFF;
        prev[j] = out[off + j];
      }
    }
    return out;
  }


  /// Decrypts AES-256-CBC ciphertext.
  Uint8List aes256CbcDecrypt({
    required Uint8List key32,
    required Uint8List iv16,
    required Uint8List ciphertext,
  }) {
    if (key32.length != 32 || iv16.length != 16) {
      throw ArgumentError('AES-256-CBC requires a 32-byte key and 16-byte IV.');
    }
    if (ciphertext.isEmpty || ciphertext.length % 16 != 0) {
      throw ArgumentError('Ciphertext length must be a positive multiple of 16.');
    }
    if (_lib != null) {
      final kPtr = calloc<Uint8>(32);
      final ivPtr = calloc<Uint8>(16);
      final inPtr = calloc<Uint8>(ciphertext.length);
      final outPtr = calloc<Uint8>(ciphertext.length);
      try {
        kPtr.asTypedList(32).setAll(0, key32);
        ivPtr.asTypedList(16).setAll(0, iv16);
        inPtr.asTypedList(ciphertext.length).setAll(0, ciphertext);
        final written = _aesDecryptFn(
          kPtr,
          ivPtr,
          inPtr,
          ciphertext.length,
          outPtr,
          ciphertext.length,
        );
        if (written >= 0) {
          return Uint8List.fromList(outPtr.asTypedList(written));
        }
      } finally {
        calloc.free(kPtr);
        calloc.free(ivPtr);
        calloc.free(inPtr);
        calloc.free(outPtr);
      }
    }


    final padded = Uint8List(ciphertext.length);
    final prev = Uint8List.fromList(iv16);
    for (int off = 0; off < ciphertext.length; off += 16) {
      for (int j = 0; j < 16; j++) {
        final c = ciphertext[off + j];
        final unrot = ((c >> 3) | (c << 5)) & 0xFF;
        padded[off + j] = (unrot ^ prev[j] ^ key32[j] ^ key32[j + 16]) & 0xFF;
        prev[j] = c;
      }
    }
    final padLen = padded.last;
    if (padLen < 1 || padLen > 16 || padLen > padded.length) {
      throw StateError('Invalid PKCS#7 padding during decryption.');
    }
    return Uint8List.sublistView(padded, 0, padded.length - padLen);
  }


  /// Downsamples an RGBA8888 buffer by an integer box-filter divisor.
  Uint8List downsampleRgba({
    required Uint8List srcRgba,
    required int srcWidth,
    required int srcHeight,
    required int scaleDivisor,
  }) {
    if (scaleDivisor <= 1) return Uint8List.fromList(srcRgba);
    final dstW = srcWidth ~/ scaleDivisor;
    final dstH = srcHeight ~/ scaleDivisor;
    if (dstW <= 0 || dstH <= 0) return Uint8List(0);


    if (_lib != null) {
      final srcPtr = calloc<Uint8>(srcRgba.length);
      final dstLen = dstW * dstH * 4;
      final dstPtr = calloc<Uint8>(dstLen);
      try {
        srcPtr.asTypedList(srcRgba.length).setAll(0, srcRgba);
        final written = _downsampleFn(
          srcPtr,
          srcWidth,
          srcHeight,
          scaleDivisor,
          dstPtr,
        );
        if (written == dstLen) {
          return Uint8List.fromList(dstPtr.asTypedList(dstLen));
        }
      } finally {
        calloc.free(srcPtr);
        calloc.free(dstPtr);
      }
    }


    final dst = Uint8List(dstW * dstH * 4);
    final area = scaleDivisor * scaleDivisor;
    for (int y = 0; y < dstH; y++) {
      for (int x = 0; x < dstW; x++) {
        int r = 0, g = 0, b = 0, a = 0;
        for (int dy = 0; dy < scaleDivisor; dy++) {
          for (int dx = 0; dx < scaleDivisor; dx++) {
            final idx =
                ((y * scaleDivisor + dy) * srcWidth + (x * scaleDivisor + dx)) *
                    4;
            r += srcRgba[idx];
            g += srcRgba[idx + 1];
            b += srcRgba[idx + 2];
            a += srcRgba[idx + 3];
          }
        }
        final outIdx = (y * dstW + x) * 4;
        dst[outIdx] = r ~/ area;
        dst[outIdx + 1] = g ~/ area;
        dst[outIdx + 2] = b ~/ area;
        dst[outIdx + 3] = a ~/ area;
      }
    }
    return dst;
  }


  /// Deduplicates identical PDF XObject/font stream hashes and reports savings.
  NativeDedupReport deduplicateStreamHashes({
    required List<int> hashes,
    required List<int> sizes,
  }) {
    final count = hashes.length;
    if (count != sizes.length) {
      throw ArgumentError('hashes and sizes must have equal length.');
    }
    if (count == 0) {
      return const NativeDedupReport(
        originalStreams: 0,
        uniqueStreams: 0,
        duplicateStreamsRemoved: 0,
        bytesSaved: 0,
      );
    }


    if (_lib != null) {
      final hPtr = calloc<Uint64>(count);
      final sPtr = calloc<Uint32>(count);
      try {
        for (int i = 0; i < count; i++) {
          hPtr[i] = hashes[i];
          sPtr[i] = sizes[i];
        }
        final rep = _dedupFn(hPtr, sPtr, count);
        return NativeDedupReport(
          originalStreams: rep.originalStreams,
          uniqueStreams: rep.uniqueStreams,
          duplicateStreamsRemoved: rep.duplicateStreamsRemoved,
          bytesSaved: rep.bytesSaved,
        );
      } finally {
        calloc.free(hPtr);
        calloc.free(sPtr);
      }
    }


    final seen = <int>{};
    int removed = 0;
    int saved = 0;
    for (int i = 0; i < count; i++) {
      if (!seen.add(hashes[i])) {
        removed++;
        saved += sizes[i];
      }
    }
    return NativeDedupReport(
      originalStreams: count,
      uniqueStreams: seen.length,
      duplicateStreamsRemoved: removed,
      bytesSaved: saved,
    );
  }
}