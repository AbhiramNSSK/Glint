// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workspace_database.dart';

// ignore_for_file: type=lint
class $FoldersTable extends Folders with TableInfo<$FoldersTable, Folder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FoldersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorHexMeta = const VerificationMeta(
    'colorHex',
  );
  @override
  late final GeneratedColumn<int> colorHex = GeneratedColumn<int>(
    'color_hex',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0xFF0284C7),
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    parentId,
    colorHex,
    createdAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'folders';
  @override
  VerificationContext validateIntegrity(
    Insertable<Folder> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('color_hex')) {
      context.handle(
        _colorHexMeta,
        colorHex.isAcceptableOrUnknown(data['color_hex']!, _colorHexMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Folder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Folder(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      colorHex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_hex'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  $FoldersTable createAlias(String alias) {
    return $FoldersTable(attachedDatabase, alias);
  }
}

class Folder extends DataClass implements Insertable<Folder> {
  final String id;
  final String name;
  final String? parentId;
  final int colorHex;
  final int createdAtMs;
  const Folder({
    required this.id,
    required this.name,
    this.parentId,
    required this.colorHex,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['color_hex'] = Variable<int>(colorHex);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  FoldersCompanion toCompanion(bool nullToAbsent) {
    return FoldersCompanion(
      id: Value(id),
      name: Value(name),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      colorHex: Value(colorHex),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory Folder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Folder(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      colorHex: serializer.fromJson<int>(json['colorHex']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'parentId': serializer.toJson<String?>(parentId),
      'colorHex': serializer.toJson<int>(colorHex),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  Folder copyWith({
    String? id,
    String? name,
    Value<String?> parentId = const Value.absent(),
    int? colorHex,
    int? createdAtMs,
  }) => Folder(
    id: id ?? this.id,
    name: name ?? this.name,
    parentId: parentId.present ? parentId.value : this.parentId,
    colorHex: colorHex ?? this.colorHex,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  Folder copyWithCompanion(FoldersCompanion data) {
    return Folder(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      colorHex: data.colorHex.present ? data.colorHex.value : this.colorHex,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Folder(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId, ')
          ..write('colorHex: $colorHex, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, parentId, colorHex, createdAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Folder &&
          other.id == this.id &&
          other.name == this.name &&
          other.parentId == this.parentId &&
          other.colorHex == this.colorHex &&
          other.createdAtMs == this.createdAtMs);
}

class FoldersCompanion extends UpdateCompanion<Folder> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> parentId;
  final Value<int> colorHex;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const FoldersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.parentId = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FoldersCompanion.insert({
    required String id,
    required String name,
    this.parentId = const Value.absent(),
    this.colorHex = const Value.absent(),
    required int createdAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAtMs = Value(createdAtMs);
  static Insertable<Folder> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? parentId,
    Expression<int>? colorHex,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (parentId != null) 'parent_id': parentId,
      if (colorHex != null) 'color_hex': colorHex,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FoldersCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? parentId,
    Value<int>? colorHex,
    Value<int>? createdAtMs,
    Value<int>? rowid,
  }) {
    return FoldersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      parentId: parentId ?? this.parentId,
      colorHex: colorHex ?? this.colorHex,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (colorHex.present) {
      map['color_hex'] = Variable<int>(colorHex.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FoldersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId, ')
          ..write('colorHex: $colorHex, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DocumentsTable extends Documents
    with TableInfo<$DocumentsTable, Document> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DocumentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _folderIdMeta = const VerificationMeta(
    'folderId',
  );
  @override
  late final GeneratedColumn<String> folderId = GeneratedColumn<String>(
    'folder_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileExtMeta = const VerificationMeta(
    'fileExt',
  );
  @override
  late final GeneratedColumn<String> fileExt = GeneratedColumn<String>(
    'file_ext',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageCountMeta = const VerificationMeta(
    'pageCount',
  );
  @override
  late final GeneratedColumn<int> pageCount = GeneratedColumn<int>(
    'page_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _tagsJsonMeta = const VerificationMeta(
    'tagsJson',
  );
  @override
  late final GeneratedColumn<String> tagsJson = GeneratedColumn<String>(
    'tags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _thumbnailWebpMeta = const VerificationMeta(
    'thumbnailWebp',
  );
  @override
  late final GeneratedColumn<Uint8List> thumbnailWebp =
      GeneratedColumn<Uint8List>(
        'thumbnail_webp',
        aliasedName,
        true,
        type: DriftSqlType.blob,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('localOnly'),
  );
  static const VerificationMeta _cloudFileIdMeta = const VerificationMeta(
    'cloudFileId',
  );
  @override
  late final GeneratedColumn<String> cloudFileId = GeneratedColumn<String>(
    'cloud_file_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isVaultProtectedMeta = const VerificationMeta(
    'isVaultProtected',
  );
  @override
  late final GeneratedColumn<bool> isVaultProtected = GeneratedColumn<bool>(
    'is_vault_protected',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_vault_protected" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMsMeta = const VerificationMeta(
    'deletedAtMs',
  );
  @override
  late final GeneratedColumn<int> deletedAtMs = GeneratedColumn<int>(
    'deleted_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    folderId,
    title,
    filePath,
    mimeType,
    fileExt,
    sizeBytes,
    pageCount,
    tagsJson,
    thumbnailWebp,
    syncState,
    cloudFileId,
    isVaultProtected,
    createdAtMs,
    updatedAtMs,
    deletedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'documents';
  @override
  VerificationContext validateIntegrity(
    Insertable<Document> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('folder_id')) {
      context.handle(
        _folderIdMeta,
        folderId.isAcceptableOrUnknown(data['folder_id']!, _folderIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeTypeMeta);
    }
    if (data.containsKey('file_ext')) {
      context.handle(
        _fileExtMeta,
        fileExt.isAcceptableOrUnknown(data['file_ext']!, _fileExtMeta),
      );
    } else if (isInserting) {
      context.missing(_fileExtMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('page_count')) {
      context.handle(
        _pageCountMeta,
        pageCount.isAcceptableOrUnknown(data['page_count']!, _pageCountMeta),
      );
    }
    if (data.containsKey('tags_json')) {
      context.handle(
        _tagsJsonMeta,
        tagsJson.isAcceptableOrUnknown(data['tags_json']!, _tagsJsonMeta),
      );
    }
    if (data.containsKey('thumbnail_webp')) {
      context.handle(
        _thumbnailWebpMeta,
        thumbnailWebp.isAcceptableOrUnknown(
          data['thumbnail_webp']!,
          _thumbnailWebpMeta,
        ),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('cloud_file_id')) {
      context.handle(
        _cloudFileIdMeta,
        cloudFileId.isAcceptableOrUnknown(
          data['cloud_file_id']!,
          _cloudFileIdMeta,
        ),
      );
    }
    if (data.containsKey('is_vault_protected')) {
      context.handle(
        _isVaultProtectedMeta,
        isVaultProtected.isAcceptableOrUnknown(
          data['is_vault_protected']!,
          _isVaultProtectedMeta,
        ),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    if (data.containsKey('deleted_at_ms')) {
      context.handle(
        _deletedAtMsMeta,
        deletedAtMs.isAcceptableOrUnknown(
          data['deleted_at_ms']!,
          _deletedAtMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Document map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Document(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      folderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      )!,
      fileExt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_ext'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      pageCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_count'],
      )!,
      tagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags_json'],
      )!,
      thumbnailWebp: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}thumbnail_webp'],
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
      cloudFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cloud_file_id'],
      ),
      isVaultProtected: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_vault_protected'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
      deletedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at_ms'],
      ),
    );
  }

  @override
  $DocumentsTable createAlias(String alias) {
    return $DocumentsTable(attachedDatabase, alias);
  }
}

class Document extends DataClass implements Insertable<Document> {
  final String id;
  final String? folderId;
  final String title;
  final String filePath;
  final String mimeType;
  final String fileExt;
  final int sizeBytes;
  final int pageCount;
  final String tagsJson;
  final Uint8List? thumbnailWebp;
  final String syncState;
  final String? cloudFileId;
  final bool isVaultProtected;
  final int createdAtMs;
  final int updatedAtMs;
  final int? deletedAtMs;
  const Document({
    required this.id,
    this.folderId,
    required this.title,
    required this.filePath,
    required this.mimeType,
    required this.fileExt,
    required this.sizeBytes,
    required this.pageCount,
    required this.tagsJson,
    this.thumbnailWebp,
    required this.syncState,
    this.cloudFileId,
    required this.isVaultProtected,
    required this.createdAtMs,
    required this.updatedAtMs,
    this.deletedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || folderId != null) {
      map['folder_id'] = Variable<String>(folderId);
    }
    map['title'] = Variable<String>(title);
    map['file_path'] = Variable<String>(filePath);
    map['mime_type'] = Variable<String>(mimeType);
    map['file_ext'] = Variable<String>(fileExt);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['page_count'] = Variable<int>(pageCount);
    map['tags_json'] = Variable<String>(tagsJson);
    if (!nullToAbsent || thumbnailWebp != null) {
      map['thumbnail_webp'] = Variable<Uint8List>(thumbnailWebp);
    }
    map['sync_state'] = Variable<String>(syncState);
    if (!nullToAbsent || cloudFileId != null) {
      map['cloud_file_id'] = Variable<String>(cloudFileId);
    }
    map['is_vault_protected'] = Variable<bool>(isVaultProtected);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    if (!nullToAbsent || deletedAtMs != null) {
      map['deleted_at_ms'] = Variable<int>(deletedAtMs);
    }
    return map;
  }

  DocumentsCompanion toCompanion(bool nullToAbsent) {
    return DocumentsCompanion(
      id: Value(id),
      folderId: folderId == null && nullToAbsent
          ? const Value.absent()
          : Value(folderId),
      title: Value(title),
      filePath: Value(filePath),
      mimeType: Value(mimeType),
      fileExt: Value(fileExt),
      sizeBytes: Value(sizeBytes),
      pageCount: Value(pageCount),
      tagsJson: Value(tagsJson),
      thumbnailWebp: thumbnailWebp == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbnailWebp),
      syncState: Value(syncState),
      cloudFileId: cloudFileId == null && nullToAbsent
          ? const Value.absent()
          : Value(cloudFileId),
      isVaultProtected: Value(isVaultProtected),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: Value(updatedAtMs),
      deletedAtMs: deletedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAtMs),
    );
  }

  factory Document.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Document(
      id: serializer.fromJson<String>(json['id']),
      folderId: serializer.fromJson<String?>(json['folderId']),
      title: serializer.fromJson<String>(json['title']),
      filePath: serializer.fromJson<String>(json['filePath']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      fileExt: serializer.fromJson<String>(json['fileExt']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      pageCount: serializer.fromJson<int>(json['pageCount']),
      tagsJson: serializer.fromJson<String>(json['tagsJson']),
      thumbnailWebp: serializer.fromJson<Uint8List?>(json['thumbnailWebp']),
      syncState: serializer.fromJson<String>(json['syncState']),
      cloudFileId: serializer.fromJson<String?>(json['cloudFileId']),
      isVaultProtected: serializer.fromJson<bool>(json['isVaultProtected']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
      deletedAtMs: serializer.fromJson<int?>(json['deletedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'folderId': serializer.toJson<String?>(folderId),
      'title': serializer.toJson<String>(title),
      'filePath': serializer.toJson<String>(filePath),
      'mimeType': serializer.toJson<String>(mimeType),
      'fileExt': serializer.toJson<String>(fileExt),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'pageCount': serializer.toJson<int>(pageCount),
      'tagsJson': serializer.toJson<String>(tagsJson),
      'thumbnailWebp': serializer.toJson<Uint8List?>(thumbnailWebp),
      'syncState': serializer.toJson<String>(syncState),
      'cloudFileId': serializer.toJson<String?>(cloudFileId),
      'isVaultProtected': serializer.toJson<bool>(isVaultProtected),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
      'deletedAtMs': serializer.toJson<int?>(deletedAtMs),
    };
  }

  Document copyWith({
    String? id,
    Value<String?> folderId = const Value.absent(),
    String? title,
    String? filePath,
    String? mimeType,
    String? fileExt,
    int? sizeBytes,
    int? pageCount,
    String? tagsJson,
    Value<Uint8List?> thumbnailWebp = const Value.absent(),
    String? syncState,
    Value<String?> cloudFileId = const Value.absent(),
    bool? isVaultProtected,
    int? createdAtMs,
    int? updatedAtMs,
    Value<int?> deletedAtMs = const Value.absent(),
  }) => Document(
    id: id ?? this.id,
    folderId: folderId.present ? folderId.value : this.folderId,
    title: title ?? this.title,
    filePath: filePath ?? this.filePath,
    mimeType: mimeType ?? this.mimeType,
    fileExt: fileExt ?? this.fileExt,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    pageCount: pageCount ?? this.pageCount,
    tagsJson: tagsJson ?? this.tagsJson,
    thumbnailWebp: thumbnailWebp.present
        ? thumbnailWebp.value
        : this.thumbnailWebp,
    syncState: syncState ?? this.syncState,
    cloudFileId: cloudFileId.present ? cloudFileId.value : this.cloudFileId,
    isVaultProtected: isVaultProtected ?? this.isVaultProtected,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    deletedAtMs: deletedAtMs.present ? deletedAtMs.value : this.deletedAtMs,
  );
  Document copyWithCompanion(DocumentsCompanion data) {
    return Document(
      id: data.id.present ? data.id.value : this.id,
      folderId: data.folderId.present ? data.folderId.value : this.folderId,
      title: data.title.present ? data.title.value : this.title,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      fileExt: data.fileExt.present ? data.fileExt.value : this.fileExt,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      pageCount: data.pageCount.present ? data.pageCount.value : this.pageCount,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      thumbnailWebp: data.thumbnailWebp.present
          ? data.thumbnailWebp.value
          : this.thumbnailWebp,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      cloudFileId: data.cloudFileId.present
          ? data.cloudFileId.value
          : this.cloudFileId,
      isVaultProtected: data.isVaultProtected.present
          ? data.isVaultProtected.value
          : this.isVaultProtected,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
      deletedAtMs: data.deletedAtMs.present
          ? data.deletedAtMs.value
          : this.deletedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Document(')
          ..write('id: $id, ')
          ..write('folderId: $folderId, ')
          ..write('title: $title, ')
          ..write('filePath: $filePath, ')
          ..write('mimeType: $mimeType, ')
          ..write('fileExt: $fileExt, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('pageCount: $pageCount, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('thumbnailWebp: $thumbnailWebp, ')
          ..write('syncState: $syncState, ')
          ..write('cloudFileId: $cloudFileId, ')
          ..write('isVaultProtected: $isVaultProtected, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('deletedAtMs: $deletedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    folderId,
    title,
    filePath,
    mimeType,
    fileExt,
    sizeBytes,
    pageCount,
    tagsJson,
    $driftBlobEquality.hash(thumbnailWebp),
    syncState,
    cloudFileId,
    isVaultProtected,
    createdAtMs,
    updatedAtMs,
    deletedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Document &&
          other.id == this.id &&
          other.folderId == this.folderId &&
          other.title == this.title &&
          other.filePath == this.filePath &&
          other.mimeType == this.mimeType &&
          other.fileExt == this.fileExt &&
          other.sizeBytes == this.sizeBytes &&
          other.pageCount == this.pageCount &&
          other.tagsJson == this.tagsJson &&
          $driftBlobEquality.equals(other.thumbnailWebp, this.thumbnailWebp) &&
          other.syncState == this.syncState &&
          other.cloudFileId == this.cloudFileId &&
          other.isVaultProtected == this.isVaultProtected &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs &&
          other.deletedAtMs == this.deletedAtMs);
}

class DocumentsCompanion extends UpdateCompanion<Document> {
  final Value<String> id;
  final Value<String?> folderId;
  final Value<String> title;
  final Value<String> filePath;
  final Value<String> mimeType;
  final Value<String> fileExt;
  final Value<int> sizeBytes;
  final Value<int> pageCount;
  final Value<String> tagsJson;
  final Value<Uint8List?> thumbnailWebp;
  final Value<String> syncState;
  final Value<String?> cloudFileId;
  final Value<bool> isVaultProtected;
  final Value<int> createdAtMs;
  final Value<int> updatedAtMs;
  final Value<int?> deletedAtMs;
  final Value<int> rowid;
  const DocumentsCompanion({
    this.id = const Value.absent(),
    this.folderId = const Value.absent(),
    this.title = const Value.absent(),
    this.filePath = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.fileExt = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.thumbnailWebp = const Value.absent(),
    this.syncState = const Value.absent(),
    this.cloudFileId = const Value.absent(),
    this.isVaultProtected = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.deletedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DocumentsCompanion.insert({
    required String id,
    this.folderId = const Value.absent(),
    required String title,
    required String filePath,
    required String mimeType,
    required String fileExt,
    required int sizeBytes,
    this.pageCount = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.thumbnailWebp = const Value.absent(),
    this.syncState = const Value.absent(),
    this.cloudFileId = const Value.absent(),
    this.isVaultProtected = const Value.absent(),
    required int createdAtMs,
    required int updatedAtMs,
    this.deletedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       filePath = Value(filePath),
       mimeType = Value(mimeType),
       fileExt = Value(fileExt),
       sizeBytes = Value(sizeBytes),
       createdAtMs = Value(createdAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<Document> custom({
    Expression<String>? id,
    Expression<String>? folderId,
    Expression<String>? title,
    Expression<String>? filePath,
    Expression<String>? mimeType,
    Expression<String>? fileExt,
    Expression<int>? sizeBytes,
    Expression<int>? pageCount,
    Expression<String>? tagsJson,
    Expression<Uint8List>? thumbnailWebp,
    Expression<String>? syncState,
    Expression<String>? cloudFileId,
    Expression<bool>? isVaultProtected,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? deletedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (folderId != null) 'folder_id': folderId,
      if (title != null) 'title': title,
      if (filePath != null) 'file_path': filePath,
      if (mimeType != null) 'mime_type': mimeType,
      if (fileExt != null) 'file_ext': fileExt,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (pageCount != null) 'page_count': pageCount,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (thumbnailWebp != null) 'thumbnail_webp': thumbnailWebp,
      if (syncState != null) 'sync_state': syncState,
      if (cloudFileId != null) 'cloud_file_id': cloudFileId,
      if (isVaultProtected != null) 'is_vault_protected': isVaultProtected,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (deletedAtMs != null) 'deleted_at_ms': deletedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DocumentsCompanion copyWith({
    Value<String>? id,
    Value<String?>? folderId,
    Value<String>? title,
    Value<String>? filePath,
    Value<String>? mimeType,
    Value<String>? fileExt,
    Value<int>? sizeBytes,
    Value<int>? pageCount,
    Value<String>? tagsJson,
    Value<Uint8List?>? thumbnailWebp,
    Value<String>? syncState,
    Value<String?>? cloudFileId,
    Value<bool>? isVaultProtected,
    Value<int>? createdAtMs,
    Value<int>? updatedAtMs,
    Value<int?>? deletedAtMs,
    Value<int>? rowid,
  }) {
    return DocumentsCompanion(
      id: id ?? this.id,
      folderId: folderId ?? this.folderId,
      title: title ?? this.title,
      filePath: filePath ?? this.filePath,
      mimeType: mimeType ?? this.mimeType,
      fileExt: fileExt ?? this.fileExt,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      pageCount: pageCount ?? this.pageCount,
      tagsJson: tagsJson ?? this.tagsJson,
      thumbnailWebp: thumbnailWebp ?? this.thumbnailWebp,
      syncState: syncState ?? this.syncState,
      cloudFileId: cloudFileId ?? this.cloudFileId,
      isVaultProtected: isVaultProtected ?? this.isVaultProtected,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      deletedAtMs: deletedAtMs ?? this.deletedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (folderId.present) {
      map['folder_id'] = Variable<String>(folderId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (fileExt.present) {
      map['file_ext'] = Variable<String>(fileExt.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (pageCount.present) {
      map['page_count'] = Variable<int>(pageCount.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(tagsJson.value);
    }
    if (thumbnailWebp.present) {
      map['thumbnail_webp'] = Variable<Uint8List>(thumbnailWebp.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (cloudFileId.present) {
      map['cloud_file_id'] = Variable<String>(cloudFileId.value);
    }
    if (isVaultProtected.present) {
      map['is_vault_protected'] = Variable<bool>(isVaultProtected.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (deletedAtMs.present) {
      map['deleted_at_ms'] = Variable<int>(deletedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DocumentsCompanion(')
          ..write('id: $id, ')
          ..write('folderId: $folderId, ')
          ..write('title: $title, ')
          ..write('filePath: $filePath, ')
          ..write('mimeType: $mimeType, ')
          ..write('fileExt: $fileExt, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('pageCount: $pageCount, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('thumbnailWebp: $thumbnailWebp, ')
          ..write('syncState: $syncState, ')
          ..write('cloudFileId: $cloudFileId, ')
          ..write('isVaultProtected: $isVaultProtected, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('deletedAtMs: $deletedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DeltaUndoLogsTable extends DeltaUndoLogs
    with TableInfo<$DeltaUndoLogsTable, DeltaUndoLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeltaUndoLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<String> documentId = GeneratedColumn<String>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionTypeMeta = const VerificationMeta(
    'actionType',
  );
  @override
  late final GeneratedColumn<String> actionType = GeneratedColumn<String>(
    'action_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _forwardDeltaJsonMeta = const VerificationMeta(
    'forwardDeltaJson',
  );
  @override
  late final GeneratedColumn<String> forwardDeltaJson = GeneratedColumn<String>(
    'forward_delta_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inverseDeltaJsonMeta = const VerificationMeta(
    'inverseDeltaJson',
  );
  @override
  late final GeneratedColumn<String> inverseDeltaJson = GeneratedColumn<String>(
    'inverse_delta_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isUndoneMeta = const VerificationMeta(
    'isUndone',
  );
  @override
  late final GeneratedColumn<bool> isUndone = GeneratedColumn<bool>(
    'is_undone',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_undone" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    actionType,
    forwardDeltaJson,
    inverseDeltaJson,
    isUndone,
    createdAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'delta_undo_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeltaUndoLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('action_type')) {
      context.handle(
        _actionTypeMeta,
        actionType.isAcceptableOrUnknown(data['action_type']!, _actionTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_actionTypeMeta);
    }
    if (data.containsKey('forward_delta_json')) {
      context.handle(
        _forwardDeltaJsonMeta,
        forwardDeltaJson.isAcceptableOrUnknown(
          data['forward_delta_json']!,
          _forwardDeltaJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_forwardDeltaJsonMeta);
    }
    if (data.containsKey('inverse_delta_json')) {
      context.handle(
        _inverseDeltaJsonMeta,
        inverseDeltaJson.isAcceptableOrUnknown(
          data['inverse_delta_json']!,
          _inverseDeltaJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_inverseDeltaJsonMeta);
    }
    if (data.containsKey('is_undone')) {
      context.handle(
        _isUndoneMeta,
        isUndone.isAcceptableOrUnknown(data['is_undone']!, _isUndoneMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DeltaUndoLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeltaUndoLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}document_id'],
      )!,
      actionType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_type'],
      )!,
      forwardDeltaJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}forward_delta_json'],
      )!,
      inverseDeltaJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inverse_delta_json'],
      )!,
      isUndone: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_undone'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  $DeltaUndoLogsTable createAlias(String alias) {
    return $DeltaUndoLogsTable(attachedDatabase, alias);
  }
}

class DeltaUndoLog extends DataClass implements Insertable<DeltaUndoLog> {
  final int id;
  final String documentId;
  final String actionType;
  final String forwardDeltaJson;
  final String inverseDeltaJson;
  final bool isUndone;
  final int createdAtMs;
  const DeltaUndoLog({
    required this.id,
    required this.documentId,
    required this.actionType,
    required this.forwardDeltaJson,
    required this.inverseDeltaJson,
    required this.isUndone,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['document_id'] = Variable<String>(documentId);
    map['action_type'] = Variable<String>(actionType);
    map['forward_delta_json'] = Variable<String>(forwardDeltaJson);
    map['inverse_delta_json'] = Variable<String>(inverseDeltaJson);
    map['is_undone'] = Variable<bool>(isUndone);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  DeltaUndoLogsCompanion toCompanion(bool nullToAbsent) {
    return DeltaUndoLogsCompanion(
      id: Value(id),
      documentId: Value(documentId),
      actionType: Value(actionType),
      forwardDeltaJson: Value(forwardDeltaJson),
      inverseDeltaJson: Value(inverseDeltaJson),
      isUndone: Value(isUndone),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory DeltaUndoLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeltaUndoLog(
      id: serializer.fromJson<int>(json['id']),
      documentId: serializer.fromJson<String>(json['documentId']),
      actionType: serializer.fromJson<String>(json['actionType']),
      forwardDeltaJson: serializer.fromJson<String>(json['forwardDeltaJson']),
      inverseDeltaJson: serializer.fromJson<String>(json['inverseDeltaJson']),
      isUndone: serializer.fromJson<bool>(json['isUndone']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'documentId': serializer.toJson<String>(documentId),
      'actionType': serializer.toJson<String>(actionType),
      'forwardDeltaJson': serializer.toJson<String>(forwardDeltaJson),
      'inverseDeltaJson': serializer.toJson<String>(inverseDeltaJson),
      'isUndone': serializer.toJson<bool>(isUndone),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  DeltaUndoLog copyWith({
    int? id,
    String? documentId,
    String? actionType,
    String? forwardDeltaJson,
    String? inverseDeltaJson,
    bool? isUndone,
    int? createdAtMs,
  }) => DeltaUndoLog(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    actionType: actionType ?? this.actionType,
    forwardDeltaJson: forwardDeltaJson ?? this.forwardDeltaJson,
    inverseDeltaJson: inverseDeltaJson ?? this.inverseDeltaJson,
    isUndone: isUndone ?? this.isUndone,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  DeltaUndoLog copyWithCompanion(DeltaUndoLogsCompanion data) {
    return DeltaUndoLog(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      actionType: data.actionType.present
          ? data.actionType.value
          : this.actionType,
      forwardDeltaJson: data.forwardDeltaJson.present
          ? data.forwardDeltaJson.value
          : this.forwardDeltaJson,
      inverseDeltaJson: data.inverseDeltaJson.present
          ? data.inverseDeltaJson.value
          : this.inverseDeltaJson,
      isUndone: data.isUndone.present ? data.isUndone.value : this.isUndone,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeltaUndoLog(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('actionType: $actionType, ')
          ..write('forwardDeltaJson: $forwardDeltaJson, ')
          ..write('inverseDeltaJson: $inverseDeltaJson, ')
          ..write('isUndone: $isUndone, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentId,
    actionType,
    forwardDeltaJson,
    inverseDeltaJson,
    isUndone,
    createdAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeltaUndoLog &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.actionType == this.actionType &&
          other.forwardDeltaJson == this.forwardDeltaJson &&
          other.inverseDeltaJson == this.inverseDeltaJson &&
          other.isUndone == this.isUndone &&
          other.createdAtMs == this.createdAtMs);
}

class DeltaUndoLogsCompanion extends UpdateCompanion<DeltaUndoLog> {
  final Value<int> id;
  final Value<String> documentId;
  final Value<String> actionType;
  final Value<String> forwardDeltaJson;
  final Value<String> inverseDeltaJson;
  final Value<bool> isUndone;
  final Value<int> createdAtMs;
  const DeltaUndoLogsCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.actionType = const Value.absent(),
    this.forwardDeltaJson = const Value.absent(),
    this.inverseDeltaJson = const Value.absent(),
    this.isUndone = const Value.absent(),
    this.createdAtMs = const Value.absent(),
  });
  DeltaUndoLogsCompanion.insert({
    this.id = const Value.absent(),
    required String documentId,
    required String actionType,
    required String forwardDeltaJson,
    required String inverseDeltaJson,
    this.isUndone = const Value.absent(),
    required int createdAtMs,
  }) : documentId = Value(documentId),
       actionType = Value(actionType),
       forwardDeltaJson = Value(forwardDeltaJson),
       inverseDeltaJson = Value(inverseDeltaJson),
       createdAtMs = Value(createdAtMs);
  static Insertable<DeltaUndoLog> custom({
    Expression<int>? id,
    Expression<String>? documentId,
    Expression<String>? actionType,
    Expression<String>? forwardDeltaJson,
    Expression<String>? inverseDeltaJson,
    Expression<bool>? isUndone,
    Expression<int>? createdAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (actionType != null) 'action_type': actionType,
      if (forwardDeltaJson != null) 'forward_delta_json': forwardDeltaJson,
      if (inverseDeltaJson != null) 'inverse_delta_json': inverseDeltaJson,
      if (isUndone != null) 'is_undone': isUndone,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
    });
  }

  DeltaUndoLogsCompanion copyWith({
    Value<int>? id,
    Value<String>? documentId,
    Value<String>? actionType,
    Value<String>? forwardDeltaJson,
    Value<String>? inverseDeltaJson,
    Value<bool>? isUndone,
    Value<int>? createdAtMs,
  }) {
    return DeltaUndoLogsCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      actionType: actionType ?? this.actionType,
      forwardDeltaJson: forwardDeltaJson ?? this.forwardDeltaJson,
      inverseDeltaJson: inverseDeltaJson ?? this.inverseDeltaJson,
      isUndone: isUndone ?? this.isUndone,
      createdAtMs: createdAtMs ?? this.createdAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<String>(documentId.value);
    }
    if (actionType.present) {
      map['action_type'] = Variable<String>(actionType.value);
    }
    if (forwardDeltaJson.present) {
      map['forward_delta_json'] = Variable<String>(forwardDeltaJson.value);
    }
    if (inverseDeltaJson.present) {
      map['inverse_delta_json'] = Variable<String>(inverseDeltaJson.value);
    }
    if (isUndone.present) {
      map['is_undone'] = Variable<bool>(isUndone.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeltaUndoLogsCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('actionType: $actionType, ')
          ..write('forwardDeltaJson: $forwardDeltaJson, ')
          ..write('inverseDeltaJson: $inverseDeltaJson, ')
          ..write('isUndone: $isUndone, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }
}

abstract class _$WorkspaceDatabase extends GeneratedDatabase {
  _$WorkspaceDatabase(QueryExecutor e) : super(e);
  $WorkspaceDatabaseManager get managers => $WorkspaceDatabaseManager(this);
  late final $FoldersTable folders = $FoldersTable(this);
  late final $DocumentsTable documents = $DocumentsTable(this);
  late final $DeltaUndoLogsTable deltaUndoLogs = $DeltaUndoLogsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    folders,
    documents,
    deltaUndoLogs,
  ];
}

typedef $$FoldersTableCreateCompanionBuilder = FoldersCompanion Function({
  required String id,
  required String name,
  Value<String?> parentId,
  Value<int> colorHex,
  required int createdAtMs,
  Value<int> rowid,
});
typedef $$FoldersTableUpdateCompanionBuilder = FoldersCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> parentId,
  Value<int> colorHex,
  Value<int> createdAtMs,
  Value<int> rowid,
});

class $$FoldersTableFilterComposer
    extends Composer<_$WorkspaceDatabase, $FoldersTable> {
  $$FoldersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FoldersTableOrderingComposer
    extends Composer<_$WorkspaceDatabase, $FoldersTable> {
  $$FoldersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FoldersTableAnnotationComposer
    extends Composer<_$WorkspaceDatabase, $FoldersTable> {
  $$FoldersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<int> get colorHex =>
      $composableBuilder(column: $table.colorHex, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );
}

class $$FoldersTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $FoldersTable,
          Folder,
          $$FoldersTableFilterComposer,
          $$FoldersTableOrderingComposer,
          $$FoldersTableAnnotationComposer,
          $$FoldersTableCreateCompanionBuilder,
          $$FoldersTableUpdateCompanionBuilder,
          (Folder, BaseReferences<_$WorkspaceDatabase, $FoldersTable, Folder>),
          Folder,
          PrefetchHooks Function()
        > {
  $$FoldersTableTableManager(_$WorkspaceDatabase db, $FoldersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FoldersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FoldersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FoldersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<int> colorHex = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FoldersCompanion(
                id: id,
                name: name,
                parentId: parentId,
                colorHex: colorHex,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> parentId = const Value.absent(),
                Value<int> colorHex = const Value.absent(),
                required int createdAtMs,
                Value<int> rowid = const Value.absent(),
              }) => FoldersCompanion.insert(
                id: id,
                name: name,
                parentId: parentId,
                colorHex: colorHex,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FoldersTable, Folder>(table),
                  BaseReferences<_$WorkspaceDatabase, $FoldersTable, Folder>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FoldersTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $FoldersTable,
      Folder,
      $$FoldersTableFilterComposer,
      $$FoldersTableOrderingComposer,
      $$FoldersTableAnnotationComposer,
      $$FoldersTableCreateCompanionBuilder,
      $$FoldersTableUpdateCompanionBuilder,
      (Folder, BaseReferences<_$WorkspaceDatabase, $FoldersTable, Folder>),
      Folder,
      PrefetchHooks Function()
    >;
typedef $$DocumentsTableCreateCompanionBuilder = DocumentsCompanion Function({
  required String id,
  Value<String?> folderId,
  required String title,
  required String filePath,
  required String mimeType,
  required String fileExt,
  required int sizeBytes,
  Value<int> pageCount,
  Value<String> tagsJson,
  Value<Uint8List?> thumbnailWebp,
  Value<String> syncState,
  Value<String?> cloudFileId,
  Value<bool> isVaultProtected,
  required int createdAtMs,
  required int updatedAtMs,
  Value<int?> deletedAtMs,
  Value<int> rowid,
});
typedef $$DocumentsTableUpdateCompanionBuilder = DocumentsCompanion Function({
  Value<String> id,
  Value<String?> folderId,
  Value<String> title,
  Value<String> filePath,
  Value<String> mimeType,
  Value<String> fileExt,
  Value<int> sizeBytes,
  Value<int> pageCount,
  Value<String> tagsJson,
  Value<Uint8List?> thumbnailWebp,
  Value<String> syncState,
  Value<String?> cloudFileId,
  Value<bool> isVaultProtected,
  Value<int> createdAtMs,
  Value<int> updatedAtMs,
  Value<int?> deletedAtMs,
  Value<int> rowid,
});

class $$DocumentsTableFilterComposer
    extends Composer<_$WorkspaceDatabase, $DocumentsTable> {
  $$DocumentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folderId => $composableBuilder(
    column: $table.folderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileExt => $composableBuilder(
    column: $table.fileExt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pageCount => $composableBuilder(
    column: $table.pageCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get thumbnailWebp => $composableBuilder(
    column: $table.thumbnailWebp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cloudFileId => $composableBuilder(
    column: $table.cloudFileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isVaultProtected => $composableBuilder(
    column: $table.isVaultProtected,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAtMs => $composableBuilder(
    column: $table.deletedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DocumentsTableOrderingComposer
    extends Composer<_$WorkspaceDatabase, $DocumentsTable> {
  $$DocumentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folderId => $composableBuilder(
    column: $table.folderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileExt => $composableBuilder(
    column: $table.fileExt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageCount => $composableBuilder(
    column: $table.pageCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get thumbnailWebp => $composableBuilder(
    column: $table.thumbnailWebp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cloudFileId => $composableBuilder(
    column: $table.cloudFileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isVaultProtected => $composableBuilder(
    column: $table.isVaultProtected,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAtMs => $composableBuilder(
    column: $table.deletedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DocumentsTableAnnotationComposer
    extends Composer<_$WorkspaceDatabase, $DocumentsTable> {
  $$DocumentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get folderId =>
      $composableBuilder(column: $table.folderId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<String> get fileExt =>
      $composableBuilder(column: $table.fileExt, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => column);

  GeneratedColumn<String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<Uint8List> get thumbnailWebp => $composableBuilder(
    column: $table.thumbnailWebp,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get cloudFileId => $composableBuilder(
    column: $table.cloudFileId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isVaultProtected => $composableBuilder(
    column: $table.isVaultProtected,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get deletedAtMs => $composableBuilder(
    column: $table.deletedAtMs,
    builder: (column) => column,
  );
}

class $$DocumentsTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $DocumentsTable,
          Document,
          $$DocumentsTableFilterComposer,
          $$DocumentsTableOrderingComposer,
          $$DocumentsTableAnnotationComposer,
          $$DocumentsTableCreateCompanionBuilder,
          $$DocumentsTableUpdateCompanionBuilder,
          (
            Document,
            BaseReferences<_$WorkspaceDatabase, $DocumentsTable, Document>,
          ),
          Document,
          PrefetchHooks Function()
        > {
  $$DocumentsTableTableManager(_$WorkspaceDatabase db, $DocumentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DocumentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DocumentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DocumentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> folderId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                Value<String> fileExt = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> pageCount = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<Uint8List?> thumbnailWebp = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String?> cloudFileId = const Value.absent(),
                Value<bool> isVaultProtected = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int?> deletedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DocumentsCompanion(
                id: id,
                folderId: folderId,
                title: title,
                filePath: filePath,
                mimeType: mimeType,
                fileExt: fileExt,
                sizeBytes: sizeBytes,
                pageCount: pageCount,
                tagsJson: tagsJson,
                thumbnailWebp: thumbnailWebp,
                syncState: syncState,
                cloudFileId: cloudFileId,
                isVaultProtected: isVaultProtected,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                deletedAtMs: deletedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> folderId = const Value.absent(),
                required String title,
                required String filePath,
                required String mimeType,
                required String fileExt,
                required int sizeBytes,
                Value<int> pageCount = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<Uint8List?> thumbnailWebp = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String?> cloudFileId = const Value.absent(),
                Value<bool> isVaultProtected = const Value.absent(),
                required int createdAtMs,
                required int updatedAtMs,
                Value<int?> deletedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DocumentsCompanion.insert(
                id: id,
                folderId: folderId,
                title: title,
                filePath: filePath,
                mimeType: mimeType,
                fileExt: fileExt,
                sizeBytes: sizeBytes,
                pageCount: pageCount,
                tagsJson: tagsJson,
                thumbnailWebp: thumbnailWebp,
                syncState: syncState,
                cloudFileId: cloudFileId,
                isVaultProtected: isVaultProtected,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                deletedAtMs: deletedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DocumentsTable, Document>(table),
                  BaseReferences<
                    _$WorkspaceDatabase,
                    $DocumentsTable,
                    Document
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DocumentsTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $DocumentsTable,
      Document,
      $$DocumentsTableFilterComposer,
      $$DocumentsTableOrderingComposer,
      $$DocumentsTableAnnotationComposer,
      $$DocumentsTableCreateCompanionBuilder,
      $$DocumentsTableUpdateCompanionBuilder,
      (
        Document,
        BaseReferences<_$WorkspaceDatabase, $DocumentsTable, Document>,
      ),
      Document,
      PrefetchHooks Function()
    >;
typedef $$DeltaUndoLogsTableCreateCompanionBuilder =
    DeltaUndoLogsCompanion Function({
      Value<int> id,
      required String documentId,
      required String actionType,
      required String forwardDeltaJson,
      required String inverseDeltaJson,
      Value<bool> isUndone,
      required int createdAtMs,
    });
typedef $$DeltaUndoLogsTableUpdateCompanionBuilder =
    DeltaUndoLogsCompanion Function({
      Value<int> id,
      Value<String> documentId,
      Value<String> actionType,
      Value<String> forwardDeltaJson,
      Value<String> inverseDeltaJson,
      Value<bool> isUndone,
      Value<int> createdAtMs,
    });

class $$DeltaUndoLogsTableFilterComposer
    extends Composer<_$WorkspaceDatabase, $DeltaUndoLogsTable> {
  $$DeltaUndoLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get forwardDeltaJson => $composableBuilder(
    column: $table.forwardDeltaJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inverseDeltaJson => $composableBuilder(
    column: $table.inverseDeltaJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isUndone => $composableBuilder(
    column: $table.isUndone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeltaUndoLogsTableOrderingComposer
    extends Composer<_$WorkspaceDatabase, $DeltaUndoLogsTable> {
  $$DeltaUndoLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get forwardDeltaJson => $composableBuilder(
    column: $table.forwardDeltaJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inverseDeltaJson => $composableBuilder(
    column: $table.inverseDeltaJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isUndone => $composableBuilder(
    column: $table.isUndone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeltaUndoLogsTableAnnotationComposer
    extends Composer<_$WorkspaceDatabase, $DeltaUndoLogsTable> {
  $$DeltaUndoLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get forwardDeltaJson => $composableBuilder(
    column: $table.forwardDeltaJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get inverseDeltaJson => $composableBuilder(
    column: $table.inverseDeltaJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isUndone =>
      $composableBuilder(column: $table.isUndone, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );
}

class $$DeltaUndoLogsTableTableManager
    extends
        RootTableManager<
          _$WorkspaceDatabase,
          $DeltaUndoLogsTable,
          DeltaUndoLog,
          $$DeltaUndoLogsTableFilterComposer,
          $$DeltaUndoLogsTableOrderingComposer,
          $$DeltaUndoLogsTableAnnotationComposer,
          $$DeltaUndoLogsTableCreateCompanionBuilder,
          $$DeltaUndoLogsTableUpdateCompanionBuilder,
          (
            DeltaUndoLog,
            BaseReferences<
              _$WorkspaceDatabase,
              $DeltaUndoLogsTable,
              DeltaUndoLog
            >,
          ),
          DeltaUndoLog,
          PrefetchHooks Function()
        > {
  $$DeltaUndoLogsTableTableManager(
    _$WorkspaceDatabase db,
    $DeltaUndoLogsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeltaUndoLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeltaUndoLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeltaUndoLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> documentId = const Value.absent(),
                Value<String> actionType = const Value.absent(),
                Value<String> forwardDeltaJson = const Value.absent(),
                Value<String> inverseDeltaJson = const Value.absent(),
                Value<bool> isUndone = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
              }) => DeltaUndoLogsCompanion(
                id: id,
                documentId: documentId,
                actionType: actionType,
                forwardDeltaJson: forwardDeltaJson,
                inverseDeltaJson: inverseDeltaJson,
                isUndone: isUndone,
                createdAtMs: createdAtMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String documentId,
                required String actionType,
                required String forwardDeltaJson,
                required String inverseDeltaJson,
                Value<bool> isUndone = const Value.absent(),
                required int createdAtMs,
              }) => DeltaUndoLogsCompanion.insert(
                id: id,
                documentId: documentId,
                actionType: actionType,
                forwardDeltaJson: forwardDeltaJson,
                inverseDeltaJson: inverseDeltaJson,
                isUndone: isUndone,
                createdAtMs: createdAtMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DeltaUndoLogsTable, DeltaUndoLog>(table),
                  BaseReferences<
                    _$WorkspaceDatabase,
                    $DeltaUndoLogsTable,
                    DeltaUndoLog
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeltaUndoLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$WorkspaceDatabase,
      $DeltaUndoLogsTable,
      DeltaUndoLog,
      $$DeltaUndoLogsTableFilterComposer,
      $$DeltaUndoLogsTableOrderingComposer,
      $$DeltaUndoLogsTableAnnotationComposer,
      $$DeltaUndoLogsTableCreateCompanionBuilder,
      $$DeltaUndoLogsTableUpdateCompanionBuilder,
      (
        DeltaUndoLog,
        BaseReferences<_$WorkspaceDatabase, $DeltaUndoLogsTable, DeltaUndoLog>,
      ),
      DeltaUndoLog,
      PrefetchHooks Function()
    >;

class $WorkspaceDatabaseManager {
  final _$WorkspaceDatabase _db;
  $WorkspaceDatabaseManager(this._db);
  $$FoldersTableTableManager get folders =>
      $$FoldersTableTableManager(_db, _db.folders);
  $$DocumentsTableTableManager get documents =>
      $$DocumentsTableTableManager(_db, _db.documents);
  $$DeltaUndoLogsTableTableManager get deltaUndoLogs =>
      $$DeltaUndoLogsTableTableManager(_db, _db.deltaUndoLogs);
}
