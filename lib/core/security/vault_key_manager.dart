import 'dart:math';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages the 256-bit AES key used by SQLCipher and encrypted cloud sync.
/// On Android, requests hardware-backed Keystore wrapping via MethodChannel;
/// falls back to persisted CSPRNG key material in headless tests.
class VaultKeyManager {
  VaultKeyManager({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.adoberival.docsuite/security');

  static const String _fallbackKeyPref = 'docsuite.sqlcipher.fallback_hex_key.v1';
  final MethodChannel _channel;

  Future<String> getOrCreateDatabaseHexKey() async {
    try {
      final String? hardwareKey =
          await _channel.invokeMethod<String>('getOrCreateSqlCipherKey');
      if (hardwareKey != null && hardwareKey.length == 64) {
        return hardwareKey;
      }
    } catch (_) {
      // Fallback for unit/desktop tests where Android Keystore is unavailable.
    }

    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? existing = prefs.getString(_fallbackKeyPref);
      if (existing != null && existing.length == 64) {
        return existing;
      }
      final String generated = _generateHexKey32Bytes();
      await prefs.setString(_fallbackKeyPref, generated);
      return generated;
    } catch (_) {
      return _generateHexKey32Bytes();
    }
  }

  static String _generateHexKey32Bytes() {
    final Random rng = Random.secure();
    final Uint8List bytes = Uint8List(32);
    for (int i = 0; i < bytes.length; i++) {
      bytes[i] = rng.nextInt(256);
    }
    return bytes
        .map((int b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
  }
}
