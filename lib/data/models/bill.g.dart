// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bill.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetBillCollection on Isar {
  IsarCollection<Bill> get bills => this.collection();
}

const BillSchema = CollectionSchema(
  name: r'Bill',
  id: 7031121081258233164,
  properties: {
    r'a': PropertySchema(id: 0, name: r'a', type: IsarType.double),
    r'aid': PropertySchema(id: 1, name: r'aid', type: IsarType.long),
    r'c': PropertySchema(id: 2, name: r'c', type: IsarType.string),
    r'ca': PropertySchema(id: 3, name: r'ca', type: IsarType.dateTime),
    r'ci': PropertySchema(id: 4, name: r'ci', type: IsarType.long),
    r'dd': PropertySchema(id: 5, name: r'dd', type: IsarType.dateTime),
    r'lp': PropertySchema(id: 6, name: r'lp', type: IsarType.dateTime),
    r'n': PropertySchema(id: 7, name: r'n', type: IsarType.string),
    r'nd': PropertySchema(id: 8, name: r'nd', type: IsarType.dateTime),
    r'ni': PropertySchema(id: 9, name: r'ni', type: IsarType.long),
    r'ph': PropertySchema(
      id: 10,
      name: r'ph',
      type: IsarType.objectList,

      target: r'BillPayment',
    ),
    r'r': PropertySchema(
      id: 11,
      name: r'r',
      type: IsarType.byte,
      enumMap: _BillrecurrenceEnumValueMap,
    ),
    r'ra': PropertySchema(id: 12, name: r'ra', type: IsarType.dateTime),
    r's': PropertySchema(
      id: 13,
      name: r's',
      type: IsarType.byte,
      enumMap: _BillstatusEnumValueMap,
    ),
    r'u': PropertySchema(id: 14, name: r'u', type: IsarType.string),
    r'ua': PropertySchema(id: 15, name: r'ua', type: IsarType.dateTime),
  },

  estimateSize: _billEstimateSize,
  serialize: _billSerialize,
  deserialize: _billDeserialize,
  deserializeProp: _billDeserializeProp,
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
    r'ci': IndexSchema(
      id: 2877551129501553145,
      name: r'ci',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'ci',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r's': IndexSchema(
      id: -2974112083446677997,
      name: r's',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r's',
          type: IndexType.value,
          caseSensitive: false,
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
    r'aid': IndexSchema(
      id: -3925539283398539733,
      name: r'aid',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'aid',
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
  embeddedSchemas: {r'BillPayment': BillPaymentSchema},

  getId: _billGetId,
  getLinks: _billGetLinks,
  attach: _billAttach,
  version: '3.3.2',
);

int _billEstimateSize(
  Bill object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.currency.length * 3;
  bytesCount += 3 + object.name.length * 3;
  bytesCount += 3 + object.payments.length * 3;
  {
    final offsets = allOffsets[BillPayment]!;
    for (var i = 0; i < object.payments.length; i++) {
      final value = object.payments[i];
      bytesCount += BillPaymentSchema.estimateSize(value, offsets, allOffsets);
    }
  }
  bytesCount += 3 + object.uid.length * 3;
  return bytesCount;
}

void _billSerialize(
  Bill object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDouble(offsets[0], object.amount);
  writer.writeLong(offsets[1], object.accountId);
  writer.writeString(offsets[2], object.currency);
  writer.writeDateTime(offsets[3], object.createdAt);
  writer.writeLong(offsets[4], object.categoryId);
  writer.writeDateTime(offsets[5], object.dueDate);
  writer.writeDateTime(offsets[6], object.lastPaidAt);
  writer.writeString(offsets[7], object.name);
  writer.writeDateTime(offsets[8], object.nextDueDate);
  writer.writeLong(offsets[9], object.notificationId);
  writer.writeObjectList<BillPayment>(
    offsets[10],
    allOffsets,
    BillPaymentSchema.serialize,
    object.payments,
  );
  writer.writeByte(offsets[11], object.recurrence.index);
  writer.writeDateTime(offsets[12], object.remindAt);
  writer.writeByte(offsets[13], object.status.index);
  writer.writeString(offsets[14], object.uid);
  writer.writeDateTime(offsets[15], object.updatedAt);
}

Bill _billDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = Bill();
  object.amount = reader.readDouble(offsets[0]);
  object.accountId = reader.readLongOrNull(offsets[1]);
  object.currency = reader.readString(offsets[2]);
  object.createdAt = reader.readDateTime(offsets[3]);
  object.categoryId = reader.readLong(offsets[4]);
  object.dueDate = reader.readDateTime(offsets[5]);
  object.id = id;
  object.lastPaidAt = reader.readDateTimeOrNull(offsets[6]);
  object.name = reader.readString(offsets[7]);
  object.nextDueDate = reader.readDateTime(offsets[8]);
  object.notificationId = reader.readLongOrNull(offsets[9]);
  object.payments =
      reader.readObjectList<BillPayment>(
        offsets[10],
        BillPaymentSchema.deserialize,
        allOffsets,
        BillPayment(),
      ) ??
      [];
  object.recurrence =
      _BillrecurrenceValueEnumMap[reader.readByteOrNull(offsets[11])] ??
      BillRecurrence.oneTime;
  object.remindAt = reader.readDateTimeOrNull(offsets[12]);
  object.status =
      _BillstatusValueEnumMap[reader.readByteOrNull(offsets[13])] ??
      BillStatus.pending;
  object.uid = reader.readString(offsets[14]);
  object.updatedAt = reader.readDateTime(offsets[15]);
  return object;
}

P _billDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readDouble(offset)) as P;
    case 1:
      return (reader.readLongOrNull(offset)) as P;
    case 2:
      return (reader.readString(offset)) as P;
    case 3:
      return (reader.readDateTime(offset)) as P;
    case 4:
      return (reader.readLong(offset)) as P;
    case 5:
      return (reader.readDateTime(offset)) as P;
    case 6:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 7:
      return (reader.readString(offset)) as P;
    case 8:
      return (reader.readDateTime(offset)) as P;
    case 9:
      return (reader.readLongOrNull(offset)) as P;
    case 10:
      return (reader.readObjectList<BillPayment>(
                offset,
                BillPaymentSchema.deserialize,
                allOffsets,
                BillPayment(),
              ) ??
              [])
          as P;
    case 11:
      return (_BillrecurrenceValueEnumMap[reader.readByteOrNull(offset)] ??
              BillRecurrence.oneTime)
          as P;
    case 12:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 13:
      return (_BillstatusValueEnumMap[reader.readByteOrNull(offset)] ??
              BillStatus.pending)
          as P;
    case 14:
      return (reader.readString(offset)) as P;
    case 15:
      return (reader.readDateTime(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

const _BillrecurrenceEnumValueMap = {
  'oneTime': 0,
  'monthly': 1,
  'everyTwoMonths': 2,
  'everyThreeMonths': 3,
  'everyFourMonths': 4,
  'everySixMonths': 5,
  'yearly': 6,
};
const _BillrecurrenceValueEnumMap = {
  0: BillRecurrence.oneTime,
  1: BillRecurrence.monthly,
  2: BillRecurrence.everyTwoMonths,
  3: BillRecurrence.everyThreeMonths,
  4: BillRecurrence.everyFourMonths,
  5: BillRecurrence.everySixMonths,
  6: BillRecurrence.yearly,
};
const _BillstatusEnumValueMap = {'pending': 0, 'paid': 1, 'overdue': 2};
const _BillstatusValueEnumMap = {
  0: BillStatus.pending,
  1: BillStatus.paid,
  2: BillStatus.overdue,
};

Id _billGetId(Bill object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _billGetLinks(Bill object) {
  return [];
}

void _billAttach(IsarCollection<dynamic> col, Id id, Bill object) {
  object.id = id;
}

extension BillByIndex on IsarCollection<Bill> {
  Future<Bill?> getByUid(String uid) {
    return getByIndex(r'u', [uid]);
  }

  Bill? getByUidSync(String uid) {
    return getByIndexSync(r'u', [uid]);
  }

  Future<bool> deleteByUid(String uid) {
    return deleteByIndex(r'u', [uid]);
  }

  bool deleteByUidSync(String uid) {
    return deleteByIndexSync(r'u', [uid]);
  }

  Future<List<Bill?>> getAllByUid(List<String> uidValues) {
    final values = uidValues.map((e) => [e]).toList();
    return getAllByIndex(r'u', values);
  }

  List<Bill?> getAllByUidSync(List<String> uidValues) {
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

  Future<Id> putByUid(Bill object) {
    return putByIndex(r'u', object);
  }

  Id putByUidSync(Bill object, {bool saveLinks = true}) {
    return putByIndexSync(r'u', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByUid(List<Bill> objects) {
    return putAllByIndex(r'u', objects);
  }

  List<Id> putAllByUidSync(List<Bill> objects, {bool saveLinks = true}) {
    return putAllByIndexSync(r'u', objects, saveLinks: saveLinks);
  }
}

extension BillQueryWhereSort on QueryBuilder<Bill, Bill, QWhere> {
  QueryBuilder<Bill, Bill, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhere> anyCategoryId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ci'));
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhere> anyStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r's'));
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhere> anyNextDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'nd'));
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhere> anyRemindAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ra'));
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhere> anyAccountId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'aid'),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhere> anyNotificationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ni'));
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhere> anyCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ca'));
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhere> anyUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ua'));
    });
  }
}

