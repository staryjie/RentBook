// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ContractsTable extends Contracts
    with TableInfo<$ContractsTable, ContractRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ContractsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 60),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _addressMeta =
      const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
      'address', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _monthlyRentCentsMeta =
      const VerificationMeta('monthlyRentCents');
  @override
  late final GeneratedColumn<int> monthlyRentCents = GeneratedColumn<int>(
      'monthly_rent_cents', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _startDateMeta =
      const VerificationMeta('startDate');
  @override
  late final GeneratedColumn<DateTime> startDate = GeneratedColumn<DateTime>(
      'start_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _endDateMeta =
      const VerificationMeta('endDate');
  @override
  late final GeneratedColumn<DateTime> endDate = GeneratedColumn<DateTime>(
      'end_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _paymentDayMeta =
      const VerificationMeta('paymentDay');
  @override
  late final GeneratedColumn<int> paymentDay = GeneratedColumn<int>(
      'payment_day', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(15));
  static const VerificationMeta _periodModeMeta =
      const VerificationMeta('periodMode');
  @override
  late final GeneratedColumnWithTypeConverter<PeriodMode, String> periodMode =
      GeneratedColumn<String>('period_mode', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('anniversary'))
          .withConverter<PeriodMode>($ContractsTable.$converterperiodMode);
  static const VerificationMeta _rentModeMeta =
      const VerificationMeta('rentMode');
  @override
  late final GeneratedColumnWithTypeConverter<RentMode, String> rentMode =
      GeneratedColumn<String>('rent_mode', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('shared'))
          .withConverter<RentMode>($ContractsTable.$converterrentMode);
  static const VerificationMeta _depositCentsMeta =
      const VerificationMeta('depositCents');
  @override
  late final GeneratedColumn<int> depositCents = GeneratedColumn<int>(
      'deposit_cents', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _depositPaidDateMeta =
      const VerificationMeta('depositPaidDate');
  @override
  late final GeneratedColumn<DateTime> depositPaidDate =
      GeneratedColumn<DateTime>('deposit_paid_date', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _depositStatusMeta =
      const VerificationMeta('depositStatus');
  @override
  late final GeneratedColumnWithTypeConverter<DepositStatus, String>
      depositStatus = GeneratedColumn<String>(
              'deposit_status', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('held'))
          .withConverter<DepositStatus>(
              $ContractsTable.$converterdepositStatus);
  static const VerificationMeta _depositReturnedCentsMeta =
      const VerificationMeta('depositReturnedCents');
  @override
  late final GeneratedColumn<int> depositReturnedCents = GeneratedColumn<int>(
      'deposit_returned_cents', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _depositNoteMeta =
      const VerificationMeta('depositNote');
  @override
  late final GeneratedColumn<String> depositNote = GeneratedColumn<String>(
      'deposit_note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumnWithTypeConverter<ContractDbStatus, String> status =
      GeneratedColumn<String>('status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<ContractDbStatus>($ContractsTable.$converterstatus);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        title,
        address,
        monthlyRentCents,
        startDate,
        endDate,
        paymentDay,
        periodMode,
        rentMode,
        depositCents,
        depositPaidDate,
        depositStatus,
        depositReturnedCents,
        depositNote,
        status,
        note,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'contracts';
  @override
  VerificationContext validateIntegrity(Insertable<ContractRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta,
          address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    }
    if (data.containsKey('monthly_rent_cents')) {
      context.handle(
          _monthlyRentCentsMeta,
          monthlyRentCents.isAcceptableOrUnknown(
              data['monthly_rent_cents']!, _monthlyRentCentsMeta));
    } else if (isInserting) {
      context.missing(_monthlyRentCentsMeta);
    }
    if (data.containsKey('start_date')) {
      context.handle(_startDateMeta,
          startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta));
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('end_date')) {
      context.handle(_endDateMeta,
          endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta));
    } else if (isInserting) {
      context.missing(_endDateMeta);
    }
    if (data.containsKey('payment_day')) {
      context.handle(
          _paymentDayMeta,
          paymentDay.isAcceptableOrUnknown(
              data['payment_day']!, _paymentDayMeta));
    }
    context.handle(_periodModeMeta, const VerificationResult.success());
    context.handle(_rentModeMeta, const VerificationResult.success());
    if (data.containsKey('deposit_cents')) {
      context.handle(
          _depositCentsMeta,
          depositCents.isAcceptableOrUnknown(
              data['deposit_cents']!, _depositCentsMeta));
    }
    if (data.containsKey('deposit_paid_date')) {
      context.handle(
          _depositPaidDateMeta,
          depositPaidDate.isAcceptableOrUnknown(
              data['deposit_paid_date']!, _depositPaidDateMeta));
    }
    context.handle(_depositStatusMeta, const VerificationResult.success());
    if (data.containsKey('deposit_returned_cents')) {
      context.handle(
          _depositReturnedCentsMeta,
          depositReturnedCents.isAcceptableOrUnknown(
              data['deposit_returned_cents']!, _depositReturnedCentsMeta));
    }
    if (data.containsKey('deposit_note')) {
      context.handle(
          _depositNoteMeta,
          depositNote.isAcceptableOrUnknown(
              data['deposit_note']!, _depositNoteMeta));
    }
    context.handle(_statusMeta, const VerificationResult.success());
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ContractRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ContractRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      address: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}address']),
      monthlyRentCents: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}monthly_rent_cents'])!,
      startDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}start_date'])!,
      endDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}end_date'])!,
      paymentDay: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}payment_day'])!,
      periodMode: $ContractsTable.$converterperiodMode.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}period_mode'])!),
      rentMode: $ContractsTable.$converterrentMode.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}rent_mode'])!),
      depositCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deposit_cents'])!,
      depositPaidDate: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}deposit_paid_date']),
      depositStatus: $ContractsTable.$converterdepositStatus.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}deposit_status'])!),
      depositReturnedCents: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}deposit_returned_cents']),
      depositNote: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}deposit_note']),
      status: $ContractsTable.$converterstatus.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!),
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $ContractsTable createAlias(String alias) {
    return $ContractsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PeriodMode, String, String> $converterperiodMode =
      const EnumNameConverter<PeriodMode>(PeriodMode.values);
  static JsonTypeConverter2<RentMode, String, String> $converterrentMode =
      const EnumNameConverter<RentMode>(RentMode.values);
  static JsonTypeConverter2<DepositStatus, String, String>
      $converterdepositStatus =
      const EnumNameConverter<DepositStatus>(DepositStatus.values);
  static JsonTypeConverter2<ContractDbStatus, String, String> $converterstatus =
      const EnumNameConverter<ContractDbStatus>(ContractDbStatus.values);
}

