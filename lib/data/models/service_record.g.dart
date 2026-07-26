// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'service_record.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetServiceRecordCollection on Isar {
  IsarCollection<ServiceRecord> get serviceRecords => this.collection();
}

const ServiceRecordSchema = CollectionSchema(
  name: r'ServiceRecord',
  id: 1320320961809859071,
  properties: {
    r'acid': PropertySchema(id: 0, name: r'acid', type: IsarType.long),
    r'ai': PropertySchema(id: 1, name: r'ai', type: IsarType.long),
    r'c': PropertySchema(id: 2, name: r'c', type: IsarType.double),
    r'ca': PropertySchema(id: 3, name: r'ca', type: IsarType.dateTime),
    r'cur': PropertySchema(id: 4, name: r'cur', type: IsarType.string),
    r'i': PropertySchema(id: 5, name: r'i', type: IsarType.long),
    r'ld': PropertySchema(id: 6, name: r'ld', type: IsarType.dateTime),
    r'n': PropertySchema(id: 7, name: r'n', type: IsarType.string),
    r'nd': PropertySchema(id: 8, name: r'nd', type: IsarType.dateTime),
    r'ni': PropertySchema(id: 9, name: r'ni', type: IsarType.long),
    r'ra': PropertySchema(id: 10, name: r'ra', type: IsarType.dateTime),
    r'st': PropertySchema(id: 11, name: r'st', type: IsarType.string),
    r'u': PropertySchema(id: 12, name: r'u', type: IsarType.string),
    r'ua': PropertySchema(id: 13, name: r'ua', type: IsarType.dateTime),
  },

  estimateSize: _serviceRecordEstimateSize,
  serialize: _serviceRecordSerialize,
  deserialize: _serviceRecordDeserialize,
  deserializeProp: _serviceRecordDeserializeProp,
  idName: r'id',
  indexes: {
    r'u': IndexSchema(
      id: 1000067187423537442,
      name: r'u',
      unique: true,
      replace: true,
      properties: [
        IndexPropertySchema(
          name: r'u',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
    r'ai': IndexSchema(
      id: -180535132749040973,
      name: r'ai',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'ai',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'st': IndexSchema(
      id: -6205965093182338675,
      name: r'st',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'st',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
    r'nd': IndexSchema(
      id: 510937655701173326,
      name: r'nd',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'nd',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'ra': IndexSchema(
      id: -4064229627187847112,
      name: r'ra',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'ra',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'acid': IndexSchema(
      id: -2109258478656498867,
      name: r'acid',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'acid',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'ni': IndexSchema(
      id: -1445870346868235943,
      name: r'ni',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'ni',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'ca': IndexSchema(
      id: -7291843037335391810,
      name: r'ca',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'ca',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'ua': IndexSchema(
      id: -1825930124484138412,
      name: r'ua',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'ua',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
  },
  links: {},
  embeddedSchemas: {},

  getId: _serviceRecordGetId,
  getLinks: _serviceRecordGetLinks,
  attach: _serviceRecordAttach,
  version: '3.3.2',
);

int _serviceRecordEstimateSize(
  ServiceRecord object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.currency;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.notes;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.serviceType.length * 3;
  bytesCount += 3 + object.uid.length * 3;
  return bytesCount;
}

void _serviceRecordSerialize(
  ServiceRecord object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeLong(offsets[0], object.accountId);
  writer.writeLong(offsets[1], object.assetId);
  writer.writeDouble(offsets[2], object.cost);
  writer.writeDateTime(offsets[3], object.createdAt);
  writer.writeString(offsets[4], object.currency);
  writer.writeLong(offsets[5], object.intervalDays);
  writer.writeDateTime(offsets[6], object.lastServiceDate);
  writer.writeString(offsets[7], object.notes);
  writer.writeDateTime(offsets[8], object.nextDueDate);
  writer.writeLong(offsets[9], object.notificationId);
  writer.writeDateTime(offsets[10], object.remindAt);
  writer.writeString(offsets[11], object.serviceType);
  writer.writeString(offsets[12], object.uid);
  writer.writeDateTime(offsets[13], object.updatedAt);
}

ServiceRecord _serviceRecordDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = ServiceRecord();
  object.accountId = reader.readLongOrNull(offsets[0]);
  object.assetId = reader.readLong(offsets[1]);
  object.cost = reader.readDoubleOrNull(offsets[2]);
  object.createdAt = reader.readDateTime(offsets[3]);
  object.currency = reader.readStringOrNull(offsets[4]);
  object.intervalDays = reader.readLong(offsets[5]);
  object.id = id;
  object.lastServiceDate = reader.readDateTime(offsets[6]);
  object.notes = reader.readStringOrNull(offsets[7]);
  object.nextDueDate = reader.readDateTimeOrNull(offsets[8]);
  object.notificationId = reader.readLongOrNull(offsets[9]);
  object.remindAt = reader.readDateTimeOrNull(offsets[10]);
  object.serviceType = reader.readString(offsets[11]);
  object.uid = reader.readString(offsets[12]);
  object.updatedAt = reader.readDateTime(offsets[13]);
  return object;
}

P _serviceRecordDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readLongOrNull(offset)) as P;
    case 1:
      return (reader.readLong(offset)) as P;
    case 2:
      return (reader.readDoubleOrNull(offset)) as P;
    case 3:
      return (reader.readDateTime(offset)) as P;
    case 4:
      return (reader.readStringOrNull(offset)) as P;
    case 5:
      return (reader.readLong(offset)) as P;
    case 6:
      return (reader.readDateTime(offset)) as P;
    case 7:
      return (reader.readStringOrNull(offset)) as P;
    case 8:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 9:
      return (reader.readLongOrNull(offset)) as P;
    case 10:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 11:
      return (reader.readString(offset)) as P;
    case 12:
      return (reader.readString(offset)) as P;
    case 13:
      return (reader.readDateTime(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _serviceRecordGetId(ServiceRecord object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _serviceRecordGetLinks(ServiceRecord object) {
  return [];
}

void _serviceRecordAttach(
  IsarCollection<dynamic> col,
  Id id,
  ServiceRecord object,
) {
  object.id = id;
}

extension ServiceRecordByIndex on IsarCollection<ServiceRecord> {
  Future<ServiceRecord?> getByUid(String uid) {
    return getByIndex(r'u', [uid]);
  }

  ServiceRecord? getByUidSync(String uid) {
    return getByIndexSync(r'u', [uid]);
  }

  Future<bool> deleteByUid(String uid) {
    return deleteByIndex(r'u', [uid]);
  }

  bool deleteByUidSync(String uid) {
    return deleteByIndexSync(r'u', [uid]);
  }

  Future<List<ServiceRecord?>> getAllByUid(List<String> uidValues) {
    final values = uidValues.map((e) => [e]).toList();
    return getAllByIndex(r'u', values);
  }

  List<ServiceRecord?> getAllByUidSync(List<String> uidValues) {
    final values = uidValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'u', values);
  }

  Future<int> deleteAllByUid(List<String> uidValues) {
    final values = uidValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'u', values);
  }

  int deleteAllByUidSync(List<String> uidValues) {
    final values = uidValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'u', values);
  }

  Future<Id> putByUid(ServiceRecord object) {
    return putByIndex(r'u', object);
  }

  Id putByUidSync(ServiceRecord object, {bool saveLinks = true}) {
    return putByIndexSync(r'u', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByUid(List<ServiceRecord> objects) {
    return putAllByIndex(r'u', objects);
  }

  List<Id> putAllByUidSync(
    List<ServiceRecord> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(r'u', objects, saveLinks: saveLinks);
  }
}

extension ServiceRecordQueryWhereSort
    on QueryBuilder<ServiceRecord, ServiceRecord, QWhere> {
  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhere> anyAssetId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ai'));
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhere> anyNextDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'nd'));
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhere> anyRemindAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ra'));
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhere> anyAccountId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'acid'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhere> anyNotificationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ni'));
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhere> anyCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ca'));
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhere> anyUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ua'));
    });
  }
}

extension ServiceRecordQueryWhere
    on QueryBuilder<ServiceRecord, ServiceRecord, QWhereClause> {
  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause> idEqualTo(
    Id id,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause> idNotEqualTo(
    Id id,
  ) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause> idGreaterThan(
    Id id, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause> idLessThan(
    Id id, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause> idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.between(
          lower: lowerId,
          includeLower: includeLower,
          upper: upperId,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause> uidEqualTo(
    String uid,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'u', value: [uid]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause> uidNotEqualTo(
    String uid,
  ) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'u',
                lower: [],
                upper: [uid],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'u',
                lower: [uid],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'u',
                lower: [uid],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'u',
                lower: [],
                upper: [uid],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause> assetIdEqualTo(
    int assetId,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ai', value: [assetId]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  assetIdNotEqualTo(int assetId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ai',
                lower: [],
                upper: [assetId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ai',
                lower: [assetId],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ai',
                lower: [assetId],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ai',
                lower: [],
                upper: [assetId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  assetIdGreaterThan(int assetId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ai',
          lower: [assetId],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause> assetIdLessThan(
    int assetId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ai',
          lower: [],
          upper: [assetId],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause> assetIdBetween(
    int lowerAssetId,
    int upperAssetId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ai',
          lower: [lowerAssetId],
          includeLower: includeLower,
          upper: [upperAssetId],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  serviceTypeEqualTo(String serviceType) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'st', value: [serviceType]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  serviceTypeNotEqualTo(String serviceType) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'st',
                lower: [],
                upper: [serviceType],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'st',
                lower: [serviceType],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'st',
                lower: [serviceType],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'st',
                lower: [],
                upper: [serviceType],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  nextDueDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'nd', value: [null]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  nextDueDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'nd',
          lower: [null],
          includeLower: false,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  nextDueDateEqualTo(DateTime? nextDueDate) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'nd', value: [nextDueDate]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  nextDueDateNotEqualTo(DateTime? nextDueDate) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'nd',
                lower: [],
                upper: [nextDueDate],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'nd',
                lower: [nextDueDate],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'nd',
                lower: [nextDueDate],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'nd',
                lower: [],
                upper: [nextDueDate],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  nextDueDateGreaterThan(DateTime? nextDueDate, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'nd',
          lower: [nextDueDate],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  nextDueDateLessThan(DateTime? nextDueDate, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'nd',
          lower: [],
          upper: [nextDueDate],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  nextDueDateBetween(
    DateTime? lowerNextDueDate,
    DateTime? upperNextDueDate, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'nd',
          lower: [lowerNextDueDate],
          includeLower: includeLower,
          upper: [upperNextDueDate],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  remindAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ra', value: [null]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  remindAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ra',
          lower: [null],
          includeLower: false,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause> remindAtEqualTo(
    DateTime? remindAt,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ra', value: [remindAt]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  remindAtNotEqualTo(DateTime? remindAt) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ra',
                lower: [],
                upper: [remindAt],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ra',
                lower: [remindAt],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ra',
                lower: [remindAt],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ra',
                lower: [],
                upper: [remindAt],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  remindAtGreaterThan(DateTime? remindAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ra',
          lower: [remindAt],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  remindAtLessThan(DateTime? remindAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ra',
          lower: [],
          upper: [remindAt],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause> remindAtBetween(
    DateTime? lowerRemindAt,
    DateTime? upperRemindAt, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ra',
          lower: [lowerRemindAt],
          includeLower: includeLower,
          upper: [upperRemindAt],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  accountIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'acid', value: [null]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  accountIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'acid',
          lower: [null],
          includeLower: false,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  accountIdEqualTo(int? accountId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'acid', value: [accountId]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  accountIdNotEqualTo(int? accountId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'acid',
                lower: [],
                upper: [accountId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'acid',
                lower: [accountId],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'acid',
                lower: [accountId],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'acid',
                lower: [],
                upper: [accountId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  accountIdGreaterThan(int? accountId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'acid',
          lower: [accountId],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  accountIdLessThan(int? accountId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'acid',
          lower: [],
          upper: [accountId],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  accountIdBetween(
    int? lowerAccountId,
    int? upperAccountId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'acid',
          lower: [lowerAccountId],
          includeLower: includeLower,
          upper: [upperAccountId],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  notificationIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ni', value: [null]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  notificationIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ni',
          lower: [null],
          includeLower: false,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  notificationIdEqualTo(int? notificationId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ni', value: [notificationId]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  notificationIdNotEqualTo(int? notificationId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ni',
                lower: [],
                upper: [notificationId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ni',
                lower: [notificationId],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ni',
                lower: [notificationId],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ni',
                lower: [],
                upper: [notificationId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  notificationIdGreaterThan(int? notificationId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ni',
          lower: [notificationId],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  notificationIdLessThan(int? notificationId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ni',
          lower: [],
          upper: [notificationId],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  notificationIdBetween(
    int? lowerNotificationId,
    int? upperNotificationId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ni',
          lower: [lowerNotificationId],
          includeLower: includeLower,
          upper: [upperNotificationId],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  createdAtEqualTo(DateTime createdAt) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ca', value: [createdAt]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  createdAtNotEqualTo(DateTime createdAt) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ca',
                lower: [],
                upper: [createdAt],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ca',
                lower: [createdAt],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ca',
                lower: [createdAt],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ca',
                lower: [],
                upper: [createdAt],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  createdAtGreaterThan(DateTime createdAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ca',
          lower: [createdAt],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  createdAtLessThan(DateTime createdAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ca',
          lower: [],
          upper: [createdAt],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  createdAtBetween(
    DateTime lowerCreatedAt,
    DateTime upperCreatedAt, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ca',
          lower: [lowerCreatedAt],
          includeLower: includeLower,
          upper: [upperCreatedAt],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  updatedAtEqualTo(DateTime updatedAt) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ua', value: [updatedAt]),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  updatedAtNotEqualTo(DateTime updatedAt) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ua',
                lower: [],
                upper: [updatedAt],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ua',
                lower: [updatedAt],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ua',
                lower: [updatedAt],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ua',
                lower: [],
                upper: [updatedAt],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  updatedAtGreaterThan(DateTime updatedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ua',
          lower: [updatedAt],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  updatedAtLessThan(DateTime updatedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ua',
          lower: [],
          upper: [updatedAt],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterWhereClause>
  updatedAtBetween(
    DateTime lowerUpdatedAt,
    DateTime upperUpdatedAt, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ua',
          lower: [lowerUpdatedAt],
          includeLower: includeLower,
          upper: [upperUpdatedAt],
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension ServiceRecordQueryFilter
    on QueryBuilder<ServiceRecord, ServiceRecord, QFilterCondition> {
  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  accountIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'acid'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  accountIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'acid'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  accountIdEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'acid', value: value),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  accountIdGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'acid',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  accountIdLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'acid',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  accountIdBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'acid',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  assetIdEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ai', value: value),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  assetIdGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'ai',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  assetIdLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'ai',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  assetIdBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'ai',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  costIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'c'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  costIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'c'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition> costEqualTo(
    double? value, {
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'c', value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  costGreaterThan(
    double? value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'c',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  costLessThan(
    double? value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'c',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition> costBetween(
    double? lower,
    double? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'c',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  createdAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ca', value: value),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  createdAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'ca',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  createdAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'ca',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  createdAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'ca',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  currencyIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'cur'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  currencyIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'cur'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  currencyEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'cur',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  currencyGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'cur',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  currencyLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'cur',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  currencyBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'cur',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  currencyStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'cur',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  currencyEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'cur',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  currencyContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'cur',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  currencyMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'cur',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  currencyIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'cur', value: ''),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  currencyIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'cur', value: ''),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  intervalDaysEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'i', value: value),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  intervalDaysGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'i',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  intervalDaysLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'i',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  intervalDaysBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'i',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition> idEqualTo(
    Id value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  idGreaterThan(Id value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'id',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition> idLessThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'id',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition> idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'id',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  lastServiceDateEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ld', value: value),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  lastServiceDateGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'ld',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  lastServiceDateLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'ld',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  lastServiceDateBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'ld',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notesIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'n'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notesIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'n'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notesEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'n',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notesGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'n',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notesLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'n',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notesBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'n',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notesStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'n',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notesEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'n',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notesContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'n',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notesMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'n',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notesIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'n', value: ''),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notesIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'n', value: ''),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  nextDueDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'nd'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  nextDueDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'nd'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  nextDueDateEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'nd', value: value),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  nextDueDateGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'nd',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  nextDueDateLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'nd',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  nextDueDateBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'nd',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notificationIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'ni'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notificationIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'ni'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notificationIdEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ni', value: value),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notificationIdGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'ni',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notificationIdLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'ni',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  notificationIdBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'ni',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  remindAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'ra'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  remindAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'ra'),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  remindAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ra', value: value),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  remindAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'ra',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  remindAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'ra',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  remindAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'ra',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  serviceTypeEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'st',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  serviceTypeGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'st',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  serviceTypeLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'st',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  serviceTypeBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'st',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  serviceTypeStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'st',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  serviceTypeEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'st',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  serviceTypeContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'st',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  serviceTypeMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'st',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  serviceTypeIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'st', value: ''),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  serviceTypeIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'st', value: ''),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition> uidEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'u',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  uidGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'u',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition> uidLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'u',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition> uidBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'u',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  uidStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'u',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition> uidEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'u',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition> uidContains(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'u',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition> uidMatches(
    String pattern, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'u',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  uidIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'u', value: ''),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  uidIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'u', value: ''),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  updatedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ua', value: value),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  updatedAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'ua',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  updatedAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'ua',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterFilterCondition>
  updatedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'ua',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension ServiceRecordQueryObject
    on QueryBuilder<ServiceRecord, ServiceRecord, QFilterCondition> {}

extension ServiceRecordQueryLinks
    on QueryBuilder<ServiceRecord, ServiceRecord, QFilterCondition> {}

extension ServiceRecordQuerySortBy
    on QueryBuilder<ServiceRecord, ServiceRecord, QSortBy> {
  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByAccountId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'acid', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByAccountIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'acid', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByAssetId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ai', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByAssetIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ai', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByCost() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'c', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByCostDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'c', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ca', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ca', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByCurrency() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cur', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByCurrencyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cur', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByIntervalDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'i', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByIntervalDaysDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'i', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByLastServiceDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ld', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByLastServiceDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ld', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByNotes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'n', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByNotesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'n', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByNextDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nd', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByNextDueDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nd', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByNotificationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ni', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByNotificationIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ni', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByRemindAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ra', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByRemindAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ra', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByServiceType() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'st', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByServiceTypeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'st', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByUid() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'u', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByUidDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'u', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ua', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ua', Sort.desc);
    });
  }
}

extension ServiceRecordQuerySortThenBy
    on QueryBuilder<ServiceRecord, ServiceRecord, QSortThenBy> {
  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByAccountId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'acid', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByAccountIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'acid', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByAssetId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ai', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByAssetIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ai', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByCost() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'c', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByCostDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'c', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ca', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ca', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByCurrency() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cur', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByCurrencyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cur', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByIntervalDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'i', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByIntervalDaysDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'i', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByLastServiceDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ld', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByLastServiceDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ld', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByNotes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'n', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByNotesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'n', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByNextDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nd', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByNextDueDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nd', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByNotificationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ni', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByNotificationIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ni', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByRemindAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ra', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByRemindAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ra', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByServiceType() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'st', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByServiceTypeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'st', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByUid() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'u', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByUidDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'u', Sort.desc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy> thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ua', Sort.asc);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QAfterSortBy>
  thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ua', Sort.desc);
    });
  }
}

extension ServiceRecordQueryWhereDistinct
    on QueryBuilder<ServiceRecord, ServiceRecord, QDistinct> {
  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct> distinctByAccountId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'acid');
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct> distinctByAssetId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ai');
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct> distinctByCost() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'c');
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct> distinctByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ca');
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct> distinctByCurrency({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'cur', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct>
  distinctByIntervalDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'i');
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct>
  distinctByLastServiceDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ld');
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct> distinctByNotes({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'n', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct>
  distinctByNextDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'nd');
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct>
  distinctByNotificationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ni');
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct> distinctByRemindAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ra');
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct> distinctByServiceType({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'st', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct> distinctByUid({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'u', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ServiceRecord, ServiceRecord, QDistinct> distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ua');
    });
  }
}

extension ServiceRecordQueryProperty
    on QueryBuilder<ServiceRecord, ServiceRecord, QQueryProperty> {
  QueryBuilder<ServiceRecord, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<ServiceRecord, int?, QQueryOperations> accountIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'acid');
    });
  }

  QueryBuilder<ServiceRecord, int, QQueryOperations> assetIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ai');
    });
  }

  QueryBuilder<ServiceRecord, double?, QQueryOperations> costProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'c');
    });
  }

  QueryBuilder<ServiceRecord, DateTime, QQueryOperations> createdAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ca');
    });
  }

  QueryBuilder<ServiceRecord, String?, QQueryOperations> currencyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'cur');
    });
  }

  QueryBuilder<ServiceRecord, int, QQueryOperations> intervalDaysProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'i');
    });
  }

  QueryBuilder<ServiceRecord, DateTime, QQueryOperations>
  lastServiceDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ld');
    });
  }

  QueryBuilder<ServiceRecord, String?, QQueryOperations> notesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'n');
    });
  }

  QueryBuilder<ServiceRecord, DateTime?, QQueryOperations>
  nextDueDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'nd');
    });
  }

  QueryBuilder<ServiceRecord, int?, QQueryOperations> notificationIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ni');
    });
  }

  QueryBuilder<ServiceRecord, DateTime?, QQueryOperations> remindAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ra');
    });
  }

  QueryBuilder<ServiceRecord, String, QQueryOperations> serviceTypeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'st');
    });
  }

  QueryBuilder<ServiceRecord, String, QQueryOperations> uidProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'u');
    });
  }

  QueryBuilder<ServiceRecord, DateTime, QQueryOperations> updatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ua');
    });
  }
}