extension BillQueryWhere on QueryBuilder<Bill, Bill, QWhereClause> {
  QueryBuilder<Bill, Bill, QAfterWhereClause> idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> idNotEqualTo(Id id) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> idGreaterThan(
    Id id, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> idLessThan(
    Id id, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> idBetween(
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> uidEqualTo(String uid) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'u', value: [uid]),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> uidNotEqualTo(String uid) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> categoryIdEqualTo(
    int categoryId,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ci', value: [categoryId]),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> categoryIdNotEqualTo(
    int categoryId,
  ) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ci',
                lower: [],
                upper: [categoryId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ci',
                lower: [categoryId],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ci',
                lower: [categoryId],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'ci',
                lower: [],
                upper: [categoryId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> categoryIdGreaterThan(
    int categoryId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ci',
          lower: [categoryId],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> categoryIdLessThan(
    int categoryId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ci',
          lower: [],
          upper: [categoryId],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> categoryIdBetween(
    int lowerCategoryId,
    int upperCategoryId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'ci',
          lower: [lowerCategoryId],
          includeLower: includeLower,
          upper: [upperCategoryId],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> statusEqualTo(BillStatus status) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r's', value: [status]),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> statusNotEqualTo(
    BillStatus status,
  ) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r's',
                lower: [],
                upper: [status],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r's',
                lower: [status],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r's',
                lower: [status],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r's',
                lower: [],
                upper: [status],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> statusGreaterThan(
    BillStatus status, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r's',
          lower: [status],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> statusLessThan(
    BillStatus status, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r's',
          lower: [],
          upper: [status],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> statusBetween(
    BillStatus lowerStatus,
    BillStatus upperStatus, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r's',
          lower: [lowerStatus],
          includeLower: includeLower,
          upper: [upperStatus],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> nextDueDateEqualTo(
    DateTime nextDueDate,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'nd', value: [nextDueDate]),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> nextDueDateNotEqualTo(
    DateTime nextDueDate,
  ) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> nextDueDateGreaterThan(
    DateTime nextDueDate, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> nextDueDateLessThan(
    DateTime nextDueDate, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> nextDueDateBetween(
    DateTime lowerNextDueDate,
    DateTime upperNextDueDate, {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> remindAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ra', value: [null]),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> remindAtIsNotNull() {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> remindAtEqualTo(
    DateTime? remindAt,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ra', value: [remindAt]),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> remindAtNotEqualTo(
    DateTime? remindAt,
  ) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> remindAtGreaterThan(
    DateTime? remindAt, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> remindAtLessThan(
    DateTime? remindAt, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> remindAtBetween(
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> accountIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'aid', value: [null]),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> accountIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'aid',
          lower: [null],
          includeLower: false,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> accountIdEqualTo(int? accountId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'aid', value: [accountId]),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> accountIdNotEqualTo(
    int? accountId,
  ) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'aid',
                lower: [],
                upper: [accountId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'aid',
                lower: [accountId],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'aid',
                lower: [accountId],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'aid',
                lower: [],
                upper: [accountId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> accountIdGreaterThan(
    int? accountId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'aid',
          lower: [accountId],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> accountIdLessThan(
    int? accountId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'aid',
          lower: [],
          upper: [accountId],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> accountIdBetween(
    int? lowerAccountId,
    int? upperAccountId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'aid',
          lower: [lowerAccountId],
          includeLower: includeLower,
          upper: [upperAccountId],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> notificationIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ni', value: [null]),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> notificationIdIsNotNull() {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> notificationIdEqualTo(
    int? notificationId,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ni', value: [notificationId]),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> notificationIdNotEqualTo(
    int? notificationId,
  ) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> notificationIdGreaterThan(
    int? notificationId, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> notificationIdLessThan(
    int? notificationId, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> notificationIdBetween(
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> createdAtEqualTo(
    DateTime createdAt,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ca', value: [createdAt]),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> createdAtNotEqualTo(
    DateTime createdAt,
  ) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> createdAtGreaterThan(
    DateTime createdAt, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> createdAtLessThan(
    DateTime createdAt, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> createdAtBetween(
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> updatedAtEqualTo(
    DateTime updatedAt,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ua', value: [updatedAt]),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterWhereClause> updatedAtNotEqualTo(
    DateTime updatedAt,
  ) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> updatedAtGreaterThan(
    DateTime updatedAt, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> updatedAtLessThan(
    DateTime updatedAt, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterWhereClause> updatedAtBetween(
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

extension BillQueryFilter on QueryBuilder<Bill, Bill, QFilterCondition> {
  QueryBuilder<Bill, Bill, QAfterFilterCondition> amountEqualTo(
    double value, {
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'a', value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> amountGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'a',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> amountLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'a',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> amountBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'a',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> accountIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'aid'),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> accountIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'aid'),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> accountIdEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'aid', value: value),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> accountIdGreaterThan(
    int? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'aid',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> accountIdLessThan(
    int? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'aid',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> accountIdBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'aid',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> currencyEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'c',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> currencyGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'c',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> currencyLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'c',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> currencyBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'c',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> currencyStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'c',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> currencyEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'c',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> currencyContains(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'c',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> currencyMatches(
    String pattern, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'c',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> currencyIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'c', value: ''),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> currencyIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'c', value: ''),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> createdAtEqualTo(
    DateTime value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ca', value: value),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> createdAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> createdAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> createdAtBetween(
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> categoryIdEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ci', value: value),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> categoryIdGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'ci',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> categoryIdLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'ci',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> categoryIdBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'ci',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> dueDateEqualTo(
    DateTime value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'dd', value: value),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> dueDateGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'dd',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> dueDateLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'dd',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> dueDateBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'dd',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> idGreaterThan(
    Id value, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> idLessThan(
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> idBetween(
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> lastPaidAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'lp'),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> lastPaidAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'lp'),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> lastPaidAtEqualTo(
    DateTime? value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'lp', value: value),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> lastPaidAtGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lp',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> lastPaidAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lp',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> lastPaidAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lp',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nameEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nameGreaterThan(
    String value, {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nameLessThan(
    String value, {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nameBetween(
    String lower,
    String upper, {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nameStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nameEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nameContains(
    String value, {
    bool caseSensitive = true,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nameMatches(
    String pattern, {
    bool caseSensitive = true,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'n', value: ''),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'n', value: ''),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nextDueDateEqualTo(
    DateTime value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'nd', value: value),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nextDueDateGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nextDueDateLessThan(
    DateTime value, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> nextDueDateBetween(
    DateTime lower,
    DateTime upper, {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> notificationIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'ni'),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> notificationIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'ni'),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> notificationIdEqualTo(
    int? value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ni', value: value),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> notificationIdGreaterThan(
    int? value, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> notificationIdLessThan(
    int? value, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> notificationIdBetween(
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> paymentsLengthEqualTo(
    int length,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'ph', length, true, length, true);
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> paymentsIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'ph', 0, true, 0, true);
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> paymentsIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'ph', 0, false, 999999, true);
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> paymentsLengthLessThan(
    int length, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'ph', 0, true, length, include);
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> paymentsLengthGreaterThan(
    int length, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'ph', length, include, 999999, true);
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> paymentsLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'ph', lower, includeLower, upper, includeUpper);
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> recurrenceEqualTo(
    BillRecurrence value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'r', value: value),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> recurrenceGreaterThan(
    BillRecurrence value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'r',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> recurrenceLessThan(
    BillRecurrence value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'r',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> recurrenceBetween(
    BillRecurrence lower,
    BillRecurrence upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'r',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> remindAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'ra'),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> remindAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'ra'),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> remindAtEqualTo(
    DateTime? value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ra', value: value),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> remindAtGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> remindAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> remindAtBetween(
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> statusEqualTo(
    BillStatus value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r's', value: value),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> statusGreaterThan(
    BillStatus value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r's',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> statusLessThan(
    BillStatus value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r's',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> statusBetween(
    BillStatus lower,
    BillStatus upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r's',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> uidEqualTo(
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> uidGreaterThan(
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> uidLessThan(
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> uidBetween(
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> uidStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> uidEndsWith(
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> uidContains(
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> uidMatches(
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> uidIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'u', value: ''),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> uidIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'u', value: ''),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> updatedAtEqualTo(
    DateTime value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ua', value: value),
      );
    });
  }

  QueryBuilder<Bill, Bill, QAfterFilterCondition> updatedAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> updatedAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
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

  QueryBuilder<Bill, Bill, QAfterFilterCondition> updatedAtBetween(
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

extension BillQueryObject on QueryBuilder<Bill, Bill, QFilterCondition> {
  QueryBuilder<Bill, Bill, QAfterFilterCondition> paymentsElement(
    FilterQuery<BillPayment> q,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.object(q, r'ph');
    });
  }
}

extension BillQueryLinks on QueryBuilder<Bill, Bill, QFilterCondition> {}

extension BillQuerySortBy on QueryBuilder<Bill, Bill, QSortBy> {
  QueryBuilder<Bill, Bill, QAfterSortBy> sortByAmount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'a', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByAmountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'a', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByAccountId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'aid', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByAccountIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'aid', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByCurrency() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'c', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByCurrencyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'c', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ca', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ca', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByCategoryId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ci', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByCategoryIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ci', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dd', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByDueDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dd', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByLastPaidAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lp', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByLastPaidAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lp', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'n', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'n', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByNextDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nd', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByNextDueDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nd', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByNotificationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ni', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByNotificationIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ni', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByRecurrence() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'r', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByRecurrenceDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'r', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByRemindAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ra', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByRemindAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ra', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r's', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByStatusDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r's', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByUid() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'u', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByUidDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'u', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ua', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ua', Sort.desc);
    });
  }
}

extension BillQuerySortThenBy on QueryBuilder<Bill, Bill, QSortThenBy> {
  QueryBuilder<Bill, Bill, QAfterSortBy> thenByAmount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'a', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByAmountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'a', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByAccountId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'aid', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByAccountIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'aid', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByCurrency() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'c', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByCurrencyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'c', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ca', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ca', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByCategoryId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ci', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByCategoryIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ci', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dd', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByDueDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dd', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByLastPaidAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lp', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByLastPaidAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lp', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'n', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'n', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByNextDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nd', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByNextDueDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nd', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByNotificationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ni', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByNotificationIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ni', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByRecurrence() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'r', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByRecurrenceDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'r', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByRemindAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ra', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByRemindAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ra', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r's', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByStatusDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r's', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByUid() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'u', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByUidDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'u', Sort.desc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ua', Sort.asc);
    });
  }

  QueryBuilder<Bill, Bill, QAfterSortBy> thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ua', Sort.desc);
    });
  }
}

extension BillQueryWhereDistinct on QueryBuilder<Bill, Bill, QDistinct> {
  QueryBuilder<Bill, Bill, QDistinct> distinctByAmount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'a');
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByAccountId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'aid');
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByCurrency({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'c', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ca');
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByCategoryId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ci');
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'dd');
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByLastPaidAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lp');
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByName({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'n', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByNextDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'nd');
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByNotificationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ni');
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByRecurrence() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'r');
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByRemindAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ra');
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r's');
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByUid({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'u', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<Bill, Bill, QDistinct> distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ua');
    });
  }
}

extension BillQueryProperty on QueryBuilder<Bill, Bill, QQueryProperty> {
  QueryBuilder<Bill, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<Bill, double, QQueryOperations> amountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'a');
    });
  }

  QueryBuilder<Bill, int?, QQueryOperations> accountIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'aid');
    });
  }

  QueryBuilder<Bill, String, QQueryOperations> currencyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'c');
    });
  }

  QueryBuilder<Bill, DateTime, QQueryOperations> createdAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ca');
    });
  }

  QueryBuilder<Bill, int, QQueryOperations> categoryIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ci');
    });
  }

  QueryBuilder<Bill, DateTime, QQueryOperations> dueDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'dd');
    });
  }

  QueryBuilder<Bill, DateTime?, QQueryOperations> lastPaidAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lp');
    });
  }

  QueryBuilder<Bill, String, QQueryOperations> nameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'n');
    });
  }

  QueryBuilder<Bill, DateTime, QQueryOperations> nextDueDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'nd');
    });
  }

  QueryBuilder<Bill, int?, QQueryOperations> notificationIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ni');
    });
  }

  QueryBuilder<Bill, List<BillPayment>, QQueryOperations> paymentsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ph');
    });
  }

  QueryBuilder<Bill, BillRecurrence, QQueryOperations> recurrenceProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'r');
    });
  }

  QueryBuilder<Bill, DateTime?, QQueryOperations> remindAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ra');
    });
  }

  QueryBuilder<Bill, BillStatus, QQueryOperations> statusProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r's');
    });
  }

  QueryBuilder<Bill, String, QQueryOperations> uidProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'u');
    });
  }

  QueryBuilder<Bill, DateTime, QQueryOperations> updatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ua');
    });
  }
}

