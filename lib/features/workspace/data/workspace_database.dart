import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sq;

part 'workspace_database.g.dart';

class Folders extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get parentId => text().nullable()();
  IntColumn get colorHex => integer().withDefault(const Constant(0xFF0284C7))();
  IntColumn get createdAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class Documents extends Table {
  TextColumn get id => text()();
  TextColumn get folderId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get filePath => text()();
  TextColumn get mimeType => text()();
  TextColumn get fileExt => text()();
  IntColumn get sizeBytes => integer()();
  IntColumn get pageCount => integer().withDefault(const Constant(1))();
  TextColumn get tagsJson => text().withDefault(const Constant('[]'))();
  BlobColumn get thumbnailWebp => blob().nullable()();
  TextColumn get syncState => text().withDefault(const Constant('localOnly'))();
  TextColumn get cloudFileId => text().nullable()();
  BoolColumn get isVaultProtected => boolean().withDefault(const Constant(false))();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();
  IntColumn get deletedAtMs => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class DeltaUndoLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get documentId => text()();
  TextColumn get actionType => text()();
  TextColumn get forwardDeltaJson => text()();
  TextColumn get inverseDeltaJson => text()();
  BoolColumn get isUndone => boolean().withDefault(const Constant(false))();
  IntColumn get createdAtMs => integer()();
}

@DriftDatabase(tables: <Type>[Folders, Documents, DeltaUndoLogs])
class WorkspaceDatabase extends _$WorkspaceDatabase {
  WorkspaceDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await customStatement('''
            CREATE VIRTUAL TABLE IF NOT EXISTS document_fts USING fts5(
              doc_id UNINDEXED,
              title,
              body_text,
              tags,
              tokenize = 'unicode61 remove_diacritics 0'
            );
          ''');
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

  /// Opens an AES-256 SQLCipher encrypted file-backed Drift database in WAL mode.
  static Future<WorkspaceDatabase> openEncrypted({
    required String hexKey64,
    String? customDbPath,
  }) async {
    final String dbPath = customDbPath ??
        p.join(
          (await getApplicationDocumentsDirectory()).path,
          'docsuite_vault.db',
        );
    final File dbFile = File(dbPath);
    if (!dbFile.parent.existsSync()) {
      dbFile.parent.createSync(recursive: true);
    }

    final QueryExecutor executor = NativeDatabase.createInBackground(
      dbFile,
      setup: (sq.Database db) => _configureSqlCipher(db, hexKey64, isFile: true),
    );
    return WorkspaceDatabase(executor);
  }

  /// Opens an in-memory SQLCipher database for automated tests.
  static WorkspaceDatabase openEncryptedInMemory({
    required String hexKey64,
  }) {
    final QueryExecutor executor = NativeDatabase.memory(
      setup: (sq.Database db) => _configureSqlCipher(db, hexKey64, isFile: false),
    );
    return WorkspaceDatabase(executor);
  }

  static void _configureSqlCipher(
    sq.Database db,
    String hexKey64, {
    required bool isFile,
  }) {
    if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(hexKey64)) {
      throw ArgumentError('SQLCipher key must be a 64-character hex string.');
    }
    db.execute("PRAGMA key = \"x'$hexKey64'\";");
    db.execute('PRAGMA cipher_compatibility = 4;');
    if (isFile) {
      db.execute('PRAGMA journal_mode = WAL;');
      db.execute('PRAGMA synchronous = NORMAL;');
    }
    db.execute('PRAGMA temp_store = MEMORY;');
  }

  /// Returns the active SQLCipher version string (empty if unencrypted SQLite).
  Future<String> readCipherVersion() async {
    final List<QueryRow> rows = await customSelect('PRAGMA cipher_version;').get();
    if (rows.isEmpty || rows.first.data.isEmpty) return '';
    return rows.first.data.values.first?.toString() ?? '';
  }

  /// Returns active SQLite journal mode (expects `wal` on file databases).
  Future<String> readJournalMode() async {
    final List<QueryRow> rows = await customSelect('PRAGMA journal_mode;').get();
    if (rows.isEmpty || rows.first.data.isEmpty) return '';
    return rows.first.data.values.first?.toString() ?? '';
  }

  /// Indexes or updates document Unicode text content in FTS5 (<15ms queries).
  Future<void> upsertFtsDocument({
    required String docId,
    required String title,
    required String bodyText,
    required String tags,
  }) async {
    await customStatement(
      'DELETE FROM document_fts WHERE doc_id = ?;',
      <Object>[docId],
    );
    await customStatement(
      'INSERT INTO document_fts (doc_id, title, body_text, tags) VALUES (?, ?, ?, ?);',
      <Object>[docId, title, bodyText, tags],
    );
  }

  /// Executes Unicode prefix/phrase search via FTS5 BM25 ranking.
  Future<List<FtsSearchHit>> searchFts(String query, {int limit = 50}) async {
    final String sanitized = _sanitizeFtsQuery(query);
    if (sanitized.isEmpty) return const <FtsSearchHit>[];

    final List<QueryRow> rows = await customSelect(
      '''
      SELECT
        doc_id,
        title,
        snippet(document_fts, 2, '[', ']', '…', 12) AS snippet,
        bm25(document_fts) AS rank
      FROM document_fts
      WHERE document_fts MATCH ?
      ORDER BY rank ASC
      LIMIT ?;
      ''',
      variables: <Variable<Object>>[
        Variable.withString(sanitized),
        Variable.withInt(limit),
      ],
    ).get();

    return rows
        .map(
          (QueryRow r) => FtsSearchHit(
            docId: r.read<String>('doc_id'),
            title: r.read<String>('title'),
            snippet: r.read<String>('snippet'),
            rank: r.read<double>('rank'),
          ),
        )
        .toList();
  }

  static String _sanitizeFtsQuery(String raw) {
    final List<String> tokens = raw
        .trim()
        .split(RegExp(r'\s+'))
        .map((String s) => s.replaceAll(RegExp(r'["*():^]'), ''))
        .where((String s) => s.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return '';
    return tokens.map((String t) => '"$t"*').join(' ');
  }
}

class FtsSearchHit {
  const FtsSearchHit({
    required this.docId,
    required this.title,
    required this.snippet,
    required this.rank,
  });

  final String docId;
  final String title;
  final String snippet;
  final double rank;
}
