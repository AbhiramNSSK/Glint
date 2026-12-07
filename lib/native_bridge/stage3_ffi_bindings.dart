import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:ffi/ffi.dart' as pkg_ffi;

/// C-ABI struct matching `DocSuiteDigestResult` in `native/docsuite_stage3.h`.
final class NativeDigestResult extends ffi.Struct {
  @ffi.Array<ffi.Uint8>(32)
  external ffi.Array<ffi.Uint8> sha256;

  @ffi.Int32()
  external int status;
}

/// C-ABI struct matching `DocSuiteSignatureResult` in `native/docsuite_stage3.h`.
final class NativeSignatureResult extends ffi.Struct {
  @ffi.Array<ffi.Uint8>(512)
  external ffi.Array<ffi.Uint8> signature;

  @ffi.Int32()
  external int signatureLength;

  @ffi.Int32()
  external int algorithmCode;

  @ffi.Int32()
  external int status;
}

typedef _PdfOpenNative = ffi.Pointer<ffi.Void> Function(ffi.Pointer<pkg_ffi.Utf8>);
typedef _PdfOpenDart = ffi.Pointer<ffi.Void> Function(ffi.Pointer<pkg_ffi.Utf8>);

typedef _PdfCloseNative = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef _PdfCloseDart = void Function(ffi.Pointer<ffi.Void>);

typedef _PdfPageCountNative = ffi.Int32 Function(ffi.Pointer<ffi.Void>);
typedef _PdfPageCountDart = int Function(ffi.Pointer<ffi.Void>);

typedef _PdfRenderTileNative = ffi.Int32 Function(
  ffi.Pointer<ffi.Void>,
  ffi.Int32,
  ffi.Int32,
  ffi.Int32,
  ffi.Int32,
  ffi.Float,
  ffi.Pointer<ffi.Uint8>,
  ffi.Pointer<ffi.Void>,
);
typedef _PdfRenderTileDart = int Function(
  ffi.Pointer<ffi.Void>,
  int,
  int,
  int,
  int,
  double,
  ffi.Pointer<ffi.Uint8>,
  ffi.Pointer<ffi.Void>,
);

typedef _MmapOpenNative = ffi.Pointer<ffi.Void> Function(
  ffi.Pointer<pkg_ffi.Utf8>,
  ffi.Pointer<ffi.Size>,
);
typedef _MmapOpenDart = ffi.Pointer<ffi.Void> Function(
  ffi.Pointer<pkg_ffi.Utf8>,
  ffi.Pointer<ffi.Size>,
);

typedef _MmapCloseNative = ffi.Void Function(ffi.Pointer<ffi.Void>, ffi.Size);
typedef _MmapCloseDart = void Function(ffi.Pointer<ffi.Void>, int);

typedef _ExtractXmlNative = ffi.Int32 Function(
  ffi.Pointer<pkg_ffi.Utf8>,
  ffi.Size,
  ffi.Pointer<pkg_ffi.Utf8>,
  ffi.Int32,
);
typedef _ExtractXmlDart = int Function(
  ffi.Pointer<pkg_ffi.Utf8>,
  int,
  ffi.Pointer<pkg_ffi.Utf8>,
  int,
);

typedef _Sha256ByteRangeNative = NativeDigestResult Function(
  ffi.Pointer<ffi.Uint8>,
  ffi.Size,
  ffi.Size,
  ffi.Size,
  ffi.Size,
  ffi.Size,
);
typedef _Sha256ByteRangeDart = NativeDigestResult Function(
  ffi.Pointer<ffi.Uint8>,
  int,
  int,
  int,
  int,
  int,
);

typedef _SignPkcs12Native = NativeSignatureResult Function(
  ffi.Pointer<ffi.Uint8>,
  ffi.Pointer<ffi.Uint8>,
  ffi.Size,
  ffi.Int32,
);
typedef _SignPkcs12Dart = NativeSignatureResult Function(
  ffi.Pointer<ffi.Uint8>,
  ffi.Pointer<ffi.Uint8>,
  int,
  int,
);

/// `dart:ffi` bindings to Stage 3 native C++17 engines:
/// PDFium tile renderer, POSIX `mmap` + `pugixml` Office reader, and MbedTLS signing.
class Stage3FfiBindings {
  Stage3FfiBindings(ffi.DynamicLibrary library)
      : pdfOpen = library
            .lookupFunction<_PdfOpenNative, _PdfOpenDart>('docsuite_pdf_open'),
        pdfClose = library
            .lookupFunction<_PdfCloseNative, _PdfCloseDart>('docsuite_pdf_close'),
        pdfPageCount = library
            .lookupFunction<_PdfPageCountNative, _PdfPageCountDart>('docsuite_pdf_page_count'),
        pdfRenderTileRgba = library
            .lookupFunction<_PdfRenderTileNative, _PdfRenderTileDart>('docsuite_pdf_render_tile_rgba'),
        mmapOpen = library
            .lookupFunction<_MmapOpenNative, _MmapOpenDart>('docsuite_mmap_open'),
        mmapClose = library
            .lookupFunction<_MmapCloseNative, _MmapCloseDart>('docsuite_mmap_close'),
        officeExtractXmlText = library
            .lookupFunction<_ExtractXmlNative, _ExtractXmlDart>('docsuite_office_extract_xml_text'),
        sha256ByteRange = library
            .lookupFunction<_Sha256ByteRangeNative, _Sha256ByteRangeDart>('docsuite_sha256_byterange'),
        signPkcs12Digest = library
            .lookupFunction<_SignPkcs12Native, _SignPkcs12Dart>('docsuite_sign_pkcs12_digest');

  final _PdfOpenDart pdfOpen;
  final _PdfCloseDart pdfClose;
  final _PdfPageCountDart pdfPageCount;
  final _PdfRenderTileDart pdfRenderTileRgba;
  final _MmapOpenDart mmapOpen;
  final _MmapCloseDart mmapClose;
  final _ExtractXmlDart officeExtractXmlText;
  final _Sha256ByteRangeDart sha256ByteRange;
  final _SignPkcs12Dart signPkcs12Digest;

  static Stage3FfiBindings? tryLoad({String? overridePath}) {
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
      return Stage3FfiBindings(lib);
    } catch (_) {
      return null;
    }
  }
}
