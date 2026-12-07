import 'native_arena.dart';
import 'scanner_ffi_bindings.dart';

export 'native_arena.dart';
export 'scanner_ffi_bindings.dart';

/// Singleton facade managing lazy loading of `libdocsuite_native` (OpenCV 4.11.0
/// stripped + ZXing-cpp) to preserve sub-320ms cold start.
class DocSuiteNativeBridge {
  DocSuiteNativeBridge._();

  static final DocSuiteNativeBridge instance = DocSuiteNativeBridge._();

  ScannerFfiBindings? _bindings;
  bool _attemptedLoad = false;

  /// Returns active native bindings if the shared library is loaded.
  ScannerFfiBindings? get bindings {
    if (!_attemptedLoad) {
      _attemptedLoad = true;
      _bindings = ScannerFfiBindings.tryLoad();
    }
    return _bindings;
  }

  bool get isNativeLoaded => bindings != null;

  /// Allows tests or host harnesses to inject a custom dylib/so path.
  bool loadFromPath(String path) {
    _attemptedLoad = true;
    _bindings = ScannerFfiBindings.tryLoad(overridePath: path);
    return _bindings != null;
  }

  ZeroCopyArenaBuffer allocateArena(int byteLength, {int alignment = 64}) {
    final ScannerFfiBindings? b = bindings;
    return ZeroCopyArenaBuffer.allocate(
      byteLength,
      alignment: alignment,
      nativeAlloc: b?.arenaAlloc,
      nativeFree: b?.arenaFree,
    );
  }

  NativeCancelToken createCancelToken() {
    final ScannerFfiBindings? b = bindings;
    return NativeCancelToken(
      nativeCreate: b?.cancelTokenCreate,
      nativeCancel: b?.cancelTokenCancel,
      nativeIsCancelled: b?.cancelTokenIsCancelled,
      nativeDestroy: b?.cancelTokenDestroy,
    );
  }
}
