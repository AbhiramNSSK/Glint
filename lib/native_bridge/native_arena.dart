import 'dart:ffi' as ffi;
import 'dart:typed_data';

import 'package:ffi/ffi.dart' as pkg_ffi;

typedef _ArenaAllocFn = ffi.Pointer<ffi.Uint8> Function(int byteLength, int alignment);
typedef _ArenaFreeFn = void Function(ffi.Pointer<ffi.Uint8> ptr);
typedef _CancelCreateFn = ffi.Pointer<ffi.Void> Function();
typedef _CancelFlagFn = void Function(ffi.Pointer<ffi.Void> token);
typedef _CancelCheckFn = int Function(ffi.Pointer<ffi.Void> token);
typedef _CancelDestroyFn = void Function(ffi.Pointer<ffi.Void> token);

/// Zero-copy native heap memory arena backed by C++ `posix_memalign`
/// (64-byte cache-line aligned) so raw `Pointer<Uint8>` buffers can be shared
/// directly with GPU textures (`SurfaceTexture` / `CVPixelBuffer`) without
/// passing byte arrays across Flutter `MethodChannel`s.
class ZeroCopyArenaBuffer {
  ZeroCopyArenaBuffer._({
    required this.pointer,
    required this.byteLength,
    required this.alignment,
    required _ArenaFreeFn freeFn,
  }) : _freeFn = freeFn;

  /// Allocates a 64-byte aligned native buffer. Falls back to `pkg_ffi.calloc`
  /// when running in unit tests without the compiled native shared library.
  factory ZeroCopyArenaBuffer.allocate(
    int byteLength, {
    int alignment = 64,
    _ArenaAllocFn? nativeAlloc,
    _ArenaFreeFn? nativeFree,
  }) {
    if (byteLength <= 0) {
      throw ArgumentError.value(byteLength, 'byteLength', 'Must be > 0');
    }
    if (nativeAlloc != null && nativeFree != null) {
      final ffi.Pointer<ffi.Uint8> ptr = nativeAlloc(byteLength, alignment);
      if (ptr == ffi.nullptr) {
        throw StateError(
          'Native posix_memalign failed to allocate $byteLength bytes',
        );
      }
      return ZeroCopyArenaBuffer._(
        pointer: ptr,
        byteLength: byteLength,
        alignment: alignment,
        freeFn: nativeFree,
      );
    }

    final ffi.Pointer<ffi.Uint8> ptr = pkg_ffi.calloc<ffi.Uint8>(byteLength);
    return ZeroCopyArenaBuffer._(
      pointer: ptr,
      byteLength: byteLength,
      alignment: alignment,
      freeFn: (ffi.Pointer<ffi.Uint8> p) => pkg_ffi.calloc.free(p),
    );
  }

  final ffi.Pointer<ffi.Uint8> pointer;
  final int byteLength;
  final int alignment;
  final _ArenaFreeFn _freeFn;

  bool _disposed = false;
  bool get isDisposed => _disposed;

  /// Raw native heap address for zero-copy GPU texture attachment.
  int get nativeAddress {
    _ensureNotDisposed();
    return pointer.address;
  }

  /// Returns a zero-copy [Uint8List] view directly over the native heap arena.
  Uint8List asTypedList() {
    _ensureNotDisposed();
    return pointer.asTypedList(byteLength);
  }

  /// Copies [source] bytes into this arena without reallocating.
  void copyFrom(Uint8List source) {
    _ensureNotDisposed();
    if (source.length > byteLength) {
      throw RangeError(
        'Source (${source.length}B) exceeds arena capacity (${byteLength}B)',
      );
    }
    asTypedList().setRange(0, source.length, source);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _freeFn(pointer);
  }

  void _ensureNotDisposed() {
    if (_disposed) {
      throw StateError('ZeroCopyArenaBuffer has already been disposed.');
    }
  }
}

/// Lock-free cooperative cancellation token backed by `std::atomic<bool>`
/// on the C++ worker pool to abort in-flight frame/page work immediately.
class NativeCancelToken {
  NativeCancelToken({
    _CancelCreateFn? nativeCreate,
    _CancelFlagFn? nativeCancel,
    _CancelCheckFn? nativeIsCancelled,
    _CancelDestroyFn? nativeDestroy,
  })  : _nativeCancel = nativeCancel,
        _nativeIsCancelled = nativeIsCancelled,
        _nativeDestroy = nativeDestroy,
        _handle = nativeCreate != null ? nativeCreate() : ffi.nullptr;

  final ffi.Pointer<ffi.Void> _handle;
  final _CancelFlagFn? _nativeCancel;
  final _CancelCheckFn? _nativeIsCancelled;
  final _CancelDestroyFn? _nativeDestroy;

  bool _dartCancelled = false;
  bool _disposed = false;

  ffi.Pointer<ffi.Void> get nativeHandle => _disposed ? ffi.nullptr : _handle;

  bool get isCancelled {
    if (_dartCancelled) return true;
    if (!_disposed && _handle != ffi.nullptr && _nativeIsCancelled != null) {
      return _nativeIsCancelled(_handle) != 0;
    }
    return false;
  }

  void cancel() {
    _dartCancelled = true;
    if (!_disposed && _handle != ffi.nullptr && _nativeCancel != null) {
      _nativeCancel(_handle);
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_handle != ffi.nullptr && _nativeDestroy != null) {
      _nativeDestroy(_handle);
    }
  }
}
