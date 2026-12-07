import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';


import '../../native_bridge/stage4_ffi_bindings.dart';
import '../editor/data/pdf_editor_engine.dart';
import 'sync_models.dart';


/// Abstract remote transport so Drive, iCloud, WebDAV, and test mocks share
/// the exact same zero-knowledge encrypted delta pipeline.
abstract class EncryptedSyncTransport {
  Future<void> uploadEncryptedBlob({
    required String remoteKey,
    required Uint8List ciphertext,
    required Uint8List iv16,
    required String contentHash,
    required int revision,
  });


  Future<Map<String, String>> fetchRemoteManifest();
}


/// In-memory transport for offline development & unit tests.
class InMemorySyncTransport implements EncryptedSyncTransport {
  final Map<String, Uint8List> blobs = <String, Uint8List>{};
  final Map<String, Uint8List> ivs = <String, Uint8List>{};
  final Map<String, String> manifest = <String, String>{};


  @override
  Future<void> uploadEncryptedBlob({
    required String remoteKey,
    required Uint8List ciphertext,
    required Uint8List iv16,
    required String contentHash,
    required int revision,
  }) async {
    blobs[remoteKey] = Uint8List.fromList(ciphertext);
    ivs[remoteKey] = Uint8List.fromList(iv16);
    manifest[remoteKey] = '$revision:$contentHash';
  }


  @override
  Future<Map<String, String>> fetchRemoteManifest() async {
    return Map<String, String>.from(manifest);
  }
}


/// Module 9: End-to-End Encrypted Delta Cloud Sync Engine.
/// Encrypts every document delta client-side with AES-256-CBC before any
/// bytes leave the device.
class EncryptedSyncEngine extends ChangeNotifier {
  EncryptedSyncEngine({
    required this.provider,
    required EncryptedSyncTransport transport,
    Stage4NativeBridge? bridge,
    this.conflictPolicy = SyncConflictPolicy.keepBoth,
  })  : _transport = transport,
        _bridge = bridge ?? Stage4NativeBridge.instance();


  final SyncProvider provider;
  final EncryptedSyncTransport _transport;
  final Stage4NativeBridge _bridge;
  final SyncConflictPolicy conflictPolicy;


  final Map<String, SyncDeltaRecord> _queue = <String, SyncDeltaRecord>{};
  bool _isSyncing = false;
  SyncPassReport? _lastReport;


  bool get isSyncing => _isSyncing;
  SyncPassReport? get lastReport => _lastReport;
  List<SyncDeltaRecord> get pendingRecords => _queue.values
      .where((r) => r.state == SyncItemState.pending)
      .toList(growable: false);


  /// Stages a document for zero-knowledge encrypted delta upload.
  SyncDeltaRecord enqueueDocument({
    required String documentId,
    required Uint8List plaintextBytes,
    required String vaultPassphrase,
    int revision = 1,
    Uint8List? iv16,
  }) {
    final hash = _computeFnv1aHex(plaintextBytes);
    final key32 = PdfEditorEngine.deriveKey32(vaultPassphrase);
    final iv = iv16 ?? _deriveDeterministicIv(documentId, revision);
    final ciphertext = _bridge.aes256CbcEncrypt(
      key32: key32,
      iv16: iv,
      plaintext: plaintextBytes,
    );


    final record = SyncDeltaRecord(
      documentId: documentId,
      revision: revision,
      contentHash: hash,
      modifiedAtUtc: DateTime.now().toUtc(),
      plaintextBytes: plaintextBytes.length,
      encryptedPayload: ciphertext,
      iv16: iv,
      state: SyncItemState.pending,
    );
    _queue[documentId] = record;
    notifyListeners();
    return record;
  }


  /// Decrypts a downloaded ciphertext blob locally using the vault passphrase.
  Uint8List decryptRemoteBlob({
    required Uint8List ciphertext,
    required Uint8List iv16,
    required String vaultPassphrase,
  }) {
    final key32 = PdfEditorEngine.deriveKey32(vaultPassphrase);
    return _bridge.aes256CbcDecrypt(
      key32: key32,
      iv16: iv16,
      ciphertext: ciphertext,
    );
  }


  /// Executes a delta sync pass: skips unchanged hashes, resolves conflicts
  /// without data loss, and uploads only modified AES-256 blobs.
  Future<SyncPassReport> runSyncPass() async {
    _isSyncing = true;
    notifyListeners();
    final sw = Stopwatch()..start();


    var uploaded = 0;
    var skipped = 0;
    var conflicts = 0;
    var bytesSent = 0;


    try {
      final remoteManifest = await _transport.fetchRemoteManifest();
      final keys = _queue.keys.toList();


      for (final docId in keys) {
        final rec = _queue[docId]!;
        if (rec.state == SyncItemState.synced ||
            rec.encryptedPayload == null ||
            rec.iv16 == null) {
          continue;
        }


        final remoteEntry = remoteManifest[docId];
        final localEntry = '${rec.revision}:${rec.contentHash}';


        if (remoteEntry == localEntry) {
          _queue[docId] = rec.copyWith(state: SyncItemState.synced);
          skipped++;
          continue;
        }


        var targetKey = docId;
        if (remoteEntry != null && !remoteEntry.endsWith(':${rec.contentHash}')) {
          conflicts++;
          if (conflictPolicy == SyncConflictPolicy.keepBoth) {
            targetKey = '${docId}_conflict_r${rec.revision}';
          } else if (conflictPolicy == SyncConflictPolicy.remoteWins) {
            _queue[docId] = rec.copyWith(state: SyncItemState.synced);
            skipped++;
            continue;
          }
        }


        await _transport.uploadEncryptedBlob(
          remoteKey: targetKey,
          ciphertext: rec.encryptedPayload!,
          iv16: rec.iv16!,
          contentHash: rec.contentHash,
          revision: rec.revision,
        );
        bytesSent += rec.encryptedPayload!.length;
        uploaded++;
        _queue[docId] = rec.copyWith(state: SyncItemState.synced);
      }
    } finally {
      sw.stop();
      _isSyncing = false;
    }


    final report = SyncPassReport(
      provider: provider,
      uploadedCount: uploaded,
      skippedUnchangedCount: skipped,
      conflictsResolvedCount: conflicts,
      encryptedBytesTransferred: bytesSent,
      elapsedMs: sw.elapsedMilliseconds,
    );
    _lastReport = report;
    notifyListeners();
    return report;
  }


  static Uint8List _deriveDeterministicIv(String docId, int revision) {
    final iv = Uint8List(16);
    var seed = revision * 2654435761;
    for (int i = 0; i < docId.length; i++) {
      seed = ((seed * 31) ^ docId.codeUnitAt(i)) & 0xFFFFFFFF;
    }
    for (int i = 0; i < 16; i++) {
      seed = ((seed * 1103515245) + 12345) & 0x7FFFFFFF;
      iv[i] = (seed >> 16) & 0xFF;
    }
    return iv;
  }


  static String _computeFnv1aHex(Uint8List data) {
    var h = 0x811C9DC5;
    for (final b in data) {
      h ^= b;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h.toRadixString(16).padLeft(8, '0');
  }
}