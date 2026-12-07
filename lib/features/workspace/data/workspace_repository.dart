import 'dart:convert';

import 'package:drift/drift.dart';

import 'workspace_database.dart';

/// Repository managing AES-256 SQLCipher documents, FTS5 search, smart
/// auto-naming templates (`Scan_{YYYY-MM-DD}_{Counter}`), non-destructive delta
/// undo stacks, and 30-day Trash Bin lifecycle.
class WorkspaceRepository {
  WorkspaceRepository(this._db);

  final WorkspaceDatabase _db;

  static const Duration trashRetentionPeriod = Duration(days: 30);

  /// Formats smart auto-naming templates like `Scan_{YYYY-MM-DD}_{Counter}`.
  static String formatAutoName({
    String template = 'Scan_{YYYY-MM-DD}_{Counter}',
    required DateTime timestamp,
    required int counter,
  }) {
    final String yyyy = timestamp.year.toString().padLeft(4, '0');
    final String mm = timestamp.month.toString().padLeft(2, '0');
    final String dd = timestamp.day.toString().padLeft(2, '0');
    final String cnt = counter.toString().padLeft(3, '0');

    return template
        .replaceAll('{YYYY-MM-DD}', '$yyyy-$mm-$dd')
        .replaceAll('{YYYY}', yyyy)
        .replaceAll('{MM}', mm)
        .replaceAll('{DD}', dd)
        .replaceAll('{Counter}', cnt);
  }

  Future<String> nextAutoScanName({
    String template = 'Scan_{YYYY-MM-DD}_{Counter}',
    DateTime? now,
  }) async {
    final DateTime ts = now ?? DateTime.now();
    final List<Document> all = await _db.select(_db.documents).get();
    final int nextCounter = all.length + 1;
    return formatAutoName(template: template, timestamp: ts, counter: nextCounter);
  }

  Future<void> upsertDocument({
    required String id,
    String? folderId,
    required String title,
    required String filePath,
    required String mimeType,
    required String fileExt,
    required int sizeBytes,
    int pageCount = 1,
    List<String> tags = const <String>[],
    Uint8List? thumbnailWebp,
    String fullTextForFts = '',
    bool isVaultProtected = false,
    String syncState = 'localOnly',
    String? cloudFileId,
  }) async {
    final int now = DateTime.now().millisecondsSinceEpoch;
    await _db.into(_db.documents).insertOnConflictUpdate(
          DocumentsCompanion(
            id: Value<String>(id),
            folderId: Value<String?>(folderId),
            title: Value<String>(title),
            filePath: Value<String>(filePath),
            mimeType: Value<String>(mimeType),
            fileExt: Value<String>(fileExt),
            sizeBytes: Value<int>(sizeBytes),
            pageCount: Value<int>(pageCount),
            tagsJson: Value<String>(jsonEncode(tags)),
            thumbnailWebp: Value<Uint8List?>(thumbnailWebp),
            syncState: Value<String>(syncState),
            cloudFileId: Value<String?>(cloudFileId),
            isVaultProtected: Value<bool>(isVaultProtected),
            createdAtMs: Value<int>(now),
            updatedAtMs: Value<int>(now),
            deletedAtMs: const Value<int?>(null),
          ),
        );

    await _db.upsertFtsDocument(
      docId: id,
      title: title,
      bodyText: fullTextForFts,
      tags: tags.join(' '),
    );
  }

  Future<void> createFolder({
    required String id,
    required String name,
    String? parentId,
    int colorHex = 0xFF0284C7,
  }) async {
    await _db.into(_db.folders).insertOnConflictUpdate(
          FoldersCompanion(
            id: Value<String>(id),
            name: Value<String>(name),
            parentId: Value<String?>(parentId),
            colorHex: Value<int>(colorHex),
            createdAtMs: Value<int>(DateTime.now().millisecondsSinceEpoch),
          ),
        );
  }

  Stream<List<Folder>> watchFolders() {
    return (_db.select(_db.folders)
          ..orderBy(<OrderingTerm Function(Folders)>[
            (Folders f) => OrderingTerm.asc(f.name),
          ]))
        .watch();
  }

  Stream<List<Document>> watchActiveDocuments({String? folderId}) {
    final SimpleSelectStatement<$DocumentsTable, Document> query =
        _db.select(_db.documents)
          ..where(($DocumentsTable d) => d.deletedAtMs.isNull());
    if (folderId != null) {
      query.where(($DocumentsTable d) => d.folderId.equals(folderId));
    }
    query.orderBy(<OrderingTerm Function(Documents)>[
      (Documents d) => OrderingTerm.desc(d.updatedAtMs),
    ]);
    return query.watch();
  }

