// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_item.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetTaskItemCollection on Isar {
  IsarCollection<TaskItem> get taskItems => this.collection();
}

const TaskItemSchema = CollectionSchema(
  name: r'TaskItem',
  id: 2171180427076855156,
  properties: {
    r'c': PropertySchema(id: 0, name: r'c', type: IsarType.bool),
    r'ca': PropertySchema(id: 1, name: r'ca', type: IsarType.dateTime),
    r'cr': PropertySchema(id: 2, name: r'cr', type: IsarType.dateTime),
    r'd': PropertySchema(id: 3, name: r'd', type: IsarType.string),
    r'dd': PropertySchema(id: 4, name: r'dd', type: IsarType.dateTime),
    r'ir': PropertySchema(id: 5, name: r'ir', type: IsarType.bool),
    r'iro': PropertySchema(id: 6, name: r'iro', type: IsarType.bool),
    r'lt': PropertySchema(id: 7, name: r'lt', type: IsarType.long),
    r'ni': PropertySchema(id: 8, name: r'ni', type: IsarType.long),
    r'nint': PropertySchema(
      id: 9,
      name: r'nint',
      type: IsarType.byte,
      enumMap: _TaskItemnotificationIntensityEnumValueMap,
    ),
    r'p': PropertySchema(
      id: 10,
      name: r'p',
      type: IsarType.byte,
      enumMap: _TaskItempriorityEnumValueMap,
    ),
    r'ra': PropertySchema(id: 11, name: r'ra', type: IsarType.dateTime),
    r'rcd': PropertySchema(id: 12, name: r'rcd', type: IsarType.longList),
    r'rci': PropertySchema(id: 13, name: r'rci', type: IsarType.long),
    r'rco': PropertySchema(id: 14, name: r'rco', type: IsarType.long),
    r'rct': PropertySchema(
      id: 15,
      name: r'rct',
      type: IsarType.byte,
      enumMap: _TaskItemrecurrenceTypeEnumValueMap,
    ),
    r'red': PropertySchema(id: 16, name: r'red', type: IsarType.dateTime),
    r'rmo': PropertySchema(id: 17, name: r'rmo', type: IsarType.long),
    r'rts': PropertySchema(id: 18, name: r'rts', type: IsarType.dateTimeList),
    r'sid': PropertySchema(id: 19, name: r'sid', type: IsarType.string),
    r'sk': PropertySchema(id: 20, name: r'sk', type: IsarType.bool),
    r'skn': PropertySchema(id: 21, name: r'skn', type: IsarType.long),
    r'skt': PropertySchema(id: 22, name: r'skt', type: IsarType.dateTime),
    r'sp': PropertySchema(id: 23, name: r'sp', type: IsarType.bool),
    r'st': PropertySchema(
      id: 24,
      name: r'st',
      type: IsarType.objectList,

      target: r'SubTask',
    ),
    r't': PropertySchema(id: 25, name: r't', type: IsarType.string),
    r'typ': PropertySchema(
      id: 26,
      name: r'typ',
      type: IsarType.byte,
      enumMap: _TaskItemtaskTypeEnumValueMap,
    ),
    r'u': PropertySchema(id: 27, name: r'u', type: IsarType.string),
    r'ua': PropertySchema(id: 28, name: r'ua', type: IsarType.dateTime),
  },

  estimateSize: _taskItemEstimateSize,
  serialize: _taskItemSerialize,
  deserialize: _taskItemDeserialize,
  deserializeProp: _taskItemDeserializeProp,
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
    r'dd': IndexSchema(
      id: -8818502632061853383,
      name: r'dd',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'dd',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'p': IndexSchema(
      id: -4746542111220524153,
      name: r'p',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'p',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'sid': IndexSchema(
      id: 3962831672660911250,
      name: r'sid',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'sid',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
    r'c': IndexSchema(
      id: -8340629563394885605,
      name: r'c',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'c',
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
    r'cr': IndexSchema(
      id: -697506797092228320,
      name: r'cr',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'cr',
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
  embeddedSchemas: {r'SubTask': SubTaskSchema},

  getId: _taskItemGetId,
  getLinks: _taskItemGetLinks,
  attach: _taskItemAttach,
  version: '3.3.2',
);

int _taskItemEstimateSize(
  TaskItem object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.description;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.recurrenceDays.length * 8;
  bytesCount += 3 + object.reminderTimes.length * 8;
  {
    final value = object.seriesId;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.subTasks.length * 3;
  {
    final offsets = allOffsets[SubTask]!;
    for (var i = 0; i < object.subTasks.length; i++) {
      final value = object.subTasks[i];
      bytesCount += SubTaskSchema.estimateSize(value, offsets, allOffsets);
    }
  }
  bytesCount += 3 + object.title.length * 3;
  bytesCount += 3 + object.uid.length * 3;
  return bytesCount;
}

void _taskItemSerialize(
  TaskItem object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeBool(offsets[0], object.isCompleted);
  writer.writeDateTime(offsets[1], object.completedAt);
  writer.writeDateTime(offsets[2], object.createdAt);
  writer.writeString(offsets[3], object.description);
  writer.writeDateTime(offsets[4], object.dueDate);
  writer.writeBool(offsets[5], object.isRecurring);
  writer.writeBool(offsets[6], object.isReminderOnly);
  writer.writeLong(offsets[7], object.linkedTransactionId);
  writer.writeLong(offsets[8], object.notificationId);
  writer.writeByte(offsets[9], object.notificationIntensity.index);
  writer.writeByte(offsets[10], object.priority.index);
  writer.writeDateTime(offsets[11], object.remindAt);
  writer.writeLongList(offsets[12], object.recurrenceDays);
  writer.writeLong(offsets[13], object.recurrenceInterval);
  writer.writeLong(offsets[14], object.recurrenceCount);
  writer.writeByte(offsets[15], object.recurrenceType.index);
  writer.writeDateTime(offsets[16], object.recurrenceEndDate);
  writer.writeLong(offsets[17], object.recurrenceMaxOccurrences);
  writer.writeDateTimeList(offsets[18], object.reminderTimes);
  writer.writeString(offsets[19], object.seriesId);
  writer.writeBool(offsets[20], object.isSkipped);
  writer.writeLong(offsets[21], object.skippedCount);
  writer.writeDateTime(offsets[22], object.skippedThrough);
  writer.writeBool(offsets[23], object.isSeriesPaused);
  writer.writeObjectList<SubTask>(
    offsets[24],
    allOffsets,
    SubTaskSchema.serialize,
    object.subTasks,
  );
  writer.writeString(offsets[25], object.title);
  writer.writeByte(offsets[26], object.taskType.index);
  writer.writeString(offsets[27], object.uid);
  writer.writeDateTime(offsets[28], object.updatedAt);
}

TaskItem _taskItemDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = TaskItem();
  object.isCompleted = reader.readBool(offsets[0]);
  object.completedAt = reader.readDateTimeOrNull(offsets[1]);
  object.createdAt = reader.readDateTime(offsets[2]);
  object.description = reader.readStringOrNull(offsets[3]);
  object.dueDate = reader.readDateTimeOrNull(offsets[4]);
  object.id = id;
  object.isRecurring = reader.readBool(offsets[5]);
  object.isReminderOnly = reader.readBool(offsets[6]);
  object.linkedTransactionId = reader.readLongOrNull(offsets[7]);
  object.notificationId = reader.readLongOrNull(offsets[8]);
  object.notificationIntensity =
      _TaskItemnotificationIntensityValueEnumMap[reader.readByteOrNull(
        offsets[9],
      )] ??
      NotificationIntensity.light;
  object.priority =
      _TaskItempriorityValueEnumMap[reader.readByteOrNull(offsets[10])] ??
      TaskPriority.low;
  object.remindAt = reader.readDateTimeOrNull(offsets[11]);
  object.recurrenceDays = reader.readLongList(offsets[12]) ?? [];
  object.recurrenceInterval = reader.readLong(offsets[13]);
  object.recurrenceCount = reader.readLong(offsets[14]);
  object.recurrenceType =
      _TaskItemrecurrenceTypeValueEnumMap[reader.readByteOrNull(offsets[15])] ??
      RecurrenceType.daily;
  object.recurrenceEndDate = reader.readDateTimeOrNull(offsets[16]);
  object.recurrenceMaxOccurrences = reader.readLongOrNull(offsets[17]);
  object.reminderTimes = reader.readDateTimeList(offsets[18]) ?? [];
  object.seriesId = reader.readStringOrNull(offsets[19]);
  object.isSkipped = reader.readBool(offsets[20]);
  object.skippedCount = reader.readLongOrNull(offsets[21]);
  object.skippedThrough = reader.readDateTimeOrNull(offsets[22]);
  object.isSeriesPaused = reader.readBool(offsets[23]);
  object.subTasks =
      reader.readObjectList<SubTask>(
        offsets[24],
        SubTaskSchema.deserialize,
        allOffsets,
        SubTask(),
      ) ??
      [];
  object.title = reader.readString(offsets[25]);
  object.taskType =
      _TaskItemtaskTypeValueEnumMap[reader.readByteOrNull(offsets[26])] ??
      TaskType.personal;
  object.uid = reader.readString(offsets[27]);
  object.updatedAt = reader.readDateTime(offsets[28]);
  return object;
}

P _taskItemDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readBool(offset)) as P;
    case 1:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 2:
      return (reader.readDateTime(offset)) as P;
    case 3:
      return (reader.readStringOrNull(offset)) as P;
    case 4:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 5:
      return (reader.readBool(offset)) as P;
    case 6:
      return (reader.readBool(offset)) as P;
    case 7:
      return (reader.readLongOrNull(offset)) as P;
    case 8:
      return (reader.readLongOrNull(offset)) as P;
    case 9:
      return (_TaskItemnotificationIntensityValueEnumMap[reader.readByteOrNull(
                offset,
              )] ??
              NotificationIntensity.light)
          as P;
    case 10:
      return (_TaskItempriorityValueEnumMap[reader.readByteOrNull(offset)] ??
              TaskPriority.low)
          as P;
    case 11:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 12:
      return (reader.readLongList(offset) ?? []) as P;
    case 13:
      return (reader.readLong(offset)) as P;
    case 14:
      return (reader.readLong(offset)) as P;
    case 15:
      return (_TaskItemrecurrenceTypeValueEnumMap[reader.readByteOrNull(
                offset,
              )] ??
              RecurrenceType.daily)
          as P;
    case 16:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 17:
      return (reader.readLongOrNull(offset)) as P;
    case 18:
      return (reader.readDateTimeList(offset) ?? []) as P;
    case 19:
      return (reader.readStringOrNull(offset)) as P;
    case 20:
      return (reader.readBool(offset)) as P;
    case 21:
      return (reader.readLongOrNull(offset)) as P;
    case 22:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 23:
      return (reader.readBool(offset)) as P;
    case 24:
      return (reader.readObjectList<SubTask>(
                offset,
                SubTaskSchema.deserialize,
                allOffsets,
                SubTask(),
              ) ??
              [])
          as P;
    case 25:
      return (reader.readString(offset)) as P;
    case 26:
      return (_TaskItemtaskTypeValueEnumMap[reader.readByteOrNull(offset)] ??
              TaskType.personal)
          as P;
    case 27:
      return (reader.readString(offset)) as P;
    case 28:
      return (reader.readDateTime(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

const _TaskItemnotificationIntensityEnumValueMap = {
  'light': 0,
  'medium': 1,
  'strong': 2,
};
const _TaskItemnotificationIntensityValueEnumMap = {
  0: NotificationIntensity.light,
  1: NotificationIntensity.medium,
  2: NotificationIntensity.strong,
};
const _TaskItempriorityEnumValueMap = {
  'low': 0,
  'medium': 1,
  'high': 2,
  'urgent': 3,
};
const _TaskItempriorityValueEnumMap = {
  0: TaskPriority.low,
  1: TaskPriority.medium,
  2: TaskPriority.high,
  3: TaskPriority.urgent,
};
const _TaskItemrecurrenceTypeEnumValueMap = {
  'daily': 0,
  'weekly': 1,
  'biweekly': 2,
  'monthly': 3,
  'yearly': 4,
};
const _TaskItemrecurrenceTypeValueEnumMap = {
  0: RecurrenceType.daily,
  1: RecurrenceType.weekly,
  2: RecurrenceType.biweekly,
  3: RecurrenceType.monthly,
  4: RecurrenceType.yearly,
};
const _TaskItemtaskTypeEnumValueMap = {
  'personal': 0,
  'work': 1,
  'shopping': 2,
  'health': 3,
  'birthday': 4,
  'appointment': 5,
  'financial': 6,
  'custom': 7,
};
const _TaskItemtaskTypeValueEnumMap = {
  0: TaskType.personal,
  1: TaskType.work,
  2: TaskType.shopping,
  3: TaskType.health,
  4: TaskType.birthday,
  5: TaskType.appointment,
  6: TaskType.financial,
  7: TaskType.custom,
};

Id _taskItemGetId(TaskItem object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _taskItemGetLinks(TaskItem object) {
  return [];
}

void _taskItemAttach(IsarCollection<dynamic> col, Id id, TaskItem object) {
  object.id = id;
}

extension TaskItemByIndex on IsarCollection<TaskItem> {
  Future<TaskItem?> getByUid(String uid) {
    return getByIndex(r'u', [uid]);
  }

  TaskItem? getByUidSync(String uid) {
    return getByIndexSync(r'u', [uid]);
  }

  Future<bool> deleteByUid(String uid) {
    return deleteByIndex(r'u', [uid]);
  }

  bool deleteByUidSync(String uid) {
    return deleteByIndexSync(r'u', [uid]);
  }

  Future<List<TaskItem?>> getAllByUid(List<String> uidValues) {
    final values = uidValues.map((e) => [e]).toList();
    return getAllByIndex(r'u', values);
  }

  List<TaskItem?> getAllByUidSync(List<String> uidValues) {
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

  Future<Id> putByUid(TaskItem object) {
    return putByIndex(r'u', object);
  }

  Id putByUidSync(TaskItem object, {bool saveLinks = true}) {
    return putByIndexSync(r'u', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByUid(List<TaskItem> objects) {
    return putAllByIndex(r'u', objects);
  }

  List<Id> putAllByUidSync(List<TaskItem> objects, {bool saveLinks = true}) {
    return putAllByIndexSync(r'u', objects, saveLinks: saveLinks);
  }
}

extension TaskItemQueryWhereSort on QueryBuilder<TaskItem, TaskItem, QWhere> {
  QueryBuilder<TaskItem, TaskItem, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhere> anyDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'dd'));
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhere> anyPriority() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'p'));
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhere> anyIsCompleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'c'));
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhere> anyRemindAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ra'));
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhere> anyNotificationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ni'));
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhere> anyCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'cr'));
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhere> anyUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IndexWhereClause.any(indexName: r'ua'));
    });
  }
}