class ContractRow extends DataClass implements Insertable<ContractRow> {
  final int id;
  final String title;
  final String? address;
  final int monthlyRentCents;
  final DateTime startDate;
  final DateTime endDate;
  final int paymentDay;
  final PeriodMode periodMode;
  final RentMode rentMode;
  final int depositCents;
  final DateTime? depositPaidDate;
  final DepositStatus depositStatus;
  final int? depositReturnedCents;
  final String? depositNote;
  final ContractDbStatus status;
  final String? note;
  final DateTime createdAt;
  const ContractRow(
      {required this.id,
      required this.title,
      this.address,
      required this.monthlyRentCents,
      required this.startDate,
      required this.endDate,
      required this.paymentDay,
      required this.periodMode,
      required this.rentMode,
      required this.depositCents,
      this.depositPaidDate,
      required this.depositStatus,
      this.depositReturnedCents,
      this.depositNote,
      required this.status,
      this.note,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || address != null) {
      map['address'] = Variable<String>(address);
    }
    map['monthly_rent_cents'] = Variable<int>(monthlyRentCents);
    map['start_date'] = Variable<DateTime>(startDate);
    map['end_date'] = Variable<DateTime>(endDate);
    map['payment_day'] = Variable<int>(paymentDay);
    {
      map['period_mode'] = Variable<String>(
          $ContractsTable.$converterperiodMode.toSql(periodMode));
    }
    {
      map['rent_mode'] =
          Variable<String>($ContractsTable.$converterrentMode.toSql(rentMode));
    }
    map['deposit_cents'] = Variable<int>(depositCents);
    if (!nullToAbsent || depositPaidDate != null) {
      map['deposit_paid_date'] = Variable<DateTime>(depositPaidDate);
    }
    {
      map['deposit_status'] = Variable<String>(
          $ContractsTable.$converterdepositStatus.toSql(depositStatus));
    }
    if (!nullToAbsent || depositReturnedCents != null) {
      map['deposit_returned_cents'] = Variable<int>(depositReturnedCents);
    }
    if (!nullToAbsent || depositNote != null) {
      map['deposit_note'] = Variable<String>(depositNote);
    }
    {
      map['status'] =
          Variable<String>($ContractsTable.$converterstatus.toSql(status));
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ContractsCompanion toCompanion(bool nullToAbsent) {
    return ContractsCompanion(
      id: Value(id),
      title: Value(title),
      address: address == null && nullToAbsent
          ? const Value.absent()
          : Value(address),
      monthlyRentCents: Value(monthlyRentCents),
      startDate: Value(startDate),
      endDate: Value(endDate),
      paymentDay: Value(paymentDay),
      periodMode: Value(periodMode),
      rentMode: Value(rentMode),
      depositCents: Value(depositCents),
      depositPaidDate: depositPaidDate == null && nullToAbsent
          ? const Value.absent()
          : Value(depositPaidDate),
      depositStatus: Value(depositStatus),
      depositReturnedCents: depositReturnedCents == null && nullToAbsent
          ? const Value.absent()
          : Value(depositReturnedCents),
      depositNote: depositNote == null && nullToAbsent
          ? const Value.absent()
          : Value(depositNote),
      status: Value(status),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory ContractRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ContractRow(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      address: serializer.fromJson<String?>(json['address']),
      monthlyRentCents: serializer.fromJson<int>(json['monthlyRentCents']),
      startDate: serializer.fromJson<DateTime>(json['startDate']),
      endDate: serializer.fromJson<DateTime>(json['endDate']),
      paymentDay: serializer.fromJson<int>(json['paymentDay']),
      periodMode: $ContractsTable.$converterperiodMode
          .fromJson(serializer.fromJson<String>(json['periodMode'])),
      rentMode: $ContractsTable.$converterrentMode
          .fromJson(serializer.fromJson<String>(json['rentMode'])),
      depositCents: serializer.fromJson<int>(json['depositCents']),
      depositPaidDate: serializer.fromJson<DateTime?>(json['depositPaidDate']),
      depositStatus: $ContractsTable.$converterdepositStatus
          .fromJson(serializer.fromJson<String>(json['depositStatus'])),
      depositReturnedCents:
          serializer.fromJson<int?>(json['depositReturnedCents']),
      depositNote: serializer.fromJson<String?>(json['depositNote']),
      status: $ContractsTable.$converterstatus
          .fromJson(serializer.fromJson<String>(json['status'])),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'address': serializer.toJson<String?>(address),
      'monthlyRentCents': serializer.toJson<int>(monthlyRentCents),
      'startDate': serializer.toJson<DateTime>(startDate),
      'endDate': serializer.toJson<DateTime>(endDate),
      'paymentDay': serializer.toJson<int>(paymentDay),
      'periodMode': serializer.toJson<String>(
          $ContractsTable.$converterperiodMode.toJson(periodMode)),
      'rentMode': serializer
          .toJson<String>($ContractsTable.$converterrentMode.toJson(rentMode)),
      'depositCents': serializer.toJson<int>(depositCents),
      'depositPaidDate': serializer.toJson<DateTime?>(depositPaidDate),
      'depositStatus': serializer.toJson<String>(
          $ContractsTable.$converterdepositStatus.toJson(depositStatus)),
      'depositReturnedCents': serializer.toJson<int?>(depositReturnedCents),
      'depositNote': serializer.toJson<String?>(depositNote),
      'status': serializer
          .toJson<String>($ContractsTable.$converterstatus.toJson(status)),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ContractRow copyWith(
          {int? id,
          String? title,
          Value<String?> address = const Value.absent(),
          int? monthlyRentCents,
          DateTime? startDate,
          DateTime? endDate,
          int? paymentDay,
          PeriodMode? periodMode,
          RentMode? rentMode,
          int? depositCents,
          Value<DateTime?> depositPaidDate = const Value.absent(),
          DepositStatus? depositStatus,
          Value<int?> depositReturnedCents = const Value.absent(),
          Value<String?> depositNote = const Value.absent(),
          ContractDbStatus? status,
          Value<String?> note = const Value.absent(),
          DateTime? createdAt}) =>
      ContractRow(
        id: id ?? this.id,
        title: title ?? this.title,
        address: address.present ? address.value : this.address,
        monthlyRentCents: monthlyRentCents ?? this.monthlyRentCents,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        paymentDay: paymentDay ?? this.paymentDay,
        periodMode: periodMode ?? this.periodMode,
        rentMode: rentMode ?? this.rentMode,
        depositCents: depositCents ?? this.depositCents,
        depositPaidDate: depositPaidDate.present
            ? depositPaidDate.value
            : this.depositPaidDate,
        depositStatus: depositStatus ?? this.depositStatus,
        depositReturnedCents: depositReturnedCents.present
            ? depositReturnedCents.value
            : this.depositReturnedCents,
        depositNote: depositNote.present ? depositNote.value : this.depositNote,
        status: status ?? this.status,
        note: note.present ? note.value : this.note,
        createdAt: createdAt ?? this.createdAt,
      );
  ContractRow copyWithCompanion(ContractsCompanion data) {
    return ContractRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      address: data.address.present ? data.address.value : this.address,
      monthlyRentCents: data.monthlyRentCents.present
          ? data.monthlyRentCents.value
          : this.monthlyRentCents,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      paymentDay:
          data.paymentDay.present ? data.paymentDay.value : this.paymentDay,
      periodMode:
          data.periodMode.present ? data.periodMode.value : this.periodMode,
      rentMode: data.rentMode.present ? data.rentMode.value : this.rentMode,
      depositCents: data.depositCents.present
          ? data.depositCents.value
          : this.depositCents,
      depositPaidDate: data.depositPaidDate.present
          ? data.depositPaidDate.value
          : this.depositPaidDate,
      depositStatus: data.depositStatus.present
          ? data.depositStatus.value
          : this.depositStatus,
      depositReturnedCents: data.depositReturnedCents.present
          ? data.depositReturnedCents.value
          : this.depositReturnedCents,
      depositNote:
          data.depositNote.present ? data.depositNote.value : this.depositNote,
      status: data.status.present ? data.status.value : this.status,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ContractRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('address: $address, ')
          ..write('monthlyRentCents: $monthlyRentCents, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('paymentDay: $paymentDay, ')
          ..write('periodMode: $periodMode, ')
          ..write('rentMode: $rentMode, ')
          ..write('depositCents: $depositCents, ')
          ..write('depositPaidDate: $depositPaidDate, ')
          ..write('depositStatus: $depositStatus, ')
          ..write('depositReturnedCents: $depositReturnedCents, ')
          ..write('depositNote: $depositNote, ')
          ..write('status: $status, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      title,
      address,
      monthlyRentCents,
      startDate,
      endDate,
      paymentDay,
      periodMode,
      rentMode,
      depositCents,
      depositPaidDate,
      depositStatus,
      depositReturnedCents,
      depositNote,
      status,
      note,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ContractRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.address == this.address &&
          other.monthlyRentCents == this.monthlyRentCents &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.paymentDay == this.paymentDay &&
          other.periodMode == this.periodMode &&
          other.rentMode == this.rentMode &&
          other.depositCents == this.depositCents &&
          other.depositPaidDate == this.depositPaidDate &&
          other.depositStatus == this.depositStatus &&
          other.depositReturnedCents == this.depositReturnedCents &&
          other.depositNote == this.depositNote &&
          other.status == this.status &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class ContractsCompanion extends UpdateCompanion<ContractRow> {
  final Value<int> id;
  final Value<String> title;
  final Value<String?> address;
  final Value<int> monthlyRentCents;
  final Value<DateTime> startDate;
  final Value<DateTime> endDate;
  final Value<int> paymentDay;
  final Value<PeriodMode> periodMode;
  final Value<RentMode> rentMode;
  final Value<int> depositCents;
  final Value<DateTime?> depositPaidDate;
  final Value<DepositStatus> depositStatus;
  final Value<int?> depositReturnedCents;
  final Value<String?> depositNote;
  final Value<ContractDbStatus> status;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  const ContractsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.address = const Value.absent(),
    this.monthlyRentCents = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.paymentDay = const Value.absent(),
    this.periodMode = const Value.absent(),
    this.rentMode = const Value.absent(),
    this.depositCents = const Value.absent(),
    this.depositPaidDate = const Value.absent(),
    this.depositStatus = const Value.absent(),
    this.depositReturnedCents = const Value.absent(),
    this.depositNote = const Value.absent(),
    this.status = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ContractsCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    this.address = const Value.absent(),
    required int monthlyRentCents,
    required DateTime startDate,
    required DateTime endDate,
    this.paymentDay = const Value.absent(),
    this.periodMode = const Value.absent(),
    this.rentMode = const Value.absent(),
    this.depositCents = const Value.absent(),
    this.depositPaidDate = const Value.absent(),
    this.depositStatus = const Value.absent(),
    this.depositReturnedCents = const Value.absent(),
    this.depositNote = const Value.absent(),
    required ContractDbStatus status,
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : title = Value(title),
        monthlyRentCents = Value(monthlyRentCents),
        startDate = Value(startDate),
        endDate = Value(endDate),
        status = Value(status);
  static Insertable<ContractRow> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? address,
    Expression<int>? monthlyRentCents,
    Expression<DateTime>? startDate,
    Expression<DateTime>? endDate,
    Expression<int>? paymentDay,
    Expression<String>? periodMode,
    Expression<String>? rentMode,
    Expression<int>? depositCents,
    Expression<DateTime>? depositPaidDate,
    Expression<String>? depositStatus,
    Expression<int>? depositReturnedCents,
    Expression<String>? depositNote,
    Expression<String>? status,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (address != null) 'address': address,
      if (monthlyRentCents != null) 'monthly_rent_cents': monthlyRentCents,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (paymentDay != null) 'payment_day': paymentDay,
      if (periodMode != null) 'period_mode': periodMode,
      if (rentMode != null) 'rent_mode': rentMode,
      if (depositCents != null) 'deposit_cents': depositCents,
      if (depositPaidDate != null) 'deposit_paid_date': depositPaidDate,
      if (depositStatus != null) 'deposit_status': depositStatus,
      if (depositReturnedCents != null)
        'deposit_returned_cents': depositReturnedCents,
      if (depositNote != null) 'deposit_note': depositNote,
      if (status != null) 'status': status,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ContractsCompanion copyWith(
      {Value<int>? id,
      Value<String>? title,
      Value<String?>? address,
      Value<int>? monthlyRentCents,
      Value<DateTime>? startDate,
      Value<DateTime>? endDate,
      Value<int>? paymentDay,
      Value<PeriodMode>? periodMode,
      Value<RentMode>? rentMode,
      Value<int>? depositCents,
      Value<DateTime?>? depositPaidDate,
      Value<DepositStatus>? depositStatus,
      Value<int?>? depositReturnedCents,
      Value<String?>? depositNote,
      Value<ContractDbStatus>? status,
      Value<String?>? note,
      Value<DateTime>? createdAt}) {
    return ContractsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      address: address ?? this.address,
      monthlyRentCents: monthlyRentCents ?? this.monthlyRentCents,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      paymentDay: paymentDay ?? this.paymentDay,
      periodMode: periodMode ?? this.periodMode,
      rentMode: rentMode ?? this.rentMode,
      depositCents: depositCents ?? this.depositCents,
      depositPaidDate: depositPaidDate ?? this.depositPaidDate,
      depositStatus: depositStatus ?? this.depositStatus,
      depositReturnedCents: depositReturnedCents ?? this.depositReturnedCents,
      depositNote: depositNote ?? this.depositNote,
      status: status ?? this.status,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (monthlyRentCents.present) {
      map['monthly_rent_cents'] = Variable<int>(monthlyRentCents.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<DateTime>(endDate.value);
    }
    if (paymentDay.present) {
      map['payment_day'] = Variable<int>(paymentDay.value);
    }
    if (periodMode.present) {
      map['period_mode'] = Variable<String>(
          $ContractsTable.$converterperiodMode.toSql(periodMode.value));
    }
    if (rentMode.present) {
      map['rent_mode'] = Variable<String>(
          $ContractsTable.$converterrentMode.toSql(rentMode.value));
    }
    if (depositCents.present) {
      map['deposit_cents'] = Variable<int>(depositCents.value);
    }
    if (depositPaidDate.present) {
      map['deposit_paid_date'] = Variable<DateTime>(depositPaidDate.value);
    }
    if (depositStatus.present) {
      map['deposit_status'] = Variable<String>(
          $ContractsTable.$converterdepositStatus.toSql(depositStatus.value));
    }
    if (depositReturnedCents.present) {
      map['deposit_returned_cents'] = Variable<int>(depositReturnedCents.value);
    }
    if (depositNote.present) {
      map['deposit_note'] = Variable<String>(depositNote.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
          $ContractsTable.$converterstatus.toSql(status.value));
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ContractsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('address: $address, ')
          ..write('monthlyRentCents: $monthlyRentCents, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('paymentDay: $paymentDay, ')
          ..write('periodMode: $periodMode, ')
          ..write('rentMode: $rentMode, ')
          ..write('depositCents: $depositCents, ')
          ..write('depositPaidDate: $depositPaidDate, ')
          ..write('depositStatus: $depositStatus, ')
          ..write('depositReturnedCents: $depositReturnedCents, ')
          ..write('depositNote: $depositNote, ')
          ..write('status: $status, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $PaymentDayHistoryTable extends PaymentDayHistory
    with TableInfo<$PaymentDayHistoryTable, PaymentDayHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaymentDayHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _contractIdMeta =
      const VerificationMeta('contractId');
  @override
  late final GeneratedColumn<int> contractId = GeneratedColumn<int>(
      'contract_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES contracts (id)'));
  static const VerificationMeta _paymentDayMeta =
      const VerificationMeta('paymentDay');
  @override
  late final GeneratedColumn<int> paymentDay = GeneratedColumn<int>(
      'payment_day', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _effectiveFromMeta =
      const VerificationMeta('effectiveFrom');
  @override
  late final GeneratedColumn<DateTime> effectiveFrom =
      GeneratedColumn<DateTime>('effective_from', aliasedName, false,
          type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, contractId, paymentDay, effectiveFrom, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payment_day_history';
  @override
  VerificationContext validateIntegrity(
      Insertable<PaymentDayHistoryData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contract_id')) {
      context.handle(
          _contractIdMeta,
          contractId.isAcceptableOrUnknown(
              data['contract_id']!, _contractIdMeta));
    } else if (isInserting) {
      context.missing(_contractIdMeta);
    }
    if (data.containsKey('payment_day')) {
      context.handle(
          _paymentDayMeta,
          paymentDay.isAcceptableOrUnknown(
              data['payment_day']!, _paymentDayMeta));
    } else if (isInserting) {
      context.missing(_paymentDayMeta);
    }
    if (data.containsKey('effective_from')) {
      context.handle(
          _effectiveFromMeta,
          effectiveFrom.isAcceptableOrUnknown(
              data['effective_from']!, _effectiveFromMeta));
    } else if (isInserting) {
      context.missing(_effectiveFromMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PaymentDayHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaymentDayHistoryData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      contractId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}contract_id'])!,
      paymentDay: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}payment_day'])!,
      effectiveFrom: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}effective_from'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $PaymentDayHistoryTable createAlias(String alias) {
    return $PaymentDayHistoryTable(attachedDatabase, alias);
  }
}

class PaymentDayHistoryData extends DataClass
    implements Insertable<PaymentDayHistoryData> {
  final int id;
  final int contractId;
  final int paymentDay;
  final DateTime effectiveFrom;
  final DateTime createdAt;
  const PaymentDayHistoryData(
      {required this.id,
      required this.contractId,
      required this.paymentDay,
      required this.effectiveFrom,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['contract_id'] = Variable<int>(contractId);
    map['payment_day'] = Variable<int>(paymentDay);
    map['effective_from'] = Variable<DateTime>(effectiveFrom);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PaymentDayHistoryCompanion toCompanion(bool nullToAbsent) {
    return PaymentDayHistoryCompanion(
      id: Value(id),
      contractId: Value(contractId),
      paymentDay: Value(paymentDay),
      effectiveFrom: Value(effectiveFrom),
      createdAt: Value(createdAt),
    );
  }

  factory PaymentDayHistoryData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaymentDayHistoryData(
      id: serializer.fromJson<int>(json['id']),
      contractId: serializer.fromJson<int>(json['contractId']),
      paymentDay: serializer.fromJson<int>(json['paymentDay']),
      effectiveFrom: serializer.fromJson<DateTime>(json['effectiveFrom']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contractId': serializer.toJson<int>(contractId),
      'paymentDay': serializer.toJson<int>(paymentDay),
      'effectiveFrom': serializer.toJson<DateTime>(effectiveFrom),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PaymentDayHistoryData copyWith(
          {int? id,
          int? contractId,
          int? paymentDay,
          DateTime? effectiveFrom,
          DateTime? createdAt}) =>
      PaymentDayHistoryData(
        id: id ?? this.id,
        contractId: contractId ?? this.contractId,
        paymentDay: paymentDay ?? this.paymentDay,
        effectiveFrom: effectiveFrom ?? this.effectiveFrom,
        createdAt: createdAt ?? this.createdAt,
      );
  PaymentDayHistoryData copyWithCompanion(PaymentDayHistoryCompanion data) {
    return PaymentDayHistoryData(
      id: data.id.present ? data.id.value : this.id,
      contractId:
          data.contractId.present ? data.contractId.value : this.contractId,
      paymentDay:
          data.paymentDay.present ? data.paymentDay.value : this.paymentDay,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaymentDayHistoryData(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('paymentDay: $paymentDay, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, contractId, paymentDay, effectiveFrom, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaymentDayHistoryData &&
          other.id == this.id &&
          other.contractId == this.contractId &&
          other.paymentDay == this.paymentDay &&
          other.effectiveFrom == this.effectiveFrom &&
          other.createdAt == this.createdAt);
}

class PaymentDayHistoryCompanion
    extends UpdateCompanion<PaymentDayHistoryData> {
  final Value<int> id;
  final Value<int> contractId;
  final Value<int> paymentDay;
  final Value<DateTime> effectiveFrom;
  final Value<DateTime> createdAt;
  const PaymentDayHistoryCompanion({
    this.id = const Value.absent(),
    this.contractId = const Value.absent(),
    this.paymentDay = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  PaymentDayHistoryCompanion.insert({
    this.id = const Value.absent(),
    required int contractId,
    required int paymentDay,
    required DateTime effectiveFrom,
    this.createdAt = const Value.absent(),
  })  : contractId = Value(contractId),
        paymentDay = Value(paymentDay),
        effectiveFrom = Value(effectiveFrom);
  static Insertable<PaymentDayHistoryData> custom({
    Expression<int>? id,
    Expression<int>? contractId,
    Expression<int>? paymentDay,
    Expression<DateTime>? effectiveFrom,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contractId != null) 'contract_id': contractId,
      if (paymentDay != null) 'payment_day': paymentDay,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  PaymentDayHistoryCompanion copyWith(
      {Value<int>? id,
      Value<int>? contractId,
      Value<int>? paymentDay,
      Value<DateTime>? effectiveFrom,
      Value<DateTime>? createdAt}) {
    return PaymentDayHistoryCompanion(
      id: id ?? this.id,
      contractId: contractId ?? this.contractId,
      paymentDay: paymentDay ?? this.paymentDay,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contractId.present) {
      map['contract_id'] = Variable<int>(contractId.value);
    }
    if (paymentDay.present) {
      map['payment_day'] = Variable<int>(paymentDay.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<DateTime>(effectiveFrom.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaymentDayHistoryCompanion(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('paymentDay: $paymentDay, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $PriceHistoryTable extends PriceHistory
    with TableInfo<$PriceHistoryTable, PriceHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PriceHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _contractIdMeta =
      const VerificationMeta('contractId');
  @override
  late final GeneratedColumn<int> contractId = GeneratedColumn<int>(
      'contract_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES contracts (id)'));
  static const VerificationMeta _monthlyRentCentsMeta =
      const VerificationMeta('monthlyRentCents');
  @override
  late final GeneratedColumn<int> monthlyRentCents = GeneratedColumn<int>(
      'monthly_rent_cents', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _waterUnitPriceMeta =
      const VerificationMeta('waterUnitPrice');
  @override
  late final GeneratedColumn<double> waterUnitPrice = GeneratedColumn<double>(
      'water_unit_price', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _elecUnitPriceMeta =
      const VerificationMeta('elecUnitPrice');
  @override
  late final GeneratedColumn<double> elecUnitPrice = GeneratedColumn<double>(
      'elec_unit_price', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _effectiveFromMeta =
      const VerificationMeta('effectiveFrom');
  @override
  late final GeneratedColumn<DateTime> effectiveFrom =
      GeneratedColumn<DateTime>('effective_from', aliasedName, false,
          type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        contractId,
        monthlyRentCents,
        waterUnitPrice,
        elecUnitPrice,
        effectiveFrom,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'price_history';
  @override
  VerificationContext validateIntegrity(Insertable<PriceHistoryData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contract_id')) {
      context.handle(
          _contractIdMeta,
          contractId.isAcceptableOrUnknown(
              data['contract_id']!, _contractIdMeta));
    } else if (isInserting) {
      context.missing(_contractIdMeta);
    }
    if (data.containsKey('monthly_rent_cents')) {
      context.handle(
          _monthlyRentCentsMeta,
          monthlyRentCents.isAcceptableOrUnknown(
              data['monthly_rent_cents']!, _monthlyRentCentsMeta));
    } else if (isInserting) {
      context.missing(_monthlyRentCentsMeta);
    }
    if (data.containsKey('water_unit_price')) {
      context.handle(
          _waterUnitPriceMeta,
          waterUnitPrice.isAcceptableOrUnknown(
              data['water_unit_price']!, _waterUnitPriceMeta));
    } else if (isInserting) {
      context.missing(_waterUnitPriceMeta);
    }
    if (data.containsKey('elec_unit_price')) {
      context.handle(
          _elecUnitPriceMeta,
          elecUnitPrice.isAcceptableOrUnknown(
              data['elec_unit_price']!, _elecUnitPriceMeta));
    } else if (isInserting) {
      context.missing(_elecUnitPriceMeta);
    }
    if (data.containsKey('effective_from')) {
      context.handle(
          _effectiveFromMeta,
          effectiveFrom.isAcceptableOrUnknown(
              data['effective_from']!, _effectiveFromMeta));
    } else if (isInserting) {
      context.missing(_effectiveFromMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PriceHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PriceHistoryData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      contractId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}contract_id'])!,
      monthlyRentCents: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}monthly_rent_cents'])!,
      waterUnitPrice: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}water_unit_price'])!,
      elecUnitPrice: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}elec_unit_price'])!,
      effectiveFrom: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}effective_from'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $PriceHistoryTable createAlias(String alias) {
    return $PriceHistoryTable(attachedDatabase, alias);
  }
}

class PriceHistoryData extends DataClass
    implements Insertable<PriceHistoryData> {
  final int id;
  final int contractId;
  final int monthlyRentCents;
  final double waterUnitPrice;
  final double elecUnitPrice;
  final DateTime effectiveFrom;
  final DateTime createdAt;
  const PriceHistoryData(
      {required this.id,
      required this.contractId,
      required this.monthlyRentCents,
      required this.waterUnitPrice,
      required this.elecUnitPrice,
      required this.effectiveFrom,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['contract_id'] = Variable<int>(contractId);
    map['monthly_rent_cents'] = Variable<int>(monthlyRentCents);
    map['water_unit_price'] = Variable<double>(waterUnitPrice);
    map['elec_unit_price'] = Variable<double>(elecUnitPrice);
    map['effective_from'] = Variable<DateTime>(effectiveFrom);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PriceHistoryCompanion toCompanion(bool nullToAbsent) {
    return PriceHistoryCompanion(
      id: Value(id),
      contractId: Value(contractId),
      monthlyRentCents: Value(monthlyRentCents),
      waterUnitPrice: Value(waterUnitPrice),
      elecUnitPrice: Value(elecUnitPrice),
      effectiveFrom: Value(effectiveFrom),
      createdAt: Value(createdAt),
    );
  }

  factory PriceHistoryData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PriceHistoryData(
      id: serializer.fromJson<int>(json['id']),
      contractId: serializer.fromJson<int>(json['contractId']),
      monthlyRentCents: serializer.fromJson<int>(json['monthlyRentCents']),
      waterUnitPrice: serializer.fromJson<double>(json['waterUnitPrice']),
      elecUnitPrice: serializer.fromJson<double>(json['elecUnitPrice']),
      effectiveFrom: serializer.fromJson<DateTime>(json['effectiveFrom']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contractId': serializer.toJson<int>(contractId),
      'monthlyRentCents': serializer.toJson<int>(monthlyRentCents),
      'waterUnitPrice': serializer.toJson<double>(waterUnitPrice),
      'elecUnitPrice': serializer.toJson<double>(elecUnitPrice),
      'effectiveFrom': serializer.toJson<DateTime>(effectiveFrom),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PriceHistoryData copyWith(
          {int? id,
          int? contractId,
          int? monthlyRentCents,
          double? waterUnitPrice,
          double? elecUnitPrice,
          DateTime? effectiveFrom,
          DateTime? createdAt}) =>
      PriceHistoryData(
        id: id ?? this.id,
        contractId: contractId ?? this.contractId,
        monthlyRentCents: monthlyRentCents ?? this.monthlyRentCents,
        waterUnitPrice: waterUnitPrice ?? this.waterUnitPrice,
        elecUnitPrice: elecUnitPrice ?? this.elecUnitPrice,
        effectiveFrom: effectiveFrom ?? this.effectiveFrom,
        createdAt: createdAt ?? this.createdAt,
      );
  PriceHistoryData copyWithCompanion(PriceHistoryCompanion data) {
    return PriceHistoryData(
      id: data.id.present ? data.id.value : this.id,
      contractId:
          data.contractId.present ? data.contractId.value : this.contractId,
      monthlyRentCents: data.monthlyRentCents.present
          ? data.monthlyRentCents.value
          : this.monthlyRentCents,
      waterUnitPrice: data.waterUnitPrice.present
          ? data.waterUnitPrice.value
          : this.waterUnitPrice,
      elecUnitPrice: data.elecUnitPrice.present
          ? data.elecUnitPrice.value
          : this.elecUnitPrice,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PriceHistoryData(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('monthlyRentCents: $monthlyRentCents, ')
          ..write('waterUnitPrice: $waterUnitPrice, ')
          ..write('elecUnitPrice: $elecUnitPrice, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, contractId, monthlyRentCents,
      waterUnitPrice, elecUnitPrice, effectiveFrom, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PriceHistoryData &&
          other.id == this.id &&
          other.contractId == this.contractId &&
          other.monthlyRentCents == this.monthlyRentCents &&
          other.waterUnitPrice == this.waterUnitPrice &&
          other.elecUnitPrice == this.elecUnitPrice &&
          other.effectiveFrom == this.effectiveFrom &&
          other.createdAt == this.createdAt);
}

class PriceHistoryCompanion extends UpdateCompanion<PriceHistoryData> {
  final Value<int> id;
  final Value<int> contractId;
  final Value<int> monthlyRentCents;
  final Value<double> waterUnitPrice;
  final Value<double> elecUnitPrice;
  final Value<DateTime> effectiveFrom;
  final Value<DateTime> createdAt;
  const PriceHistoryCompanion({
    this.id = const Value.absent(),
    this.contractId = const Value.absent(),
    this.monthlyRentCents = const Value.absent(),
    this.waterUnitPrice = const Value.absent(),
    this.elecUnitPrice = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  PriceHistoryCompanion.insert({
    this.id = const Value.absent(),
    required int contractId,
    required int monthlyRentCents,
    required double waterUnitPrice,
    required double elecUnitPrice,
    required DateTime effectiveFrom,
    this.createdAt = const Value.absent(),
  })  : contractId = Value(contractId),
        monthlyRentCents = Value(monthlyRentCents),
        waterUnitPrice = Value(waterUnitPrice),
        elecUnitPrice = Value(elecUnitPrice),
        effectiveFrom = Value(effectiveFrom);
  static Insertable<PriceHistoryData> custom({
    Expression<int>? id,
    Expression<int>? contractId,
    Expression<int>? monthlyRentCents,
    Expression<double>? waterUnitPrice,
    Expression<double>? elecUnitPrice,
    Expression<DateTime>? effectiveFrom,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contractId != null) 'contract_id': contractId,
      if (monthlyRentCents != null) 'monthly_rent_cents': monthlyRentCents,
      if (waterUnitPrice != null) 'water_unit_price': waterUnitPrice,
      if (elecUnitPrice != null) 'elec_unit_price': elecUnitPrice,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  PriceHistoryCompanion copyWith(
      {Value<int>? id,
      Value<int>? contractId,
      Value<int>? monthlyRentCents,
      Value<double>? waterUnitPrice,
      Value<double>? elecUnitPrice,
      Value<DateTime>? effectiveFrom,
      Value<DateTime>? createdAt}) {
    return PriceHistoryCompanion(
      id: id ?? this.id,
      contractId: contractId ?? this.contractId,
      monthlyRentCents: monthlyRentCents ?? this.monthlyRentCents,
      waterUnitPrice: waterUnitPrice ?? this.waterUnitPrice,
      elecUnitPrice: elecUnitPrice ?? this.elecUnitPrice,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contractId.present) {
      map['contract_id'] = Variable<int>(contractId.value);
    }
    if (monthlyRentCents.present) {
      map['monthly_rent_cents'] = Variable<int>(monthlyRentCents.value);
    }
    if (waterUnitPrice.present) {
      map['water_unit_price'] = Variable<double>(waterUnitPrice.value);
    }
    if (elecUnitPrice.present) {
      map['elec_unit_price'] = Variable<double>(elecUnitPrice.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<DateTime>(effectiveFrom.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PriceHistoryCompanion(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('monthlyRentCents: $monthlyRentCents, ')
          ..write('waterUnitPrice: $waterUnitPrice, ')
          ..write('elecUnitPrice: $elecUnitPrice, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $FixedFeesTable extends FixedFees
    with TableInfo<$FixedFeesTable, FixedFee> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FixedFeesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _contractIdMeta =
      const VerificationMeta('contractId');
  @override
  late final GeneratedColumn<int> contractId = GeneratedColumn<int>(
      'contract_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES contracts (id)'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _amountCentsMeta =
      const VerificationMeta('amountCents');
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
      'amount_cents', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
      'active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _effectiveFromMeta =
      const VerificationMeta('effectiveFrom');
  @override
  late final GeneratedColumn<DateTime> effectiveFrom =
      GeneratedColumn<DateTime>('effective_from', aliasedName, false,
          type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, contractId, name, amountCents, active, effectiveFrom, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fixed_fees';
  @override
  VerificationContext validateIntegrity(Insertable<FixedFee> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contract_id')) {
      context.handle(
          _contractIdMeta,
          contractId.isAcceptableOrUnknown(
              data['contract_id']!, _contractIdMeta));
    } else if (isInserting) {
      context.missing(_contractIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
          _amountCentsMeta,
          amountCents.isAcceptableOrUnknown(
              data['amount_cents']!, _amountCentsMeta));
    } else if (isInserting) {
      context.missing(_amountCentsMeta);
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta,
          active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    }
    if (data.containsKey('effective_from')) {
      context.handle(
          _effectiveFromMeta,
          effectiveFrom.isAcceptableOrUnknown(
              data['effective_from']!, _effectiveFromMeta));
    } else if (isInserting) {
      context.missing(_effectiveFromMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FixedFee map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FixedFee(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      contractId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}contract_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      amountCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount_cents'])!,
      active: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}active'])!,
      effectiveFrom: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}effective_from'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $FixedFeesTable createAlias(String alias) {
    return $FixedFeesTable(attachedDatabase, alias);
  }
}

class FixedFee extends DataClass implements Insertable<FixedFee> {
  final int id;
  final int contractId;
  final String name;
  final int amountCents;
  final bool active;
  final DateTime effectiveFrom;
  final DateTime createdAt;
  const FixedFee(
      {required this.id,
      required this.contractId,
      required this.name,
      required this.amountCents,
      required this.active,
      required this.effectiveFrom,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['contract_id'] = Variable<int>(contractId);
    map['name'] = Variable<String>(name);
    map['amount_cents'] = Variable<int>(amountCents);
    map['active'] = Variable<bool>(active);
    map['effective_from'] = Variable<DateTime>(effectiveFrom);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  FixedFeesCompanion toCompanion(bool nullToAbsent) {
    return FixedFeesCompanion(
      id: Value(id),
      contractId: Value(contractId),
      name: Value(name),
      amountCents: Value(amountCents),
      active: Value(active),
      effectiveFrom: Value(effectiveFrom),
      createdAt: Value(createdAt),
    );
  }

  factory FixedFee.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FixedFee(
      id: serializer.fromJson<int>(json['id']),
      contractId: serializer.fromJson<int>(json['contractId']),
      name: serializer.fromJson<String>(json['name']),
      amountCents: serializer.fromJson<int>(json['amountCents']),
      active: serializer.fromJson<bool>(json['active']),
      effectiveFrom: serializer.fromJson<DateTime>(json['effectiveFrom']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contractId': serializer.toJson<int>(contractId),
      'name': serializer.toJson<String>(name),
      'amountCents': serializer.toJson<int>(amountCents),
      'active': serializer.toJson<bool>(active),
      'effectiveFrom': serializer.toJson<DateTime>(effectiveFrom),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  FixedFee copyWith(
          {int? id,
          int? contractId,
          String? name,
          int? amountCents,
          bool? active,
          DateTime? effectiveFrom,
          DateTime? createdAt}) =>
      FixedFee(
        id: id ?? this.id,
        contractId: contractId ?? this.contractId,
        name: name ?? this.name,
        amountCents: amountCents ?? this.amountCents,
        active: active ?? this.active,
        effectiveFrom: effectiveFrom ?? this.effectiveFrom,
        createdAt: createdAt ?? this.createdAt,
      );
  FixedFee copyWithCompanion(FixedFeesCompanion data) {
    return FixedFee(
      id: data.id.present ? data.id.value : this.id,
      contractId:
          data.contractId.present ? data.contractId.value : this.contractId,
      name: data.name.present ? data.name.value : this.name,
      amountCents:
          data.amountCents.present ? data.amountCents.value : this.amountCents,
      active: data.active.present ? data.active.value : this.active,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FixedFee(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('name: $name, ')
          ..write('amountCents: $amountCents, ')
          ..write('active: $active, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, contractId, name, amountCents, active, effectiveFrom, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FixedFee &&
          other.id == this.id &&
          other.contractId == this.contractId &&
          other.name == this.name &&
          other.amountCents == this.amountCents &&
          other.active == this.active &&
          other.effectiveFrom == this.effectiveFrom &&
          other.createdAt == this.createdAt);
}

class FixedFeesCompanion extends UpdateCompanion<FixedFee> {
  final Value<int> id;
  final Value<int> contractId;
  final Value<String> name;
  final Value<int> amountCents;
  final Value<bool> active;
  final Value<DateTime> effectiveFrom;
  final Value<DateTime> createdAt;
  const FixedFeesCompanion({
    this.id = const Value.absent(),
    this.contractId = const Value.absent(),
    this.name = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.active = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  FixedFeesCompanion.insert({
    this.id = const Value.absent(),
    required int contractId,
    required String name,
    required int amountCents,
    this.active = const Value.absent(),
    required DateTime effectiveFrom,
    this.createdAt = const Value.absent(),
  })  : contractId = Value(contractId),
        name = Value(name),
        amountCents = Value(amountCents),
        effectiveFrom = Value(effectiveFrom);
  static Insertable<FixedFee> custom({
    Expression<int>? id,
    Expression<int>? contractId,
    Expression<String>? name,
    Expression<int>? amountCents,
    Expression<bool>? active,
    Expression<DateTime>? effectiveFrom,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contractId != null) 'contract_id': contractId,
      if (name != null) 'name': name,
      if (amountCents != null) 'amount_cents': amountCents,
      if (active != null) 'active': active,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  FixedFeesCompanion copyWith(
      {Value<int>? id,
      Value<int>? contractId,
      Value<String>? name,
      Value<int>? amountCents,
      Value<bool>? active,
      Value<DateTime>? effectiveFrom,
      Value<DateTime>? createdAt}) {
    return FixedFeesCompanion(
      id: id ?? this.id,
      contractId: contractId ?? this.contractId,
      name: name ?? this.name,
      amountCents: amountCents ?? this.amountCents,
      active: active ?? this.active,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contractId.present) {
      map['contract_id'] = Variable<int>(contractId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<DateTime>(effectiveFrom.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FixedFeesCompanion(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('name: $name, ')
          ..write('amountCents: $amountCents, ')
          ..write('active: $active, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $RoommatesTable extends Roommates
    with TableInfo<$RoommatesTable, Roommate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RoommatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _contractIdMeta =
      const VerificationMeta('contractId');
  @override
  late final GeneratedColumn<int> contractId = GeneratedColumn<int>(
      'contract_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES contracts (id)'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 30),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [id, contractId, name, note, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'roommates';
  @override
  VerificationContext validateIntegrity(Insertable<Roommate> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contract_id')) {
      context.handle(
          _contractIdMeta,
          contractId.isAcceptableOrUnknown(
              data['contract_id']!, _contractIdMeta));
    } else if (isInserting) {
      context.missing(_contractIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Roommate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Roommate(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      contractId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}contract_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $RoommatesTable createAlias(String alias) {
    return $RoommatesTable(attachedDatabase, alias);
  }
}

class Roommate extends DataClass implements Insertable<Roommate> {
  final int id;
  final int contractId;
  final String name;
  final String? note;
  final DateTime createdAt;
  const Roommate(
      {required this.id,
      required this.contractId,
      required this.name,
      this.note,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['contract_id'] = Variable<int>(contractId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  RoommatesCompanion toCompanion(bool nullToAbsent) {
    return RoommatesCompanion(
      id: Value(id),
      contractId: Value(contractId),
      name: Value(name),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory Roommate.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Roommate(
      id: serializer.fromJson<int>(json['id']),
      contractId: serializer.fromJson<int>(json['contractId']),
      name: serializer.fromJson<String>(json['name']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contractId': serializer.toJson<int>(contractId),
      'name': serializer.toJson<String>(name),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Roommate copyWith(
          {int? id,
          int? contractId,
          String? name,
          Value<String?> note = const Value.absent(),
          DateTime? createdAt}) =>
      Roommate(
        id: id ?? this.id,
        contractId: contractId ?? this.contractId,
        name: name ?? this.name,
        note: note.present ? note.value : this.note,
        createdAt: createdAt ?? this.createdAt,
      );
  Roommate copyWithCompanion(RoommatesCompanion data) {
    return Roommate(
      id: data.id.present ? data.id.value : this.id,
      contractId:
          data.contractId.present ? data.contractId.value : this.contractId,
      name: data.name.present ? data.name.value : this.name,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Roommate(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('name: $name, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, contractId, name, note, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Roommate &&
          other.id == this.id &&
          other.contractId == this.contractId &&
          other.name == this.name &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class RoommatesCompanion extends UpdateCompanion<Roommate> {
  final Value<int> id;
  final Value<int> contractId;
  final Value<String> name;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  const RoommatesCompanion({
    this.id = const Value.absent(),
    this.contractId = const Value.absent(),
    this.name = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  RoommatesCompanion.insert({
    this.id = const Value.absent(),
    required int contractId,
    required String name,
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : contractId = Value(contractId),
        name = Value(name);
  static Insertable<Roommate> custom({
    Expression<int>? id,
    Expression<int>? contractId,
    Expression<String>? name,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contractId != null) 'contract_id': contractId,
      if (name != null) 'name': name,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  RoommatesCompanion copyWith(
      {Value<int>? id,
      Value<int>? contractId,
      Value<String>? name,
      Value<String?>? note,
      Value<DateTime>? createdAt}) {
    return RoommatesCompanion(
      id: id ?? this.id,
      contractId: contractId ?? this.contractId,
      name: name ?? this.name,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contractId.present) {
      map['contract_id'] = Variable<int>(contractId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoommatesCompanion(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('name: $name, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SplitRulesTable extends SplitRules
    with TableInfo<$SplitRulesTable, SplitRule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SplitRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _contractIdMeta =
      const VerificationMeta('contractId');
  @override
  late final GeneratedColumn<int> contractId = GeneratedColumn<int>(
      'contract_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES contracts (id)'));
  static const VerificationMeta _roommateIdMeta =
      const VerificationMeta('roommateId');
  @override
  late final GeneratedColumn<int> roommateId = GeneratedColumn<int>(
      'roommate_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES roommates (id)'));
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumnWithTypeConverter<SplitKind, String> kind =
      GeneratedColumn<String>('kind', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<SplitKind>($SplitRulesTable.$converterkind);
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumnWithTypeConverter<SplitMode, String> mode =
      GeneratedColumn<String>('mode', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<SplitMode>($SplitRulesTable.$convertermode);
  static const VerificationMeta _ratioMeta = const VerificationMeta('ratio');
  @override
  late final GeneratedColumn<double> ratio = GeneratedColumn<double>(
      'ratio', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _fixedCentsMeta =
      const VerificationMeta('fixedCents');
  @override
  late final GeneratedColumn<int> fixedCents = GeneratedColumn<int>(
      'fixed_cents', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, contractId, roommateId, kind, mode, ratio, fixedCents, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'split_rules';
  @override
  VerificationContext validateIntegrity(Insertable<SplitRule> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contract_id')) {
      context.handle(
          _contractIdMeta,
          contractId.isAcceptableOrUnknown(
              data['contract_id']!, _contractIdMeta));
    } else if (isInserting) {
      context.missing(_contractIdMeta);
    }
    if (data.containsKey('roommate_id')) {
      context.handle(
          _roommateIdMeta,
          roommateId.isAcceptableOrUnknown(
              data['roommate_id']!, _roommateIdMeta));
    } else if (isInserting) {
      context.missing(_roommateIdMeta);
    }
    context.handle(_kindMeta, const VerificationResult.success());
    context.handle(_modeMeta, const VerificationResult.success());
    if (data.containsKey('ratio')) {
      context.handle(
          _ratioMeta, ratio.isAcceptableOrUnknown(data['ratio']!, _ratioMeta));
    }
    if (data.containsKey('fixed_cents')) {
      context.handle(
          _fixedCentsMeta,
          fixedCents.isAcceptableOrUnknown(
              data['fixed_cents']!, _fixedCentsMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SplitRule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SplitRule(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      contractId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}contract_id'])!,
      roommateId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}roommate_id'])!,
      kind: $SplitRulesTable.$converterkind.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!),
      mode: $SplitRulesTable.$convertermode.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}mode'])!),
      ratio: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}ratio']),
      fixedCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}fixed_cents']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $SplitRulesTable createAlias(String alias) {
    return $SplitRulesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SplitKind, String, String> $converterkind =
      const EnumNameConverter<SplitKind>(SplitKind.values);
  static JsonTypeConverter2<SplitMode, String, String> $convertermode =
      const EnumNameConverter<SplitMode>(SplitMode.values);
}

class SplitRule extends DataClass implements Insertable<SplitRule> {
  final int id;
  final int contractId;
  final int roommateId;
  final SplitKind kind;
  final SplitMode mode;
  final double? ratio;
  final int? fixedCents;
  final DateTime createdAt;
  const SplitRule(
      {required this.id,
      required this.contractId,
      required this.roommateId,
      required this.kind,
      required this.mode,
      this.ratio,
      this.fixedCents,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['contract_id'] = Variable<int>(contractId);
    map['roommate_id'] = Variable<int>(roommateId);
    {
      map['kind'] =
          Variable<String>($SplitRulesTable.$converterkind.toSql(kind));
    }
    {
      map['mode'] =
          Variable<String>($SplitRulesTable.$convertermode.toSql(mode));
    }
    if (!nullToAbsent || ratio != null) {
      map['ratio'] = Variable<double>(ratio);
    }
    if (!nullToAbsent || fixedCents != null) {
      map['fixed_cents'] = Variable<int>(fixedCents);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SplitRulesCompanion toCompanion(bool nullToAbsent) {
    return SplitRulesCompanion(
      id: Value(id),
      contractId: Value(contractId),
      roommateId: Value(roommateId),
      kind: Value(kind),
      mode: Value(mode),
      ratio:
          ratio == null && nullToAbsent ? const Value.absent() : Value(ratio),
      fixedCents: fixedCents == null && nullToAbsent
          ? const Value.absent()
          : Value(fixedCents),
      createdAt: Value(createdAt),
    );
  }

  factory SplitRule.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SplitRule(
      id: serializer.fromJson<int>(json['id']),
      contractId: serializer.fromJson<int>(json['contractId']),
      roommateId: serializer.fromJson<int>(json['roommateId']),
      kind: $SplitRulesTable.$converterkind
          .fromJson(serializer.fromJson<String>(json['kind'])),
      mode: $SplitRulesTable.$convertermode
          .fromJson(serializer.fromJson<String>(json['mode'])),
      ratio: serializer.fromJson<double?>(json['ratio']),
      fixedCents: serializer.fromJson<int?>(json['fixedCents']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contractId': serializer.toJson<int>(contractId),
      'roommateId': serializer.toJson<int>(roommateId),
      'kind': serializer
          .toJson<String>($SplitRulesTable.$converterkind.toJson(kind)),
      'mode': serializer
          .toJson<String>($SplitRulesTable.$convertermode.toJson(mode)),
      'ratio': serializer.toJson<double?>(ratio),
      'fixedCents': serializer.toJson<int?>(fixedCents),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SplitRule copyWith(
          {int? id,
          int? contractId,
          int? roommateId,
          SplitKind? kind,
          SplitMode? mode,
          Value<double?> ratio = const Value.absent(),
          Value<int?> fixedCents = const Value.absent(),
          DateTime? createdAt}) =>
      SplitRule(
        id: id ?? this.id,
        contractId: contractId ?? this.contractId,
        roommateId: roommateId ?? this.roommateId,
        kind: kind ?? this.kind,
        mode: mode ?? this.mode,
        ratio: ratio.present ? ratio.value : this.ratio,
        fixedCents: fixedCents.present ? fixedCents.value : this.fixedCents,
        createdAt: createdAt ?? this.createdAt,
      );
  SplitRule copyWithCompanion(SplitRulesCompanion data) {
    return SplitRule(
      id: data.id.present ? data.id.value : this.id,
      contractId:
          data.contractId.present ? data.contractId.value : this.contractId,
      roommateId:
          data.roommateId.present ? data.roommateId.value : this.roommateId,
      kind: data.kind.present ? data.kind.value : this.kind,
      mode: data.mode.present ? data.mode.value : this.mode,
      ratio: data.ratio.present ? data.ratio.value : this.ratio,
      fixedCents:
          data.fixedCents.present ? data.fixedCents.value : this.fixedCents,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SplitRule(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('roommateId: $roommateId, ')
          ..write('kind: $kind, ')
          ..write('mode: $mode, ')
          ..write('ratio: $ratio, ')
          ..write('fixedCents: $fixedCents, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, contractId, roommateId, kind, mode, ratio, fixedCents, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SplitRule &&
          other.id == this.id &&
          other.contractId == this.contractId &&
          other.roommateId == this.roommateId &&
          other.kind == this.kind &&
          other.mode == this.mode &&
          other.ratio == this.ratio &&
          other.fixedCents == this.fixedCents &&
          other.createdAt == this.createdAt);
}

class SplitRulesCompanion extends UpdateCompanion<SplitRule> {
  final Value<int> id;
  final Value<int> contractId;
  final Value<int> roommateId;
  final Value<SplitKind> kind;
  final Value<SplitMode> mode;
  final Value<double?> ratio;
  final Value<int?> fixedCents;
  final Value<DateTime> createdAt;
  const SplitRulesCompanion({
    this.id = const Value.absent(),
    this.contractId = const Value.absent(),
    this.roommateId = const Value.absent(),
    this.kind = const Value.absent(),
    this.mode = const Value.absent(),
    this.ratio = const Value.absent(),
    this.fixedCents = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SplitRulesCompanion.insert({
    this.id = const Value.absent(),
    required int contractId,
    required int roommateId,
    required SplitKind kind,
    required SplitMode mode,
    this.ratio = const Value.absent(),
    this.fixedCents = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : contractId = Value(contractId),
        roommateId = Value(roommateId),
        kind = Value(kind),
        mode = Value(mode);
  static Insertable<SplitRule> custom({
    Expression<int>? id,
    Expression<int>? contractId,
    Expression<int>? roommateId,
    Expression<String>? kind,
    Expression<String>? mode,
    Expression<double>? ratio,
    Expression<int>? fixedCents,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contractId != null) 'contract_id': contractId,
      if (roommateId != null) 'roommate_id': roommateId,
      if (kind != null) 'kind': kind,
      if (mode != null) 'mode': mode,
      if (ratio != null) 'ratio': ratio,
      if (fixedCents != null) 'fixed_cents': fixedCents,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SplitRulesCompanion copyWith(
      {Value<int>? id,
      Value<int>? contractId,
      Value<int>? roommateId,
      Value<SplitKind>? kind,
      Value<SplitMode>? mode,
      Value<double?>? ratio,
      Value<int?>? fixedCents,
      Value<DateTime>? createdAt}) {
    return SplitRulesCompanion(
      id: id ?? this.id,
      contractId: contractId ?? this.contractId,
      roommateId: roommateId ?? this.roommateId,
      kind: kind ?? this.kind,
      mode: mode ?? this.mode,
      ratio: ratio ?? this.ratio,
      fixedCents: fixedCents ?? this.fixedCents,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contractId.present) {
      map['contract_id'] = Variable<int>(contractId.value);
    }
    if (roommateId.present) {
      map['roommate_id'] = Variable<int>(roommateId.value);
    }
    if (kind.present) {
      map['kind'] =
          Variable<String>($SplitRulesTable.$converterkind.toSql(kind.value));
    }
    if (mode.present) {
      map['mode'] =
          Variable<String>($SplitRulesTable.$convertermode.toSql(mode.value));
    }
    if (ratio.present) {
      map['ratio'] = Variable<double>(ratio.value);
    }
    if (fixedCents.present) {
      map['fixed_cents'] = Variable<int>(fixedCents.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SplitRulesCompanion(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('roommateId: $roommateId, ')
          ..write('kind: $kind, ')
          ..write('mode: $mode, ')
          ..write('ratio: $ratio, ')
          ..write('fixedCents: $fixedCents, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $MeterEventsTable extends MeterEvents
    with TableInfo<$MeterEventsTable, MeterEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MeterEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _contractIdMeta =
      const VerificationMeta('contractId');
  @override
  late final GeneratedColumn<int> contractId = GeneratedColumn<int>(
      'contract_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES contracts (id)'));
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumnWithTypeConverter<MeterKind, String> kind =
      GeneratedColumn<String>('kind', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<MeterKind>($MeterEventsTable.$converterkind);
  static const VerificationMeta _readingMeta =
      const VerificationMeta('reading');
  @override
  late final GeneratedColumn<double> reading = GeneratedColumn<double>(
      'reading', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _previousReadingMeta =
      const VerificationMeta('previousReading');
  @override
  late final GeneratedColumn<double> previousReading = GeneratedColumn<double>(
      'previous_reading', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _newMeterBaseMeta =
      const VerificationMeta('newMeterBase');
  @override
  late final GeneratedColumn<double> newMeterBase = GeneratedColumn<double>(
      'new_meter_base', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _readingDateMeta =
      const VerificationMeta('readingDate');
  @override
  late final GeneratedColumn<DateTime> readingDate = GeneratedColumn<DateTime>(
      'reading_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _isEstimateMeta =
      const VerificationMeta('isEstimate');
  @override
  late final GeneratedColumn<bool> isEstimate = GeneratedColumn<bool>(
      'is_estimate', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_estimate" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _photoPathMeta =
      const VerificationMeta('photoPath');
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
      'photo_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        contractId,
        kind,
        reading,
        previousReading,
        newMeterBase,
        readingDate,
        isEstimate,
        photoPath,
        note,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meter_events';
  @override
  VerificationContext validateIntegrity(Insertable<MeterEvent> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contract_id')) {
      context.handle(
          _contractIdMeta,
          contractId.isAcceptableOrUnknown(
              data['contract_id']!, _contractIdMeta));
    } else if (isInserting) {
      context.missing(_contractIdMeta);
    }
    context.handle(_kindMeta, const VerificationResult.success());
    if (data.containsKey('reading')) {
      context.handle(_readingMeta,
          reading.isAcceptableOrUnknown(data['reading']!, _readingMeta));
    } else if (isInserting) {
      context.missing(_readingMeta);
    }
    if (data.containsKey('previous_reading')) {
      context.handle(
          _previousReadingMeta,
          previousReading.isAcceptableOrUnknown(
              data['previous_reading']!, _previousReadingMeta));
    } else if (isInserting) {
      context.missing(_previousReadingMeta);
    }
    if (data.containsKey('new_meter_base')) {
      context.handle(
          _newMeterBaseMeta,
          newMeterBase.isAcceptableOrUnknown(
              data['new_meter_base']!, _newMeterBaseMeta));
    }
    if (data.containsKey('reading_date')) {
      context.handle(
          _readingDateMeta,
          readingDate.isAcceptableOrUnknown(
              data['reading_date']!, _readingDateMeta));
    } else if (isInserting) {
      context.missing(_readingDateMeta);
    }
    if (data.containsKey('is_estimate')) {
      context.handle(
          _isEstimateMeta,
          isEstimate.isAcceptableOrUnknown(
              data['is_estimate']!, _isEstimateMeta));
    }
    if (data.containsKey('photo_path')) {
      context.handle(_photoPathMeta,
          photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta));
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MeterEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MeterEvent(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      contractId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}contract_id'])!,
      kind: $MeterEventsTable.$converterkind.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!),
      reading: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}reading'])!,
      previousReading: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}previous_reading'])!,
      newMeterBase: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}new_meter_base']),
      readingDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}reading_date'])!,
      isEstimate: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_estimate'])!,
      photoPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}photo_path']),
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $MeterEventsTable createAlias(String alias) {
    return $MeterEventsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MeterKind, String, String> $converterkind =
      const EnumNameConverter<MeterKind>(MeterKind.values);
}

class MeterEvent extends DataClass implements Insertable<MeterEvent> {
  final int id;
  final int contractId;
  final MeterKind kind;
  final double reading;
  final double previousReading;
  final double? newMeterBase;
  final DateTime readingDate;
  final bool isEstimate;
  final String? photoPath;
  final String? note;
  final DateTime createdAt;
  const MeterEvent(
      {required this.id,
      required this.contractId,
      required this.kind,
      required this.reading,
      required this.previousReading,
      this.newMeterBase,
      required this.readingDate,
      required this.isEstimate,
      this.photoPath,
      this.note,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['contract_id'] = Variable<int>(contractId);
    {
      map['kind'] =
          Variable<String>($MeterEventsTable.$converterkind.toSql(kind));
    }
    map['reading'] = Variable<double>(reading);
    map['previous_reading'] = Variable<double>(previousReading);
    if (!nullToAbsent || newMeterBase != null) {
      map['new_meter_base'] = Variable<double>(newMeterBase);
    }
    map['reading_date'] = Variable<DateTime>(readingDate);
    map['is_estimate'] = Variable<bool>(isEstimate);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MeterEventsCompanion toCompanion(bool nullToAbsent) {
    return MeterEventsCompanion(
      id: Value(id),
      contractId: Value(contractId),
      kind: Value(kind),
      reading: Value(reading),
      previousReading: Value(previousReading),
      newMeterBase: newMeterBase == null && nullToAbsent
          ? const Value.absent()
          : Value(newMeterBase),
      readingDate: Value(readingDate),
      isEstimate: Value(isEstimate),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory MeterEvent.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MeterEvent(
      id: serializer.fromJson<int>(json['id']),
      contractId: serializer.fromJson<int>(json['contractId']),
      kind: $MeterEventsTable.$converterkind
          .fromJson(serializer.fromJson<String>(json['kind'])),
      reading: serializer.fromJson<double>(json['reading']),
      previousReading: serializer.fromJson<double>(json['previousReading']),
      newMeterBase: serializer.fromJson<double?>(json['newMeterBase']),
      readingDate: serializer.fromJson<DateTime>(json['readingDate']),
      isEstimate: serializer.fromJson<bool>(json['isEstimate']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contractId': serializer.toJson<int>(contractId),
      'kind': serializer
          .toJson<String>($MeterEventsTable.$converterkind.toJson(kind)),
      'reading': serializer.toJson<double>(reading),
      'previousReading': serializer.toJson<double>(previousReading),
      'newMeterBase': serializer.toJson<double?>(newMeterBase),
      'readingDate': serializer.toJson<DateTime>(readingDate),
      'isEstimate': serializer.toJson<bool>(isEstimate),
      'photoPath': serializer.toJson<String?>(photoPath),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MeterEvent copyWith(
          {int? id,
          int? contractId,
          MeterKind? kind,
          double? reading,
          double? previousReading,
          Value<double?> newMeterBase = const Value.absent(),
          DateTime? readingDate,
          bool? isEstimate,
          Value<String?> photoPath = const Value.absent(),
          Value<String?> note = const Value.absent(),
          DateTime? createdAt}) =>
      MeterEvent(
        id: id ?? this.id,
        contractId: contractId ?? this.contractId,
        kind: kind ?? this.kind,
        reading: reading ?? this.reading,
        previousReading: previousReading ?? this.previousReading,
        newMeterBase:
            newMeterBase.present ? newMeterBase.value : this.newMeterBase,
        readingDate: readingDate ?? this.readingDate,
        isEstimate: isEstimate ?? this.isEstimate,
        photoPath: photoPath.present ? photoPath.value : this.photoPath,
        note: note.present ? note.value : this.note,
        createdAt: createdAt ?? this.createdAt,
      );
  MeterEvent copyWithCompanion(MeterEventsCompanion data) {
    return MeterEvent(
      id: data.id.present ? data.id.value : this.id,
      contractId:
          data.contractId.present ? data.contractId.value : this.contractId,
      kind: data.kind.present ? data.kind.value : this.kind,
      reading: data.reading.present ? data.reading.value : this.reading,
      previousReading: data.previousReading.present
          ? data.previousReading.value
          : this.previousReading,
      newMeterBase: data.newMeterBase.present
          ? data.newMeterBase.value
          : this.newMeterBase,
      readingDate:
          data.readingDate.present ? data.readingDate.value : this.readingDate,
      isEstimate:
          data.isEstimate.present ? data.isEstimate.value : this.isEstimate,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MeterEvent(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('kind: $kind, ')
          ..write('reading: $reading, ')
          ..write('previousReading: $previousReading, ')
          ..write('newMeterBase: $newMeterBase, ')
          ..write('readingDate: $readingDate, ')
          ..write('isEstimate: $isEstimate, ')
          ..write('photoPath: $photoPath, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      contractId,
      kind,
      reading,
      previousReading,
      newMeterBase,
      readingDate,
      isEstimate,
      photoPath,
      note,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MeterEvent &&
          other.id == this.id &&
          other.contractId == this.contractId &&
          other.kind == this.kind &&
          other.reading == this.reading &&
          other.previousReading == this.previousReading &&
          other.newMeterBase == this.newMeterBase &&
          other.readingDate == this.readingDate &&
          other.isEstimate == this.isEstimate &&
          other.photoPath == this.photoPath &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class MeterEventsCompanion extends UpdateCompanion<MeterEvent> {
  final Value<int> id;
  final Value<int> contractId;
  final Value<MeterKind> kind;
  final Value<double> reading;
  final Value<double> previousReading;
  final Value<double?> newMeterBase;
  final Value<DateTime> readingDate;
  final Value<bool> isEstimate;
  final Value<String?> photoPath;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  const MeterEventsCompanion({
    this.id = const Value.absent(),
    this.contractId = const Value.absent(),
    this.kind = const Value.absent(),
    this.reading = const Value.absent(),
    this.previousReading = const Value.absent(),
    this.newMeterBase = const Value.absent(),
    this.readingDate = const Value.absent(),
    this.isEstimate = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  MeterEventsCompanion.insert({
    this.id = const Value.absent(),
    required int contractId,
    required MeterKind kind,
    required double reading,
    required double previousReading,
    this.newMeterBase = const Value.absent(),
    required DateTime readingDate,
    this.isEstimate = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : contractId = Value(contractId),
        kind = Value(kind),
        reading = Value(reading),
        previousReading = Value(previousReading),
        readingDate = Value(readingDate);
  static Insertable<MeterEvent> custom({
    Expression<int>? id,
    Expression<int>? contractId,
    Expression<String>? kind,
    Expression<double>? reading,
    Expression<double>? previousReading,
    Expression<double>? newMeterBase,
    Expression<DateTime>? readingDate,
    Expression<bool>? isEstimate,
    Expression<String>? photoPath,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contractId != null) 'contract_id': contractId,
      if (kind != null) 'kind': kind,
      if (reading != null) 'reading': reading,
      if (previousReading != null) 'previous_reading': previousReading,
      if (newMeterBase != null) 'new_meter_base': newMeterBase,
      if (readingDate != null) 'reading_date': readingDate,
      if (isEstimate != null) 'is_estimate': isEstimate,
      if (photoPath != null) 'photo_path': photoPath,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  MeterEventsCompanion copyWith(
      {Value<int>? id,
      Value<int>? contractId,
      Value<MeterKind>? kind,
      Value<double>? reading,
      Value<double>? previousReading,
      Value<double?>? newMeterBase,
      Value<DateTime>? readingDate,
      Value<bool>? isEstimate,
      Value<String?>? photoPath,
      Value<String?>? note,
      Value<DateTime>? createdAt}) {
    return MeterEventsCompanion(
      id: id ?? this.id,
      contractId: contractId ?? this.contractId,
      kind: kind ?? this.kind,
      reading: reading ?? this.reading,
      previousReading: previousReading ?? this.previousReading,
      newMeterBase: newMeterBase ?? this.newMeterBase,
      readingDate: readingDate ?? this.readingDate,
      isEstimate: isEstimate ?? this.isEstimate,
      photoPath: photoPath ?? this.photoPath,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contractId.present) {
      map['contract_id'] = Variable<int>(contractId.value);
    }
    if (kind.present) {
      map['kind'] =
          Variable<String>($MeterEventsTable.$converterkind.toSql(kind.value));
    }
    if (reading.present) {
      map['reading'] = Variable<double>(reading.value);
    }
    if (previousReading.present) {
      map['previous_reading'] = Variable<double>(previousReading.value);
    }
    if (newMeterBase.present) {
      map['new_meter_base'] = Variable<double>(newMeterBase.value);
    }
    if (readingDate.present) {
      map['reading_date'] = Variable<DateTime>(readingDate.value);
    }
    if (isEstimate.present) {
      map['is_estimate'] = Variable<bool>(isEstimate.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MeterEventsCompanion(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('kind: $kind, ')
          ..write('reading: $reading, ')
          ..write('previousReading: $previousReading, ')
          ..write('newMeterBase: $newMeterBase, ')
          ..write('readingDate: $readingDate, ')
          ..write('isEstimate: $isEstimate, ')
          ..write('photoPath: $photoPath, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $MeterPhotosTable extends MeterPhotos
    with TableInfo<$MeterPhotosTable, MeterPhoto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MeterPhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _meterEventIdMeta =
      const VerificationMeta('meterEventId');
  @override
  late final GeneratedColumn<int> meterEventId = GeneratedColumn<int>(
      'meter_event_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES meter_events (id)'));
  static const VerificationMeta _filePathMeta =
      const VerificationMeta('filePath');
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
      'file_path', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _takenAtMeta =
      const VerificationMeta('takenAt');
  @override
  late final GeneratedColumn<DateTime> takenAt = GeneratedColumn<DateTime>(
      'taken_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _watermarkJsonMeta =
      const VerificationMeta('watermarkJson');
  @override
  late final GeneratedColumn<String> watermarkJson = GeneratedColumn<String>(
      'watermark_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, meterEventId, filePath, takenAt, watermarkJson, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meter_photos';
  @override
  VerificationContext validateIntegrity(Insertable<MeterPhoto> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('meter_event_id')) {
      context.handle(
          _meterEventIdMeta,
          meterEventId.isAcceptableOrUnknown(
              data['meter_event_id']!, _meterEventIdMeta));
    } else if (isInserting) {
      context.missing(_meterEventIdMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(_filePathMeta,
          filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta));
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('taken_at')) {
      context.handle(_takenAtMeta,
          takenAt.isAcceptableOrUnknown(data['taken_at']!, _takenAtMeta));
    } else if (isInserting) {
      context.missing(_takenAtMeta);
    }
    if (data.containsKey('watermark_json')) {
      context.handle(
          _watermarkJsonMeta,
          watermarkJson.isAcceptableOrUnknown(
              data['watermark_json']!, _watermarkJsonMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MeterPhoto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MeterPhoto(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      meterEventId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}meter_event_id'])!,
      filePath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}file_path'])!,
      takenAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}taken_at'])!,
      watermarkJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}watermark_json']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $MeterPhotosTable createAlias(String alias) {
    return $MeterPhotosTable(attachedDatabase, alias);
  }
}

class MeterPhoto extends DataClass implements Insertable<MeterPhoto> {
  final int id;
  final int meterEventId;
  final String filePath;
  final DateTime takenAt;
  final String? watermarkJson;
  final DateTime createdAt;
  const MeterPhoto(
      {required this.id,
      required this.meterEventId,
      required this.filePath,
      required this.takenAt,
      this.watermarkJson,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['meter_event_id'] = Variable<int>(meterEventId);
    map['file_path'] = Variable<String>(filePath);
    map['taken_at'] = Variable<DateTime>(takenAt);
    if (!nullToAbsent || watermarkJson != null) {
      map['watermark_json'] = Variable<String>(watermarkJson);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MeterPhotosCompanion toCompanion(bool nullToAbsent) {
    return MeterPhotosCompanion(
      id: Value(id),
      meterEventId: Value(meterEventId),
      filePath: Value(filePath),
      takenAt: Value(takenAt),
      watermarkJson: watermarkJson == null && nullToAbsent
          ? const Value.absent()
          : Value(watermarkJson),
      createdAt: Value(createdAt),
    );
  }

  factory MeterPhoto.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MeterPhoto(
      id: serializer.fromJson<int>(json['id']),
      meterEventId: serializer.fromJson<int>(json['meterEventId']),
      filePath: serializer.fromJson<String>(json['filePath']),
      takenAt: serializer.fromJson<DateTime>(json['takenAt']),
      watermarkJson: serializer.fromJson<String?>(json['watermarkJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'meterEventId': serializer.toJson<int>(meterEventId),
      'filePath': serializer.toJson<String>(filePath),
      'takenAt': serializer.toJson<DateTime>(takenAt),
      'watermarkJson': serializer.toJson<String?>(watermarkJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MeterPhoto copyWith(
          {int? id,
          int? meterEventId,
          String? filePath,
          DateTime? takenAt,
          Value<String?> watermarkJson = const Value.absent(),
          DateTime? createdAt}) =>
      MeterPhoto(
        id: id ?? this.id,
        meterEventId: meterEventId ?? this.meterEventId,
        filePath: filePath ?? this.filePath,
        takenAt: takenAt ?? this.takenAt,
        watermarkJson:
            watermarkJson.present ? watermarkJson.value : this.watermarkJson,
        createdAt: createdAt ?? this.createdAt,
      );
  MeterPhoto copyWithCompanion(MeterPhotosCompanion data) {
    return MeterPhoto(
      id: data.id.present ? data.id.value : this.id,
      meterEventId: data.meterEventId.present
          ? data.meterEventId.value
          : this.meterEventId,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      takenAt: data.takenAt.present ? data.takenAt.value : this.takenAt,
      watermarkJson: data.watermarkJson.present
          ? data.watermarkJson.value
          : this.watermarkJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MeterPhoto(')
          ..write('id: $id, ')
          ..write('meterEventId: $meterEventId, ')
          ..write('filePath: $filePath, ')
          ..write('takenAt: $takenAt, ')
          ..write('watermarkJson: $watermarkJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, meterEventId, filePath, takenAt, watermarkJson, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MeterPhoto &&
          other.id == this.id &&
          other.meterEventId == this.meterEventId &&
          other.filePath == this.filePath &&
          other.takenAt == this.takenAt &&
          other.watermarkJson == this.watermarkJson &&
          other.createdAt == this.createdAt);
}

class MeterPhotosCompanion extends UpdateCompanion<MeterPhoto> {
  final Value<int> id;
  final Value<int> meterEventId;
  final Value<String> filePath;
  final Value<DateTime> takenAt;
  final Value<String?> watermarkJson;
  final Value<DateTime> createdAt;
  const MeterPhotosCompanion({
    this.id = const Value.absent(),
    this.meterEventId = const Value.absent(),
    this.filePath = const Value.absent(),
    this.takenAt = const Value.absent(),
    this.watermarkJson = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  MeterPhotosCompanion.insert({
    this.id = const Value.absent(),
    required int meterEventId,
    required String filePath,
    required DateTime takenAt,
    this.watermarkJson = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : meterEventId = Value(meterEventId),
        filePath = Value(filePath),
        takenAt = Value(takenAt);
  static Insertable<MeterPhoto> custom({
    Expression<int>? id,
    Expression<int>? meterEventId,
    Expression<String>? filePath,
    Expression<DateTime>? takenAt,
    Expression<String>? watermarkJson,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (meterEventId != null) 'meter_event_id': meterEventId,
      if (filePath != null) 'file_path': filePath,
      if (takenAt != null) 'taken_at': takenAt,
      if (watermarkJson != null) 'watermark_json': watermarkJson,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  MeterPhotosCompanion copyWith(
      {Value<int>? id,
      Value<int>? meterEventId,
      Value<String>? filePath,
      Value<DateTime>? takenAt,
      Value<String?>? watermarkJson,
      Value<DateTime>? createdAt}) {
    return MeterPhotosCompanion(
      id: id ?? this.id,
      meterEventId: meterEventId ?? this.meterEventId,
      filePath: filePath ?? this.filePath,
      takenAt: takenAt ?? this.takenAt,
      watermarkJson: watermarkJson ?? this.watermarkJson,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (meterEventId.present) {
      map['meter_event_id'] = Variable<int>(meterEventId.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (takenAt.present) {
      map['taken_at'] = Variable<DateTime>(takenAt.value);
    }
    if (watermarkJson.present) {
      map['watermark_json'] = Variable<String>(watermarkJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MeterPhotosCompanion(')
          ..write('id: $id, ')
          ..write('meterEventId: $meterEventId, ')
          ..write('filePath: $filePath, ')
          ..write('takenAt: $takenAt, ')
          ..write('watermarkJson: $watermarkJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $BillingPeriodsTable extends BillingPeriods
    with TableInfo<$BillingPeriodsTable, BillingPeriod> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillingPeriodsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _contractIdMeta =
      const VerificationMeta('contractId');
  @override
  late final GeneratedColumn<int> contractId = GeneratedColumn<int>(
      'contract_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES contracts (id)'));
  static const VerificationMeta _periodStartMeta =
      const VerificationMeta('periodStart');
  @override
  late final GeneratedColumn<DateTime> periodStart = GeneratedColumn<DateTime>(
      'period_start', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _periodEndMeta =
      const VerificationMeta('periodEnd');
  @override
  late final GeneratedColumn<DateTime> periodEnd = GeneratedColumn<DateTime>(
      'period_end', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _dueDateMeta =
      const VerificationMeta('dueDate');
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
      'due_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _generatedMeta =
      const VerificationMeta('generated');
  @override
  late final GeneratedColumn<bool> generated = GeneratedColumn<bool>(
      'generated', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("generated" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isPartialMeta =
      const VerificationMeta('isPartial');
  @override
  late final GeneratedColumn<bool> isPartial = GeneratedColumn<bool>(
      'is_partial', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_partial" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        contractId,
        periodStart,
        periodEnd,
        dueDate,
        generated,
        isPartial,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'billing_periods';
  @override
  VerificationContext validateIntegrity(Insertable<BillingPeriod> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contract_id')) {
      context.handle(
          _contractIdMeta,
          contractId.isAcceptableOrUnknown(
              data['contract_id']!, _contractIdMeta));
    } else if (isInserting) {
      context.missing(_contractIdMeta);
    }
    if (data.containsKey('period_start')) {
      context.handle(
          _periodStartMeta,
          periodStart.isAcceptableOrUnknown(
              data['period_start']!, _periodStartMeta));
    } else if (isInserting) {
      context.missing(_periodStartMeta);
    }
    if (data.containsKey('period_end')) {
      context.handle(_periodEndMeta,
          periodEnd.isAcceptableOrUnknown(data['period_end']!, _periodEndMeta));
    } else if (isInserting) {
      context.missing(_periodEndMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(_dueDateMeta,
          dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta));
    } else if (isInserting) {
      context.missing(_dueDateMeta);
    }
    if (data.containsKey('generated')) {
      context.handle(_generatedMeta,
          generated.isAcceptableOrUnknown(data['generated']!, _generatedMeta));
    }
    if (data.containsKey('is_partial')) {
      context.handle(_isPartialMeta,
          isPartial.isAcceptableOrUnknown(data['is_partial']!, _isPartialMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BillingPeriod map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BillingPeriod(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      contractId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}contract_id'])!,
      periodStart: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}period_start'])!,
      periodEnd: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}period_end'])!,
      dueDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}due_date'])!,
      generated: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}generated'])!,
      isPartial: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_partial'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $BillingPeriodsTable createAlias(String alias) {
    return $BillingPeriodsTable(attachedDatabase, alias);
  }
}

class BillingPeriod extends DataClass implements Insertable<BillingPeriod> {
  final int id;
  final int contractId;
  final DateTime periodStart;
  final DateTime periodEnd;
  final DateTime dueDate;
  final bool generated;
  final bool isPartial;
  final DateTime createdAt;
  const BillingPeriod(
      {required this.id,
      required this.contractId,
      required this.periodStart,
      required this.periodEnd,
      required this.dueDate,
      required this.generated,
      required this.isPartial,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['contract_id'] = Variable<int>(contractId);
    map['period_start'] = Variable<DateTime>(periodStart);
    map['period_end'] = Variable<DateTime>(periodEnd);
    map['due_date'] = Variable<DateTime>(dueDate);
    map['generated'] = Variable<bool>(generated);
    map['is_partial'] = Variable<bool>(isPartial);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BillingPeriodsCompanion toCompanion(bool nullToAbsent) {
    return BillingPeriodsCompanion(
      id: Value(id),
      contractId: Value(contractId),
      periodStart: Value(periodStart),
      periodEnd: Value(periodEnd),
      dueDate: Value(dueDate),
      generated: Value(generated),
      isPartial: Value(isPartial),
      createdAt: Value(createdAt),
    );
  }

  factory BillingPeriod.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BillingPeriod(
      id: serializer.fromJson<int>(json['id']),
      contractId: serializer.fromJson<int>(json['contractId']),
      periodStart: serializer.fromJson<DateTime>(json['periodStart']),
      periodEnd: serializer.fromJson<DateTime>(json['periodEnd']),
      dueDate: serializer.fromJson<DateTime>(json['dueDate']),
      generated: serializer.fromJson<bool>(json['generated']),
      isPartial: serializer.fromJson<bool>(json['isPartial']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contractId': serializer.toJson<int>(contractId),
      'periodStart': serializer.toJson<DateTime>(periodStart),
      'periodEnd': serializer.toJson<DateTime>(periodEnd),
      'dueDate': serializer.toJson<DateTime>(dueDate),
      'generated': serializer.toJson<bool>(generated),
      'isPartial': serializer.toJson<bool>(isPartial),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  BillingPeriod copyWith(
          {int? id,
          int? contractId,
          DateTime? periodStart,
          DateTime? periodEnd,
          DateTime? dueDate,
          bool? generated,
          bool? isPartial,
          DateTime? createdAt}) =>
      BillingPeriod(
        id: id ?? this.id,
        contractId: contractId ?? this.contractId,
        periodStart: periodStart ?? this.periodStart,
        periodEnd: periodEnd ?? this.periodEnd,
        dueDate: dueDate ?? this.dueDate,
        generated: generated ?? this.generated,
        isPartial: isPartial ?? this.isPartial,
        createdAt: createdAt ?? this.createdAt,
      );
  BillingPeriod copyWithCompanion(BillingPeriodsCompanion data) {
    return BillingPeriod(
      id: data.id.present ? data.id.value : this.id,
      contractId:
          data.contractId.present ? data.contractId.value : this.contractId,
      periodStart:
          data.periodStart.present ? data.periodStart.value : this.periodStart,
      periodEnd: data.periodEnd.present ? data.periodEnd.value : this.periodEnd,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      generated: data.generated.present ? data.generated.value : this.generated,
      isPartial: data.isPartial.present ? data.isPartial.value : this.isPartial,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BillingPeriod(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('periodStart: $periodStart, ')
          ..write('periodEnd: $periodEnd, ')
          ..write('dueDate: $dueDate, ')
          ..write('generated: $generated, ')
          ..write('isPartial: $isPartial, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, contractId, periodStart, periodEnd,
      dueDate, generated, isPartial, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BillingPeriod &&
          other.id == this.id &&
          other.contractId == this.contractId &&
          other.periodStart == this.periodStart &&
          other.periodEnd == this.periodEnd &&
          other.dueDate == this.dueDate &&
          other.generated == this.generated &&
          other.isPartial == this.isPartial &&
          other.createdAt == this.createdAt);
}

class BillingPeriodsCompanion extends UpdateCompanion<BillingPeriod> {
  final Value<int> id;
  final Value<int> contractId;
  final Value<DateTime> periodStart;
  final Value<DateTime> periodEnd;
  final Value<DateTime> dueDate;
  final Value<bool> generated;
  final Value<bool> isPartial;
  final Value<DateTime> createdAt;
  const BillingPeriodsCompanion({
    this.id = const Value.absent(),
    this.contractId = const Value.absent(),
    this.periodStart = const Value.absent(),
    this.periodEnd = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.generated = const Value.absent(),
    this.isPartial = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BillingPeriodsCompanion.insert({
    this.id = const Value.absent(),
    required int contractId,
    required DateTime periodStart,
    required DateTime periodEnd,
    required DateTime dueDate,
    this.generated = const Value.absent(),
    this.isPartial = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : contractId = Value(contractId),
        periodStart = Value(periodStart),
        periodEnd = Value(periodEnd),
        dueDate = Value(dueDate);
  static Insertable<BillingPeriod> custom({
    Expression<int>? id,
    Expression<int>? contractId,
    Expression<DateTime>? periodStart,
    Expression<DateTime>? periodEnd,
    Expression<DateTime>? dueDate,
    Expression<bool>? generated,
    Expression<bool>? isPartial,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contractId != null) 'contract_id': contractId,
      if (periodStart != null) 'period_start': periodStart,
      if (periodEnd != null) 'period_end': periodEnd,
      if (dueDate != null) 'due_date': dueDate,
      if (generated != null) 'generated': generated,
      if (isPartial != null) 'is_partial': isPartial,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BillingPeriodsCompanion copyWith(
      {Value<int>? id,
      Value<int>? contractId,
      Value<DateTime>? periodStart,
      Value<DateTime>? periodEnd,
      Value<DateTime>? dueDate,
      Value<bool>? generated,
      Value<bool>? isPartial,
      Value<DateTime>? createdAt}) {
    return BillingPeriodsCompanion(
      id: id ?? this.id,
      contractId: contractId ?? this.contractId,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      dueDate: dueDate ?? this.dueDate,
      generated: generated ?? this.generated,
      isPartial: isPartial ?? this.isPartial,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contractId.present) {
      map['contract_id'] = Variable<int>(contractId.value);
    }
    if (periodStart.present) {
      map['period_start'] = Variable<DateTime>(periodStart.value);
    }
    if (periodEnd.present) {
      map['period_end'] = Variable<DateTime>(periodEnd.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (generated.present) {
      map['generated'] = Variable<bool>(generated.value);
    }
    if (isPartial.present) {
      map['is_partial'] = Variable<bool>(isPartial.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BillingPeriodsCompanion(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('periodStart: $periodStart, ')
          ..write('periodEnd: $periodEnd, ')
          ..write('dueDate: $dueDate, ')
          ..write('generated: $generated, ')
          ..write('isPartial: $isPartial, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $BillsTable extends Bills with TableInfo<$BillsTable, Bill> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _contractIdMeta =
      const VerificationMeta('contractId');
  @override
  late final GeneratedColumn<int> contractId = GeneratedColumn<int>(
      'contract_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES contracts (id)'));
  static const VerificationMeta _periodIdMeta =
      const VerificationMeta('periodId');
  @override
  late final GeneratedColumn<int> periodId = GeneratedColumn<int>(
      'period_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES billing_periods (id)'));
  static const VerificationMeta _rentCentsMeta =
      const VerificationMeta('rentCents');
  @override
  late final GeneratedColumn<int> rentCents = GeneratedColumn<int>(
      'rent_cents', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _waterCentsMeta =
      const VerificationMeta('waterCents');
  @override
  late final GeneratedColumn<int> waterCents = GeneratedColumn<int>(
      'water_cents', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _elecCentsMeta =
      const VerificationMeta('elecCents');
  @override
  late final GeneratedColumn<int> elecCents = GeneratedColumn<int>(
      'elec_cents', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _fixedCentsMeta =
      const VerificationMeta('fixedCents');
  @override
  late final GeneratedColumn<int> fixedCents = GeneratedColumn<int>(
      'fixed_cents', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _adjustCentsMeta =
      const VerificationMeta('adjustCents');
  @override
  late final GeneratedColumn<int> adjustCents = GeneratedColumn<int>(
      'adjust_cents', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _totalCentsMeta =
      const VerificationMeta('totalCents');
  @override
  late final GeneratedColumn<int> totalCents = GeneratedColumn<int>(
      'total_cents', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _paidAmountCentsMeta =
      const VerificationMeta('paidAmountCents');
  @override
  late final GeneratedColumn<int> paidAmountCents = GeneratedColumn<int>(
      'paid_amount_cents', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumnWithTypeConverter<BillDbStatus, String> status =
      GeneratedColumn<String>('status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<BillDbStatus>($BillsTable.$converterstatus);
  static const VerificationMeta _payMethodMeta =
      const VerificationMeta('payMethod');
  @override
  late final GeneratedColumn<String> payMethod = GeneratedColumn<String>(
      'pay_method', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _proofPathMeta =
      const VerificationMeta('proofPath');
  @override
  late final GeneratedColumn<String> proofPath = GeneratedColumn<String>(
      'proof_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _paidAtMeta = const VerificationMeta('paidAt');
  @override
  late final GeneratedColumn<DateTime> paidAt = GeneratedColumn<DateTime>(
      'paid_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        contractId,
        periodId,
        rentCents,
        waterCents,
        elecCents,
        fixedCents,
        adjustCents,
        totalCents,
        paidAmountCents,
        status,
        payMethod,
        proofPath,
        note,
        createdAt,
        paidAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bills';
  @override
  VerificationContext validateIntegrity(Insertable<Bill> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contract_id')) {
      context.handle(
          _contractIdMeta,
          contractId.isAcceptableOrUnknown(
              data['contract_id']!, _contractIdMeta));
    } else if (isInserting) {
      context.missing(_contractIdMeta);
    }
    if (data.containsKey('period_id')) {
      context.handle(_periodIdMeta,
          periodId.isAcceptableOrUnknown(data['period_id']!, _periodIdMeta));
    } else if (isInserting) {
      context.missing(_periodIdMeta);
    }
    if (data.containsKey('rent_cents')) {
      context.handle(_rentCentsMeta,
          rentCents.isAcceptableOrUnknown(data['rent_cents']!, _rentCentsMeta));
    } else if (isInserting) {
      context.missing(_rentCentsMeta);
    }
    if (data.containsKey('water_cents')) {
      context.handle(
          _waterCentsMeta,
          waterCents.isAcceptableOrUnknown(
              data['water_cents']!, _waterCentsMeta));
    }
    if (data.containsKey('elec_cents')) {
      context.handle(_elecCentsMeta,
          elecCents.isAcceptableOrUnknown(data['elec_cents']!, _elecCentsMeta));
    }
    if (data.containsKey('fixed_cents')) {
      context.handle(
          _fixedCentsMeta,
          fixedCents.isAcceptableOrUnknown(
              data['fixed_cents']!, _fixedCentsMeta));
    }
    if (data.containsKey('adjust_cents')) {
      context.handle(
          _adjustCentsMeta,
          adjustCents.isAcceptableOrUnknown(
              data['adjust_cents']!, _adjustCentsMeta));
    }
    if (data.containsKey('total_cents')) {
      context.handle(
          _totalCentsMeta,
          totalCents.isAcceptableOrUnknown(
              data['total_cents']!, _totalCentsMeta));
    } else if (isInserting) {
      context.missing(_totalCentsMeta);
    }
    if (data.containsKey('paid_amount_cents')) {
      context.handle(
          _paidAmountCentsMeta,
          paidAmountCents.isAcceptableOrUnknown(
              data['paid_amount_cents']!, _paidAmountCentsMeta));
    }
    context.handle(_statusMeta, const VerificationResult.success());
    if (data.containsKey('pay_method')) {
      context.handle(_payMethodMeta,
          payMethod.isAcceptableOrUnknown(data['pay_method']!, _payMethodMeta));
    }
    if (data.containsKey('proof_path')) {
      context.handle(_proofPathMeta,
          proofPath.isAcceptableOrUnknown(data['proof_path']!, _proofPathMeta));
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('paid_at')) {
      context.handle(_paidAtMeta,
          paidAt.isAcceptableOrUnknown(data['paid_at']!, _paidAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Bill map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Bill(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      contractId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}contract_id'])!,
      periodId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}period_id'])!,
      rentCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rent_cents'])!,
      waterCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}water_cents'])!,
      elecCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}elec_cents'])!,
      fixedCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}fixed_cents'])!,
      adjustCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}adjust_cents'])!,
      totalCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_cents'])!,
      paidAmountCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}paid_amount_cents']),
      status: $BillsTable.$converterstatus.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!),
      payMethod: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}pay_method']),
      proofPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}proof_path']),
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      paidAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}paid_at']),
    );
  }

  @override
  $BillsTable createAlias(String alias) {
    return $BillsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<BillDbStatus, String, String> $converterstatus =
      const EnumNameConverter<BillDbStatus>(BillDbStatus.values);
}

class Bill extends DataClass implements Insertable<Bill> {
  final int id;
  final int contractId;
  final int periodId;
  final int rentCents;
  final int waterCents;
  final int elecCents;
  final int fixedCents;
  final int adjustCents;
  final int totalCents;
  final int? paidAmountCents;
  final BillDbStatus status;
  final String? payMethod;
  final String? proofPath;
  final String? note;
  final DateTime createdAt;
  final DateTime? paidAt;
  const Bill(
      {required this.id,
      required this.contractId,
      required this.periodId,
      required this.rentCents,
      required this.waterCents,
      required this.elecCents,
      required this.fixedCents,
      required this.adjustCents,
      required this.totalCents,
      this.paidAmountCents,
      required this.status,
      this.payMethod,
      this.proofPath,
      this.note,
      required this.createdAt,
      this.paidAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['contract_id'] = Variable<int>(contractId);
    map['period_id'] = Variable<int>(periodId);
    map['rent_cents'] = Variable<int>(rentCents);
    map['water_cents'] = Variable<int>(waterCents);
    map['elec_cents'] = Variable<int>(elecCents);
    map['fixed_cents'] = Variable<int>(fixedCents);
    map['adjust_cents'] = Variable<int>(adjustCents);
    map['total_cents'] = Variable<int>(totalCents);
    if (!nullToAbsent || paidAmountCents != null) {
      map['paid_amount_cents'] = Variable<int>(paidAmountCents);
    }
    {
      map['status'] =
          Variable<String>($BillsTable.$converterstatus.toSql(status));
    }
    if (!nullToAbsent || payMethod != null) {
      map['pay_method'] = Variable<String>(payMethod);
    }
    if (!nullToAbsent || proofPath != null) {
      map['proof_path'] = Variable<String>(proofPath);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || paidAt != null) {
      map['paid_at'] = Variable<DateTime>(paidAt);
    }
    return map;
  }

  BillsCompanion toCompanion(bool nullToAbsent) {
    return BillsCompanion(
      id: Value(id),
      contractId: Value(contractId),
      periodId: Value(periodId),
      rentCents: Value(rentCents),
      waterCents: Value(waterCents),
      elecCents: Value(elecCents),
      fixedCents: Value(fixedCents),
      adjustCents: Value(adjustCents),
      totalCents: Value(totalCents),
      paidAmountCents: paidAmountCents == null && nullToAbsent
          ? const Value.absent()
          : Value(paidAmountCents),
      status: Value(status),
      payMethod: payMethod == null && nullToAbsent
          ? const Value.absent()
          : Value(payMethod),
      proofPath: proofPath == null && nullToAbsent
          ? const Value.absent()
          : Value(proofPath),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      paidAt:
          paidAt == null && nullToAbsent ? const Value.absent() : Value(paidAt),
    );
  }

  factory Bill.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Bill(
      id: serializer.fromJson<int>(json['id']),
      contractId: serializer.fromJson<int>(json['contractId']),
      periodId: serializer.fromJson<int>(json['periodId']),
      rentCents: serializer.fromJson<int>(json['rentCents']),
      waterCents: serializer.fromJson<int>(json['waterCents']),
      elecCents: serializer.fromJson<int>(json['elecCents']),
      fixedCents: serializer.fromJson<int>(json['fixedCents']),
      adjustCents: serializer.fromJson<int>(json['adjustCents']),
      totalCents: serializer.fromJson<int>(json['totalCents']),
      paidAmountCents: serializer.fromJson<int?>(json['paidAmountCents']),
      status: $BillsTable.$converterstatus
          .fromJson(serializer.fromJson<String>(json['status'])),
      payMethod: serializer.fromJson<String?>(json['payMethod']),
      proofPath: serializer.fromJson<String?>(json['proofPath']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      paidAt: serializer.fromJson<DateTime?>(json['paidAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contractId': serializer.toJson<int>(contractId),
      'periodId': serializer.toJson<int>(periodId),
      'rentCents': serializer.toJson<int>(rentCents),
      'waterCents': serializer.toJson<int>(waterCents),
      'elecCents': serializer.toJson<int>(elecCents),
      'fixedCents': serializer.toJson<int>(fixedCents),
      'adjustCents': serializer.toJson<int>(adjustCents),
      'totalCents': serializer.toJson<int>(totalCents),
      'paidAmountCents': serializer.toJson<int?>(paidAmountCents),
      'status': serializer
          .toJson<String>($BillsTable.$converterstatus.toJson(status)),
      'payMethod': serializer.toJson<String?>(payMethod),
      'proofPath': serializer.toJson<String?>(proofPath),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'paidAt': serializer.toJson<DateTime?>(paidAt),
    };
  }

  Bill copyWith(
          {int? id,
          int? contractId,
          int? periodId,
          int? rentCents,
          int? waterCents,
          int? elecCents,
          int? fixedCents,
          int? adjustCents,
          int? totalCents,
          Value<int?> paidAmountCents = const Value.absent(),
          BillDbStatus? status,
          Value<String?> payMethod = const Value.absent(),
          Value<String?> proofPath = const Value.absent(),
          Value<String?> note = const Value.absent(),
          DateTime? createdAt,
          Value<DateTime?> paidAt = const Value.absent()}) =>
      Bill(
        id: id ?? this.id,
        contractId: contractId ?? this.contractId,
        periodId: periodId ?? this.periodId,
        rentCents: rentCents ?? this.rentCents,
        waterCents: waterCents ?? this.waterCents,
        elecCents: elecCents ?? this.elecCents,
        fixedCents: fixedCents ?? this.fixedCents,
        adjustCents: adjustCents ?? this.adjustCents,
        totalCents: totalCents ?? this.totalCents,
        paidAmountCents: paidAmountCents.present
            ? paidAmountCents.value
            : this.paidAmountCents,
        status: status ?? this.status,
        payMethod: payMethod.present ? payMethod.value : this.payMethod,
        proofPath: proofPath.present ? proofPath.value : this.proofPath,
        note: note.present ? note.value : this.note,
        createdAt: createdAt ?? this.createdAt,
        paidAt: paidAt.present ? paidAt.value : this.paidAt,
      );
  Bill copyWithCompanion(BillsCompanion data) {
    return Bill(
      id: data.id.present ? data.id.value : this.id,
      contractId:
          data.contractId.present ? data.contractId.value : this.contractId,
      periodId: data.periodId.present ? data.periodId.value : this.periodId,
      rentCents: data.rentCents.present ? data.rentCents.value : this.rentCents,
      waterCents:
          data.waterCents.present ? data.waterCents.value : this.waterCents,
      elecCents: data.elecCents.present ? data.elecCents.value : this.elecCents,
      fixedCents:
          data.fixedCents.present ? data.fixedCents.value : this.fixedCents,
      adjustCents:
          data.adjustCents.present ? data.adjustCents.value : this.adjustCents,
      totalCents:
          data.totalCents.present ? data.totalCents.value : this.totalCents,
      paidAmountCents: data.paidAmountCents.present
          ? data.paidAmountCents.value
          : this.paidAmountCents,
      status: data.status.present ? data.status.value : this.status,
      payMethod: data.payMethod.present ? data.payMethod.value : this.payMethod,
      proofPath: data.proofPath.present ? data.proofPath.value : this.proofPath,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      paidAt: data.paidAt.present ? data.paidAt.value : this.paidAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Bill(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('periodId: $periodId, ')
          ..write('rentCents: $rentCents, ')
          ..write('waterCents: $waterCents, ')
          ..write('elecCents: $elecCents, ')
          ..write('fixedCents: $fixedCents, ')
          ..write('adjustCents: $adjustCents, ')
          ..write('totalCents: $totalCents, ')
          ..write('paidAmountCents: $paidAmountCents, ')
          ..write('status: $status, ')
          ..write('payMethod: $payMethod, ')
          ..write('proofPath: $proofPath, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('paidAt: $paidAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      contractId,
      periodId,
      rentCents,
      waterCents,
      elecCents,
      fixedCents,
      adjustCents,
      totalCents,
      paidAmountCents,
      status,
      payMethod,
      proofPath,
      note,
      createdAt,
      paidAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Bill &&
          other.id == this.id &&
          other.contractId == this.contractId &&
          other.periodId == this.periodId &&
          other.rentCents == this.rentCents &&
          other.waterCents == this.waterCents &&
          other.elecCents == this.elecCents &&
          other.fixedCents == this.fixedCents &&
          other.adjustCents == this.adjustCents &&
          other.totalCents == this.totalCents &&
          other.paidAmountCents == this.paidAmountCents &&
          other.status == this.status &&
          other.payMethod == this.payMethod &&
          other.proofPath == this.proofPath &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.paidAt == this.paidAt);
}

class BillsCompanion extends UpdateCompanion<Bill> {
  final Value<int> id;
  final Value<int> contractId;
  final Value<int> periodId;
  final Value<int> rentCents;
  final Value<int> waterCents;
  final Value<int> elecCents;
  final Value<int> fixedCents;
  final Value<int> adjustCents;
  final Value<int> totalCents;
  final Value<int?> paidAmountCents;
  final Value<BillDbStatus> status;
  final Value<String?> payMethod;
  final Value<String?> proofPath;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  final Value<DateTime?> paidAt;
  const BillsCompanion({
    this.id = const Value.absent(),
    this.contractId = const Value.absent(),
    this.periodId = const Value.absent(),
    this.rentCents = const Value.absent(),
    this.waterCents = const Value.absent(),
    this.elecCents = const Value.absent(),
    this.fixedCents = const Value.absent(),
    this.adjustCents = const Value.absent(),
    this.totalCents = const Value.absent(),
    this.paidAmountCents = const Value.absent(),
    this.status = const Value.absent(),
    this.payMethod = const Value.absent(),
    this.proofPath = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.paidAt = const Value.absent(),
  });
  BillsCompanion.insert({
    this.id = const Value.absent(),
    required int contractId,
    required int periodId,
    required int rentCents,
    this.waterCents = const Value.absent(),
    this.elecCents = const Value.absent(),
    this.fixedCents = const Value.absent(),
    this.adjustCents = const Value.absent(),
    required int totalCents,
    this.paidAmountCents = const Value.absent(),
    required BillDbStatus status,
    this.payMethod = const Value.absent(),
    this.proofPath = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.paidAt = const Value.absent(),
  })  : contractId = Value(contractId),
        periodId = Value(periodId),
        rentCents = Value(rentCents),
        totalCents = Value(totalCents),
        status = Value(status);
  static Insertable<Bill> custom({
    Expression<int>? id,
    Expression<int>? contractId,
    Expression<int>? periodId,
    Expression<int>? rentCents,
    Expression<int>? waterCents,
    Expression<int>? elecCents,
    Expression<int>? fixedCents,
    Expression<int>? adjustCents,
    Expression<int>? totalCents,
    Expression<int>? paidAmountCents,
    Expression<String>? status,
    Expression<String>? payMethod,
    Expression<String>? proofPath,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? paidAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contractId != null) 'contract_id': contractId,
      if (periodId != null) 'period_id': periodId,
      if (rentCents != null) 'rent_cents': rentCents,
      if (waterCents != null) 'water_cents': waterCents,
      if (elecCents != null) 'elec_cents': elecCents,
      if (fixedCents != null) 'fixed_cents': fixedCents,
      if (adjustCents != null) 'adjust_cents': adjustCents,
      if (totalCents != null) 'total_cents': totalCents,
      if (paidAmountCents != null) 'paid_amount_cents': paidAmountCents,
      if (status != null) 'status': status,
      if (payMethod != null) 'pay_method': payMethod,
      if (proofPath != null) 'proof_path': proofPath,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (paidAt != null) 'paid_at': paidAt,
    });
  }

  BillsCompanion copyWith(
      {Value<int>? id,
      Value<int>? contractId,
      Value<int>? periodId,
      Value<int>? rentCents,
      Value<int>? waterCents,
      Value<int>? elecCents,
      Value<int>? fixedCents,
      Value<int>? adjustCents,
      Value<int>? totalCents,
      Value<int?>? paidAmountCents,
      Value<BillDbStatus>? status,
      Value<String?>? payMethod,
      Value<String?>? proofPath,
      Value<String?>? note,
      Value<DateTime>? createdAt,
      Value<DateTime?>? paidAt}) {
    return BillsCompanion(
      id: id ?? this.id,
      contractId: contractId ?? this.contractId,
      periodId: periodId ?? this.periodId,
      rentCents: rentCents ?? this.rentCents,
      waterCents: waterCents ?? this.waterCents,
      elecCents: elecCents ?? this.elecCents,
      fixedCents: fixedCents ?? this.fixedCents,
      adjustCents: adjustCents ?? this.adjustCents,
      totalCents: totalCents ?? this.totalCents,
      paidAmountCents: paidAmountCents ?? this.paidAmountCents,
      status: status ?? this.status,
      payMethod: payMethod ?? this.payMethod,
      proofPath: proofPath ?? this.proofPath,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      paidAt: paidAt ?? this.paidAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contractId.present) {
      map['contract_id'] = Variable<int>(contractId.value);
    }
    if (periodId.present) {
      map['period_id'] = Variable<int>(periodId.value);
    }
    if (rentCents.present) {
      map['rent_cents'] = Variable<int>(rentCents.value);
    }
    if (waterCents.present) {
      map['water_cents'] = Variable<int>(waterCents.value);
    }
    if (elecCents.present) {
      map['elec_cents'] = Variable<int>(elecCents.value);
    }
    if (fixedCents.present) {
      map['fixed_cents'] = Variable<int>(fixedCents.value);
    }
    if (adjustCents.present) {
      map['adjust_cents'] = Variable<int>(adjustCents.value);
    }
    if (totalCents.present) {
      map['total_cents'] = Variable<int>(totalCents.value);
    }
    if (paidAmountCents.present) {
      map['paid_amount_cents'] = Variable<int>(paidAmountCents.value);
    }
    if (status.present) {
      map['status'] =
          Variable<String>($BillsTable.$converterstatus.toSql(status.value));
    }
    if (payMethod.present) {
      map['pay_method'] = Variable<String>(payMethod.value);
    }
    if (proofPath.present) {
      map['proof_path'] = Variable<String>(proofPath.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (paidAt.present) {
      map['paid_at'] = Variable<DateTime>(paidAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BillsCompanion(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('periodId: $periodId, ')
          ..write('rentCents: $rentCents, ')
          ..write('waterCents: $waterCents, ')
          ..write('elecCents: $elecCents, ')
          ..write('fixedCents: $fixedCents, ')
          ..write('adjustCents: $adjustCents, ')
          ..write('totalCents: $totalCents, ')
          ..write('paidAmountCents: $paidAmountCents, ')
          ..write('status: $status, ')
          ..write('payMethod: $payMethod, ')
          ..write('proofPath: $proofPath, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('paidAt: $paidAt')
          ..write(')'))
        .toString();
  }
}

class $BillSplitsTable extends BillSplits
    with TableInfo<$BillSplitsTable, BillSplit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillSplitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<int> billId = GeneratedColumn<int>(
      'bill_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES bills (id)'));
  static const VerificationMeta _roommateIdMeta =
      const VerificationMeta('roommateId');
  @override
  late final GeneratedColumn<int> roommateId = GeneratedColumn<int>(
      'roommate_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES roommates (id)'));
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumnWithTypeConverter<SplitKind, String> kind =
      GeneratedColumn<String>('kind', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<SplitKind>($BillSplitsTable.$converterkind);
  static const VerificationMeta _amountCentsMeta =
      const VerificationMeta('amountCents');
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
      'amount_cents', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, billId, roommateId, kind, amountCents, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bill_splits';
  @override
  VerificationContext validateIntegrity(Insertable<BillSplit> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('bill_id')) {
      context.handle(_billIdMeta,
          billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta));
    } else if (isInserting) {
      context.missing(_billIdMeta);
    }
    if (data.containsKey('roommate_id')) {
      context.handle(
          _roommateIdMeta,
          roommateId.isAcceptableOrUnknown(
              data['roommate_id']!, _roommateIdMeta));
    } else if (isInserting) {
      context.missing(_roommateIdMeta);
    }
    context.handle(_kindMeta, const VerificationResult.success());
    if (data.containsKey('amount_cents')) {
      context.handle(
          _amountCentsMeta,
          amountCents.isAcceptableOrUnknown(
              data['amount_cents']!, _amountCentsMeta));
    } else if (isInserting) {
      context.missing(_amountCentsMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BillSplit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BillSplit(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      billId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}bill_id'])!,
      roommateId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}roommate_id'])!,
      kind: $BillSplitsTable.$converterkind.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!),
      amountCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount_cents'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $BillSplitsTable createAlias(String alias) {
    return $BillSplitsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SplitKind, String, String> $converterkind =
      const EnumNameConverter<SplitKind>(SplitKind.values);
}

class BillSplit extends DataClass implements Insertable<BillSplit> {
  final int id;
  final int billId;
  final int roommateId;
  final SplitKind kind;
  final int amountCents;
  final DateTime createdAt;
  const BillSplit(
      {required this.id,
      required this.billId,
      required this.roommateId,
      required this.kind,
      required this.amountCents,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['bill_id'] = Variable<int>(billId);
    map['roommate_id'] = Variable<int>(roommateId);
    {
      map['kind'] =
          Variable<String>($BillSplitsTable.$converterkind.toSql(kind));
    }
    map['amount_cents'] = Variable<int>(amountCents);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BillSplitsCompanion toCompanion(bool nullToAbsent) {
    return BillSplitsCompanion(
      id: Value(id),
      billId: Value(billId),
      roommateId: Value(roommateId),
      kind: Value(kind),
      amountCents: Value(amountCents),
      createdAt: Value(createdAt),
    );
  }

  factory BillSplit.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BillSplit(
      id: serializer.fromJson<int>(json['id']),
      billId: serializer.fromJson<int>(json['billId']),
      roommateId: serializer.fromJson<int>(json['roommateId']),
      kind: $BillSplitsTable.$converterkind
          .fromJson(serializer.fromJson<String>(json['kind'])),
      amountCents: serializer.fromJson<int>(json['amountCents']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'billId': serializer.toJson<int>(billId),
      'roommateId': serializer.toJson<int>(roommateId),
      'kind': serializer
          .toJson<String>($BillSplitsTable.$converterkind.toJson(kind)),
      'amountCents': serializer.toJson<int>(amountCents),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  BillSplit copyWith(
          {int? id,
          int? billId,
          int? roommateId,
          SplitKind? kind,
          int? amountCents,
          DateTime? createdAt}) =>
      BillSplit(
        id: id ?? this.id,
        billId: billId ?? this.billId,
        roommateId: roommateId ?? this.roommateId,
        kind: kind ?? this.kind,
        amountCents: amountCents ?? this.amountCents,
        createdAt: createdAt ?? this.createdAt,
      );
  BillSplit copyWithCompanion(BillSplitsCompanion data) {
    return BillSplit(
      id: data.id.present ? data.id.value : this.id,
      billId: data.billId.present ? data.billId.value : this.billId,
      roommateId:
          data.roommateId.present ? data.roommateId.value : this.roommateId,
      kind: data.kind.present ? data.kind.value : this.kind,
      amountCents:
          data.amountCents.present ? data.amountCents.value : this.amountCents,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BillSplit(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('roommateId: $roommateId, ')
          ..write('kind: $kind, ')
          ..write('amountCents: $amountCents, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, billId, roommateId, kind, amountCents, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BillSplit &&
          other.id == this.id &&
          other.billId == this.billId &&
          other.roommateId == this.roommateId &&
          other.kind == this.kind &&
          other.amountCents == this.amountCents &&
          other.createdAt == this.createdAt);
}

class BillSplitsCompanion extends UpdateCompanion<BillSplit> {
  final Value<int> id;
  final Value<int> billId;
  final Value<int> roommateId;
  final Value<SplitKind> kind;
  final Value<int> amountCents;
  final Value<DateTime> createdAt;
  const BillSplitsCompanion({
    this.id = const Value.absent(),
    this.billId = const Value.absent(),
    this.roommateId = const Value.absent(),
    this.kind = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BillSplitsCompanion.insert({
    this.id = const Value.absent(),
    required int billId,
    required int roommateId,
    required SplitKind kind,
    required int amountCents,
    this.createdAt = const Value.absent(),
  })  : billId = Value(billId),
        roommateId = Value(roommateId),
        kind = Value(kind),
        amountCents = Value(amountCents);
  static Insertable<BillSplit> custom({
    Expression<int>? id,
    Expression<int>? billId,
    Expression<int>? roommateId,
    Expression<String>? kind,
    Expression<int>? amountCents,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (billId != null) 'bill_id': billId,
      if (roommateId != null) 'roommate_id': roommateId,
      if (kind != null) 'kind': kind,
      if (amountCents != null) 'amount_cents': amountCents,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BillSplitsCompanion copyWith(
      {Value<int>? id,
      Value<int>? billId,
      Value<int>? roommateId,
      Value<SplitKind>? kind,
      Value<int>? amountCents,
      Value<DateTime>? createdAt}) {
    return BillSplitsCompanion(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      roommateId: roommateId ?? this.roommateId,
      kind: kind ?? this.kind,
      amountCents: amountCents ?? this.amountCents,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (billId.present) {
      map['bill_id'] = Variable<int>(billId.value);
    }
    if (roommateId.present) {
      map['roommate_id'] = Variable<int>(roommateId.value);
    }
    if (kind.present) {
      map['kind'] =
          Variable<String>($BillSplitsTable.$converterkind.toSql(kind.value));
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BillSplitsCompanion(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('roommateId: $roommateId, ')
          ..write('kind: $kind, ')
          ..write('amountCents: $amountCents, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $AttachmentsTable extends Attachments
    with TableInfo<$AttachmentsTable, Attachment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AttachmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _contractIdMeta =
      const VerificationMeta('contractId');
  @override
  late final GeneratedColumn<int> contractId = GeneratedColumn<int>(
      'contract_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES contracts (id)'));
  static const VerificationMeta _filePathMeta =
      const VerificationMeta('filePath');
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
      'file_path', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _mimeTypeMeta =
      const VerificationMeta('mimeType');
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
      'mime_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, contractId, filePath, mimeType, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'attachments';
  @override
  VerificationContext validateIntegrity(Insertable<Attachment> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contract_id')) {
      context.handle(
          _contractIdMeta,
          contractId.isAcceptableOrUnknown(
              data['contract_id']!, _contractIdMeta));
    } else if (isInserting) {
      context.missing(_contractIdMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(_filePathMeta,
          filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta));
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(_mimeTypeMeta,
          mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta));
    } else if (isInserting) {
      context.missing(_mimeTypeMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Attachment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Attachment(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      contractId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}contract_id'])!,
      filePath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}file_path'])!,
      mimeType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}mime_type'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $AttachmentsTable createAlias(String alias) {
    return $AttachmentsTable(attachedDatabase, alias);
  }
}

class Attachment extends DataClass implements Insertable<Attachment> {
  final int id;
  final int contractId;
  final String filePath;
  final String mimeType;
  final DateTime createdAt;
  const Attachment(
      {required this.id,
      required this.contractId,
      required this.filePath,
      required this.mimeType,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['contract_id'] = Variable<int>(contractId);
    map['file_path'] = Variable<String>(filePath);
    map['mime_type'] = Variable<String>(mimeType);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  AttachmentsCompanion toCompanion(bool nullToAbsent) {
    return AttachmentsCompanion(
      id: Value(id),
      contractId: Value(contractId),
      filePath: Value(filePath),
      mimeType: Value(mimeType),
      createdAt: Value(createdAt),
    );
  }

  factory Attachment.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Attachment(
      id: serializer.fromJson<int>(json['id']),
      contractId: serializer.fromJson<int>(json['contractId']),
      filePath: serializer.fromJson<String>(json['filePath']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contractId': serializer.toJson<int>(contractId),
      'filePath': serializer.toJson<String>(filePath),
      'mimeType': serializer.toJson<String>(mimeType),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Attachment copyWith(
          {int? id,
          int? contractId,
          String? filePath,
          String? mimeType,
          DateTime? createdAt}) =>
      Attachment(
        id: id ?? this.id,
        contractId: contractId ?? this.contractId,
        filePath: filePath ?? this.filePath,
        mimeType: mimeType ?? this.mimeType,
        createdAt: createdAt ?? this.createdAt,
      );
  Attachment copyWithCompanion(AttachmentsCompanion data) {
    return Attachment(
      id: data.id.present ? data.id.value : this.id,
      contractId:
          data.contractId.present ? data.contractId.value : this.contractId,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Attachment(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('filePath: $filePath, ')
          ..write('mimeType: $mimeType, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, contractId, filePath, mimeType, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Attachment &&
          other.id == this.id &&
          other.contractId == this.contractId &&
          other.filePath == this.filePath &&
          other.mimeType == this.mimeType &&
          other.createdAt == this.createdAt);
}

class AttachmentsCompanion extends UpdateCompanion<Attachment> {
  final Value<int> id;
  final Value<int> contractId;
  final Value<String> filePath;
  final Value<String> mimeType;
  final Value<DateTime> createdAt;
  const AttachmentsCompanion({
    this.id = const Value.absent(),
    this.contractId = const Value.absent(),
    this.filePath = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  AttachmentsCompanion.insert({
    this.id = const Value.absent(),
    required int contractId,
    required String filePath,
    required String mimeType,
    this.createdAt = const Value.absent(),
  })  : contractId = Value(contractId),
        filePath = Value(filePath),
        mimeType = Value(mimeType);
  static Insertable<Attachment> custom({
    Expression<int>? id,
    Expression<int>? contractId,
    Expression<String>? filePath,
    Expression<String>? mimeType,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contractId != null) 'contract_id': contractId,
      if (filePath != null) 'file_path': filePath,
      if (mimeType != null) 'mime_type': mimeType,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  AttachmentsCompanion copyWith(
      {Value<int>? id,
      Value<int>? contractId,
      Value<String>? filePath,
      Value<String>? mimeType,
      Value<DateTime>? createdAt}) {
    return AttachmentsCompanion(
      id: id ?? this.id,
      contractId: contractId ?? this.contractId,
      filePath: filePath ?? this.filePath,
      mimeType: mimeType ?? this.mimeType,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contractId.present) {
      map['contract_id'] = Variable<int>(contractId.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AttachmentsCompanion(')
          ..write('id: $id, ')
          ..write('contractId: $contractId, ')
          ..write('filePath: $filePath, ')
          ..write('mimeType: $mimeType, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(Insertable<AppSetting> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String key;
  final String value;
  const AppSetting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      key: Value(key),
      value: Value(value),
    );
  }

  factory AppSetting.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  AppSetting copyWith({String? key, String? value}) => AppSetting(
        key: key ?? this.key,
        value: value ?? this.value,
      );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.key == this.key &&
          other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value);
  static Insertable<AppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith(
      {Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ContractsTable contracts = $ContractsTable(this);
  late final $PaymentDayHistoryTable paymentDayHistory =
      $PaymentDayHistoryTable(this);
  late final $PriceHistoryTable priceHistory = $PriceHistoryTable(this);
  late final $FixedFeesTable fixedFees = $FixedFeesTable(this);
  late final $RoommatesTable roommates = $RoommatesTable(this);
  late final $SplitRulesTable splitRules = $SplitRulesTable(this);
  late final $MeterEventsTable meterEvents = $MeterEventsTable(this);
  late final $MeterPhotosTable meterPhotos = $MeterPhotosTable(this);
  late final $BillingPeriodsTable billingPeriods = $BillingPeriodsTable(this);
  late final $BillsTable bills = $BillsTable(this);
  late final $BillSplitsTable billSplits = $BillSplitsTable(this);
  late final $AttachmentsTable attachments = $AttachmentsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        contracts,
        paymentDayHistory,
        priceHistory,
        fixedFees,
        roommates,
        splitRules,
        meterEvents,
        meterPhotos,
        billingPeriods,
        bills,
        billSplits,
        attachments,
        appSettings
      ];
}

typedef $$ContractsTableCreateCompanionBuilder = ContractsCompanion Function({
  Value<int> id,
  required String title,
  Value<String?> address,
  required int monthlyRentCents,
  required DateTime startDate,
  required DateTime endDate,
  Value<int> paymentDay,
  Value<PeriodMode> periodMode,
  Value<RentMode> rentMode,
  Value<int> depositCents,
  Value<DateTime?> depositPaidDate,
  Value<DepositStatus> depositStatus,
  Value<int?> depositReturnedCents,
  Value<String?> depositNote,
  required ContractDbStatus status,
  Value<String?> note,
  Value<DateTime> createdAt,
});
typedef $$ContractsTableUpdateCompanionBuilder = ContractsCompanion Function({
  Value<int> id,
  Value<String> title,
  Value<String?> address,
  Value<int> monthlyRentCents,
  Value<DateTime> startDate,
  Value<DateTime> endDate,
  Value<int> paymentDay,
  Value<PeriodMode> periodMode,
  Value<RentMode> rentMode,
  Value<int> depositCents,
  Value<DateTime?> depositPaidDate,
  Value<DepositStatus> depositStatus,
  Value<int?> depositReturnedCents,
  Value<String?> depositNote,
  Value<ContractDbStatus> status,
  Value<String?> note,
  Value<DateTime> createdAt,
});

final class $$ContractsTableReferences
    extends BaseReferences<_$AppDatabase, $ContractsTable, ContractRow> {
  $$ContractsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PaymentDayHistoryTable,
      List<PaymentDayHistoryData>> _paymentDayHistoryRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.paymentDayHistory,
          aliasName: $_aliasNameGenerator(
              db.contracts.id, db.paymentDayHistory.contractId));

  $$PaymentDayHistoryTableProcessedTableManager get paymentDayHistoryRefs {
    final manager =
        $$PaymentDayHistoryTableTableManager($_db, $_db.paymentDayHistory)
            .filter((f) => f.contractId.id($_item.id));

    final cache =
        $_typedResult.readTableOrNull(_paymentDayHistoryRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PriceHistoryTable, List<PriceHistoryData>>
      _priceHistoryRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.priceHistory,
              aliasName: $_aliasNameGenerator(
                  db.contracts.id, db.priceHistory.contractId));

  $$PriceHistoryTableProcessedTableManager get priceHistoryRefs {
    final manager = $$PriceHistoryTableTableManager($_db, $_db.priceHistory)
        .filter((f) => f.contractId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_priceHistoryRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$FixedFeesTable, List<FixedFee>>
      _fixedFeesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
          db.fixedFees,
          aliasName:
              $_aliasNameGenerator(db.contracts.id, db.fixedFees.contractId));

  $$FixedFeesTableProcessedTableManager get fixedFeesRefs {
    final manager = $$FixedFeesTableTableManager($_db, $_db.fixedFees)
        .filter((f) => f.contractId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_fixedFeesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$RoommatesTable, List<Roommate>>
      _roommatesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
          db.roommates,
          aliasName:
              $_aliasNameGenerator(db.contracts.id, db.roommates.contractId));

  $$RoommatesTableProcessedTableManager get roommatesRefs {
    final manager = $$RoommatesTableTableManager($_db, $_db.roommates)
        .filter((f) => f.contractId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_roommatesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$SplitRulesTable, List<SplitRule>>
      _splitRulesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
          db.splitRules,
          aliasName:
              $_aliasNameGenerator(db.contracts.id, db.splitRules.contractId));

  $$SplitRulesTableProcessedTableManager get splitRulesRefs {
    final manager = $$SplitRulesTableTableManager($_db, $_db.splitRules)
        .filter((f) => f.contractId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_splitRulesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$MeterEventsTable, List<MeterEvent>>
      _meterEventsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
          db.meterEvents,
          aliasName:
              $_aliasNameGenerator(db.contracts.id, db.meterEvents.contractId));

  $$MeterEventsTableProcessedTableManager get meterEventsRefs {
    final manager = $$MeterEventsTableTableManager($_db, $_db.meterEvents)
        .filter((f) => f.contractId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_meterEventsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$BillingPeriodsTable, List<BillingPeriod>>
      _billingPeriodsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.billingPeriods,
              aliasName: $_aliasNameGenerator(
                  db.contracts.id, db.billingPeriods.contractId));

  $$BillingPeriodsTableProcessedTableManager get billingPeriodsRefs {
    final manager = $$BillingPeriodsTableTableManager($_db, $_db.billingPeriods)
        .filter((f) => f.contractId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_billingPeriodsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$BillsTable, List<Bill>> _billsRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.bills,
          aliasName:
              $_aliasNameGenerator(db.contracts.id, db.bills.contractId));

  $$BillsTableProcessedTableManager get billsRefs {
    final manager = $$BillsTableTableManager($_db, $_db.bills)
        .filter((f) => f.contractId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_billsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$AttachmentsTable, List<Attachment>>
      _attachmentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
          db.attachments,
          aliasName:
              $_aliasNameGenerator(db.contracts.id, db.attachments.contractId));

  $$AttachmentsTableProcessedTableManager get attachmentsRefs {
    final manager = $$AttachmentsTableTableManager($_db, $_db.attachments)
        .filter((f) => f.contractId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_attachmentsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ContractsTableFilterComposer
    extends Composer<_$AppDatabase, $ContractsTable> {
  $$ContractsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get monthlyRentCents => $composableBuilder(
      column: $table.monthlyRentCents,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startDate => $composableBuilder(
      column: $table.startDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get endDate => $composableBuilder(
      column: $table.endDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get paymentDay => $composableBuilder(
      column: $table.paymentDay, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<PeriodMode, PeriodMode, String>
      get periodMode => $composableBuilder(
          column: $table.periodMode,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<RentMode, RentMode, String> get rentMode =>
      $composableBuilder(
          column: $table.rentMode,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get depositCents => $composableBuilder(
      column: $table.depositCents, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get depositPaidDate => $composableBuilder(
      column: $table.depositPaidDate,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DepositStatus, DepositStatus, String>
      get depositStatus => $composableBuilder(
          column: $table.depositStatus,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get depositReturnedCents => $composableBuilder(
      column: $table.depositReturnedCents,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get depositNote => $composableBuilder(
      column: $table.depositNote, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<ContractDbStatus, ContractDbStatus, String>
      get status => $composableBuilder(
          column: $table.status,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> paymentDayHistoryRefs(
      Expression<bool> Function($$PaymentDayHistoryTableFilterComposer f) f) {
    final $$PaymentDayHistoryTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.paymentDayHistory,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PaymentDayHistoryTableFilterComposer(
              $db: $db,
              $table: $db.paymentDayHistory,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> priceHistoryRefs(
      Expression<bool> Function($$PriceHistoryTableFilterComposer f) f) {
    final $$PriceHistoryTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.priceHistory,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PriceHistoryTableFilterComposer(
              $db: $db,
              $table: $db.priceHistory,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> fixedFeesRefs(
      Expression<bool> Function($$FixedFeesTableFilterComposer f) f) {
    final $$FixedFeesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.fixedFees,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FixedFeesTableFilterComposer(
              $db: $db,
              $table: $db.fixedFees,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> roommatesRefs(
      Expression<bool> Function($$RoommatesTableFilterComposer f) f) {
    final $$RoommatesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.roommates,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RoommatesTableFilterComposer(
              $db: $db,
              $table: $db.roommates,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> splitRulesRefs(
      Expression<bool> Function($$SplitRulesTableFilterComposer f) f) {
    final $$SplitRulesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.splitRules,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SplitRulesTableFilterComposer(
              $db: $db,
              $table: $db.splitRules,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> meterEventsRefs(
      Expression<bool> Function($$MeterEventsTableFilterComposer f) f) {
    final $$MeterEventsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.meterEvents,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MeterEventsTableFilterComposer(
              $db: $db,
              $table: $db.meterEvents,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> billingPeriodsRefs(
      Expression<bool> Function($$BillingPeriodsTableFilterComposer f) f) {
    final $$BillingPeriodsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.billingPeriods,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillingPeriodsTableFilterComposer(
              $db: $db,
              $table: $db.billingPeriods,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> billsRefs(
      Expression<bool> Function($$BillsTableFilterComposer f) f) {
    final $$BillsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bills,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillsTableFilterComposer(
              $db: $db,
              $table: $db.bills,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> attachmentsRefs(
      Expression<bool> Function($$AttachmentsTableFilterComposer f) f) {
    final $$AttachmentsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.attachments,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AttachmentsTableFilterComposer(
              $db: $db,
              $table: $db.attachments,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$ContractsTableOrderingComposer
    extends Composer<_$AppDatabase, $ContractsTable> {
  $$ContractsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get monthlyRentCents => $composableBuilder(
      column: $table.monthlyRentCents,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
      column: $table.startDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get endDate => $composableBuilder(
      column: $table.endDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get paymentDay => $composableBuilder(
      column: $table.paymentDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get periodMode => $composableBuilder(
      column: $table.periodMode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rentMode => $composableBuilder(
      column: $table.rentMode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get depositCents => $composableBuilder(
      column: $table.depositCents,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get depositPaidDate => $composableBuilder(
      column: $table.depositPaidDate,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get depositStatus => $composableBuilder(
      column: $table.depositStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get depositReturnedCents => $composableBuilder(
      column: $table.depositReturnedCents,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get depositNote => $composableBuilder(
      column: $table.depositNote, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$ContractsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ContractsTable> {
  $$ContractsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<int> get monthlyRentCents => $composableBuilder(
      column: $table.monthlyRentCents, builder: (column) => column);

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<DateTime> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<int> get paymentDay => $composableBuilder(
      column: $table.paymentDay, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PeriodMode, String> get periodMode =>
      $composableBuilder(
          column: $table.periodMode, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RentMode, String> get rentMode =>
      $composableBuilder(column: $table.rentMode, builder: (column) => column);

  GeneratedColumn<int> get depositCents => $composableBuilder(
      column: $table.depositCents, builder: (column) => column);

  GeneratedColumn<DateTime> get depositPaidDate => $composableBuilder(
      column: $table.depositPaidDate, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DepositStatus, String> get depositStatus =>
      $composableBuilder(
          column: $table.depositStatus, builder: (column) => column);

  GeneratedColumn<int> get depositReturnedCents => $composableBuilder(
      column: $table.depositReturnedCents, builder: (column) => column);

  GeneratedColumn<String> get depositNote => $composableBuilder(
      column: $table.depositNote, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ContractDbStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> paymentDayHistoryRefs<T extends Object>(
      Expression<T> Function($$PaymentDayHistoryTableAnnotationComposer a) f) {
    final $$PaymentDayHistoryTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.paymentDayHistory,
            getReferencedColumn: (t) => t.contractId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$PaymentDayHistoryTableAnnotationComposer(
                  $db: $db,
                  $table: $db.paymentDayHistory,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> priceHistoryRefs<T extends Object>(
      Expression<T> Function($$PriceHistoryTableAnnotationComposer a) f) {
    final $$PriceHistoryTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.priceHistory,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PriceHistoryTableAnnotationComposer(
              $db: $db,
              $table: $db.priceHistory,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> fixedFeesRefs<T extends Object>(
      Expression<T> Function($$FixedFeesTableAnnotationComposer a) f) {
    final $$FixedFeesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.fixedFees,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FixedFeesTableAnnotationComposer(
              $db: $db,
              $table: $db.fixedFees,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> roommatesRefs<T extends Object>(
      Expression<T> Function($$RoommatesTableAnnotationComposer a) f) {
    final $$RoommatesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.roommates,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RoommatesTableAnnotationComposer(
              $db: $db,
              $table: $db.roommates,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> splitRulesRefs<T extends Object>(
      Expression<T> Function($$SplitRulesTableAnnotationComposer a) f) {
    final $$SplitRulesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.splitRules,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SplitRulesTableAnnotationComposer(
              $db: $db,
              $table: $db.splitRules,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> meterEventsRefs<T extends Object>(
      Expression<T> Function($$MeterEventsTableAnnotationComposer a) f) {
    final $$MeterEventsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.meterEvents,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MeterEventsTableAnnotationComposer(
              $db: $db,
              $table: $db.meterEvents,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> billingPeriodsRefs<T extends Object>(
      Expression<T> Function($$BillingPeriodsTableAnnotationComposer a) f) {
    final $$BillingPeriodsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.billingPeriods,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillingPeriodsTableAnnotationComposer(
              $db: $db,
              $table: $db.billingPeriods,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> billsRefs<T extends Object>(
      Expression<T> Function($$BillsTableAnnotationComposer a) f) {
    final $$BillsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bills,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillsTableAnnotationComposer(
              $db: $db,
              $table: $db.bills,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> attachmentsRefs<T extends Object>(
      Expression<T> Function($$AttachmentsTableAnnotationComposer a) f) {
    final $$AttachmentsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.attachments,
        getReferencedColumn: (t) => t.contractId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AttachmentsTableAnnotationComposer(
              $db: $db,
              $table: $db.attachments,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$ContractsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ContractsTable,
    ContractRow,
    $$ContractsTableFilterComposer,
    $$ContractsTableOrderingComposer,
    $$ContractsTableAnnotationComposer,
    $$ContractsTableCreateCompanionBuilder,
    $$ContractsTableUpdateCompanionBuilder,
    (ContractRow, $$ContractsTableReferences),
    ContractRow,
    PrefetchHooks Function(
        {bool paymentDayHistoryRefs,
        bool priceHistoryRefs,
        bool fixedFeesRefs,
        bool roommatesRefs,
        bool splitRulesRefs,
        bool meterEventsRefs,
        bool billingPeriodsRefs,
        bool billsRefs,
        bool attachmentsRefs})> {
  $$ContractsTableTableManager(_$AppDatabase db, $ContractsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ContractsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ContractsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ContractsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String?> address = const Value.absent(),
            Value<int> monthlyRentCents = const Value.absent(),
            Value<DateTime> startDate = const Value.absent(),
            Value<DateTime> endDate = const Value.absent(),
            Value<int> paymentDay = const Value.absent(),
            Value<PeriodMode> periodMode = const Value.absent(),
            Value<RentMode> rentMode = const Value.absent(),
            Value<int> depositCents = const Value.absent(),
            Value<DateTime?> depositPaidDate = const Value.absent(),
            Value<DepositStatus> depositStatus = const Value.absent(),
            Value<int?> depositReturnedCents = const Value.absent(),
            Value<String?> depositNote = const Value.absent(),
            Value<ContractDbStatus> status = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              ContractsCompanion(
            id: id,
            title: title,
            address: address,
            monthlyRentCents: monthlyRentCents,
            startDate: startDate,
            endDate: endDate,
            paymentDay: paymentDay,
            periodMode: periodMode,
            rentMode: rentMode,
            depositCents: depositCents,
            depositPaidDate: depositPaidDate,
            depositStatus: depositStatus,
            depositReturnedCents: depositReturnedCents,
            depositNote: depositNote,
            status: status,
            note: note,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String title,
            Value<String?> address = const Value.absent(),
            required int monthlyRentCents,
            required DateTime startDate,
            required DateTime endDate,
            Value<int> paymentDay = const Value.absent(),
            Value<PeriodMode> periodMode = const Value.absent(),
            Value<RentMode> rentMode = const Value.absent(),
            Value<int> depositCents = const Value.absent(),
            Value<DateTime?> depositPaidDate = const Value.absent(),
            Value<DepositStatus> depositStatus = const Value.absent(),
            Value<int?> depositReturnedCents = const Value.absent(),
            Value<String?> depositNote = const Value.absent(),
            required ContractDbStatus status,
            Value<String?> note = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              ContractsCompanion.insert(
            id: id,
            title: title,
            address: address,
            monthlyRentCents: monthlyRentCents,
            startDate: startDate,
            endDate: endDate,
            paymentDay: paymentDay,
            periodMode: periodMode,
            rentMode: rentMode,
            depositCents: depositCents,
            depositPaidDate: depositPaidDate,
            depositStatus: depositStatus,
            depositReturnedCents: depositReturnedCents,
            depositNote: depositNote,
            status: status,
            note: note,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$ContractsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {paymentDayHistoryRefs = false,
              priceHistoryRefs = false,
              fixedFeesRefs = false,
              roommatesRefs = false,
              splitRulesRefs = false,
              meterEventsRefs = false,
              billingPeriodsRefs = false,
              billsRefs = false,
              attachmentsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (paymentDayHistoryRefs) db.paymentDayHistory,
                if (priceHistoryRefs) db.priceHistory,
                if (fixedFeesRefs) db.fixedFees,
                if (roommatesRefs) db.roommates,
                if (splitRulesRefs) db.splitRules,
                if (meterEventsRefs) db.meterEvents,
                if (billingPeriodsRefs) db.billingPeriods,
                if (billsRefs) db.bills,
                if (attachmentsRefs) db.attachments
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (paymentDayHistoryRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable: $$ContractsTableReferences
                            ._paymentDayHistoryRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ContractsTableReferences(db, table, p0)
                                .paymentDayHistoryRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.contractId == item.id),
                        typedResults: items),
                  if (priceHistoryRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable: $$ContractsTableReferences
                            ._priceHistoryRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ContractsTableReferences(db, table, p0)
                                .priceHistoryRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.contractId == item.id),
                        typedResults: items),
                  if (fixedFeesRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable:
                            $$ContractsTableReferences._fixedFeesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ContractsTableReferences(db, table, p0)
                                .fixedFeesRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.contractId == item.id),
                        typedResults: items),
                  if (roommatesRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable:
                            $$ContractsTableReferences._roommatesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ContractsTableReferences(db, table, p0)
                                .roommatesRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.contractId == item.id),
                        typedResults: items),
                  if (splitRulesRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable:
                            $$ContractsTableReferences._splitRulesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ContractsTableReferences(db, table, p0)
                                .splitRulesRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.contractId == item.id),
                        typedResults: items),
                  if (meterEventsRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable: $$ContractsTableReferences
                            ._meterEventsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ContractsTableReferences(db, table, p0)
                                .meterEventsRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.contractId == item.id),
                        typedResults: items),
                  if (billingPeriodsRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable: $$ContractsTableReferences
                            ._billingPeriodsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ContractsTableReferences(db, table, p0)
                                .billingPeriodsRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.contractId == item.id),
                        typedResults: items),
                  if (billsRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable:
                            $$ContractsTableReferences._billsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ContractsTableReferences(db, table, p0).billsRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.contractId == item.id),
                        typedResults: items),
                  if (attachmentsRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable: $$ContractsTableReferences
                            ._attachmentsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ContractsTableReferences(db, table, p0)
                                .attachmentsRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.contractId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$ContractsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ContractsTable,
    ContractRow,
    $$ContractsTableFilterComposer,
    $$ContractsTableOrderingComposer,
    $$ContractsTableAnnotationComposer,
    $$ContractsTableCreateCompanionBuilder,
    $$ContractsTableUpdateCompanionBuilder,
    (ContractRow, $$ContractsTableReferences),
    ContractRow,
    PrefetchHooks Function(
        {bool paymentDayHistoryRefs,
        bool priceHistoryRefs,
        bool fixedFeesRefs,
        bool roommatesRefs,
        bool splitRulesRefs,
        bool meterEventsRefs,
        bool billingPeriodsRefs,
        bool billsRefs,
        bool attachmentsRefs})>;
typedef $$PaymentDayHistoryTableCreateCompanionBuilder
    = PaymentDayHistoryCompanion Function({
  Value<int> id,
  required int contractId,
  required int paymentDay,
  required DateTime effectiveFrom,
  Value<DateTime> createdAt,
});
typedef $$PaymentDayHistoryTableUpdateCompanionBuilder
    = PaymentDayHistoryCompanion Function({
  Value<int> id,
  Value<int> contractId,
  Value<int> paymentDay,
  Value<DateTime> effectiveFrom,
  Value<DateTime> createdAt,
});

final class $$PaymentDayHistoryTableReferences extends BaseReferences<
    _$AppDatabase, $PaymentDayHistoryTable, PaymentDayHistoryData> {
  $$PaymentDayHistoryTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $ContractsTable _contractIdTable(_$AppDatabase db) =>
      db.contracts.createAlias($_aliasNameGenerator(
          db.paymentDayHistory.contractId, db.contracts.id));

  $$ContractsTableProcessedTableManager get contractId {
    final manager = $$ContractsTableTableManager($_db, $_db.contracts)
        .filter((f) => f.id($_item.contractId));
    final item = $_typedResult.readTableOrNull(_contractIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PaymentDayHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $PaymentDayHistoryTable> {
  $$PaymentDayHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get paymentDay => $composableBuilder(
      column: $table.paymentDay, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get effectiveFrom => $composableBuilder(
      column: $table.effectiveFrom, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$ContractsTableFilterComposer get contractId {
    final $$ContractsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableFilterComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PaymentDayHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $PaymentDayHistoryTable> {
  $$PaymentDayHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get paymentDay => $composableBuilder(
      column: $table.paymentDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get effectiveFrom => $composableBuilder(
      column: $table.effectiveFrom,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$ContractsTableOrderingComposer get contractId {
    final $$ContractsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableOrderingComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PaymentDayHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $PaymentDayHistoryTable> {
  $$PaymentDayHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get paymentDay => $composableBuilder(
      column: $table.paymentDay, builder: (column) => column);

  GeneratedColumn<DateTime> get effectiveFrom => $composableBuilder(
      column: $table.effectiveFrom, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ContractsTableAnnotationComposer get contractId {
    final $$ContractsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableAnnotationComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PaymentDayHistoryTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PaymentDayHistoryTable,
    PaymentDayHistoryData,
    $$PaymentDayHistoryTableFilterComposer,
    $$PaymentDayHistoryTableOrderingComposer,
    $$PaymentDayHistoryTableAnnotationComposer,
    $$PaymentDayHistoryTableCreateCompanionBuilder,
    $$PaymentDayHistoryTableUpdateCompanionBuilder,
    (PaymentDayHistoryData, $$PaymentDayHistoryTableReferences),
    PaymentDayHistoryData,
    PrefetchHooks Function({bool contractId})> {
  $$PaymentDayHistoryTableTableManager(
      _$AppDatabase db, $PaymentDayHistoryTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PaymentDayHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PaymentDayHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaymentDayHistoryTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> contractId = const Value.absent(),
            Value<int> paymentDay = const Value.absent(),
            Value<DateTime> effectiveFrom = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              PaymentDayHistoryCompanion(
            id: id,
            contractId: contractId,
            paymentDay: paymentDay,
            effectiveFrom: effectiveFrom,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int contractId,
            required int paymentDay,
            required DateTime effectiveFrom,
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              PaymentDayHistoryCompanion.insert(
            id: id,
            contractId: contractId,
            paymentDay: paymentDay,
            effectiveFrom: effectiveFrom,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$PaymentDayHistoryTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({contractId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (contractId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.contractId,
                    referencedTable:
                        $$PaymentDayHistoryTableReferences._contractIdTable(db),
                    referencedColumn: $$PaymentDayHistoryTableReferences
                        ._contractIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$PaymentDayHistoryTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PaymentDayHistoryTable,
    PaymentDayHistoryData,
    $$PaymentDayHistoryTableFilterComposer,
    $$PaymentDayHistoryTableOrderingComposer,
    $$PaymentDayHistoryTableAnnotationComposer,
    $$PaymentDayHistoryTableCreateCompanionBuilder,
    $$PaymentDayHistoryTableUpdateCompanionBuilder,
    (PaymentDayHistoryData, $$PaymentDayHistoryTableReferences),
    PaymentDayHistoryData,
    PrefetchHooks Function({bool contractId})>;
typedef $$PriceHistoryTableCreateCompanionBuilder = PriceHistoryCompanion
    Function({
  Value<int> id,
  required int contractId,
  required int monthlyRentCents,
  required double waterUnitPrice,
  required double elecUnitPrice,
  required DateTime effectiveFrom,
  Value<DateTime> createdAt,
});
typedef $$PriceHistoryTableUpdateCompanionBuilder = PriceHistoryCompanion
    Function({
  Value<int> id,
  Value<int> contractId,
  Value<int> monthlyRentCents,
  Value<double> waterUnitPrice,
  Value<double> elecUnitPrice,
  Value<DateTime> effectiveFrom,
  Value<DateTime> createdAt,
});

final class $$PriceHistoryTableReferences extends BaseReferences<_$AppDatabase,
    $PriceHistoryTable, PriceHistoryData> {
  $$PriceHistoryTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ContractsTable _contractIdTable(_$AppDatabase db) =>
      db.contracts.createAlias(
          $_aliasNameGenerator(db.priceHistory.contractId, db.contracts.id));

  $$ContractsTableProcessedTableManager get contractId {
    final manager = $$ContractsTableTableManager($_db, $_db.contracts)
        .filter((f) => f.id($_item.contractId));
    final item = $_typedResult.readTableOrNull(_contractIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PriceHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $PriceHistoryTable> {
  $$PriceHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get monthlyRentCents => $composableBuilder(
      column: $table.monthlyRentCents,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get waterUnitPrice => $composableBuilder(
      column: $table.waterUnitPrice,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get elecUnitPrice => $composableBuilder(
      column: $table.elecUnitPrice, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get effectiveFrom => $composableBuilder(
      column: $table.effectiveFrom, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$ContractsTableFilterComposer get contractId {
    final $$ContractsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableFilterComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PriceHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $PriceHistoryTable> {
  $$PriceHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get monthlyRentCents => $composableBuilder(
      column: $table.monthlyRentCents,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get waterUnitPrice => $composableBuilder(
      column: $table.waterUnitPrice,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get elecUnitPrice => $composableBuilder(
      column: $table.elecUnitPrice,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get effectiveFrom => $composableBuilder(
      column: $table.effectiveFrom,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$ContractsTableOrderingComposer get contractId {
    final $$ContractsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableOrderingComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PriceHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $PriceHistoryTable> {
  $$PriceHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get monthlyRentCents => $composableBuilder(
      column: $table.monthlyRentCents, builder: (column) => column);

  GeneratedColumn<double> get waterUnitPrice => $composableBuilder(
      column: $table.waterUnitPrice, builder: (column) => column);

  GeneratedColumn<double> get elecUnitPrice => $composableBuilder(
      column: $table.elecUnitPrice, builder: (column) => column);

  GeneratedColumn<DateTime> get effectiveFrom => $composableBuilder(
      column: $table.effectiveFrom, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ContractsTableAnnotationComposer get contractId {
    final $$ContractsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableAnnotationComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PriceHistoryTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PriceHistoryTable,
    PriceHistoryData,
    $$PriceHistoryTableFilterComposer,
    $$PriceHistoryTableOrderingComposer,
    $$PriceHistoryTableAnnotationComposer,
    $$PriceHistoryTableCreateCompanionBuilder,
    $$PriceHistoryTableUpdateCompanionBuilder,
    (PriceHistoryData, $$PriceHistoryTableReferences),
    PriceHistoryData,
    PrefetchHooks Function({bool contractId})> {
  $$PriceHistoryTableTableManager(_$AppDatabase db, $PriceHistoryTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PriceHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PriceHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PriceHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> contractId = const Value.absent(),
            Value<int> monthlyRentCents = const Value.absent(),
            Value<double> waterUnitPrice = const Value.absent(),
            Value<double> elecUnitPrice = const Value.absent(),
            Value<DateTime> effectiveFrom = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              PriceHistoryCompanion(
            id: id,
            contractId: contractId,
            monthlyRentCents: monthlyRentCents,
            waterUnitPrice: waterUnitPrice,
            elecUnitPrice: elecUnitPrice,
            effectiveFrom: effectiveFrom,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int contractId,
            required int monthlyRentCents,
            required double waterUnitPrice,
            required double elecUnitPrice,
            required DateTime effectiveFrom,
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              PriceHistoryCompanion.insert(
            id: id,
            contractId: contractId,
            monthlyRentCents: monthlyRentCents,
            waterUnitPrice: waterUnitPrice,
            elecUnitPrice: elecUnitPrice,
            effectiveFrom: effectiveFrom,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$PriceHistoryTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({contractId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (contractId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.contractId,
                    referencedTable:
                        $$PriceHistoryTableReferences._contractIdTable(db),
                    referencedColumn:
                        $$PriceHistoryTableReferences._contractIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$PriceHistoryTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PriceHistoryTable,
    PriceHistoryData,
    $$PriceHistoryTableFilterComposer,
    $$PriceHistoryTableOrderingComposer,
    $$PriceHistoryTableAnnotationComposer,
    $$PriceHistoryTableCreateCompanionBuilder,
    $$PriceHistoryTableUpdateCompanionBuilder,
    (PriceHistoryData, $$PriceHistoryTableReferences),
    PriceHistoryData,
    PrefetchHooks Function({bool contractId})>;
typedef $$FixedFeesTableCreateCompanionBuilder = FixedFeesCompanion Function({
  Value<int> id,
  required int contractId,
  required String name,
  required int amountCents,
  Value<bool> active,
  required DateTime effectiveFrom,
  Value<DateTime> createdAt,
});
typedef $$FixedFeesTableUpdateCompanionBuilder = FixedFeesCompanion Function({
  Value<int> id,
  Value<int> contractId,
  Value<String> name,
  Value<int> amountCents,
  Value<bool> active,
  Value<DateTime> effectiveFrom,
  Value<DateTime> createdAt,
});

final class $$FixedFeesTableReferences
    extends BaseReferences<_$AppDatabase, $FixedFeesTable, FixedFee> {
  $$FixedFeesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ContractsTable _contractIdTable(_$AppDatabase db) =>
      db.contracts.createAlias(
          $_aliasNameGenerator(db.fixedFees.contractId, db.contracts.id));

  $$ContractsTableProcessedTableManager get contractId {
    final manager = $$ContractsTableTableManager($_db, $_db.contracts)
        .filter((f) => f.id($_item.contractId));
    final item = $_typedResult.readTableOrNull(_contractIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$FixedFeesTableFilterComposer
    extends Composer<_$AppDatabase, $FixedFeesTable> {
  $$FixedFeesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountCents => $composableBuilder(
      column: $table.amountCents, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active => $composableBuilder(
      column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get effectiveFrom => $composableBuilder(
      column: $table.effectiveFrom, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$ContractsTableFilterComposer get contractId {
    final $$ContractsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableFilterComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FixedFeesTableOrderingComposer
    extends Composer<_$AppDatabase, $FixedFeesTable> {
  $$FixedFeesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountCents => $composableBuilder(
      column: $table.amountCents, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active => $composableBuilder(
      column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get effectiveFrom => $composableBuilder(
      column: $table.effectiveFrom,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$ContractsTableOrderingComposer get contractId {
    final $$ContractsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableOrderingComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FixedFeesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FixedFeesTable> {
  $$FixedFeesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get amountCents => $composableBuilder(
      column: $table.amountCents, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<DateTime> get effectiveFrom => $composableBuilder(
      column: $table.effectiveFrom, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ContractsTableAnnotationComposer get contractId {
    final $$ContractsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableAnnotationComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FixedFeesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $FixedFeesTable,
    FixedFee,
    $$FixedFeesTableFilterComposer,
    $$FixedFeesTableOrderingComposer,
    $$FixedFeesTableAnnotationComposer,
    $$FixedFeesTableCreateCompanionBuilder,
    $$FixedFeesTableUpdateCompanionBuilder,
    (FixedFee, $$FixedFeesTableReferences),
    FixedFee,
    PrefetchHooks Function({bool contractId})> {
  $$FixedFeesTableTableManager(_$AppDatabase db, $FixedFeesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FixedFeesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FixedFeesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FixedFeesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> contractId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> amountCents = const Value.absent(),
            Value<bool> active = const Value.absent(),
            Value<DateTime> effectiveFrom = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              FixedFeesCompanion(
            id: id,
            contractId: contractId,
            name: name,
            amountCents: amountCents,
            active: active,
            effectiveFrom: effectiveFrom,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int contractId,
            required String name,
            required int amountCents,
            Value<bool> active = const Value.absent(),
            required DateTime effectiveFrom,
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              FixedFeesCompanion.insert(
            id: id,
            contractId: contractId,
            name: name,
            amountCents: amountCents,
            active: active,
            effectiveFrom: effectiveFrom,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$FixedFeesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({contractId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (contractId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.contractId,
                    referencedTable:
                        $$FixedFeesTableReferences._contractIdTable(db),
                    referencedColumn:
                        $$FixedFeesTableReferences._contractIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$FixedFeesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $FixedFeesTable,
    FixedFee,
    $$FixedFeesTableFilterComposer,
    $$FixedFeesTableOrderingComposer,
    $$FixedFeesTableAnnotationComposer,
    $$FixedFeesTableCreateCompanionBuilder,
    $$FixedFeesTableUpdateCompanionBuilder,
    (FixedFee, $$FixedFeesTableReferences),
    FixedFee,
    PrefetchHooks Function({bool contractId})>;
typedef $$RoommatesTableCreateCompanionBuilder = RoommatesCompanion Function({
  Value<int> id,
  required int contractId,
  required String name,
  Value<String?> note,
  Value<DateTime> createdAt,
});
typedef $$RoommatesTableUpdateCompanionBuilder = RoommatesCompanion Function({
  Value<int> id,
  Value<int> contractId,
  Value<String> name,
  Value<String?> note,
  Value<DateTime> createdAt,
});

final class $$RoommatesTableReferences
    extends BaseReferences<_$AppDatabase, $RoommatesTable, Roommate> {
  $$RoommatesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ContractsTable _contractIdTable(_$AppDatabase db) =>
      db.contracts.createAlias(
          $_aliasNameGenerator(db.roommates.contractId, db.contracts.id));

  $$ContractsTableProcessedTableManager get contractId {
    final manager = $$ContractsTableTableManager($_db, $_db.contracts)
        .filter((f) => f.id($_item.contractId));
    final item = $_typedResult.readTableOrNull(_contractIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$SplitRulesTable, List<SplitRule>>
      _splitRulesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
          db.splitRules,
          aliasName:
              $_aliasNameGenerator(db.roommates.id, db.splitRules.roommateId));

  $$SplitRulesTableProcessedTableManager get splitRulesRefs {
    final manager = $$SplitRulesTableTableManager($_db, $_db.splitRules)
        .filter((f) => f.roommateId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_splitRulesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$BillSplitsTable, List<BillSplit>>
      _billSplitsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
          db.billSplits,
          aliasName:
              $_aliasNameGenerator(db.roommates.id, db.billSplits.roommateId));

  $$BillSplitsTableProcessedTableManager get billSplitsRefs {
    final manager = $$BillSplitsTableTableManager($_db, $_db.billSplits)
        .filter((f) => f.roommateId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_billSplitsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$RoommatesTableFilterComposer
    extends Composer<_$AppDatabase, $RoommatesTable> {
  $$RoommatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$ContractsTableFilterComposer get contractId {
    final $$ContractsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableFilterComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> splitRulesRefs(
      Expression<bool> Function($$SplitRulesTableFilterComposer f) f) {
    final $$SplitRulesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.splitRules,
        getReferencedColumn: (t) => t.roommateId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SplitRulesTableFilterComposer(
              $db: $db,
              $table: $db.splitRules,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> billSplitsRefs(
      Expression<bool> Function($$BillSplitsTableFilterComposer f) f) {
    final $$BillSplitsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.billSplits,
        getReferencedColumn: (t) => t.roommateId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillSplitsTableFilterComposer(
              $db: $db,
              $table: $db.billSplits,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$RoommatesTableOrderingComposer
    extends Composer<_$AppDatabase, $RoommatesTable> {
  $$RoommatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$ContractsTableOrderingComposer get contractId {
    final $$ContractsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableOrderingComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$RoommatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RoommatesTable> {
  $$RoommatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ContractsTableAnnotationComposer get contractId {
    final $$ContractsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableAnnotationComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> splitRulesRefs<T extends Object>(
      Expression<T> Function($$SplitRulesTableAnnotationComposer a) f) {
    final $$SplitRulesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.splitRules,
        getReferencedColumn: (t) => t.roommateId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SplitRulesTableAnnotationComposer(
              $db: $db,
              $table: $db.splitRules,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> billSplitsRefs<T extends Object>(
      Expression<T> Function($$BillSplitsTableAnnotationComposer a) f) {
    final $$BillSplitsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.billSplits,
        getReferencedColumn: (t) => t.roommateId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillSplitsTableAnnotationComposer(
              $db: $db,
              $table: $db.billSplits,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$RoommatesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $RoommatesTable,
    Roommate,
    $$RoommatesTableFilterComposer,
    $$RoommatesTableOrderingComposer,
    $$RoommatesTableAnnotationComposer,
    $$RoommatesTableCreateCompanionBuilder,
    $$RoommatesTableUpdateCompanionBuilder,
    (Roommate, $$RoommatesTableReferences),
    Roommate,
    PrefetchHooks Function(
        {bool contractId, bool splitRulesRefs, bool billSplitsRefs})> {
  $$RoommatesTableTableManager(_$AppDatabase db, $RoommatesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RoommatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RoommatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RoommatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> contractId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              RoommatesCompanion(
            id: id,
            contractId: contractId,
            name: name,
            note: note,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int contractId,
            required String name,
            Value<String?> note = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              RoommatesCompanion.insert(
            id: id,
            contractId: contractId,
            name: name,
            note: note,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$RoommatesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {contractId = false,
              splitRulesRefs = false,
              billSplitsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (splitRulesRefs) db.splitRules,
                if (billSplitsRefs) db.billSplits
              ],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (contractId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.contractId,
                    referencedTable:
                        $$RoommatesTableReferences._contractIdTable(db),
                    referencedColumn:
                        $$RoommatesTableReferences._contractIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (splitRulesRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable:
                            $$RoommatesTableReferences._splitRulesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$RoommatesTableReferences(db, table, p0)
                                .splitRulesRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.roommateId == item.id),
                        typedResults: items),
                  if (billSplitsRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable:
                            $$RoommatesTableReferences._billSplitsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$RoommatesTableReferences(db, table, p0)
                                .billSplitsRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.roommateId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$RoommatesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $RoommatesTable,
    Roommate,
    $$RoommatesTableFilterComposer,
    $$RoommatesTableOrderingComposer,
    $$RoommatesTableAnnotationComposer,
    $$RoommatesTableCreateCompanionBuilder,
    $$RoommatesTableUpdateCompanionBuilder,
    (Roommate, $$RoommatesTableReferences),
    Roommate,
    PrefetchHooks Function(
        {bool contractId, bool splitRulesRefs, bool billSplitsRefs})>;
typedef $$SplitRulesTableCreateCompanionBuilder = SplitRulesCompanion Function({
  Value<int> id,
  required int contractId,
  required int roommateId,
  required SplitKind kind,
  required SplitMode mode,
  Value<double?> ratio,
  Value<int?> fixedCents,
  Value<DateTime> createdAt,
});
typedef $$SplitRulesTableUpdateCompanionBuilder = SplitRulesCompanion Function({
  Value<int> id,
  Value<int> contractId,
  Value<int> roommateId,
  Value<SplitKind> kind,
  Value<SplitMode> mode,
  Value<double?> ratio,
  Value<int?> fixedCents,
  Value<DateTime> createdAt,
});

final class $$SplitRulesTableReferences
    extends BaseReferences<_$AppDatabase, $SplitRulesTable, SplitRule> {
  $$SplitRulesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ContractsTable _contractIdTable(_$AppDatabase db) =>
      db.contracts.createAlias(
          $_aliasNameGenerator(db.splitRules.contractId, db.contracts.id));

  $$ContractsTableProcessedTableManager get contractId {
    final manager = $$ContractsTableTableManager($_db, $_db.contracts)
        .filter((f) => f.id($_item.contractId));
    final item = $_typedResult.readTableOrNull(_contractIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $RoommatesTable _roommateIdTable(_$AppDatabase db) =>
      db.roommates.createAlias(
          $_aliasNameGenerator(db.splitRules.roommateId, db.roommates.id));

  $$RoommatesTableProcessedTableManager get roommateId {
    final manager = $$RoommatesTableTableManager($_db, $_db.roommates)
        .filter((f) => f.id($_item.roommateId));
    final item = $_typedResult.readTableOrNull(_roommateIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$SplitRulesTableFilterComposer
    extends Composer<_$AppDatabase, $SplitRulesTable> {
  $$SplitRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SplitKind, SplitKind, String> get kind =>
      $composableBuilder(
          column: $table.kind,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<SplitMode, SplitMode, String> get mode =>
      $composableBuilder(
          column: $table.mode,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get ratio => $composableBuilder(
      column: $table.ratio, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fixedCents => $composableBuilder(
      column: $table.fixedCents, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$ContractsTableFilterComposer get contractId {
    final $$ContractsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableFilterComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$RoommatesTableFilterComposer get roommateId {
    final $$RoommatesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.roommateId,
        referencedTable: $db.roommates,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RoommatesTableFilterComposer(
              $db: $db,
              $table: $db.roommates,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$SplitRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $SplitRulesTable> {
  $$SplitRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mode => $composableBuilder(
      column: $table.mode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get ratio => $composableBuilder(
      column: $table.ratio, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fixedCents => $composableBuilder(
      column: $table.fixedCents, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$ContractsTableOrderingComposer get contractId {
    final $$ContractsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableOrderingComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$RoommatesTableOrderingComposer get roommateId {
    final $$RoommatesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.roommateId,
        referencedTable: $db.roommates,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RoommatesTableOrderingComposer(
              $db: $db,
              $table: $db.roommates,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$SplitRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SplitRulesTable> {
  $$SplitRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SplitKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SplitMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<double> get ratio =>
      $composableBuilder(column: $table.ratio, builder: (column) => column);

  GeneratedColumn<int> get fixedCents => $composableBuilder(
      column: $table.fixedCents, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ContractsTableAnnotationComposer get contractId {
    final $$ContractsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableAnnotationComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$RoommatesTableAnnotationComposer get roommateId {
    final $$RoommatesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.roommateId,
        referencedTable: $db.roommates,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RoommatesTableAnnotationComposer(
              $db: $db,
              $table: $db.roommates,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$SplitRulesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SplitRulesTable,
    SplitRule,
    $$SplitRulesTableFilterComposer,
    $$SplitRulesTableOrderingComposer,
    $$SplitRulesTableAnnotationComposer,
    $$SplitRulesTableCreateCompanionBuilder,
    $$SplitRulesTableUpdateCompanionBuilder,
    (SplitRule, $$SplitRulesTableReferences),
    SplitRule,
    PrefetchHooks Function({bool contractId, bool roommateId})> {
  $$SplitRulesTableTableManager(_$AppDatabase db, $SplitRulesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SplitRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SplitRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SplitRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> contractId = const Value.absent(),
            Value<int> roommateId = const Value.absent(),
            Value<SplitKind> kind = const Value.absent(),
            Value<SplitMode> mode = const Value.absent(),
            Value<double?> ratio = const Value.absent(),
            Value<int?> fixedCents = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              SplitRulesCompanion(
            id: id,
            contractId: contractId,
            roommateId: roommateId,
            kind: kind,
            mode: mode,
            ratio: ratio,
            fixedCents: fixedCents,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int contractId,
            required int roommateId,
            required SplitKind kind,
            required SplitMode mode,
            Value<double?> ratio = const Value.absent(),
            Value<int?> fixedCents = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              SplitRulesCompanion.insert(
            id: id,
            contractId: contractId,
            roommateId: roommateId,
            kind: kind,
            mode: mode,
            ratio: ratio,
            fixedCents: fixedCents,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$SplitRulesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({contractId = false, roommateId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (contractId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.contractId,
                    referencedTable:
                        $$SplitRulesTableReferences._contractIdTable(db),
                    referencedColumn:
                        $$SplitRulesTableReferences._contractIdTable(db).id,
                  ) as T;
                }
                if (roommateId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.roommateId,
                    referencedTable:
                        $$SplitRulesTableReferences._roommateIdTable(db),
                    referencedColumn:
                        $$SplitRulesTableReferences._roommateIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$SplitRulesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SplitRulesTable,
    SplitRule,
    $$SplitRulesTableFilterComposer,
    $$SplitRulesTableOrderingComposer,
    $$SplitRulesTableAnnotationComposer,
    $$SplitRulesTableCreateCompanionBuilder,
    $$SplitRulesTableUpdateCompanionBuilder,
    (SplitRule, $$SplitRulesTableReferences),
    SplitRule,
    PrefetchHooks Function({bool contractId, bool roommateId})>;
typedef $$MeterEventsTableCreateCompanionBuilder = MeterEventsCompanion
    Function({
  Value<int> id,
  required int contractId,
  required MeterKind kind,
  required double reading,
  required double previousReading,
  Value<double?> newMeterBase,
  required DateTime readingDate,
  Value<bool> isEstimate,
  Value<String?> photoPath,
  Value<String?> note,
  Value<DateTime> createdAt,
});
typedef $$MeterEventsTableUpdateCompanionBuilder = MeterEventsCompanion
    Function({
  Value<int> id,
  Value<int> contractId,
  Value<MeterKind> kind,
  Value<double> reading,
  Value<double> previousReading,
  Value<double?> newMeterBase,
  Value<DateTime> readingDate,
  Value<bool> isEstimate,
  Value<String?> photoPath,
  Value<String?> note,
  Value<DateTime> createdAt,
});

final class $$MeterEventsTableReferences
    extends BaseReferences<_$AppDatabase, $MeterEventsTable, MeterEvent> {
  $$MeterEventsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ContractsTable _contractIdTable(_$AppDatabase db) =>
      db.contracts.createAlias(
          $_aliasNameGenerator(db.meterEvents.contractId, db.contracts.id));

  $$ContractsTableProcessedTableManager get contractId {
    final manager = $$ContractsTableTableManager($_db, $_db.contracts)
        .filter((f) => f.id($_item.contractId));
    final item = $_typedResult.readTableOrNull(_contractIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$MeterPhotosTable, List<MeterPhoto>>
      _meterPhotosRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.meterPhotos,
              aliasName: $_aliasNameGenerator(
                  db.meterEvents.id, db.meterPhotos.meterEventId));

  $$MeterPhotosTableProcessedTableManager get meterPhotosRefs {
    final manager = $$MeterPhotosTableTableManager($_db, $_db.meterPhotos)
        .filter((f) => f.meterEventId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_meterPhotosRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$MeterEventsTableFilterComposer
    extends Composer<_$AppDatabase, $MeterEventsTable> {
  $$MeterEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<MeterKind, MeterKind, String> get kind =>
      $composableBuilder(
          column: $table.kind,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get reading => $composableBuilder(
      column: $table.reading, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get previousReading => $composableBuilder(
      column: $table.previousReading,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get newMeterBase => $composableBuilder(
      column: $table.newMeterBase, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get readingDate => $composableBuilder(
      column: $table.readingDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isEstimate => $composableBuilder(
      column: $table.isEstimate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get photoPath => $composableBuilder(
      column: $table.photoPath, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$ContractsTableFilterComposer get contractId {
    final $$ContractsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableFilterComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> meterPhotosRefs(
      Expression<bool> Function($$MeterPhotosTableFilterComposer f) f) {
    final $$MeterPhotosTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.meterPhotos,
        getReferencedColumn: (t) => t.meterEventId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MeterPhotosTableFilterComposer(
              $db: $db,
              $table: $db.meterPhotos,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$MeterEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $MeterEventsTable> {
  $$MeterEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get reading => $composableBuilder(
      column: $table.reading, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get previousReading => $composableBuilder(
      column: $table.previousReading,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get newMeterBase => $composableBuilder(
      column: $table.newMeterBase,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get readingDate => $composableBuilder(
      column: $table.readingDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isEstimate => $composableBuilder(
      column: $table.isEstimate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get photoPath => $composableBuilder(
      column: $table.photoPath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$ContractsTableOrderingComposer get contractId {
    final $$ContractsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableOrderingComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$MeterEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MeterEventsTable> {
  $$MeterEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MeterKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<double> get reading =>
      $composableBuilder(column: $table.reading, builder: (column) => column);

  GeneratedColumn<double> get previousReading => $composableBuilder(
      column: $table.previousReading, builder: (column) => column);

  GeneratedColumn<double> get newMeterBase => $composableBuilder(
      column: $table.newMeterBase, builder: (column) => column);

  GeneratedColumn<DateTime> get readingDate => $composableBuilder(
      column: $table.readingDate, builder: (column) => column);

  GeneratedColumn<bool> get isEstimate => $composableBuilder(
      column: $table.isEstimate, builder: (column) => column);

  GeneratedColumn<String> get photoPath =>
      $composableBuilder(column: $table.photoPath, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ContractsTableAnnotationComposer get contractId {
    final $$ContractsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableAnnotationComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> meterPhotosRefs<T extends Object>(
      Expression<T> Function($$MeterPhotosTableAnnotationComposer a) f) {
    final $$MeterPhotosTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.meterPhotos,
        getReferencedColumn: (t) => t.meterEventId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MeterPhotosTableAnnotationComposer(
              $db: $db,
              $table: $db.meterPhotos,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$MeterEventsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MeterEventsTable,
    MeterEvent,
    $$MeterEventsTableFilterComposer,
    $$MeterEventsTableOrderingComposer,
    $$MeterEventsTableAnnotationComposer,
    $$MeterEventsTableCreateCompanionBuilder,
    $$MeterEventsTableUpdateCompanionBuilder,
    (MeterEvent, $$MeterEventsTableReferences),
    MeterEvent,
    PrefetchHooks Function({bool contractId, bool meterPhotosRefs})> {
  $$MeterEventsTableTableManager(_$AppDatabase db, $MeterEventsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MeterEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MeterEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MeterEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> contractId = const Value.absent(),
            Value<MeterKind> kind = const Value.absent(),
            Value<double> reading = const Value.absent(),
            Value<double> previousReading = const Value.absent(),
            Value<double?> newMeterBase = const Value.absent(),
            Value<DateTime> readingDate = const Value.absent(),
            Value<bool> isEstimate = const Value.absent(),
            Value<String?> photoPath = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              MeterEventsCompanion(
            id: id,
            contractId: contractId,
            kind: kind,
            reading: reading,
            previousReading: previousReading,
            newMeterBase: newMeterBase,
            readingDate: readingDate,
            isEstimate: isEstimate,
            photoPath: photoPath,
            note: note,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int contractId,
            required MeterKind kind,
            required double reading,
            required double previousReading,
            Value<double?> newMeterBase = const Value.absent(),
            required DateTime readingDate,
            Value<bool> isEstimate = const Value.absent(),
            Value<String?> photoPath = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              MeterEventsCompanion.insert(
            id: id,
            contractId: contractId,
            kind: kind,
            reading: reading,
            previousReading: previousReading,
            newMeterBase: newMeterBase,
            readingDate: readingDate,
            isEstimate: isEstimate,
            photoPath: photoPath,
            note: note,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$MeterEventsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {contractId = false, meterPhotosRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (meterPhotosRefs) db.meterPhotos],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (contractId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.contractId,
                    referencedTable:
                        $$MeterEventsTableReferences._contractIdTable(db),
                    referencedColumn:
                        $$MeterEventsTableReferences._contractIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (meterPhotosRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable: $$MeterEventsTableReferences
                            ._meterPhotosRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$MeterEventsTableReferences(db, table, p0)
                                .meterPhotosRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.meterEventId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$MeterEventsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $MeterEventsTable,
    MeterEvent,
    $$MeterEventsTableFilterComposer,
    $$MeterEventsTableOrderingComposer,
    $$MeterEventsTableAnnotationComposer,
    $$MeterEventsTableCreateCompanionBuilder,
    $$MeterEventsTableUpdateCompanionBuilder,
    (MeterEvent, $$MeterEventsTableReferences),
    MeterEvent,
    PrefetchHooks Function({bool contractId, bool meterPhotosRefs})>;
typedef $$MeterPhotosTableCreateCompanionBuilder = MeterPhotosCompanion
    Function({
  Value<int> id,
  required int meterEventId,
  required String filePath,
  required DateTime takenAt,
  Value<String?> watermarkJson,
  Value<DateTime> createdAt,
});
typedef $$MeterPhotosTableUpdateCompanionBuilder = MeterPhotosCompanion
    Function({
  Value<int> id,
  Value<int> meterEventId,
  Value<String> filePath,
  Value<DateTime> takenAt,
  Value<String?> watermarkJson,
  Value<DateTime> createdAt,
});

final class $$MeterPhotosTableReferences
    extends BaseReferences<_$AppDatabase, $MeterPhotosTable, MeterPhoto> {
  $$MeterPhotosTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MeterEventsTable _meterEventIdTable(_$AppDatabase db) =>
      db.meterEvents.createAlias(
          $_aliasNameGenerator(db.meterPhotos.meterEventId, db.meterEvents.id));

  $$MeterEventsTableProcessedTableManager get meterEventId {
    final manager = $$MeterEventsTableTableManager($_db, $_db.meterEvents)
        .filter((f) => f.id($_item.meterEventId));
    final item = $_typedResult.readTableOrNull(_meterEventIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$MeterPhotosTableFilterComposer
    extends Composer<_$AppDatabase, $MeterPhotosTable> {
  $$MeterPhotosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get filePath => $composableBuilder(
      column: $table.filePath, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get takenAt => $composableBuilder(
      column: $table.takenAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get watermarkJson => $composableBuilder(
      column: $table.watermarkJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$MeterEventsTableFilterComposer get meterEventId {
    final $$MeterEventsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.meterEventId,
        referencedTable: $db.meterEvents,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MeterEventsTableFilterComposer(
              $db: $db,
              $table: $db.meterEvents,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$MeterPhotosTableOrderingComposer
    extends Composer<_$AppDatabase, $MeterPhotosTable> {
  $$MeterPhotosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get filePath => $composableBuilder(
      column: $table.filePath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get takenAt => $composableBuilder(
      column: $table.takenAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get watermarkJson => $composableBuilder(
      column: $table.watermarkJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$MeterEventsTableOrderingComposer get meterEventId {
    final $$MeterEventsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.meterEventId,
        referencedTable: $db.meterEvents,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MeterEventsTableOrderingComposer(
              $db: $db,
              $table: $db.meterEvents,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$MeterPhotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $MeterPhotosTable> {
  $$MeterPhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<DateTime> get takenAt =>
      $composableBuilder(column: $table.takenAt, builder: (column) => column);

  GeneratedColumn<String> get watermarkJson => $composableBuilder(
      column: $table.watermarkJson, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$MeterEventsTableAnnotationComposer get meterEventId {
    final $$MeterEventsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.meterEventId,
        referencedTable: $db.meterEvents,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MeterEventsTableAnnotationComposer(
              $db: $db,
              $table: $db.meterEvents,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$MeterPhotosTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MeterPhotosTable,
    MeterPhoto,
    $$MeterPhotosTableFilterComposer,
    $$MeterPhotosTableOrderingComposer,
    $$MeterPhotosTableAnnotationComposer,
    $$MeterPhotosTableCreateCompanionBuilder,
    $$MeterPhotosTableUpdateCompanionBuilder,
    (MeterPhoto, $$MeterPhotosTableReferences),
    MeterPhoto,
    PrefetchHooks Function({bool meterEventId})> {
  $$MeterPhotosTableTableManager(_$AppDatabase db, $MeterPhotosTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MeterPhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MeterPhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MeterPhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> meterEventId = const Value.absent(),
            Value<String> filePath = const Value.absent(),
            Value<DateTime> takenAt = const Value.absent(),
            Value<String?> watermarkJson = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              MeterPhotosCompanion(
            id: id,
            meterEventId: meterEventId,
            filePath: filePath,
            takenAt: takenAt,
            watermarkJson: watermarkJson,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int meterEventId,
            required String filePath,
            required DateTime takenAt,
            Value<String?> watermarkJson = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              MeterPhotosCompanion.insert(
            id: id,
            meterEventId: meterEventId,
            filePath: filePath,
            takenAt: takenAt,
            watermarkJson: watermarkJson,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$MeterPhotosTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({meterEventId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (meterEventId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.meterEventId,
                    referencedTable:
                        $$MeterPhotosTableReferences._meterEventIdTable(db),
                    referencedColumn:
                        $$MeterPhotosTableReferences._meterEventIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$MeterPhotosTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $MeterPhotosTable,
    MeterPhoto,
    $$MeterPhotosTableFilterComposer,
    $$MeterPhotosTableOrderingComposer,
    $$MeterPhotosTableAnnotationComposer,
    $$MeterPhotosTableCreateCompanionBuilder,
    $$MeterPhotosTableUpdateCompanionBuilder,
    (MeterPhoto, $$MeterPhotosTableReferences),
    MeterPhoto,
    PrefetchHooks Function({bool meterEventId})>;
typedef $$BillingPeriodsTableCreateCompanionBuilder = BillingPeriodsCompanion
    Function({
  Value<int> id,
  required int contractId,
  required DateTime periodStart,
  required DateTime periodEnd,
  required DateTime dueDate,
  Value<bool> generated,
  Value<bool> isPartial,
  Value<DateTime> createdAt,
});
typedef $$BillingPeriodsTableUpdateCompanionBuilder = BillingPeriodsCompanion
    Function({
  Value<int> id,
  Value<int> contractId,
  Value<DateTime> periodStart,
  Value<DateTime> periodEnd,
  Value<DateTime> dueDate,
  Value<bool> generated,
  Value<bool> isPartial,
  Value<DateTime> createdAt,
});

final class $$BillingPeriodsTableReferences
    extends BaseReferences<_$AppDatabase, $BillingPeriodsTable, BillingPeriod> {
  $$BillingPeriodsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $ContractsTable _contractIdTable(_$AppDatabase db) =>
      db.contracts.createAlias(
          $_aliasNameGenerator(db.billingPeriods.contractId, db.contracts.id));

  $$ContractsTableProcessedTableManager get contractId {
    final manager = $$ContractsTableTableManager($_db, $_db.contracts)
        .filter((f) => f.id($_item.contractId));
    final item = $_typedResult.readTableOrNull(_contractIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$BillsTable, List<Bill>> _billsRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.bills,
          aliasName:
              $_aliasNameGenerator(db.billingPeriods.id, db.bills.periodId));

  $$BillsTableProcessedTableManager get billsRefs {
    final manager = $$BillsTableTableManager($_db, $_db.bills)
        .filter((f) => f.periodId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_billsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$BillingPeriodsTableFilterComposer
    extends Composer<_$AppDatabase, $BillingPeriodsTable> {
  $$BillingPeriodsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get periodStart => $composableBuilder(
      column: $table.periodStart, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get periodEnd => $composableBuilder(
      column: $table.periodEnd, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
      column: $table.dueDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get generated => $composableBuilder(
      column: $table.generated, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isPartial => $composableBuilder(
      column: $table.isPartial, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$ContractsTableFilterComposer get contractId {
    final $$ContractsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableFilterComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> billsRefs(
      Expression<bool> Function($$BillsTableFilterComposer f) f) {
    final $$BillsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bills,
        getReferencedColumn: (t) => t.periodId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillsTableFilterComposer(
              $db: $db,
              $table: $db.bills,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$BillingPeriodsTableOrderingComposer
    extends Composer<_$AppDatabase, $BillingPeriodsTable> {
  $$BillingPeriodsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get periodStart => $composableBuilder(
      column: $table.periodStart, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get periodEnd => $composableBuilder(
      column: $table.periodEnd, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
      column: $table.dueDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get generated => $composableBuilder(
      column: $table.generated, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isPartial => $composableBuilder(
      column: $table.isPartial, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$ContractsTableOrderingComposer get contractId {
    final $$ContractsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableOrderingComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BillingPeriodsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BillingPeriodsTable> {
  $$BillingPeriodsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get periodStart => $composableBuilder(
      column: $table.periodStart, builder: (column) => column);

  GeneratedColumn<DateTime> get periodEnd =>
      $composableBuilder(column: $table.periodEnd, builder: (column) => column);

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<bool> get generated =>
      $composableBuilder(column: $table.generated, builder: (column) => column);

  GeneratedColumn<bool> get isPartial =>
      $composableBuilder(column: $table.isPartial, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ContractsTableAnnotationComposer get contractId {
    final $$ContractsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableAnnotationComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> billsRefs<T extends Object>(
      Expression<T> Function($$BillsTableAnnotationComposer a) f) {
    final $$BillsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bills,
        getReferencedColumn: (t) => t.periodId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillsTableAnnotationComposer(
              $db: $db,
              $table: $db.bills,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$BillingPeriodsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BillingPeriodsTable,
    BillingPeriod,
    $$BillingPeriodsTableFilterComposer,
    $$BillingPeriodsTableOrderingComposer,
    $$BillingPeriodsTableAnnotationComposer,
    $$BillingPeriodsTableCreateCompanionBuilder,
    $$BillingPeriodsTableUpdateCompanionBuilder,
    (BillingPeriod, $$BillingPeriodsTableReferences),
    BillingPeriod,
    PrefetchHooks Function({bool contractId, bool billsRefs})> {
  $$BillingPeriodsTableTableManager(
      _$AppDatabase db, $BillingPeriodsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BillingPeriodsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BillingPeriodsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BillingPeriodsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> contractId = const Value.absent(),
            Value<DateTime> periodStart = const Value.absent(),
            Value<DateTime> periodEnd = const Value.absent(),
            Value<DateTime> dueDate = const Value.absent(),
            Value<bool> generated = const Value.absent(),
            Value<bool> isPartial = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              BillingPeriodsCompanion(
            id: id,
            contractId: contractId,
            periodStart: periodStart,
            periodEnd: periodEnd,
            dueDate: dueDate,
            generated: generated,
            isPartial: isPartial,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int contractId,
            required DateTime periodStart,
            required DateTime periodEnd,
            required DateTime dueDate,
            Value<bool> generated = const Value.absent(),
            Value<bool> isPartial = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              BillingPeriodsCompanion.insert(
            id: id,
            contractId: contractId,
            periodStart: periodStart,
            periodEnd: periodEnd,
            dueDate: dueDate,
            generated: generated,
            isPartial: isPartial,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$BillingPeriodsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({contractId = false, billsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (billsRefs) db.bills],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (contractId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.contractId,
                    referencedTable:
                        $$BillingPeriodsTableReferences._contractIdTable(db),
                    referencedColumn:
                        $$BillingPeriodsTableReferences._contractIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (billsRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable:
                            $$BillingPeriodsTableReferences._billsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$BillingPeriodsTableReferences(db, table, p0)
                                .billsRefs,
                        referencedItemsForCurrentItem: (item,
                                referencedItems) =>
                            referencedItems.where((e) => e.periodId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$BillingPeriodsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BillingPeriodsTable,
    BillingPeriod,
    $$BillingPeriodsTableFilterComposer,
    $$BillingPeriodsTableOrderingComposer,
    $$BillingPeriodsTableAnnotationComposer,
    $$BillingPeriodsTableCreateCompanionBuilder,
    $$BillingPeriodsTableUpdateCompanionBuilder,
    (BillingPeriod, $$BillingPeriodsTableReferences),
    BillingPeriod,
    PrefetchHooks Function({bool contractId, bool billsRefs})>;
typedef $$BillsTableCreateCompanionBuilder = BillsCompanion Function({
  Value<int> id,
  required int contractId,
  required int periodId,
  required int rentCents,
  Value<int> waterCents,
  Value<int> elecCents,
  Value<int> fixedCents,
  Value<int> adjustCents,
  required int totalCents,
  Value<int?> paidAmountCents,
  required BillDbStatus status,
  Value<String?> payMethod,
  Value<String?> proofPath,
  Value<String?> note,
  Value<DateTime> createdAt,
  Value<DateTime?> paidAt,
});
typedef $$BillsTableUpdateCompanionBuilder = BillsCompanion Function({
  Value<int> id,
  Value<int> contractId,
  Value<int> periodId,
  Value<int> rentCents,
  Value<int> waterCents,
  Value<int> elecCents,
  Value<int> fixedCents,
  Value<int> adjustCents,
  Value<int> totalCents,
  Value<int?> paidAmountCents,
  Value<BillDbStatus> status,
  Value<String?> payMethod,
  Value<String?> proofPath,
  Value<String?> note,
  Value<DateTime> createdAt,
  Value<DateTime?> paidAt,
});

final class $$BillsTableReferences
    extends BaseReferences<_$AppDatabase, $BillsTable, Bill> {
  $$BillsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ContractsTable _contractIdTable(_$AppDatabase db) => db.contracts
      .createAlias($_aliasNameGenerator(db.bills.contractId, db.contracts.id));

  $$ContractsTableProcessedTableManager get contractId {
    final manager = $$ContractsTableTableManager($_db, $_db.contracts)
        .filter((f) => f.id($_item.contractId));
    final item = $_typedResult.readTableOrNull(_contractIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $BillingPeriodsTable _periodIdTable(_$AppDatabase db) =>
      db.billingPeriods.createAlias(
          $_aliasNameGenerator(db.bills.periodId, db.billingPeriods.id));

  $$BillingPeriodsTableProcessedTableManager get periodId {
    final manager = $$BillingPeriodsTableTableManager($_db, $_db.billingPeriods)
        .filter((f) => f.id($_item.periodId));
    final item = $_typedResult.readTableOrNull(_periodIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$BillSplitsTable, List<BillSplit>>
      _billSplitsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
          db.billSplits,
          aliasName: $_aliasNameGenerator(db.bills.id, db.billSplits.billId));

  $$BillSplitsTableProcessedTableManager get billSplitsRefs {
    final manager = $$BillSplitsTableTableManager($_db, $_db.billSplits)
        .filter((f) => f.billId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_billSplitsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$BillsTableFilterComposer extends Composer<_$AppDatabase, $BillsTable> {
  $$BillsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rentCents => $composableBuilder(
      column: $table.rentCents, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get waterCents => $composableBuilder(
      column: $table.waterCents, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get elecCents => $composableBuilder(
      column: $table.elecCents, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fixedCents => $composableBuilder(
      column: $table.fixedCents, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get adjustCents => $composableBuilder(
      column: $table.adjustCents, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalCents => $composableBuilder(
      column: $table.totalCents, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get paidAmountCents => $composableBuilder(
      column: $table.paidAmountCents,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<BillDbStatus, BillDbStatus, String>
      get status => $composableBuilder(
          column: $table.status,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get payMethod => $composableBuilder(
      column: $table.payMethod, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get proofPath => $composableBuilder(
      column: $table.proofPath, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get paidAt => $composableBuilder(
      column: $table.paidAt, builder: (column) => ColumnFilters(column));

  $$ContractsTableFilterComposer get contractId {
    final $$ContractsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableFilterComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$BillingPeriodsTableFilterComposer get periodId {
    final $$BillingPeriodsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.periodId,
        referencedTable: $db.billingPeriods,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillingPeriodsTableFilterComposer(
              $db: $db,
              $table: $db.billingPeriods,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> billSplitsRefs(
      Expression<bool> Function($$BillSplitsTableFilterComposer f) f) {
    final $$BillSplitsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.billSplits,
        getReferencedColumn: (t) => t.billId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillSplitsTableFilterComposer(
              $db: $db,
              $table: $db.billSplits,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$BillsTableOrderingComposer
    extends Composer<_$AppDatabase, $BillsTable> {
  $$BillsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rentCents => $composableBuilder(
      column: $table.rentCents, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get waterCents => $composableBuilder(
      column: $table.waterCents, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get elecCents => $composableBuilder(
      column: $table.elecCents, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fixedCents => $composableBuilder(
      column: $table.fixedCents, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get adjustCents => $composableBuilder(
      column: $table.adjustCents, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalCents => $composableBuilder(
      column: $table.totalCents, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get paidAmountCents => $composableBuilder(
      column: $table.paidAmountCents,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payMethod => $composableBuilder(
      column: $table.payMethod, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get proofPath => $composableBuilder(
      column: $table.proofPath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get paidAt => $composableBuilder(
      column: $table.paidAt, builder: (column) => ColumnOrderings(column));

  $$ContractsTableOrderingComposer get contractId {
    final $$ContractsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableOrderingComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$BillingPeriodsTableOrderingComposer get periodId {
    final $$BillingPeriodsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.periodId,
        referencedTable: $db.billingPeriods,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillingPeriodsTableOrderingComposer(
              $db: $db,
              $table: $db.billingPeriods,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BillsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BillsTable> {
  $$BillsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get rentCents =>
      $composableBuilder(column: $table.rentCents, builder: (column) => column);

  GeneratedColumn<int> get waterCents => $composableBuilder(
      column: $table.waterCents, builder: (column) => column);

  GeneratedColumn<int> get elecCents =>
      $composableBuilder(column: $table.elecCents, builder: (column) => column);

  GeneratedColumn<int> get fixedCents => $composableBuilder(
      column: $table.fixedCents, builder: (column) => column);

  GeneratedColumn<int> get adjustCents => $composableBuilder(
      column: $table.adjustCents, builder: (column) => column);

  GeneratedColumn<int> get totalCents => $composableBuilder(
      column: $table.totalCents, builder: (column) => column);

  GeneratedColumn<int> get paidAmountCents => $composableBuilder(
      column: $table.paidAmountCents, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BillDbStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get payMethod =>
      $composableBuilder(column: $table.payMethod, builder: (column) => column);

  GeneratedColumn<String> get proofPath =>
      $composableBuilder(column: $table.proofPath, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get paidAt =>
      $composableBuilder(column: $table.paidAt, builder: (column) => column);

  $$ContractsTableAnnotationComposer get contractId {
    final $$ContractsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableAnnotationComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$BillingPeriodsTableAnnotationComposer get periodId {
    final $$BillingPeriodsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.periodId,
        referencedTable: $db.billingPeriods,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillingPeriodsTableAnnotationComposer(
              $db: $db,
              $table: $db.billingPeriods,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> billSplitsRefs<T extends Object>(
      Expression<T> Function($$BillSplitsTableAnnotationComposer a) f) {
    final $$BillSplitsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.billSplits,
        getReferencedColumn: (t) => t.billId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillSplitsTableAnnotationComposer(
              $db: $db,
              $table: $db.billSplits,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$BillsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BillsTable,
    Bill,
    $$BillsTableFilterComposer,
    $$BillsTableOrderingComposer,
    $$BillsTableAnnotationComposer,
    $$BillsTableCreateCompanionBuilder,
    $$BillsTableUpdateCompanionBuilder,
    (Bill, $$BillsTableReferences),
    Bill,
    PrefetchHooks Function(
        {bool contractId, bool periodId, bool billSplitsRefs})> {
  $$BillsTableTableManager(_$AppDatabase db, $BillsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BillsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BillsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BillsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> contractId = const Value.absent(),
            Value<int> periodId = const Value.absent(),
            Value<int> rentCents = const Value.absent(),
            Value<int> waterCents = const Value.absent(),
            Value<int> elecCents = const Value.absent(),
            Value<int> fixedCents = const Value.absent(),
            Value<int> adjustCents = const Value.absent(),
            Value<int> totalCents = const Value.absent(),
            Value<int?> paidAmountCents = const Value.absent(),
            Value<BillDbStatus> status = const Value.absent(),
            Value<String?> payMethod = const Value.absent(),
            Value<String?> proofPath = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime?> paidAt = const Value.absent(),
          }) =>
              BillsCompanion(
            id: id,
            contractId: contractId,
            periodId: periodId,
            rentCents: rentCents,
            waterCents: waterCents,
            elecCents: elecCents,
            fixedCents: fixedCents,
            adjustCents: adjustCents,
            totalCents: totalCents,
            paidAmountCents: paidAmountCents,
            status: status,
            payMethod: payMethod,
            proofPath: proofPath,
            note: note,
            createdAt: createdAt,
            paidAt: paidAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int contractId,
            required int periodId,
            required int rentCents,
            Value<int> waterCents = const Value.absent(),
            Value<int> elecCents = const Value.absent(),
            Value<int> fixedCents = const Value.absent(),
            Value<int> adjustCents = const Value.absent(),
            required int totalCents,
            Value<int?> paidAmountCents = const Value.absent(),
            required BillDbStatus status,
            Value<String?> payMethod = const Value.absent(),
            Value<String?> proofPath = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime?> paidAt = const Value.absent(),
          }) =>
              BillsCompanion.insert(
            id: id,
            contractId: contractId,
            periodId: periodId,
            rentCents: rentCents,
            waterCents: waterCents,
            elecCents: elecCents,
            fixedCents: fixedCents,
            adjustCents: adjustCents,
            totalCents: totalCents,
            paidAmountCents: paidAmountCents,
            status: status,
            payMethod: payMethod,
            proofPath: proofPath,
            note: note,
            createdAt: createdAt,
            paidAt: paidAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $$BillsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: (
              {contractId = false, periodId = false, billSplitsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (billSplitsRefs) db.billSplits],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (contractId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.contractId,
                    referencedTable:
                        $$BillsTableReferences._contractIdTable(db),
                    referencedColumn:
                        $$BillsTableReferences._contractIdTable(db).id,
                  ) as T;
                }
                if (periodId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.periodId,
                    referencedTable: $$BillsTableReferences._periodIdTable(db),
                    referencedColumn:
                        $$BillsTableReferences._periodIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (billSplitsRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable:
                            $$BillsTableReferences._billSplitsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$BillsTableReferences(db, table, p0)
                                .billSplitsRefs,
                        referencedItemsForCurrentItem: (item,
                                referencedItems) =>
                            referencedItems.where((e) => e.billId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$BillsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BillsTable,
    Bill,
    $$BillsTableFilterComposer,
    $$BillsTableOrderingComposer,
    $$BillsTableAnnotationComposer,
    $$BillsTableCreateCompanionBuilder,
    $$BillsTableUpdateCompanionBuilder,
    (Bill, $$BillsTableReferences),
    Bill,
    PrefetchHooks Function(
        {bool contractId, bool periodId, bool billSplitsRefs})>;
typedef $$BillSplitsTableCreateCompanionBuilder = BillSplitsCompanion Function({
  Value<int> id,
  required int billId,
  required int roommateId,
  required SplitKind kind,
  required int amountCents,
  Value<DateTime> createdAt,
});
typedef $$BillSplitsTableUpdateCompanionBuilder = BillSplitsCompanion Function({
  Value<int> id,
  Value<int> billId,
  Value<int> roommateId,
  Value<SplitKind> kind,
  Value<int> amountCents,
  Value<DateTime> createdAt,
});

final class $$BillSplitsTableReferences
    extends BaseReferences<_$AppDatabase, $BillSplitsTable, BillSplit> {
  $$BillSplitsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BillsTable _billIdTable(_$AppDatabase db) => db.bills
      .createAlias($_aliasNameGenerator(db.billSplits.billId, db.bills.id));

  $$BillsTableProcessedTableManager get billId {
    final manager = $$BillsTableTableManager($_db, $_db.bills)
        .filter((f) => f.id($_item.billId));
    final item = $_typedResult.readTableOrNull(_billIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $RoommatesTable _roommateIdTable(_$AppDatabase db) =>
      db.roommates.createAlias(
          $_aliasNameGenerator(db.billSplits.roommateId, db.roommates.id));

  $$RoommatesTableProcessedTableManager get roommateId {
    final manager = $$RoommatesTableTableManager($_db, $_db.roommates)
        .filter((f) => f.id($_item.roommateId));
    final item = $_typedResult.readTableOrNull(_roommateIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$BillSplitsTableFilterComposer
    extends Composer<_$AppDatabase, $BillSplitsTable> {
  $$BillSplitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SplitKind, SplitKind, String> get kind =>
      $composableBuilder(
          column: $table.kind,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get amountCents => $composableBuilder(
      column: $table.amountCents, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$BillsTableFilterComposer get billId {
    final $$BillsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.billId,
        referencedTable: $db.bills,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillsTableFilterComposer(
              $db: $db,
              $table: $db.bills,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$RoommatesTableFilterComposer get roommateId {
    final $$RoommatesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.roommateId,
        referencedTable: $db.roommates,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RoommatesTableFilterComposer(
              $db: $db,
              $table: $db.roommates,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BillSplitsTableOrderingComposer
    extends Composer<_$AppDatabase, $BillSplitsTable> {
  $$BillSplitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountCents => $composableBuilder(
      column: $table.amountCents, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$BillsTableOrderingComposer get billId {
    final $$BillsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.billId,
        referencedTable: $db.bills,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillsTableOrderingComposer(
              $db: $db,
              $table: $db.bills,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$RoommatesTableOrderingComposer get roommateId {
    final $$RoommatesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.roommateId,
        referencedTable: $db.roommates,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RoommatesTableOrderingComposer(
              $db: $db,
              $table: $db.roommates,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BillSplitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BillSplitsTable> {
  $$BillSplitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SplitKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get amountCents => $composableBuilder(
      column: $table.amountCents, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$BillsTableAnnotationComposer get billId {
    final $$BillsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.billId,
        referencedTable: $db.bills,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BillsTableAnnotationComposer(
              $db: $db,
              $table: $db.bills,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$RoommatesTableAnnotationComposer get roommateId {
    final $$RoommatesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.roommateId,
        referencedTable: $db.roommates,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RoommatesTableAnnotationComposer(
              $db: $db,
              $table: $db.roommates,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BillSplitsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BillSplitsTable,
    BillSplit,
    $$BillSplitsTableFilterComposer,
    $$BillSplitsTableOrderingComposer,
    $$BillSplitsTableAnnotationComposer,
    $$BillSplitsTableCreateCompanionBuilder,
    $$BillSplitsTableUpdateCompanionBuilder,
    (BillSplit, $$BillSplitsTableReferences),
    BillSplit,
    PrefetchHooks Function({bool billId, bool roommateId})> {
  $$BillSplitsTableTableManager(_$AppDatabase db, $BillSplitsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BillSplitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BillSplitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BillSplitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> billId = const Value.absent(),
            Value<int> roommateId = const Value.absent(),
            Value<SplitKind> kind = const Value.absent(),
            Value<int> amountCents = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              BillSplitsCompanion(
            id: id,
            billId: billId,
            roommateId: roommateId,
            kind: kind,
            amountCents: amountCents,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int billId,
            required int roommateId,
            required SplitKind kind,
            required int amountCents,
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              BillSplitsCompanion.insert(
            id: id,
            billId: billId,
            roommateId: roommateId,
            kind: kind,
            amountCents: amountCents,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$BillSplitsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({billId = false, roommateId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (billId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.billId,
                    referencedTable:
                        $$BillSplitsTableReferences._billIdTable(db),
                    referencedColumn:
                        $$BillSplitsTableReferences._billIdTable(db).id,
                  ) as T;
                }
                if (roommateId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.roommateId,
                    referencedTable:
                        $$BillSplitsTableReferences._roommateIdTable(db),
                    referencedColumn:
                        $$BillSplitsTableReferences._roommateIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$BillSplitsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BillSplitsTable,
    BillSplit,
    $$BillSplitsTableFilterComposer,
    $$BillSplitsTableOrderingComposer,
    $$BillSplitsTableAnnotationComposer,
    $$BillSplitsTableCreateCompanionBuilder,
    $$BillSplitsTableUpdateCompanionBuilder,
    (BillSplit, $$BillSplitsTableReferences),
    BillSplit,
    PrefetchHooks Function({bool billId, bool roommateId})>;
typedef $$AttachmentsTableCreateCompanionBuilder = AttachmentsCompanion
    Function({
  Value<int> id,
  required int contractId,
  required String filePath,
  required String mimeType,
  Value<DateTime> createdAt,
});
typedef $$AttachmentsTableUpdateCompanionBuilder = AttachmentsCompanion
    Function({
  Value<int> id,
  Value<int> contractId,
  Value<String> filePath,
  Value<String> mimeType,
  Value<DateTime> createdAt,
});

final class $$AttachmentsTableReferences
    extends BaseReferences<_$AppDatabase, $AttachmentsTable, Attachment> {
  $$AttachmentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ContractsTable _contractIdTable(_$AppDatabase db) =>
      db.contracts.createAlias(
          $_aliasNameGenerator(db.attachments.contractId, db.contracts.id));

  $$ContractsTableProcessedTableManager get contractId {
    final manager = $$ContractsTableTableManager($_db, $_db.contracts)
        .filter((f) => f.id($_item.contractId));
    final item = $_typedResult.readTableOrNull(_contractIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$AttachmentsTableFilterComposer
    extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get filePath => $composableBuilder(
      column: $table.filePath, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mimeType => $composableBuilder(
      column: $table.mimeType, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$ContractsTableFilterComposer get contractId {
    final $$ContractsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableFilterComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AttachmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get filePath => $composableBuilder(
      column: $table.filePath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mimeType => $composableBuilder(
      column: $table.mimeType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$ContractsTableOrderingComposer get contractId {
    final $$ContractsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableOrderingComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AttachmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ContractsTableAnnotationComposer get contractId {
    final $$ContractsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.contractId,
        referencedTable: $db.contracts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ContractsTableAnnotationComposer(
              $db: $db,
              $table: $db.contracts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AttachmentsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AttachmentsTable,
    Attachment,
    $$AttachmentsTableFilterComposer,
    $$AttachmentsTableOrderingComposer,
    $$AttachmentsTableAnnotationComposer,
    $$AttachmentsTableCreateCompanionBuilder,
    $$AttachmentsTableUpdateCompanionBuilder,
    (Attachment, $$AttachmentsTableReferences),
    Attachment,
    PrefetchHooks Function({bool contractId})> {
  $$AttachmentsTableTableManager(_$AppDatabase db, $AttachmentsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AttachmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AttachmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AttachmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> contractId = const Value.absent(),
            Value<String> filePath = const Value.absent(),
            Value<String> mimeType = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              AttachmentsCompanion(
            id: id,
            contractId: contractId,
            filePath: filePath,
            mimeType: mimeType,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int contractId,
            required String filePath,
            required String mimeType,
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              AttachmentsCompanion.insert(
            id: id,
            contractId: contractId,
            filePath: filePath,
            mimeType: mimeType,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$AttachmentsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({contractId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (contractId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.contractId,
                    referencedTable:
                        $$AttachmentsTableReferences._contractIdTable(db),
                    referencedColumn:
                        $$AttachmentsTableReferences._contractIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$AttachmentsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AttachmentsTable,
    Attachment,
    $$AttachmentsTableFilterComposer,
    $$AttachmentsTableOrderingComposer,
    $$AttachmentsTableAnnotationComposer,
    $$AttachmentsTableCreateCompanionBuilder,
    $$AttachmentsTableUpdateCompanionBuilder,
    (Attachment, $$AttachmentsTableReferences),
    Attachment,
    PrefetchHooks Function({bool contractId})>;
typedef $$AppSettingsTableCreateCompanionBuilder = AppSettingsCompanion
    Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$AppSettingsTableUpdateCompanionBuilder = AppSettingsCompanion
    Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AppSettingsTable,
    AppSetting,
    $$AppSettingsTableFilterComposer,
    $$AppSettingsTableOrderingComposer,
    $$AppSettingsTableAnnotationComposer,
    $$AppSettingsTableCreateCompanionBuilder,
    $$AppSettingsTableUpdateCompanionBuilder,
    (AppSetting, BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>),
    AppSetting,
    PrefetchHooks Function()> {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AppSettingsCompanion(
            key: key,
            value: value,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) =>
              AppSettingsCompanion.insert(
            key: key,
            value: value,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AppSettingsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AppSettingsTable,
    AppSetting,
    $$AppSettingsTableFilterComposer,
    $$AppSettingsTableOrderingComposer,
    $$AppSettingsTableAnnotationComposer,
    $$AppSettingsTableCreateCompanionBuilder,
    $$AppSettingsTableUpdateCompanionBuilder,
    (AppSetting, BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>),
    AppSetting,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ContractsTableTableManager get contracts =>
      $$ContractsTableTableManager(_db, _db.contracts);
  $$PaymentDayHistoryTableTableManager get paymentDayHistory =>
      $$PaymentDayHistoryTableTableManager(_db, _db.paymentDayHistory);
  $$PriceHistoryTableTableManager get priceHistory =>
      $$PriceHistoryTableTableManager(_db, _db.priceHistory);
  $$FixedFeesTableTableManager get fixedFees =>
      $$FixedFeesTableTableManager(_db, _db.fixedFees);
  $$RoommatesTableTableManager get roommates =>
      $$RoommatesTableTableManager(_db, _db.roommates);
  $$SplitRulesTableTableManager get splitRules =>
      $$SplitRulesTableTableManager(_db, _db.splitRules);
  $$MeterEventsTableTableManager get meterEvents =>
      $$MeterEventsTableTableManager(_db, _db.meterEvents);
  $$MeterPhotosTableTableManager get meterPhotos =>
      $$MeterPhotosTableTableManager(_db, _db.meterPhotos);
  $$BillingPeriodsTableTableManager get billingPeriods =>
      $$BillingPeriodsTableTableManager(_db, _db.billingPeriods);
  $$BillsTableTableManager get bills =>
      $$BillsTableTableManager(_db, _db.bills);
  $$BillSplitsTableTableManager get billSplits =>
      $$BillSplitsTableTableManager(_db, _db.billSplits);
  $$AttachmentsTableTableManager get attachments =>
      $$AttachmentsTableTableManager(_db, _db.attachments);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
}
