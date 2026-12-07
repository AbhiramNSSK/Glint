import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';


/// Cloud storage provider target for zero-knowledge encrypted sync.
enum SyncProvider { googleDrive, iCloud, webDav, localBackup }


/// Conflict resolution strategy when both local and remote revisions advance.
enum SyncConflictPolicy { keepBoth, localWins, remoteWins }


/// Sync status of a single document delta.
enum SyncItemState { pending, synced, conflict, failed }


/// Represents an encrypted delta chunk ready for upload or download.
@immutable
class SyncDeltaRecord {
  const SyncDeltaRecord({
    required this.documentId,
    required this.revision,
    required this.contentHash,
    required this.modifiedAtUtc,
    required this.plaintextBytes,
    this.encryptedPayload,
    this.iv16,
    this.state = SyncItemState.pending,
    this.retryCount = 0,
  });


  final String documentId;
  final int revision;
  final String contentHash;
  final DateTime modifiedAtUtc;
  final int plaintextBytes;
  final Uint8List? encryptedPayload;
  final Uint8List? iv16;
  final SyncItemState state;
  final int retryCount;


  SyncDeltaRecord copyWith({
    int? revision,
    String? contentHash,
    DateTime? modifiedAtUtc,
    int? plaintextBytes,
    Uint8List? encryptedPayload,
    Uint8List? iv16,
    SyncItemState? state,
    int? retryCount,
  }) {
    return SyncDeltaRecord(
      documentId: documentId,
      revision: revision ?? this.revision,
      contentHash: contentHash ?? this.contentHash,
      modifiedAtUtc: modifiedAtUtc ?? this.modifiedAtUtc,
      plaintextBytes: plaintextBytes ?? this.plaintextBytes,
      encryptedPayload: encryptedPayload ?? this.encryptedPayload,
      iv16: iv16 ?? this.iv16,
      state: state ?? this.state,
      retryCount: retryCount ?? this.retryCount,
    );
  }
}


/// Summary report returned after running a sync pass.
@immutable
class SyncPassReport {
  const SyncPassReport({
    required this.provider,
    required this.uploadedCount,
    required this.skippedUnchangedCount,
    required this.conflictsResolvedCount,
    required this.encryptedBytesTransferred,
    required this.elapsedMs,
  });


  final SyncProvider provider;
  final int uploadedCount;
  final int skippedUnchangedCount;
  final int conflictsResolvedCount;
  final int encryptedBytesTransferred;
  final int elapsedMs;
}