extension TaskItemQueryWhere on QueryBuilder<TaskItem, TaskItem, QWhereClause> {
  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> idNotEqualTo(Id id) {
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> idGreaterThan(
    Id id, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> idLessThan(
    Id id, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> idBetween(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> uidEqualTo(String uid) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'u', value: [uid]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> uidNotEqualTo(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> dueDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'dd', value: [null]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> dueDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'dd',
          lower: [null],
          includeLower: false,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> dueDateEqualTo(
    DateTime? dueDate,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'dd', value: [dueDate]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> dueDateNotEqualTo(
    DateTime? dueDate,
  ) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'dd',
                lower: [],
                upper: [dueDate],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'dd',
                lower: [dueDate],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'dd',
                lower: [dueDate],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'dd',
                lower: [],
                upper: [dueDate],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> dueDateGreaterThan(
    DateTime? dueDate, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'dd',
          lower: [dueDate],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> dueDateLessThan(
    DateTime? dueDate, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'dd',
          lower: [],
          upper: [dueDate],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> dueDateBetween(
    DateTime? lowerDueDate,
    DateTime? upperDueDate, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'dd',
          lower: [lowerDueDate],
          includeLower: includeLower,
          upper: [upperDueDate],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> priorityEqualTo(
    TaskPriority priority,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'p', value: [priority]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> priorityNotEqualTo(
    TaskPriority priority,
  ) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'p',
                lower: [],
                upper: [priority],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'p',
                lower: [priority],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'p',
                lower: [priority],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'p',
                lower: [],
                upper: [priority],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> priorityGreaterThan(
    TaskPriority priority, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'p',
          lower: [priority],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> priorityLessThan(
    TaskPriority priority, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'p',
          lower: [],
          upper: [priority],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> priorityBetween(
    TaskPriority lowerPriority,
    TaskPriority upperPriority, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'p',
          lower: [lowerPriority],
          includeLower: includeLower,
          upper: [upperPriority],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> seriesIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'sid', value: [null]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> seriesIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'sid',
          lower: [null],
          includeLower: false,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> seriesIdEqualTo(
    String? seriesId,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'sid', value: [seriesId]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> seriesIdNotEqualTo(
    String? seriesId,
  ) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'sid',
                lower: [],
                upper: [seriesId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'sid',
                lower: [seriesId],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'sid',
                lower: [seriesId],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'sid',
                lower: [],
                upper: [seriesId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> isCompletedEqualTo(
    bool isCompleted,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'c', value: [isCompleted]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> isCompletedNotEqualTo(
    bool isCompleted,
  ) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'c',
                lower: [],
                upper: [isCompleted],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'c',
                lower: [isCompleted],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'c',
                lower: [isCompleted],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'c',
                lower: [],
                upper: [isCompleted],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> remindAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ra', value: [null]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> remindAtIsNotNull() {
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> remindAtEqualTo(
    DateTime? remindAt,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ra', value: [remindAt]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> remindAtNotEqualTo(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> remindAtGreaterThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> remindAtLessThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> remindAtBetween(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> notificationIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ni', value: [null]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause>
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> notificationIdEqualTo(
    int? notificationId,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ni', value: [notificationId]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> notificationIdNotEqualTo(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> notificationIdGreaterThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> notificationIdLessThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> notificationIdBetween(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> createdAtEqualTo(
    DateTime createdAt,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'cr', value: [createdAt]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> createdAtNotEqualTo(
    DateTime createdAt,
  ) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'cr',
                lower: [],
                upper: [createdAt],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'cr',
                lower: [createdAt],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'cr',
                lower: [createdAt],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'cr',
                lower: [],
                upper: [createdAt],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> createdAtGreaterThan(
    DateTime createdAt, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'cr',
          lower: [createdAt],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> createdAtLessThan(
    DateTime createdAt, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'cr',
          lower: [],
          upper: [createdAt],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> createdAtBetween(
    DateTime lowerCreatedAt,
    DateTime upperCreatedAt, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'cr',
          lower: [lowerCreatedAt],
          includeLower: includeLower,
          upper: [upperCreatedAt],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> updatedAtEqualTo(
    DateTime updatedAt,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'ua', value: [updatedAt]),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> updatedAtNotEqualTo(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> updatedAtGreaterThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> updatedAtLessThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterWhereClause> updatedAtBetween(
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

extension TaskItemQueryFilter
    on QueryBuilder<TaskItem, TaskItem, QFilterCondition> {
  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> isCompletedEqualTo(
    bool value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'c', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> completedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'ca'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  completedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'ca'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> completedAtEqualTo(
    DateTime? value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ca', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  completedAtGreaterThan(DateTime? value, {bool include = false}) {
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> completedAtLessThan(
    DateTime? value, {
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> completedAtBetween(
    DateTime? lower,
    DateTime? upper, {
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> createdAtEqualTo(
    DateTime value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'cr', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> createdAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'cr',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> createdAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'cr',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> createdAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'cr',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> descriptionIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'd'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  descriptionIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'd'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> descriptionEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'd',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  descriptionGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'd',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> descriptionLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'd',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> descriptionBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'd',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> descriptionStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'd',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> descriptionEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'd',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> descriptionContains(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'd',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> descriptionMatches(
    String pattern, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'd',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> descriptionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'd', value: ''),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  descriptionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'd', value: ''),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> dueDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'dd'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> dueDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'dd'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> dueDateEqualTo(
    DateTime? value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'dd', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> dueDateGreaterThan(
    DateTime? value, {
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> dueDateLessThan(
    DateTime? value, {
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> dueDateBetween(
    DateTime? lower,
    DateTime? upper, {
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> idGreaterThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> idLessThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> idBetween(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> isRecurringEqualTo(
    bool value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ir', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> isReminderOnlyEqualTo(
    bool value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'iro', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  linkedTransactionIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'lt'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  linkedTransactionIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'lt'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  linkedTransactionIdEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'lt', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  linkedTransactionIdGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  linkedTransactionIdLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  linkedTransactionIdBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  notificationIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'ni'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  notificationIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'ni'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> notificationIdEqualTo(
    int? value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ni', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> notificationIdBetween(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  notificationIntensityEqualTo(NotificationIntensity value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'nint', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  notificationIntensityGreaterThan(
    NotificationIntensity value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'nint',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  notificationIntensityLessThan(
    NotificationIntensity value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'nint',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  notificationIntensityBetween(
    NotificationIntensity lower,
    NotificationIntensity upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'nint',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> priorityEqualTo(
    TaskPriority value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'p', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> priorityGreaterThan(
    TaskPriority value, {
    bool include = false,
  }) {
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> priorityLessThan(
    TaskPriority value, {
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> priorityBetween(
    TaskPriority lower,
    TaskPriority upper, {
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> remindAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'ra'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> remindAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'ra'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> remindAtEqualTo(
    DateTime? value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ra', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> remindAtGreaterThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> remindAtLessThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> remindAtBetween(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceDaysElementEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'rcd', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceDaysElementGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'rcd',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceDaysElementLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'rcd',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceDaysElementBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'rcd',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceDaysLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rcd', length, true, length, true);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceDaysIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rcd', 0, true, 0, true);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceDaysIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rcd', 0, false, 999999, true);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceDaysLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rcd', 0, true, length, include);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceDaysLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rcd', length, include, 999999, true);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceDaysLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rcd', lower, includeLower, upper, includeUpper);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceIntervalEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'rci', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceIntervalGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'rci',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceIntervalLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'rci',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceIntervalBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'rci',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceCountEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'rco', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceCountGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'rco',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceCountLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'rco',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceCountBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'rco',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> recurrenceTypeEqualTo(
    RecurrenceType value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'rct', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceTypeGreaterThan(RecurrenceType value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'rct',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceTypeLessThan(RecurrenceType value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'rct',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> recurrenceTypeBetween(
    RecurrenceType lower,
    RecurrenceType upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'rct',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceEndDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'red'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceEndDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'red'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceEndDateEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'red', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceEndDateGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'red',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceEndDateLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'red',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceEndDateBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'red',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceMaxOccurrencesIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'rmo'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceMaxOccurrencesIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'rmo'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceMaxOccurrencesEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'rmo', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceMaxOccurrencesGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'rmo',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceMaxOccurrencesLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'rmo',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  recurrenceMaxOccurrencesBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'rmo',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  reminderTimesElementEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'rts', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  reminderTimesElementGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'rts',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  reminderTimesElementLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'rts',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  reminderTimesElementBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'rts',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  reminderTimesLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rts', length, true, length, true);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  reminderTimesIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rts', 0, true, 0, true);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  reminderTimesIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rts', 0, false, 999999, true);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  reminderTimesLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rts', 0, true, length, include);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  reminderTimesLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rts', length, include, 999999, true);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  reminderTimesLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'rts', lower, includeLower, upper, includeUpper);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> seriesIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'sid'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> seriesIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'sid'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> seriesIdEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'sid',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> seriesIdGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'sid',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> seriesIdLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'sid',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> seriesIdBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'sid',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> seriesIdStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'sid',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> seriesIdEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'sid',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> seriesIdContains(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'sid',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> seriesIdMatches(
    String pattern, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'sid',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> seriesIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'sid', value: ''),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> seriesIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'sid', value: ''),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> isSkippedEqualTo(
    bool value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'sk', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> skippedCountIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'skn'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  skippedCountIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'skn'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> skippedCountEqualTo(
    int? value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'skn', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  skippedCountGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'skn',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> skippedCountLessThan(
    int? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'skn',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> skippedCountBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'skn',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  skippedThroughIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'skt'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  skippedThroughIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'skt'),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> skippedThroughEqualTo(
    DateTime? value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'skt', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  skippedThroughGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'skt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  skippedThroughLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'skt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> skippedThroughBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'skt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> isSeriesPausedEqualTo(
    bool value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'sp', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> subTasksLengthEqualTo(
    int length,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'st', length, true, length, true);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> subTasksIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'st', 0, true, 0, true);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> subTasksIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'st', 0, false, 999999, true);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  subTasksLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'st', 0, true, length, include);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition>
  subTasksLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'st', length, include, 999999, true);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> subTasksLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'st', lower, includeLower, upper, includeUpper);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> titleEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r't',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> titleGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r't',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> titleLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r't',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> titleBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r't',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> titleStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r't',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> titleEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r't',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> titleContains(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r't',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> titleMatches(
    String pattern, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r't',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> titleIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r't', value: ''),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> titleIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r't', value: ''),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> taskTypeEqualTo(
    TaskType value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'typ', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> taskTypeGreaterThan(
    TaskType value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'typ',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> taskTypeLessThan(
    TaskType value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'typ',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> taskTypeBetween(
    TaskType lower,
    TaskType upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'typ',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> uidEqualTo(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> uidGreaterThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> uidLessThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> uidBetween(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> uidStartsWith(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> uidEndsWith(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> uidContains(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> uidMatches(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> uidIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'u', value: ''),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> uidIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'u', value: ''),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> updatedAtEqualTo(
    DateTime value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'ua', value: value),
      );
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> updatedAtGreaterThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> updatedAtLessThan(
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

  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> updatedAtBetween(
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

extension TaskItemQueryObject
    on QueryBuilder<TaskItem, TaskItem, QFilterCondition> {
  QueryBuilder<TaskItem, TaskItem, QAfterFilterCondition> subTasksElement(
    FilterQuery<SubTask> q,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.object(q, r'st');
    });
  }
}

extension TaskItemQueryLinks
    on QueryBuilder<TaskItem, TaskItem, QFilterCondition> {}

extension TaskItemQuerySortBy on QueryBuilder<TaskItem, TaskItem, QSortBy> {
  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByIsCompleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'c', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByIsCompletedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'c', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByCompletedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ca', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByCompletedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ca', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cr', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cr', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByDescription() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'd', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByDescriptionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'd', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dd', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByDueDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dd', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByIsRecurring() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ir', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByIsRecurringDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ir', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByIsReminderOnly() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'iro', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByIsReminderOnlyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'iro', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByLinkedTransactionId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lt', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy>
  sortByLinkedTransactionIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lt', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByNotificationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ni', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByNotificationIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ni', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByNotificationIntensity() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nint', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy>
  sortByNotificationIntensityDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nint', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByPriority() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'p', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByPriorityDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'p', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByRemindAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ra', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByRemindAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ra', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByRecurrenceInterval() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rci', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy>
  sortByRecurrenceIntervalDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rci', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByRecurrenceCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rco', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByRecurrenceCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rco', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByRecurrenceType() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rct', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByRecurrenceTypeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rct', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByRecurrenceEndDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'red', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByRecurrenceEndDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'red', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy>
  sortByRecurrenceMaxOccurrences() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rmo', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy>
  sortByRecurrenceMaxOccurrencesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rmo', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortBySeriesId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sid', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortBySeriesIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sid', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByIsSkipped() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sk', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByIsSkippedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sk', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortBySkippedCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'skn', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortBySkippedCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'skn', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortBySkippedThrough() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'skt', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortBySkippedThroughDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'skt', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByIsSeriesPaused() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sp', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByIsSeriesPausedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sp', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByTitle() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r't', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByTitleDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r't', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByTaskType() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'typ', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByTaskTypeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'typ', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByUid() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'u', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByUidDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'u', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ua', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ua', Sort.desc);
    });
  }
}

extension TaskItemQuerySortThenBy
    on QueryBuilder<TaskItem, TaskItem, QSortThenBy> {
  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByIsCompleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'c', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByIsCompletedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'c', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByCompletedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ca', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByCompletedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ca', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cr', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cr', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByDescription() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'd', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByDescriptionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'd', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dd', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByDueDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dd', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByIsRecurring() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ir', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByIsRecurringDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ir', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByIsReminderOnly() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'iro', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByIsReminderOnlyDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'iro', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByLinkedTransactionId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lt', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy>
  thenByLinkedTransactionIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lt', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByNotificationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ni', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByNotificationIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ni', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByNotificationIntensity() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nint', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy>
  thenByNotificationIntensityDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'nint', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByPriority() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'p', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByPriorityDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'p', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByRemindAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ra', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByRemindAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ra', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByRecurrenceInterval() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rci', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy>
  thenByRecurrenceIntervalDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rci', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByRecurrenceCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rco', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByRecurrenceCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rco', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByRecurrenceType() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rct', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByRecurrenceTypeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rct', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByRecurrenceEndDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'red', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByRecurrenceEndDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'red', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy>
  thenByRecurrenceMaxOccurrences() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rmo', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy>
  thenByRecurrenceMaxOccurrencesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'rmo', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenBySeriesId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sid', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenBySeriesIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sid', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByIsSkipped() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sk', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByIsSkippedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sk', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenBySkippedCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'skn', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenBySkippedCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'skn', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenBySkippedThrough() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'skt', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenBySkippedThroughDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'skt', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByIsSeriesPaused() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sp', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByIsSeriesPausedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sp', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByTitle() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r't', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByTitleDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r't', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByTaskType() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'typ', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByTaskTypeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'typ', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByUid() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'u', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByUidDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'u', Sort.desc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ua', Sort.asc);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QAfterSortBy> thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'ua', Sort.desc);
    });
  }
}

extension TaskItemQueryWhereDistinct
    on QueryBuilder<TaskItem, TaskItem, QDistinct> {
  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByIsCompleted() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'c');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByCompletedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ca');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'cr');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByDescription({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'd', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByDueDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'dd');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByIsRecurring() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ir');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByIsReminderOnly() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'iro');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByLinkedTransactionId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lt');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByNotificationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ni');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct>
  distinctByNotificationIntensity() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'nint');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByPriority() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'p');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByRemindAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ra');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByRecurrenceDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rcd');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByRecurrenceInterval() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rci');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByRecurrenceCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rco');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByRecurrenceType() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rct');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByRecurrenceEndDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'red');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct>
  distinctByRecurrenceMaxOccurrences() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rmo');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByReminderTimes() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'rts');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctBySeriesId({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'sid', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByIsSkipped() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'sk');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctBySkippedCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'skn');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctBySkippedThrough() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'skt');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByIsSeriesPaused() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'sp');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByTitle({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r't', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByTaskType() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'typ');
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByUid({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'u', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<TaskItem, TaskItem, QDistinct> distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'ua');
    });
  }
}

extension TaskItemQueryProperty
    on QueryBuilder<TaskItem, TaskItem, QQueryProperty> {
  QueryBuilder<TaskItem, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<TaskItem, bool, QQueryOperations> isCompletedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'c');
    });
  }

  QueryBuilder<TaskItem, DateTime?, QQueryOperations> completedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ca');
    });
  }

  QueryBuilder<TaskItem, DateTime, QQueryOperations> createdAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'cr');
    });
  }

  QueryBuilder<TaskItem, String?, QQueryOperations> descriptionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'd');
    });
  }

  QueryBuilder<TaskItem, DateTime?, QQueryOperations> dueDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'dd');
    });
  }

  QueryBuilder<TaskItem, bool, QQueryOperations> isRecurringProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ir');
    });
  }

  QueryBuilder<TaskItem, bool, QQueryOperations> isReminderOnlyProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'iro');
    });
  }

  QueryBuilder<TaskItem, int?, QQueryOperations> linkedTransactionIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lt');
    });
  }

  QueryBuilder<TaskItem, int?, QQueryOperations> notificationIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ni');
    });
  }

  QueryBuilder<TaskItem, NotificationIntensity, QQueryOperations>
  notificationIntensityProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'nint');
    });
  }

  QueryBuilder<TaskItem, TaskPriority, QQueryOperations> priorityProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'p');
    });
  }

  QueryBuilder<TaskItem, DateTime?, QQueryOperations> remindAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'ra');
    });
  }

  QueryBuilder<TaskItem, List<int>, QQueryOperations> recurrenceDaysProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rcd');
    });
  }

  QueryBuilder<TaskItem, int, QQueryOperations> recurrenceIntervalProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rci');
    });
  }

  QueryBuilder<TaskItem, int, QQueryOperations> recurrenceCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rco');
    });
  }

  QueryBuilder<TaskItem, RecurrenceType, QQueryOperations>
  recurrenceTypeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rct');
    });
  }

  QueryBuilder<TaskItem, DateTime?, QQueryOperations>
  recurrenceEndDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'red');
    });
  }

  QueryBuilder<TaskItem, int?, QQueryOperations>
  recurrenceMaxOccurrencesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rmo');
    });
  }

  QueryBuilder<TaskItem, List<DateTime>, QQueryOperations>
  reminderTimesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'rts');
    });
  }

  QueryBuilder<TaskItem, String?, QQueryOperations> seriesIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'sid');
    });
  }

  QueryBuilder<TaskItem, bool, QQueryOperations> isSkippedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'sk');
    });
  }

  QueryBuilder<TaskItem, int?, QQueryOperations> skippedCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'skn');
    });
  }

  QueryBuilder<TaskItem, DateTime?, QQueryOperations> skippedThroughProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'skt');
    });
  }

  QueryBuilder<TaskItem, bool, QQueryOperations> isSeriesPausedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'sp');
    });
  }

  QueryBuilder<TaskItem, List<SubTask>, QQueryOperations> subTasksProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'st');
    });
  }

  QueryBuilder<TaskItem, String, QQueryOperations> titleProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r't');
    });
  }

  QueryBuilder<TaskItem, TaskType, QQueryOperations> taskTypeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'typ');
    });
  }

  QueryBuilder<TaskItem, String, QQueryOperations> uidProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'u');
    });
  }

  QueryBuilder<TaskItem, DateTime, QQueryOperations> updatedAtProperty() {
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

const SubTaskSchema = Schema(
  name: r'SubTask',
  id: -8959948632899078842,
  properties: {
    r'isCompleted': PropertySchema(
      id: 0,
      name: r'isCompleted',
      type: IsarType.bool,
    ),
    r'title': PropertySchema(id: 1, name: r'title', type: IsarType.string),
    r'uid': PropertySchema(id: 2, name: r'uid', type: IsarType.string),
  },

  estimateSize: _subTaskEstimateSize,
  serialize: _subTaskSerialize,
  deserialize: _subTaskDeserialize,
  deserializeProp: _subTaskDeserializeProp,
);

int _subTaskEstimateSize(
  SubTask object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.title.length * 3;
  bytesCount += 3 + object.uid.length * 3;
  return bytesCount;
}

void _subTaskSerialize(
  SubTask object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeBool(offsets[0], object.isCompleted);
  writer.writeString(offsets[1], object.title);
  writer.writeString(offsets[2], object.uid);
}

SubTask _subTaskDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = SubTask();
  object.isCompleted = reader.readBool(offsets[0]);
  object.title = reader.readString(offsets[1]);
  object.uid = reader.readString(offsets[2]);
  return object;
}

P _subTaskDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readBool(offset)) as P;
    case 1:
      return (reader.readString(offset)) as P;
    case 2:
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

extension SubTaskQueryFilter
    on QueryBuilder<SubTask, SubTask, QFilterCondition> {
  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> isCompletedEqualTo(
    bool value,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'isCompleted', value: value),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> titleEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'title',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> titleGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'title',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> titleLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'title',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> titleBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'title',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> titleStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'title',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> titleEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'title',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> titleContains(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'title',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> titleMatches(
    String pattern, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'title',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> titleIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'title', value: ''),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> titleIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'title', value: ''),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> uidEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'uid',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> uidGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'uid',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> uidLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'uid',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> uidBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'uid',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> uidStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'uid',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> uidEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'uid',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> uidContains(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'uid',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> uidMatches(
    String pattern, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'uid',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> uidIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'uid', value: ''),
      );
    });
  }

  QueryBuilder<SubTask, SubTask, QAfterFilterCondition> uidIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'uid', value: ''),
      );
    });
  }
}

extension SubTaskQueryObject
    on QueryBuilder<SubTask, SubTask, QFilterCondition> {}
