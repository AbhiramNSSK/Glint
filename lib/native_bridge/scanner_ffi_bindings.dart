import 'dart:ffi' as ffi;
import 'dart:io';

/// C-ABI struct matching `DocSuitePoint2F` in `native/docsuite_native.h`.
final class NativePoint2F extends ffi.Struct {
  @ffi.Float()
  external double x;

  @ffi.Float()
  external double y;
}

/// C-ABI struct matching `DocSuiteQuadResult` in `native/docsuite_native.h`.
final class NativeQuadResult extends ffi.Struct {
  external NativePoint2F topLeft;
  external NativePoint2F topRight;
  external NativePoint2F bottomRight;
  external NativePoint2F bottomLeft;

  @ffi.Float()
  external double confidence;

  @ffi.Int32()
  external int elapsedMicros;

  @ffi.Int32()
  external int detected;
}

/// C-ABI struct matching `DocSuiteFilterParams` in `native/docsuite_native.h`.
final class NativeFilterParams extends ffi.Struct {
  @ffi.Int32()
  external int mode;

  @ffi.Float()
  external double brightness;

  @ffi.Float()
  external double contrast;

  @ffi.Float()
  external double saturation;
}

/// C-ABI struct matching `DocSuiteBarcodeResult` in `native/docsuite_native.h`.
final class NativeBarcodeResult extends ffi.Struct {
  @ffi.Int32()
  external int found;

  @ffi.Int32()
  external int formatCode;

  @ffi.Int32()
  external int textLength;

  @ffi.Array<ffi.Uint8>(1024)
  external ffi.Array<ffi.Uint8> text;
}

// Native function typedefs
typedef _ArenaAllocNative = ffi.Pointer<ffi.Uint8> Function(ffi.Size, ffi.Size);
typedef _ArenaAllocDart = ffi.Pointer<ffi.Uint8> Function(int, int);

typedef _ArenaFreeNative = ffi.Void Function(ffi.Pointer<ffi.Uint8>);
typedef _ArenaFreeDart = void Function(ffi.Pointer<ffi.Uint8>);

typedef _CancelCreateNative = ffi.Pointer<ffi.Void> Function();
typedef _CancelCreateDart = ffi.Pointer<ffi.Void> Function();

typedef _CancelVoidNative = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef _CancelVoidDart = void Function(ffi.Pointer<ffi.Void>);

typedef _CancelCheckNative = ffi.Int32 Function(ffi.Pointer<ffi.Void>);
typedef _CancelCheckDart = int Function(ffi.Pointer<ffi.Void>);

typedef _DetectQuadNative = NativeQuadResult Function(
  ffi.Pointer<ffi.Uint8>,
  ffi.Int32,
  ffi.Int32,
  ffi.Pointer<ffi.Void>,
);
typedef _DetectQuadDart = NativeQuadResult Function(
  ffi.Pointer<ffi.Uint8>,
  int,
  int,
  ffi.Pointer<ffi.Void>,
);

typedef _PerspectiveWarpNative = ffi.Int32 Function(
  ffi.Pointer<ffi.Uint8>,
  ffi.Int32,
  ffi.Int32,
  ffi.Pointer<NativePoint2F>,
  ffi.Pointer<ffi.Uint8>,
  ffi.Int32,
  ffi.Int32,
  ffi.Pointer<ffi.Void>,
);
typedef _PerspectiveWarpDart = int Function(
  ffi.Pointer<ffi.Uint8>,
  int,
  int,
  ffi.Pointer<NativePoint2F>,
  ffi.Pointer<ffi.Uint8>,
  int,
  int,
  ffi.Pointer<ffi.Void>,
);

typedef _EstimateDeskewNative = ffi.Float Function(
  ffi.Pointer<ffi.Uint8>,
  ffi.Int32,
  ffi.Int32,
);
typedef _EstimateDeskewDart = double Function(
  ffi.Pointer<ffi.Uint8>,
  int,
  int,
);

typedef _FlattenBookNative = ffi.Int32 Function(
  ffi.Pointer<ffi.Uint8>,
  ffi.Int32,
  ffi.Int32,
  ffi.Float,
  ffi.Pointer<ffi.Uint8>,
  ffi.Pointer<ffi.Void>,
);
typedef _FlattenBookDart = int Function(
  ffi.Pointer<ffi.Uint8>,
  int,
  int,
  double,
  ffi.Pointer<ffi.Uint8>,
  ffi.Pointer<ffi.Void>,
);

typedef _CompositeDuplexNative = ffi.Int32 Function(
  ffi.Pointer<ffi.Uint8>,
  ffi.Int32,
  ffi.Int32,
  ffi.Pointer<ffi.Uint8>,
  ffi.Int32,
  ffi.Int32,
  ffi.Pointer<ffi.Uint8>,
  ffi.Int32,
  ffi.Int32,
);
typedef _CompositeDuplexDart = int Function(
  ffi.Pointer<ffi.Uint8>,
  int,
  int,
  ffi.Pointer<ffi.Uint8>,
  int,
  int,
  ffi.Pointer<ffi.Uint8>,
  int,
  int,
);