// **************************************************************************
// IsarEmbeddedGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

const BillPaymentSchema = Schema(
  name: r'BillPayment',
  id: -5084785367837299832,
  properties: {
    r'a': PropertySchema(id: 0, name: r'a', type: IsarType.double),
    r'd': PropertySchema(id: 1, name: r'd', type: IsarType.dateTime),
    r'p': PropertySchema(id: 2, name: r'p', type: IsarType.dateTime),
  },

  estimateSize: _billPaymentEstimateSize,
  serialize: _billPaymentSerialize,
  deserialize: _billPaymentDeserialize,
  deserializeProp: _billPaymentDeserializeProp,
);

int _billPaymentEstimateSize(
  BillPayment object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  return bytesCount;
}

void _billPaymentSerialize(
  BillPayment object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDouble(offsets[0], object.amount);
  writer.writeDateTime(offsets[1], object.dueDate);
  writer.writeDateTime(offsets[2], object.paidAt);
}

BillPayment _billPaymentDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = BillPayment(
    amount: reader.readDoubleOrNull(offsets[0]),
    dueDate: reader.readDateTimeOrNull(offsets[1]),
    paidAt: reader.readDateTimeOrNull(offsets[2]),
  );
  return object;
}

P _billPaymentDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readDoubleOrNull(offset)) as P;
    case 1:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 2:
      return (reader.readDateTimeOrNull(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

extension BillPaymentQueryFilter
    on QueryBuilder<BillPayment, BillPayment, QFilterCondition> {
  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition> amountIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'a'),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition>
  amountIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'a'),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition> amountEqualTo(
    double? value, {
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'a', value: value, epsilon: epsilon),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition>
  amountGreaterThan(
    double? value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'a',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition> amountLessThan(
    double? value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'a',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition> amountBetween(
    double? lower,
    double? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'a',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition>
  dueDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'd'),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition>
  dueDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'd'),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition> dueDateEqualTo(
    DateTime? value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'd', value: value),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition>
  dueDateGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'd',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition> dueDateLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'd',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition> dueDateBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'd',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition> paidAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'p'),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition>
  paidAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'p'),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition> paidAtEqualTo(
    DateTime? value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'p', value: value),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition>
  paidAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'p',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition> paidAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'p',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<BillPayment, BillPayment, QAfterFilterCondition> paidAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'p',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension BillPaymentQueryObject
    on QueryBuilder<BillPayment, BillPayment, QFilterCondition> {}