  Stream<List<Document>> watchTrashDocuments() {
    return (_db.select(_db.documents)
          ..where(($DocumentsTable d) => d.deletedAtMs.isNotNull())
          ..orderBy(<OrderingTerm Function(Documents)>[
            (Documents d) => OrderingTerm.desc(d.deletedAtMs),
          ]))
        .watch();
  }

  Future<List<Document>> listActiveDocuments() {
    return (_db.select(_db.documents)
          ..where(($DocumentsTable d) => d.deletedAtMs.isNull())
          ..orderBy(<OrderingTerm Function(Documents)>[
            (Documents d) => OrderingTerm.desc(d.updatedAtMs),
          ]))
        .get();
  }

  Future<Document?> getDocumentById(String id) {
    return (_db.select(_db.documents)
          ..where(($DocumentsTable d) => d.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> moveToTrash(String docId, {int? deletedAtMs}) async {
    final int ts = deletedAtMs ?? DateTime.now().millisecondsSinceEpoch;
    await (_db.update(_db.documents)
          ..where(($DocumentsTable d) => d.id.equals(docId)))
        .write(DocumentsCompanion(deletedAtMs: Value<int?>(ts)));
  }

  Future<void> restoreFromTrash(String docId) async {
    await (_db.update(_db.documents)
          ..where(($DocumentsTable d) => d.id.equals(docId)))
        .write(const DocumentsCompanion(deletedAtMs: Value<int?>(null)));
  }

  /// Permanently purges Trash Bin items older than 30 days.
  Future<int> purgeExpiredTrash({DateTime? now}) async {
    final int cutoffMs = (now ?? DateTime.now())
        .subtract(trashRetentionPeriod)
        .millisecondsSinceEpoch;
    final List<Document> expired = await (_db.select(_db.documents)
          ..where(
            ($DocumentsTable d) =>
                d.deletedAtMs.isNotNull() &
                d.deletedAtMs.isSmallerOrEqualValue(cutoffMs),
          ))
        .get();

    for (final Document doc in expired) {
      await _db.customStatement(
        'DELETE FROM document_fts WHERE doc_id = ?;',
        <Object>[doc.id],
      );
      await (_db.delete(_db.documents)
            ..where(($DocumentsTable d) => d.id.equals(doc.id)))
          .go();
    }
    return expired.length;
  }

  /// Appends a non-destructive command-pattern delta entry and invalidates
  /// any previously undone redo branch for [documentId].
  Future<void> pushDeltaUndo({
    required String documentId,
    required String actionType,
    required Map<String, dynamic> forwardDelta,
    required Map<String, dynamic> inverseDelta,
  }) async {
    await (_db.delete(_db.deltaUndoLogs)
          ..where(
            ($DeltaUndoLogsTable t) =>
                t.documentId.equals(documentId) & t.isUndone.equals(true),
          ))
        .go();

    await _db.into(_db.deltaUndoLogs).insert(
          DeltaUndoLogsCompanion.insert(
            documentId: documentId,
            actionType: actionType,
            forwardDeltaJson: jsonEncode(forwardDelta),
            inverseDeltaJson: jsonEncode(inverseDelta),
            createdAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }

  Future<DeltaUndoLog?> undoLastDelta(String documentId) async {
    final List<DeltaUndoLog> rows = await (_db.select(_db.deltaUndoLogs)
          ..where(
            ($DeltaUndoLogsTable t) =>
                t.documentId.equals(documentId) & t.isUndone.equals(false),
          )
          ..orderBy(<OrderingTerm Function(DeltaUndoLogs)>[
            (DeltaUndoLogs t) => OrderingTerm.desc(t.id),
          ])
          ..limit(1))
        .get();
    if (rows.isEmpty) return null;
    final DeltaUndoLog item = rows.first;
    await (_db.update(_db.deltaUndoLogs)
          ..where(($DeltaUndoLogsTable t) => t.id.equals(item.id)))
        .write(const DeltaUndoLogsCompanion(isUndone: Value<bool>(true)));
    return item;
  }

  Future<DeltaUndoLog?> redoNextDelta(String documentId) async {
    final List<DeltaUndoLog> rows = await (_db.select(_db.deltaUndoLogs)
          ..where(
            ($DeltaUndoLogsTable t) =>
                t.documentId.equals(documentId) & t.isUndone.equals(true),
          )
          ..orderBy(<OrderingTerm Function(DeltaUndoLogs)>[
            (DeltaUndoLogs t) => OrderingTerm.asc(t.id),
          ])
          ..limit(1))
        .get();
    if (rows.isEmpty) return null;
    final DeltaUndoLog item = rows.first;
    await (_db.update(_db.deltaUndoLogs)
          ..where(($DeltaUndoLogsTable t) => t.id.equals(item.id)))
        .write(const DeltaUndoLogsCompanion(isUndone: Value<bool>(false)));
    return item;
  }

  Future<List<FtsSearchHit>> searchUnicode(String query) {
    return _db.searchFts(query);
  }
}