typedef _ApplyFilterStripNative = ffi.Int32 Function(
  ffi.Pointer<ffi.Uint8>,
  ffi.Pointer<ffi.Uint8>,
  ffi.Int32,
  ffi.Int32,
  NativeFilterParams,
  ffi.Pointer<ffi.Void>,
);
typedef _ApplyFilterStripDart = int Function(
  ffi.Pointer<ffi.Uint8>,
  ffi.Pointer<ffi.Uint8>,
  int,
  int,
  NativeFilterParams,
  ffi.Pointer<ffi.Void>,
);

typedef _ScanBarcodeNative = NativeBarcodeResult Function(
  ffi.Pointer<ffi.Uint8>,
  ffi.Int32,
  ffi.Int32,
);
typedef _ScanBarcodeDart = NativeBarcodeResult Function(
  ffi.Pointer<ffi.Uint8>,
  int,
  int,
);

/// Low-level `dart:ffi` symbol bindings to `libdocsuite_native`.
class ScannerFfiBindings {
  ScannerFfiBindings(ffi.DynamicLibrary library)
      : arenaAlloc = library
            .lookupFunction<_ArenaAllocNative, _ArenaAllocDart>('docsuite_arena_alloc'),
        arenaFree = library
            .lookupFunction<_ArenaFreeNative, _ArenaFreeDart>('docsuite_arena_free'),
        cancelTokenCreate = library
            .lookupFunction<_CancelCreateNative, _CancelCreateDart>('docsuite_cancel_token_create'),
        cancelTokenCancel = library
            .lookupFunction<_CancelVoidNative, _CancelVoidDart>('docsuite_cancel_token_cancel'),
        cancelTokenIsCancelled = library
            .lookupFunction<_CancelCheckNative, _CancelCheckDart>('docsuite_cancel_token_is_cancelled'),
        cancelTokenDestroy = library
            .lookupFunction<_CancelVoidNative, _CancelVoidDart>('docsuite_cancel_token_destroy'),
        detectDocumentQuad = library
            .lookupFunction<_DetectQuadNative, _DetectQuadDart>('docsuite_detect_document_quad'),
        perspectiveWarpRgba = library
            .lookupFunction<_PerspectiveWarpNative, _PerspectiveWarpDart>('docsuite_perspective_warp_rgba'),
        estimateDeskewAngle = library
            .lookupFunction<_EstimateDeskewNative, _EstimateDeskewDart>('docsuite_estimate_deskew_angle'),
        flattenBookPageRgba = library
            .lookupFunction<_FlattenBookNative, _FlattenBookDart>('docsuite_flatten_book_page_rgba'),
        compositeIdDuplexRgba = library
            .lookupFunction<_CompositeDuplexNative, _CompositeDuplexDart>('docsuite_composite_id_duplex_rgba'),
        applyScanFilterStripRgba = library
            .lookupFunction<_ApplyFilterStripNative, _ApplyFilterStripDart>('docsuite_apply_scan_filter_strip_rgba'),
        scanBarcodeLuma = library
            .lookupFunction<_ScanBarcodeNative, _ScanBarcodeDart>('docsuite_scan_barcode_luma');

  final _ArenaAllocDart arenaAlloc;
  final _ArenaFreeDart arenaFree;
  final _CancelCreateDart cancelTokenCreate;
  final _CancelVoidDart cancelTokenCancel;
  final _CancelCheckDart cancelTokenIsCancelled;
  final _CancelVoidDart cancelTokenDestroy;
  final _DetectQuadDart detectDocumentQuad;
  final _PerspectiveWarpDart perspectiveWarpRgba;
  final _EstimateDeskewDart estimateDeskewAngle;
  final _FlattenBookDart flattenBookPageRgba;
  final _CompositeDuplexDart compositeIdDuplexRgba;
  final _ApplyFilterStripDart applyScanFilterStripRgba;
  final _ScanBarcodeDart scanBarcodeLuma;

  /// Attempts to open the compiled native library. Returns `null` when running
  /// in host unit tests where `libdocsuite_native` is not bundled.
  static ScannerFfiBindings? tryLoad({String? overridePath}) {
    try {
      final ffi.DynamicLibrary lib;
      if (overridePath != null && overridePath.isNotEmpty) {
        lib = ffi.DynamicLibrary.open(overridePath);
      } else if (Platform.isAndroid) {
        lib = ffi.DynamicLibrary.open('libdocsuite_native.so');
      } else if (Platform.isIOS) {
        lib = ffi.DynamicLibrary.process();
      } else if (Platform.isMacOS) {
        lib = ffi.DynamicLibrary.open('libdocsuite_native.dylib');
      } else {
        return null;
      }
      return ScannerFfiBindings(lib);
    } catch (_) {
      return null;
    }
  }
}
