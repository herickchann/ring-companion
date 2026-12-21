// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DevicesTable extends Devices with TableInfo<$DevicesTable, DeviceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DevicesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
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
  static const VerificationMeta _pairedAtMeta = const VerificationMeta(
    'pairedAt',
  );
  @override
  late final GeneratedColumn<DateTime> pairedAt = GeneratedColumn<DateTime>(
    'paired_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastConnectedAtMeta = const VerificationMeta(
    'lastConnectedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastConnectedAt =
      GeneratedColumn<DateTime>(
        'last_connected_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _firmwareRevisionMeta = const VerificationMeta(
    'firmwareRevision',
  );
  @override
  late final GeneratedColumn<String> firmwareRevision = GeneratedColumn<String>(
    'firmware_revision',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hardwareRevisionMeta = const VerificationMeta(
    'hardwareRevision',
  );
  @override
  late final GeneratedColumn<String> hardwareRevision = GeneratedColumn<String>(
    'hardware_revision',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _batteryMeta = const VerificationMeta(
    'battery',
  );
  @override
  late final GeneratedColumn<int> battery = GeneratedColumn<int>(
    'battery',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _batteryReadAtMeta = const VerificationMeta(
    'batteryReadAt',
  );
  @override
  late final GeneratedColumn<DateTime> batteryReadAt =
      GeneratedColumn<DateTime>(
        'battery_read_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _finishMeta = const VerificationMeta('finish');
  @override
  late final GeneratedColumn<String> finish = GeneratedColumn<String>(
    'finish',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chargingMeta = const VerificationMeta(
    'charging',
  );
  @override
  late final GeneratedColumn<bool> charging = GeneratedColumn<bool>(
    'charging',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("charging" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    deviceId,
    name,
    pairedAt,
    lastConnectedAt,
    firmwareRevision,
    hardwareRevision,
    battery,
    batteryReadAt,
    finish,
    charging,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'devices';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('paired_at')) {
      context.handle(
        _pairedAtMeta,
        pairedAt.isAcceptableOrUnknown(data['paired_at']!, _pairedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_pairedAtMeta);
    }
    if (data.containsKey('last_connected_at')) {
      context.handle(
        _lastConnectedAtMeta,
        lastConnectedAt.isAcceptableOrUnknown(
          data['last_connected_at']!,
          _lastConnectedAtMeta,
        ),
      );
    }
    if (data.containsKey('firmware_revision')) {
      context.handle(
        _firmwareRevisionMeta,
        firmwareRevision.isAcceptableOrUnknown(
          data['firmware_revision']!,
          _firmwareRevisionMeta,
        ),
      );
    }
    if (data.containsKey('hardware_revision')) {
      context.handle(
        _hardwareRevisionMeta,
        hardwareRevision.isAcceptableOrUnknown(
          data['hardware_revision']!,
          _hardwareRevisionMeta,
        ),
      );
    }
    if (data.containsKey('battery')) {
      context.handle(
        _batteryMeta,
        battery.isAcceptableOrUnknown(data['battery']!, _batteryMeta),
      );
    }
    if (data.containsKey('battery_read_at')) {
      context.handle(
        _batteryReadAtMeta,
        batteryReadAt.isAcceptableOrUnknown(
          data['battery_read_at']!,
          _batteryReadAtMeta,
        ),
      );
    }
    if (data.containsKey('finish')) {
      context.handle(
        _finishMeta,
        finish.isAcceptableOrUnknown(data['finish']!, _finishMeta),
      );
    }
    if (data.containsKey('charging')) {
      context.handle(
        _chargingMeta,
        charging.isAcceptableOrUnknown(data['charging']!, _chargingMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {deviceId};
  @override
  DeviceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceRow(
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      pairedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}paired_at'],
      )!,
      lastConnectedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_connected_at'],
      ),
      firmwareRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}firmware_revision'],
      ),
      hardwareRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hardware_revision'],
      ),
      battery: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}battery'],
      ),
      batteryReadAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}battery_read_at'],
      ),
      finish: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}finish'],
      ),
      charging: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}charging'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $DevicesTable createAlias(String alias) {
    return $DevicesTable(attachedDatabase, alias);
  }
}

class DeviceRow extends DataClass implements Insertable<DeviceRow> {
  final String deviceId;
  final String name;
  final DateTime pairedAt;
  final DateTime? lastConnectedAt;
  final String? firmwareRevision;
  final String? hardwareRevision;
  final int? battery;
  final DateTime? batteryReadAt;

  /// The finish the user told us this ring is, by [RingFinish] name. Null
  /// until they have been asked — which is what drives the asking.
  final String? finish;
  final bool charging;
  final bool isActive;
  const DeviceRow({
    required this.deviceId,
    required this.name,
    required this.pairedAt,
    this.lastConnectedAt,
    this.firmwareRevision,
    this.hardwareRevision,
    this.battery,
    this.batteryReadAt,
    this.finish,
    required this.charging,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['device_id'] = Variable<String>(deviceId);
    map['name'] = Variable<String>(name);
    map['paired_at'] = Variable<DateTime>(pairedAt);
    if (!nullToAbsent || lastConnectedAt != null) {
      map['last_connected_at'] = Variable<DateTime>(lastConnectedAt);
    }
    if (!nullToAbsent || firmwareRevision != null) {
      map['firmware_revision'] = Variable<String>(firmwareRevision);
    }
    if (!nullToAbsent || hardwareRevision != null) {
      map['hardware_revision'] = Variable<String>(hardwareRevision);
    }
    if (!nullToAbsent || battery != null) {
      map['battery'] = Variable<int>(battery);
    }
    if (!nullToAbsent || batteryReadAt != null) {
      map['battery_read_at'] = Variable<DateTime>(batteryReadAt);
    }
    if (!nullToAbsent || finish != null) {
      map['finish'] = Variable<String>(finish);
    }
    map['charging'] = Variable<bool>(charging);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  DevicesCompanion toCompanion(bool nullToAbsent) {
    return DevicesCompanion(
      deviceId: Value(deviceId),
      name: Value(name),
      pairedAt: Value(pairedAt),
      lastConnectedAt: lastConnectedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastConnectedAt),
      firmwareRevision: firmwareRevision == null && nullToAbsent
          ? const Value.absent()
          : Value(firmwareRevision),
      hardwareRevision: hardwareRevision == null && nullToAbsent
          ? const Value.absent()
          : Value(hardwareRevision),
      battery: battery == null && nullToAbsent
          ? const Value.absent()
          : Value(battery),
      batteryReadAt: batteryReadAt == null && nullToAbsent
          ? const Value.absent()
          : Value(batteryReadAt),
      finish: finish == null && nullToAbsent
          ? const Value.absent()
          : Value(finish),
      charging: Value(charging),
      isActive: Value(isActive),
    );
  }

  factory DeviceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceRow(
      deviceId: serializer.fromJson<String>(json['deviceId']),
      name: serializer.fromJson<String>(json['name']),
      pairedAt: serializer.fromJson<DateTime>(json['pairedAt']),
      lastConnectedAt: serializer.fromJson<DateTime?>(json['lastConnectedAt']),
      firmwareRevision: serializer.fromJson<String?>(json['firmwareRevision']),
      hardwareRevision: serializer.fromJson<String?>(json['hardwareRevision']),
      battery: serializer.fromJson<int?>(json['battery']),
      batteryReadAt: serializer.fromJson<DateTime?>(json['batteryReadAt']),
      finish: serializer.fromJson<String?>(json['finish']),
      charging: serializer.fromJson<bool>(json['charging']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'deviceId': serializer.toJson<String>(deviceId),
      'name': serializer.toJson<String>(name),
      'pairedAt': serializer.toJson<DateTime>(pairedAt),
      'lastConnectedAt': serializer.toJson<DateTime?>(lastConnectedAt),
      'firmwareRevision': serializer.toJson<String?>(firmwareRevision),
      'hardwareRevision': serializer.toJson<String?>(hardwareRevision),
      'battery': serializer.toJson<int?>(battery),
      'batteryReadAt': serializer.toJson<DateTime?>(batteryReadAt),
      'finish': serializer.toJson<String?>(finish),
      'charging': serializer.toJson<bool>(charging),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  DeviceRow copyWith({
    String? deviceId,
    String? name,
    DateTime? pairedAt,
    Value<DateTime?> lastConnectedAt = const Value.absent(),
    Value<String?> firmwareRevision = const Value.absent(),
    Value<String?> hardwareRevision = const Value.absent(),
    Value<int?> battery = const Value.absent(),
    Value<DateTime?> batteryReadAt = const Value.absent(),
    Value<String?> finish = const Value.absent(),
    bool? charging,
    bool? isActive,
  }) => DeviceRow(
    deviceId: deviceId ?? this.deviceId,
    name: name ?? this.name,
    pairedAt: pairedAt ?? this.pairedAt,
    lastConnectedAt: lastConnectedAt.present
        ? lastConnectedAt.value
        : this.lastConnectedAt,
    firmwareRevision: firmwareRevision.present
        ? firmwareRevision.value
        : this.firmwareRevision,
    hardwareRevision: hardwareRevision.present
        ? hardwareRevision.value
        : this.hardwareRevision,
    battery: battery.present ? battery.value : this.battery,
    batteryReadAt: batteryReadAt.present
        ? batteryReadAt.value
        : this.batteryReadAt,
    finish: finish.present ? finish.value : this.finish,
    charging: charging ?? this.charging,
    isActive: isActive ?? this.isActive,
  );
  DeviceRow copyWithCompanion(DevicesCompanion data) {
    return DeviceRow(
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      name: data.name.present ? data.name.value : this.name,
      pairedAt: data.pairedAt.present ? data.pairedAt.value : this.pairedAt,
      lastConnectedAt: data.lastConnectedAt.present
          ? data.lastConnectedAt.value
          : this.lastConnectedAt,
      firmwareRevision: data.firmwareRevision.present
          ? data.firmwareRevision.value
          : this.firmwareRevision,
      hardwareRevision: data.hardwareRevision.present
          ? data.hardwareRevision.value
          : this.hardwareRevision,
      battery: data.battery.present ? data.battery.value : this.battery,
      batteryReadAt: data.batteryReadAt.present
          ? data.batteryReadAt.value
          : this.batteryReadAt,
      finish: data.finish.present ? data.finish.value : this.finish,
      charging: data.charging.present ? data.charging.value : this.charging,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceRow(')
          ..write('deviceId: $deviceId, ')
          ..write('name: $name, ')
          ..write('pairedAt: $pairedAt, ')
          ..write('lastConnectedAt: $lastConnectedAt, ')
          ..write('firmwareRevision: $firmwareRevision, ')
          ..write('hardwareRevision: $hardwareRevision, ')
          ..write('battery: $battery, ')
          ..write('batteryReadAt: $batteryReadAt, ')
          ..write('finish: $finish, ')
          ..write('charging: $charging, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    deviceId,
    name,
    pairedAt,
    lastConnectedAt,
    firmwareRevision,
    hardwareRevision,
    battery,
    batteryReadAt,
    finish,
    charging,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceRow &&
          other.deviceId == this.deviceId &&
          other.name == this.name &&
          other.pairedAt == this.pairedAt &&
          other.lastConnectedAt == this.lastConnectedAt &&
          other.firmwareRevision == this.firmwareRevision &&
          other.hardwareRevision == this.hardwareRevision &&
          other.battery == this.battery &&
          other.batteryReadAt == this.batteryReadAt &&
          other.finish == this.finish &&
          other.charging == this.charging &&
          other.isActive == this.isActive);
}

class DevicesCompanion extends UpdateCompanion<DeviceRow> {
  final Value<String> deviceId;
  final Value<String> name;
  final Value<DateTime> pairedAt;
  final Value<DateTime?> lastConnectedAt;
  final Value<String?> firmwareRevision;
  final Value<String?> hardwareRevision;
  final Value<int?> battery;
  final Value<DateTime?> batteryReadAt;
  final Value<String?> finish;
  final Value<bool> charging;
  final Value<bool> isActive;
  final Value<int> rowid;
  const DevicesCompanion({
    this.deviceId = const Value.absent(),
    this.name = const Value.absent(),
    this.pairedAt = const Value.absent(),
    this.lastConnectedAt = const Value.absent(),
    this.firmwareRevision = const Value.absent(),
    this.hardwareRevision = const Value.absent(),
    this.battery = const Value.absent(),
    this.batteryReadAt = const Value.absent(),
    this.finish = const Value.absent(),
    this.charging = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DevicesCompanion.insert({
    required String deviceId,
    required String name,
    required DateTime pairedAt,
    this.lastConnectedAt = const Value.absent(),
    this.firmwareRevision = const Value.absent(),
    this.hardwareRevision = const Value.absent(),
    this.battery = const Value.absent(),
    this.batteryReadAt = const Value.absent(),
    this.finish = const Value.absent(),
    this.charging = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : deviceId = Value(deviceId),
       name = Value(name),
       pairedAt = Value(pairedAt);
  static Insertable<DeviceRow> custom({
    Expression<String>? deviceId,
    Expression<String>? name,
    Expression<DateTime>? pairedAt,
    Expression<DateTime>? lastConnectedAt,
    Expression<String>? firmwareRevision,
    Expression<String>? hardwareRevision,
    Expression<int>? battery,
    Expression<DateTime>? batteryReadAt,
    Expression<String>? finish,
    Expression<bool>? charging,
    Expression<bool>? isActive,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (deviceId != null) 'device_id': deviceId,
      if (name != null) 'name': name,
      if (pairedAt != null) 'paired_at': pairedAt,
      if (lastConnectedAt != null) 'last_connected_at': lastConnectedAt,
      if (firmwareRevision != null) 'firmware_revision': firmwareRevision,
      if (hardwareRevision != null) 'hardware_revision': hardwareRevision,
      if (battery != null) 'battery': battery,
      if (batteryReadAt != null) 'battery_read_at': batteryReadAt,
      if (finish != null) 'finish': finish,
      if (charging != null) 'charging': charging,
      if (isActive != null) 'is_active': isActive,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DevicesCompanion copyWith({
    Value<String>? deviceId,
    Value<String>? name,
    Value<DateTime>? pairedAt,
    Value<DateTime?>? lastConnectedAt,
    Value<String?>? firmwareRevision,
    Value<String?>? hardwareRevision,
    Value<int?>? battery,
    Value<DateTime?>? batteryReadAt,
    Value<String?>? finish,
    Value<bool>? charging,
    Value<bool>? isActive,
    Value<int>? rowid,
  }) {
    return DevicesCompanion(
      deviceId: deviceId ?? this.deviceId,
      name: name ?? this.name,
      pairedAt: pairedAt ?? this.pairedAt,
      lastConnectedAt: lastConnectedAt ?? this.lastConnectedAt,
      firmwareRevision: firmwareRevision ?? this.firmwareRevision,
      hardwareRevision: hardwareRevision ?? this.hardwareRevision,
      battery: battery ?? this.battery,
      batteryReadAt: batteryReadAt ?? this.batteryReadAt,
      finish: finish ?? this.finish,
      charging: charging ?? this.charging,
      isActive: isActive ?? this.isActive,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (pairedAt.present) {
      map['paired_at'] = Variable<DateTime>(pairedAt.value);
    }
    if (lastConnectedAt.present) {
      map['last_connected_at'] = Variable<DateTime>(lastConnectedAt.value);
    }
    if (firmwareRevision.present) {
      map['firmware_revision'] = Variable<String>(firmwareRevision.value);
    }
    if (hardwareRevision.present) {
      map['hardware_revision'] = Variable<String>(hardwareRevision.value);
    }
    if (battery.present) {
      map['battery'] = Variable<int>(battery.value);
    }
    if (batteryReadAt.present) {
      map['battery_read_at'] = Variable<DateTime>(batteryReadAt.value);
    }
    if (finish.present) {
      map['finish'] = Variable<String>(finish.value);
    }
    if (charging.present) {
      map['charging'] = Variable<bool>(charging.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DevicesCompanion(')
          ..write('deviceId: $deviceId, ')
          ..write('name: $name, ')
          ..write('pairedAt: $pairedAt, ')
          ..write('lastConnectedAt: $lastConnectedAt, ')
          ..write('firmwareRevision: $firmwareRevision, ')
          ..write('hardwareRevision: $hardwareRevision, ')
          ..write('battery: $battery, ')
          ..write('batteryReadAt: $batteryReadAt, ')
          ..write('finish: $finish, ')
          ..write('charging: $charging, ')
          ..write('isActive: $isActive, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BatteryReadingsTable extends BatteryReadings
    with TableInfo<$BatteryReadingsTable, BatteryReadingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BatteryReadingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<int> level = GeneratedColumn<int>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chargingMeta = const VerificationMeta(
    'charging',
  );
  @override
  late final GeneratedColumn<bool> charging = GeneratedColumn<bool>(
    'charging',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("charging" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [timestamp, level, charging];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'battery_readings';
  @override
  VerificationContext validateIntegrity(
    Insertable<BatteryReadingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('charging')) {
      context.handle(
        _chargingMeta,
        charging.isAcceptableOrUnknown(data['charging']!, _chargingMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {timestamp};
  @override
  BatteryReadingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BatteryReadingRow(
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}level'],
      )!,
      charging: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}charging'],
      )!,
    );
  }

  @override
  $BatteryReadingsTable createAlias(String alias) {
    return $BatteryReadingsTable(attachedDatabase, alias);
  }
}

class BatteryReadingRow extends DataClass
    implements Insertable<BatteryReadingRow> {
  final DateTime timestamp;
  final int level;
  final bool charging;
  const BatteryReadingRow({
    required this.timestamp,
    required this.level,
    required this.charging,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['level'] = Variable<int>(level);
    map['charging'] = Variable<bool>(charging);
    return map;
  }

  BatteryReadingsCompanion toCompanion(bool nullToAbsent) {
    return BatteryReadingsCompanion(
      timestamp: Value(timestamp),
      level: Value(level),
      charging: Value(charging),
    );
  }

  factory BatteryReadingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BatteryReadingRow(
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      level: serializer.fromJson<int>(json['level']),
      charging: serializer.fromJson<bool>(json['charging']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'level': serializer.toJson<int>(level),
      'charging': serializer.toJson<bool>(charging),
    };
  }

  BatteryReadingRow copyWith({
    DateTime? timestamp,
    int? level,
    bool? charging,
  }) => BatteryReadingRow(
    timestamp: timestamp ?? this.timestamp,
    level: level ?? this.level,
    charging: charging ?? this.charging,
  );
  BatteryReadingRow copyWithCompanion(BatteryReadingsCompanion data) {
    return BatteryReadingRow(
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      level: data.level.present ? data.level.value : this.level,
      charging: data.charging.present ? data.charging.value : this.charging,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BatteryReadingRow(')
          ..write('timestamp: $timestamp, ')
          ..write('level: $level, ')
          ..write('charging: $charging')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(timestamp, level, charging);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BatteryReadingRow &&
          other.timestamp == this.timestamp &&
          other.level == this.level &&
          other.charging == this.charging);
}

class BatteryReadingsCompanion extends UpdateCompanion<BatteryReadingRow> {
  final Value<DateTime> timestamp;
  final Value<int> level;
  final Value<bool> charging;
  final Value<int> rowid;
  const BatteryReadingsCompanion({
    this.timestamp = const Value.absent(),
    this.level = const Value.absent(),
    this.charging = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BatteryReadingsCompanion.insert({
    required DateTime timestamp,
    required int level,
    this.charging = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : timestamp = Value(timestamp),
       level = Value(level);
  static Insertable<BatteryReadingRow> custom({
    Expression<DateTime>? timestamp,
    Expression<int>? level,
    Expression<bool>? charging,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (timestamp != null) 'timestamp': timestamp,
      if (level != null) 'level': level,
      if (charging != null) 'charging': charging,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BatteryReadingsCompanion copyWith({
    Value<DateTime>? timestamp,
    Value<int>? level,
    Value<bool>? charging,
    Value<int>? rowid,
  }) {
    return BatteryReadingsCompanion(
      timestamp: timestamp ?? this.timestamp,
      level: level ?? this.level,
      charging: charging ?? this.charging,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (level.present) {
      map['level'] = Variable<int>(level.value);
    }
    if (charging.present) {
      map['charging'] = Variable<bool>(charging.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BatteryReadingsCompanion(')
          ..write('timestamp: $timestamp, ')
          ..write('level: $level, ')
          ..write('charging: $charging, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HeartRateSamplesTable extends HeartRateSamples
    with TableInfo<$HeartRateSamplesTable, HeartRateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HeartRateSamplesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bpmMeta = const VerificationMeta('bpm');
  @override
  late final GeneratedColumn<int> bpm = GeneratedColumn<int>(
    'bpm',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<int> source = GeneratedColumn<int>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [timestamp, bpm, source];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'heart_rate_samples';
  @override
  VerificationContext validateIntegrity(
    Insertable<HeartRateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('bpm')) {
      context.handle(
        _bpmMeta,
        bpm.isAcceptableOrUnknown(data['bpm']!, _bpmMeta),
      );
    } else if (isInserting) {
      context.missing(_bpmMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {timestamp};
  @override
  HeartRateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HeartRateRow(
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      bpm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bpm'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source'],
      )!,
    );
  }

  @override
  $HeartRateSamplesTable createAlias(String alias) {
    return $HeartRateSamplesTable(attachedDatabase, alias);
  }
}

class HeartRateRow extends DataClass implements Insertable<HeartRateRow> {
  final DateTime timestamp;
  final int bpm;

  /// 0 = periodic log, 1 = live session, 2 = manual spot check. Resting heart
  /// rate is derived from log samples only; the others are too noisy.
  final int source;
  const HeartRateRow({
    required this.timestamp,
    required this.bpm,
    required this.source,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['bpm'] = Variable<int>(bpm);
    map['source'] = Variable<int>(source);
    return map;
  }

  HeartRateSamplesCompanion toCompanion(bool nullToAbsent) {
    return HeartRateSamplesCompanion(
      timestamp: Value(timestamp),
      bpm: Value(bpm),
      source: Value(source),
    );
  }

  factory HeartRateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HeartRateRow(
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      bpm: serializer.fromJson<int>(json['bpm']),
      source: serializer.fromJson<int>(json['source']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'bpm': serializer.toJson<int>(bpm),
      'source': serializer.toJson<int>(source),
    };
  }

  HeartRateRow copyWith({DateTime? timestamp, int? bpm, int? source}) =>
      HeartRateRow(
        timestamp: timestamp ?? this.timestamp,
        bpm: bpm ?? this.bpm,
        source: source ?? this.source,
      );
  HeartRateRow copyWithCompanion(HeartRateSamplesCompanion data) {
    return HeartRateRow(
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      bpm: data.bpm.present ? data.bpm.value : this.bpm,
      source: data.source.present ? data.source.value : this.source,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HeartRateRow(')
          ..write('timestamp: $timestamp, ')
          ..write('bpm: $bpm, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(timestamp, bpm, source);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HeartRateRow &&
          other.timestamp == this.timestamp &&
          other.bpm == this.bpm &&
          other.source == this.source);
}

class HeartRateSamplesCompanion extends UpdateCompanion<HeartRateRow> {
  final Value<DateTime> timestamp;
  final Value<int> bpm;
  final Value<int> source;
  final Value<int> rowid;
  const HeartRateSamplesCompanion({
    this.timestamp = const Value.absent(),
    this.bpm = const Value.absent(),
    this.source = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HeartRateSamplesCompanion.insert({
    required DateTime timestamp,
    required int bpm,
    this.source = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : timestamp = Value(timestamp),
       bpm = Value(bpm);
  static Insertable<HeartRateRow> custom({
    Expression<DateTime>? timestamp,
    Expression<int>? bpm,
    Expression<int>? source,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (timestamp != null) 'timestamp': timestamp,
      if (bpm != null) 'bpm': bpm,
      if (source != null) 'source': source,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HeartRateSamplesCompanion copyWith({
    Value<DateTime>? timestamp,
    Value<int>? bpm,
    Value<int>? source,
    Value<int>? rowid,
  }) {
    return HeartRateSamplesCompanion(
      timestamp: timestamp ?? this.timestamp,
      bpm: bpm ?? this.bpm,
      source: source ?? this.source,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (bpm.present) {
      map['bpm'] = Variable<int>(bpm.value);
    }
    if (source.present) {
      map['source'] = Variable<int>(source.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HeartRateSamplesCompanion(')
          ..write('timestamp: $timestamp, ')
          ..write('bpm: $bpm, ')
          ..write('source: $source, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SpO2SamplesTable extends SpO2Samples
    with TableInfo<$SpO2SamplesTable, SpO2Row> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpO2SamplesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minValueMeta = const VerificationMeta(
    'minValue',
  );
  @override
  late final GeneratedColumn<int> minValue = GeneratedColumn<int>(
    'min_value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maxValueMeta = const VerificationMeta(
    'maxValue',
  );
  @override
  late final GeneratedColumn<int> maxValue = GeneratedColumn<int>(
    'max_value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [timestamp, minValue, maxValue];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sp_o2_samples';
  @override
  VerificationContext validateIntegrity(
    Insertable<SpO2Row> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('min_value')) {
      context.handle(
        _minValueMeta,
        minValue.isAcceptableOrUnknown(data['min_value']!, _minValueMeta),
      );
    } else if (isInserting) {
      context.missing(_minValueMeta);
    }
    if (data.containsKey('max_value')) {
      context.handle(
        _maxValueMeta,
        maxValue.isAcceptableOrUnknown(data['max_value']!, _maxValueMeta),
      );
    } else if (isInserting) {
      context.missing(_maxValueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {timestamp};
  @override
  SpO2Row map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpO2Row(
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      minValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}min_value'],
      )!,
      maxValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_value'],
      )!,
    );
  }

  @override
  $SpO2SamplesTable createAlias(String alias) {
    return $SpO2SamplesTable(attachedDatabase, alias);
  }
}

class SpO2Row extends DataClass implements Insertable<SpO2Row> {
  final DateTime timestamp;
  final int minValue;
  final int maxValue;
  const SpO2Row({
    required this.timestamp,
    required this.minValue,
    required this.maxValue,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['min_value'] = Variable<int>(minValue);
    map['max_value'] = Variable<int>(maxValue);
    return map;
  }

  SpO2SamplesCompanion toCompanion(bool nullToAbsent) {
    return SpO2SamplesCompanion(
      timestamp: Value(timestamp),
      minValue: Value(minValue),
      maxValue: Value(maxValue),
    );
  }

  factory SpO2Row.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpO2Row(
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      minValue: serializer.fromJson<int>(json['minValue']),
      maxValue: serializer.fromJson<int>(json['maxValue']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'minValue': serializer.toJson<int>(minValue),
      'maxValue': serializer.toJson<int>(maxValue),
    };
  }

  SpO2Row copyWith({DateTime? timestamp, int? minValue, int? maxValue}) =>
      SpO2Row(
        timestamp: timestamp ?? this.timestamp,
        minValue: minValue ?? this.minValue,
        maxValue: maxValue ?? this.maxValue,
      );
  SpO2Row copyWithCompanion(SpO2SamplesCompanion data) {
    return SpO2Row(
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      minValue: data.minValue.present ? data.minValue.value : this.minValue,
      maxValue: data.maxValue.present ? data.maxValue.value : this.maxValue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpO2Row(')
          ..write('timestamp: $timestamp, ')
          ..write('minValue: $minValue, ')
          ..write('maxValue: $maxValue')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(timestamp, minValue, maxValue);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpO2Row &&
          other.timestamp == this.timestamp &&
          other.minValue == this.minValue &&
          other.maxValue == this.maxValue);
}

class SpO2SamplesCompanion extends UpdateCompanion<SpO2Row> {
  final Value<DateTime> timestamp;
  final Value<int> minValue;
  final Value<int> maxValue;
  final Value<int> rowid;
  const SpO2SamplesCompanion({
    this.timestamp = const Value.absent(),
    this.minValue = const Value.absent(),
    this.maxValue = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SpO2SamplesCompanion.insert({
    required DateTime timestamp,
    required int minValue,
    required int maxValue,
    this.rowid = const Value.absent(),
  }) : timestamp = Value(timestamp),
       minValue = Value(minValue),
       maxValue = Value(maxValue);
  static Insertable<SpO2Row> custom({
    Expression<DateTime>? timestamp,
    Expression<int>? minValue,
    Expression<int>? maxValue,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (timestamp != null) 'timestamp': timestamp,
      if (minValue != null) 'min_value': minValue,
      if (maxValue != null) 'max_value': maxValue,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SpO2SamplesCompanion copyWith({
    Value<DateTime>? timestamp,
    Value<int>? minValue,
    Value<int>? maxValue,
    Value<int>? rowid,
  }) {
    return SpO2SamplesCompanion(
      timestamp: timestamp ?? this.timestamp,
      minValue: minValue ?? this.minValue,
      maxValue: maxValue ?? this.maxValue,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (minValue.present) {
      map['min_value'] = Variable<int>(minValue.value);
    }
    if (maxValue.present) {
      map['max_value'] = Variable<int>(maxValue.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpO2SamplesCompanion(')
          ..write('timestamp: $timestamp, ')
          ..write('minValue: $minValue, ')
          ..write('maxValue: $maxValue, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HrvSamplesTable extends HrvSamples
    with TableInfo<$HrvSamplesTable, HrvRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HrvSamplesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _millisecondsMeta = const VerificationMeta(
    'milliseconds',
  );
  @override
  late final GeneratedColumn<int> milliseconds = GeneratedColumn<int>(
    'milliseconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [timestamp, milliseconds];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'hrv_samples';
  @override
  VerificationContext validateIntegrity(
    Insertable<HrvRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('milliseconds')) {
      context.handle(
        _millisecondsMeta,
        milliseconds.isAcceptableOrUnknown(
          data['milliseconds']!,
          _millisecondsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_millisecondsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {timestamp};
  @override
  HrvRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HrvRow(
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      milliseconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}milliseconds'],
      )!,
    );
  }

  @override
  $HrvSamplesTable createAlias(String alias) {
    return $HrvSamplesTable(attachedDatabase, alias);
  }
}

class HrvRow extends DataClass implements Insertable<HrvRow> {
  final DateTime timestamp;
  final int milliseconds;
  const HrvRow({required this.timestamp, required this.milliseconds});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['milliseconds'] = Variable<int>(milliseconds);
    return map;
  }

  HrvSamplesCompanion toCompanion(bool nullToAbsent) {
    return HrvSamplesCompanion(
      timestamp: Value(timestamp),
      milliseconds: Value(milliseconds),
    );
  }

  factory HrvRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HrvRow(
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      milliseconds: serializer.fromJson<int>(json['milliseconds']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'milliseconds': serializer.toJson<int>(milliseconds),
    };
  }

  HrvRow copyWith({DateTime? timestamp, int? milliseconds}) => HrvRow(
    timestamp: timestamp ?? this.timestamp,
    milliseconds: milliseconds ?? this.milliseconds,
  );
  HrvRow copyWithCompanion(HrvSamplesCompanion data) {
    return HrvRow(
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      milliseconds: data.milliseconds.present
          ? data.milliseconds.value
          : this.milliseconds,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HrvRow(')
          ..write('timestamp: $timestamp, ')
          ..write('milliseconds: $milliseconds')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(timestamp, milliseconds);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HrvRow &&
          other.timestamp == this.timestamp &&
          other.milliseconds == this.milliseconds);
}

class HrvSamplesCompanion extends UpdateCompanion<HrvRow> {
  final Value<DateTime> timestamp;
  final Value<int> milliseconds;
  final Value<int> rowid;
  const HrvSamplesCompanion({
    this.timestamp = const Value.absent(),
    this.milliseconds = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HrvSamplesCompanion.insert({
    required DateTime timestamp,
    required int milliseconds,
    this.rowid = const Value.absent(),
  }) : timestamp = Value(timestamp),
       milliseconds = Value(milliseconds);
  static Insertable<HrvRow> custom({
    Expression<DateTime>? timestamp,
    Expression<int>? milliseconds,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (timestamp != null) 'timestamp': timestamp,
      if (milliseconds != null) 'milliseconds': milliseconds,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HrvSamplesCompanion copyWith({
    Value<DateTime>? timestamp,
    Value<int>? milliseconds,
    Value<int>? rowid,
  }) {
    return HrvSamplesCompanion(
      timestamp: timestamp ?? this.timestamp,
      milliseconds: milliseconds ?? this.milliseconds,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (milliseconds.present) {
      map['milliseconds'] = Variable<int>(milliseconds.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HrvSamplesCompanion(')
          ..write('timestamp: $timestamp, ')
          ..write('milliseconds: $milliseconds, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StressSamplesTable extends StressSamples
    with TableInfo<$StressSamplesTable, StressRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StressSamplesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<int> value = GeneratedColumn<int>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [timestamp, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stress_samples';
  @override
  VerificationContext validateIntegrity(
    Insertable<StressRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {timestamp};
  @override
  StressRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StressRow(
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $StressSamplesTable createAlias(String alias) {
    return $StressSamplesTable(attachedDatabase, alias);
  }
}

class StressRow extends DataClass implements Insertable<StressRow> {
  final DateTime timestamp;
  final int value;
  const StressRow({required this.timestamp, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['value'] = Variable<int>(value);
    return map;
  }

  StressSamplesCompanion toCompanion(bool nullToAbsent) {
    return StressSamplesCompanion(
      timestamp: Value(timestamp),
      value: Value(value),
    );
  }

  factory StressRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StressRow(
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      value: serializer.fromJson<int>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'value': serializer.toJson<int>(value),
    };
  }

  StressRow copyWith({DateTime? timestamp, int? value}) => StressRow(
    timestamp: timestamp ?? this.timestamp,
    value: value ?? this.value,
  );
  StressRow copyWithCompanion(StressSamplesCompanion data) {
    return StressRow(
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StressRow(')
          ..write('timestamp: $timestamp, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(timestamp, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StressRow &&
          other.timestamp == this.timestamp &&
          other.value == this.value);
}

class StressSamplesCompanion extends UpdateCompanion<StressRow> {
  final Value<DateTime> timestamp;
  final Value<int> value;
  final Value<int> rowid;
  const StressSamplesCompanion({
    this.timestamp = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StressSamplesCompanion.insert({
    required DateTime timestamp,
    required int value,
    this.rowid = const Value.absent(),
  }) : timestamp = Value(timestamp),
       value = Value(value);
  static Insertable<StressRow> custom({
    Expression<DateTime>? timestamp,
    Expression<int>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (timestamp != null) 'timestamp': timestamp,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StressSamplesCompanion copyWith({
    Value<DateTime>? timestamp,
    Value<int>? value,
    Value<int>? rowid,
  }) {
    return StressSamplesCompanion(
      timestamp: timestamp ?? this.timestamp,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (value.present) {
      map['value'] = Variable<int>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StressSamplesCompanion(')
          ..write('timestamp: $timestamp, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TemperatureSamplesTable extends TemperatureSamples
    with TableInfo<$TemperatureSamplesTable, TemperatureRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TemperatureSamplesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _celsiusMeta = const VerificationMeta(
    'celsius',
  );
  @override
  late final GeneratedColumn<double> celsius = GeneratedColumn<double>(
    'celsius',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [timestamp, celsius];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'temperature_samples';
  @override
  VerificationContext validateIntegrity(
    Insertable<TemperatureRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('celsius')) {
      context.handle(
        _celsiusMeta,
        celsius.isAcceptableOrUnknown(data['celsius']!, _celsiusMeta),
      );
    } else if (isInserting) {
      context.missing(_celsiusMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {timestamp};
  @override
  TemperatureRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TemperatureRow(
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      celsius: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}celsius'],
      )!,
    );
  }

  @override
  $TemperatureSamplesTable createAlias(String alias) {
    return $TemperatureSamplesTable(attachedDatabase, alias);
  }
}

class TemperatureRow extends DataClass implements Insertable<TemperatureRow> {
  final DateTime timestamp;
  final double celsius;
  const TemperatureRow({required this.timestamp, required this.celsius});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['celsius'] = Variable<double>(celsius);
    return map;
  }

  TemperatureSamplesCompanion toCompanion(bool nullToAbsent) {
    return TemperatureSamplesCompanion(
      timestamp: Value(timestamp),
      celsius: Value(celsius),
    );
  }

  factory TemperatureRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TemperatureRow(
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      celsius: serializer.fromJson<double>(json['celsius']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'celsius': serializer.toJson<double>(celsius),
    };
  }

  TemperatureRow copyWith({DateTime? timestamp, double? celsius}) =>
      TemperatureRow(
        timestamp: timestamp ?? this.timestamp,
        celsius: celsius ?? this.celsius,
      );
  TemperatureRow copyWithCompanion(TemperatureSamplesCompanion data) {
    return TemperatureRow(
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      celsius: data.celsius.present ? data.celsius.value : this.celsius,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TemperatureRow(')
          ..write('timestamp: $timestamp, ')
          ..write('celsius: $celsius')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(timestamp, celsius);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TemperatureRow &&
          other.timestamp == this.timestamp &&
          other.celsius == this.celsius);
}

class TemperatureSamplesCompanion extends UpdateCompanion<TemperatureRow> {
  final Value<DateTime> timestamp;
  final Value<double> celsius;
  final Value<int> rowid;
  const TemperatureSamplesCompanion({
    this.timestamp = const Value.absent(),
    this.celsius = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TemperatureSamplesCompanion.insert({
    required DateTime timestamp,
    required double celsius,
    this.rowid = const Value.absent(),
  }) : timestamp = Value(timestamp),
       celsius = Value(celsius);
  static Insertable<TemperatureRow> custom({
    Expression<DateTime>? timestamp,
    Expression<double>? celsius,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (timestamp != null) 'timestamp': timestamp,
      if (celsius != null) 'celsius': celsius,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TemperatureSamplesCompanion copyWith({
    Value<DateTime>? timestamp,
    Value<double>? celsius,
    Value<int>? rowid,
  }) {
    return TemperatureSamplesCompanion(
      timestamp: timestamp ?? this.timestamp,
      celsius: celsius ?? this.celsius,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (celsius.present) {
      map['celsius'] = Variable<double>(celsius.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TemperatureSamplesCompanion(')
          ..write('timestamp: $timestamp, ')
          ..write('celsius: $celsius, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActivityIntervalsTable extends ActivityIntervals
    with TableInfo<$ActivityIntervalsTable, ActivityIntervalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActivityIntervalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stepsMeta = const VerificationMeta('steps');
  @override
  late final GeneratedColumn<int> steps = GeneratedColumn<int>(
    'steps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _caloriesMeta = const VerificationMeta(
    'calories',
  );
  @override
  late final GeneratedColumn<int> calories = GeneratedColumn<int>(
    'calories',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _distanceMetersMeta = const VerificationMeta(
    'distanceMeters',
  );
  @override
  late final GeneratedColumn<int> distanceMeters = GeneratedColumn<int>(
    'distance_meters',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    timestamp,
    steps,
    calories,
    distanceMeters,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'activity_intervals';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActivityIntervalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('steps')) {
      context.handle(
        _stepsMeta,
        steps.isAcceptableOrUnknown(data['steps']!, _stepsMeta),
      );
    } else if (isInserting) {
      context.missing(_stepsMeta);
    }
    if (data.containsKey('calories')) {
      context.handle(
        _caloriesMeta,
        calories.isAcceptableOrUnknown(data['calories']!, _caloriesMeta),
      );
    } else if (isInserting) {
      context.missing(_caloriesMeta);
    }
    if (data.containsKey('distance_meters')) {
      context.handle(
        _distanceMetersMeta,
        distanceMeters.isAcceptableOrUnknown(
          data['distance_meters']!,
          _distanceMetersMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_distanceMetersMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {timestamp};
  @override
  ActivityIntervalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActivityIntervalRow(
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      steps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}steps'],
      )!,
      calories: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}calories'],
      )!,
      distanceMeters: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}distance_meters'],
      )!,
    );
  }

  @override
  $ActivityIntervalsTable createAlias(String alias) {
    return $ActivityIntervalsTable(attachedDatabase, alias);
  }
}

class ActivityIntervalRow extends DataClass
    implements Insertable<ActivityIntervalRow> {
  final DateTime timestamp;
  final int steps;
  final int calories;
  final int distanceMeters;
  const ActivityIntervalRow({
    required this.timestamp,
    required this.steps,
    required this.calories,
    required this.distanceMeters,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['steps'] = Variable<int>(steps);
    map['calories'] = Variable<int>(calories);
    map['distance_meters'] = Variable<int>(distanceMeters);
    return map;
  }

  ActivityIntervalsCompanion toCompanion(bool nullToAbsent) {
    return ActivityIntervalsCompanion(
      timestamp: Value(timestamp),
      steps: Value(steps),
      calories: Value(calories),
      distanceMeters: Value(distanceMeters),
    );
  }

  factory ActivityIntervalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActivityIntervalRow(
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      steps: serializer.fromJson<int>(json['steps']),
      calories: serializer.fromJson<int>(json['calories']),
      distanceMeters: serializer.fromJson<int>(json['distanceMeters']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'steps': serializer.toJson<int>(steps),
      'calories': serializer.toJson<int>(calories),
      'distanceMeters': serializer.toJson<int>(distanceMeters),
    };
  }

  ActivityIntervalRow copyWith({
    DateTime? timestamp,
    int? steps,
    int? calories,
    int? distanceMeters,
  }) => ActivityIntervalRow(
    timestamp: timestamp ?? this.timestamp,
    steps: steps ?? this.steps,
    calories: calories ?? this.calories,
    distanceMeters: distanceMeters ?? this.distanceMeters,
  );
  ActivityIntervalRow copyWithCompanion(ActivityIntervalsCompanion data) {
    return ActivityIntervalRow(
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      steps: data.steps.present ? data.steps.value : this.steps,
      calories: data.calories.present ? data.calories.value : this.calories,
      distanceMeters: data.distanceMeters.present
          ? data.distanceMeters.value
          : this.distanceMeters,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActivityIntervalRow(')
          ..write('timestamp: $timestamp, ')
          ..write('steps: $steps, ')
          ..write('calories: $calories, ')
          ..write('distanceMeters: $distanceMeters')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(timestamp, steps, calories, distanceMeters);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActivityIntervalRow &&
          other.timestamp == this.timestamp &&
          other.steps == this.steps &&
          other.calories == this.calories &&
          other.distanceMeters == this.distanceMeters);
}

class ActivityIntervalsCompanion extends UpdateCompanion<ActivityIntervalRow> {
  final Value<DateTime> timestamp;
  final Value<int> steps;
  final Value<int> calories;
  final Value<int> distanceMeters;
  final Value<int> rowid;
  const ActivityIntervalsCompanion({
    this.timestamp = const Value.absent(),
    this.steps = const Value.absent(),
    this.calories = const Value.absent(),
    this.distanceMeters = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActivityIntervalsCompanion.insert({
    required DateTime timestamp,
    required int steps,
    required int calories,
    required int distanceMeters,
    this.rowid = const Value.absent(),
  }) : timestamp = Value(timestamp),
       steps = Value(steps),
       calories = Value(calories),
       distanceMeters = Value(distanceMeters);
  static Insertable<ActivityIntervalRow> custom({
    Expression<DateTime>? timestamp,
    Expression<int>? steps,
    Expression<int>? calories,
    Expression<int>? distanceMeters,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (timestamp != null) 'timestamp': timestamp,
      if (steps != null) 'steps': steps,
      if (calories != null) 'calories': calories,
      if (distanceMeters != null) 'distance_meters': distanceMeters,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActivityIntervalsCompanion copyWith({
    Value<DateTime>? timestamp,
    Value<int>? steps,
    Value<int>? calories,
    Value<int>? distanceMeters,
    Value<int>? rowid,
  }) {
    return ActivityIntervalsCompanion(
      timestamp: timestamp ?? this.timestamp,
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (steps.present) {
      map['steps'] = Variable<int>(steps.value);
    }
    if (calories.present) {
      map['calories'] = Variable<int>(calories.value);
    }
    if (distanceMeters.present) {
      map['distance_meters'] = Variable<int>(distanceMeters.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActivityIntervalsCompanion(')
          ..write('timestamp: $timestamp, ')
          ..write('steps: $steps, ')
          ..write('calories: $calories, ')
          ..write('distanceMeters: $distanceMeters, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SleepSessionsTable extends SleepSessions
    with TableInfo<$SleepSessionsTable, SleepSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SleepSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _startMeta = const VerificationMeta('start');
  @override
  late final GeneratedColumn<DateTime> start = GeneratedColumn<DateTime>(
    'start',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMeta = const VerificationMeta('end');
  @override
  late final GeneratedColumn<DateTime> end = GeneratedColumn<DateTime>(
    'end',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nightMeta = const VerificationMeta('night');
  @override
  late final GeneratedColumn<DateTime> night = GeneratedColumn<DateTime>(
    'night',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _asleepMinutesMeta = const VerificationMeta(
    'asleepMinutes',
  );
  @override
  late final GeneratedColumn<int> asleepMinutes = GeneratedColumn<int>(
    'asleep_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inBedMinutesMeta = const VerificationMeta(
    'inBedMinutes',
  );
  @override
  late final GeneratedColumn<int> inBedMinutes = GeneratedColumn<int>(
    'in_bed_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deepMinutesMeta = const VerificationMeta(
    'deepMinutes',
  );
  @override
  late final GeneratedColumn<int> deepMinutes = GeneratedColumn<int>(
    'deep_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lightMinutesMeta = const VerificationMeta(
    'lightMinutes',
  );
  @override
  late final GeneratedColumn<int> lightMinutes = GeneratedColumn<int>(
    'light_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remMinutesMeta = const VerificationMeta(
    'remMinutes',
  );
  @override
  late final GeneratedColumn<int> remMinutes = GeneratedColumn<int>(
    'rem_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _awakeMinutesMeta = const VerificationMeta(
    'awakeMinutes',
  );
  @override
  late final GeneratedColumn<int> awakeMinutes = GeneratedColumn<int>(
    'awake_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latencyMinutesMeta = const VerificationMeta(
    'latencyMinutes',
  );
  @override
  late final GeneratedColumn<int> latencyMinutes = GeneratedColumn<int>(
    'latency_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wakeEpisodesMeta = const VerificationMeta(
    'wakeEpisodes',
  );
  @override
  late final GeneratedColumn<int> wakeEpisodes = GeneratedColumn<int>(
    'wake_episodes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    start,
    end,
    night,
    asleepMinutes,
    inBedMinutes,
    deepMinutes,
    lightMinutes,
    remMinutes,
    awakeMinutes,
    latencyMinutes,
    wakeEpisodes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sleep_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SleepSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('start')) {
      context.handle(
        _startMeta,
        start.isAcceptableOrUnknown(data['start']!, _startMeta),
      );
    } else if (isInserting) {
      context.missing(_startMeta);
    }
    if (data.containsKey('end')) {
      context.handle(
        _endMeta,
        end.isAcceptableOrUnknown(data['end']!, _endMeta),
      );
    } else if (isInserting) {
      context.missing(_endMeta);
    }
    if (data.containsKey('night')) {
      context.handle(
        _nightMeta,
        night.isAcceptableOrUnknown(data['night']!, _nightMeta),
      );
    } else if (isInserting) {
      context.missing(_nightMeta);
    }
    if (data.containsKey('asleep_minutes')) {
      context.handle(
        _asleepMinutesMeta,
        asleepMinutes.isAcceptableOrUnknown(
          data['asleep_minutes']!,
          _asleepMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_asleepMinutesMeta);
    }
    if (data.containsKey('in_bed_minutes')) {
      context.handle(
        _inBedMinutesMeta,
        inBedMinutes.isAcceptableOrUnknown(
          data['in_bed_minutes']!,
          _inBedMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_inBedMinutesMeta);
    }
    if (data.containsKey('deep_minutes')) {
      context.handle(
        _deepMinutesMeta,
        deepMinutes.isAcceptableOrUnknown(
          data['deep_minutes']!,
          _deepMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_deepMinutesMeta);
    }
    if (data.containsKey('light_minutes')) {
      context.handle(
        _lightMinutesMeta,
        lightMinutes.isAcceptableOrUnknown(
          data['light_minutes']!,
          _lightMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lightMinutesMeta);
    }
    if (data.containsKey('rem_minutes')) {
      context.handle(
        _remMinutesMeta,
        remMinutes.isAcceptableOrUnknown(data['rem_minutes']!, _remMinutesMeta),
      );
    } else if (isInserting) {
      context.missing(_remMinutesMeta);
    }
    if (data.containsKey('awake_minutes')) {
      context.handle(
        _awakeMinutesMeta,
        awakeMinutes.isAcceptableOrUnknown(
          data['awake_minutes']!,
          _awakeMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_awakeMinutesMeta);
    }
    if (data.containsKey('latency_minutes')) {
      context.handle(
        _latencyMinutesMeta,
        latencyMinutes.isAcceptableOrUnknown(
          data['latency_minutes']!,
          _latencyMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_latencyMinutesMeta);
    }
    if (data.containsKey('wake_episodes')) {
      context.handle(
        _wakeEpisodesMeta,
        wakeEpisodes.isAcceptableOrUnknown(
          data['wake_episodes']!,
          _wakeEpisodesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_wakeEpisodesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {start};
  @override
  SleepSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SleepSessionRow(
      start: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start'],
      )!,
      end: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end'],
      )!,
      night: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}night'],
      )!,
      asleepMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}asleep_minutes'],
      )!,
      inBedMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}in_bed_minutes'],
      )!,
      deepMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deep_minutes'],
      )!,
      lightMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}light_minutes'],
      )!,
      remMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rem_minutes'],
      )!,
      awakeMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}awake_minutes'],
      )!,
      latencyMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}latency_minutes'],
      )!,
      wakeEpisodes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wake_episodes'],
      )!,
    );
  }

  @override
  $SleepSessionsTable createAlias(String alias) {
    return $SleepSessionsTable(attachedDatabase, alias);
  }
}

class SleepSessionRow extends DataClass implements Insertable<SleepSessionRow> {
  final DateTime start;
  final DateTime end;

  /// The morning you woke up — the day this night is filed under.
  final DateTime night;
  final int asleepMinutes;
  final int inBedMinutes;
  final int deepMinutes;
  final int lightMinutes;
  final int remMinutes;
  final int awakeMinutes;
  final int latencyMinutes;
  final int wakeEpisodes;
  const SleepSessionRow({
    required this.start,
    required this.end,
    required this.night,
    required this.asleepMinutes,
    required this.inBedMinutes,
    required this.deepMinutes,
    required this.lightMinutes,
    required this.remMinutes,
    required this.awakeMinutes,
    required this.latencyMinutes,
    required this.wakeEpisodes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['start'] = Variable<DateTime>(start);
    map['end'] = Variable<DateTime>(end);
    map['night'] = Variable<DateTime>(night);
    map['asleep_minutes'] = Variable<int>(asleepMinutes);
    map['in_bed_minutes'] = Variable<int>(inBedMinutes);
    map['deep_minutes'] = Variable<int>(deepMinutes);
    map['light_minutes'] = Variable<int>(lightMinutes);
    map['rem_minutes'] = Variable<int>(remMinutes);
    map['awake_minutes'] = Variable<int>(awakeMinutes);
    map['latency_minutes'] = Variable<int>(latencyMinutes);
    map['wake_episodes'] = Variable<int>(wakeEpisodes);
    return map;
  }

  SleepSessionsCompanion toCompanion(bool nullToAbsent) {
    return SleepSessionsCompanion(
      start: Value(start),
      end: Value(end),
      night: Value(night),
      asleepMinutes: Value(asleepMinutes),
      inBedMinutes: Value(inBedMinutes),
      deepMinutes: Value(deepMinutes),
      lightMinutes: Value(lightMinutes),
      remMinutes: Value(remMinutes),
      awakeMinutes: Value(awakeMinutes),
      latencyMinutes: Value(latencyMinutes),
      wakeEpisodes: Value(wakeEpisodes),
    );
  }

  factory SleepSessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SleepSessionRow(
      start: serializer.fromJson<DateTime>(json['start']),
      end: serializer.fromJson<DateTime>(json['end']),
      night: serializer.fromJson<DateTime>(json['night']),
      asleepMinutes: serializer.fromJson<int>(json['asleepMinutes']),
      inBedMinutes: serializer.fromJson<int>(json['inBedMinutes']),
      deepMinutes: serializer.fromJson<int>(json['deepMinutes']),
      lightMinutes: serializer.fromJson<int>(json['lightMinutes']),
      remMinutes: serializer.fromJson<int>(json['remMinutes']),
      awakeMinutes: serializer.fromJson<int>(json['awakeMinutes']),
      latencyMinutes: serializer.fromJson<int>(json['latencyMinutes']),
      wakeEpisodes: serializer.fromJson<int>(json['wakeEpisodes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'start': serializer.toJson<DateTime>(start),
      'end': serializer.toJson<DateTime>(end),
      'night': serializer.toJson<DateTime>(night),
      'asleepMinutes': serializer.toJson<int>(asleepMinutes),
      'inBedMinutes': serializer.toJson<int>(inBedMinutes),
      'deepMinutes': serializer.toJson<int>(deepMinutes),
      'lightMinutes': serializer.toJson<int>(lightMinutes),
      'remMinutes': serializer.toJson<int>(remMinutes),
      'awakeMinutes': serializer.toJson<int>(awakeMinutes),
      'latencyMinutes': serializer.toJson<int>(latencyMinutes),
      'wakeEpisodes': serializer.toJson<int>(wakeEpisodes),
    };
  }

  SleepSessionRow copyWith({
    DateTime? start,
    DateTime? end,
    DateTime? night,
    int? asleepMinutes,
    int? inBedMinutes,
    int? deepMinutes,
    int? lightMinutes,
    int? remMinutes,
    int? awakeMinutes,
    int? latencyMinutes,
    int? wakeEpisodes,
  }) => SleepSessionRow(
    start: start ?? this.start,
    end: end ?? this.end,
    night: night ?? this.night,
    asleepMinutes: asleepMinutes ?? this.asleepMinutes,
    inBedMinutes: inBedMinutes ?? this.inBedMinutes,
    deepMinutes: deepMinutes ?? this.deepMinutes,
    lightMinutes: lightMinutes ?? this.lightMinutes,
    remMinutes: remMinutes ?? this.remMinutes,
    awakeMinutes: awakeMinutes ?? this.awakeMinutes,
    latencyMinutes: latencyMinutes ?? this.latencyMinutes,
    wakeEpisodes: wakeEpisodes ?? this.wakeEpisodes,
  );
  SleepSessionRow copyWithCompanion(SleepSessionsCompanion data) {
    return SleepSessionRow(
      start: data.start.present ? data.start.value : this.start,
      end: data.end.present ? data.end.value : this.end,
      night: data.night.present ? data.night.value : this.night,
      asleepMinutes: data.asleepMinutes.present
          ? data.asleepMinutes.value
          : this.asleepMinutes,
      inBedMinutes: data.inBedMinutes.present
          ? data.inBedMinutes.value
          : this.inBedMinutes,
      deepMinutes: data.deepMinutes.present
          ? data.deepMinutes.value
          : this.deepMinutes,
      lightMinutes: data.lightMinutes.present
          ? data.lightMinutes.value
          : this.lightMinutes,
      remMinutes: data.remMinutes.present
          ? data.remMinutes.value
          : this.remMinutes,
      awakeMinutes: data.awakeMinutes.present
          ? data.awakeMinutes.value
          : this.awakeMinutes,
      latencyMinutes: data.latencyMinutes.present
          ? data.latencyMinutes.value
          : this.latencyMinutes,
      wakeEpisodes: data.wakeEpisodes.present
          ? data.wakeEpisodes.value
          : this.wakeEpisodes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SleepSessionRow(')
          ..write('start: $start, ')
          ..write('end: $end, ')
          ..write('night: $night, ')
          ..write('asleepMinutes: $asleepMinutes, ')
          ..write('inBedMinutes: $inBedMinutes, ')
          ..write('deepMinutes: $deepMinutes, ')
          ..write('lightMinutes: $lightMinutes, ')
          ..write('remMinutes: $remMinutes, ')
          ..write('awakeMinutes: $awakeMinutes, ')
          ..write('latencyMinutes: $latencyMinutes, ')
          ..write('wakeEpisodes: $wakeEpisodes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    start,
    end,
    night,
    asleepMinutes,
    inBedMinutes,
    deepMinutes,
    lightMinutes,
    remMinutes,
    awakeMinutes,
    latencyMinutes,
    wakeEpisodes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SleepSessionRow &&
          other.start == this.start &&
          other.end == this.end &&
          other.night == this.night &&
          other.asleepMinutes == this.asleepMinutes &&
          other.inBedMinutes == this.inBedMinutes &&
          other.deepMinutes == this.deepMinutes &&
          other.lightMinutes == this.lightMinutes &&
          other.remMinutes == this.remMinutes &&
          other.awakeMinutes == this.awakeMinutes &&
          other.latencyMinutes == this.latencyMinutes &&
          other.wakeEpisodes == this.wakeEpisodes);
}

class SleepSessionsCompanion extends UpdateCompanion<SleepSessionRow> {
  final Value<DateTime> start;
  final Value<DateTime> end;
  final Value<DateTime> night;
  final Value<int> asleepMinutes;
  final Value<int> inBedMinutes;
  final Value<int> deepMinutes;
  final Value<int> lightMinutes;
  final Value<int> remMinutes;
  final Value<int> awakeMinutes;
  final Value<int> latencyMinutes;
  final Value<int> wakeEpisodes;
  final Value<int> rowid;
  const SleepSessionsCompanion({
    this.start = const Value.absent(),
    this.end = const Value.absent(),
    this.night = const Value.absent(),
    this.asleepMinutes = const Value.absent(),
    this.inBedMinutes = const Value.absent(),
    this.deepMinutes = const Value.absent(),
    this.lightMinutes = const Value.absent(),
    this.remMinutes = const Value.absent(),
    this.awakeMinutes = const Value.absent(),
    this.latencyMinutes = const Value.absent(),
    this.wakeEpisodes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SleepSessionsCompanion.insert({
    required DateTime start,
    required DateTime end,
    required DateTime night,
    required int asleepMinutes,
    required int inBedMinutes,
    required int deepMinutes,
    required int lightMinutes,
    required int remMinutes,
    required int awakeMinutes,
    required int latencyMinutes,
    required int wakeEpisodes,
    this.rowid = const Value.absent(),
  }) : start = Value(start),
       end = Value(end),
       night = Value(night),
       asleepMinutes = Value(asleepMinutes),
       inBedMinutes = Value(inBedMinutes),
       deepMinutes = Value(deepMinutes),
       lightMinutes = Value(lightMinutes),
       remMinutes = Value(remMinutes),
       awakeMinutes = Value(awakeMinutes),
       latencyMinutes = Value(latencyMinutes),
       wakeEpisodes = Value(wakeEpisodes);
  static Insertable<SleepSessionRow> custom({
    Expression<DateTime>? start,
    Expression<DateTime>? end,
    Expression<DateTime>? night,
    Expression<int>? asleepMinutes,
    Expression<int>? inBedMinutes,
    Expression<int>? deepMinutes,
    Expression<int>? lightMinutes,
    Expression<int>? remMinutes,
    Expression<int>? awakeMinutes,
    Expression<int>? latencyMinutes,
    Expression<int>? wakeEpisodes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (start != null) 'start': start,
      if (end != null) 'end': end,
      if (night != null) 'night': night,
      if (asleepMinutes != null) 'asleep_minutes': asleepMinutes,
      if (inBedMinutes != null) 'in_bed_minutes': inBedMinutes,
      if (deepMinutes != null) 'deep_minutes': deepMinutes,
      if (lightMinutes != null) 'light_minutes': lightMinutes,
      if (remMinutes != null) 'rem_minutes': remMinutes,
      if (awakeMinutes != null) 'awake_minutes': awakeMinutes,
      if (latencyMinutes != null) 'latency_minutes': latencyMinutes,
      if (wakeEpisodes != null) 'wake_episodes': wakeEpisodes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SleepSessionsCompanion copyWith({
    Value<DateTime>? start,
    Value<DateTime>? end,
    Value<DateTime>? night,
    Value<int>? asleepMinutes,
    Value<int>? inBedMinutes,
    Value<int>? deepMinutes,
    Value<int>? lightMinutes,
    Value<int>? remMinutes,
    Value<int>? awakeMinutes,
    Value<int>? latencyMinutes,
    Value<int>? wakeEpisodes,
    Value<int>? rowid,
  }) {
    return SleepSessionsCompanion(
      start: start ?? this.start,
      end: end ?? this.end,
      night: night ?? this.night,
      asleepMinutes: asleepMinutes ?? this.asleepMinutes,
      inBedMinutes: inBedMinutes ?? this.inBedMinutes,
      deepMinutes: deepMinutes ?? this.deepMinutes,
      lightMinutes: lightMinutes ?? this.lightMinutes,
      remMinutes: remMinutes ?? this.remMinutes,
      awakeMinutes: awakeMinutes ?? this.awakeMinutes,
      latencyMinutes: latencyMinutes ?? this.latencyMinutes,
      wakeEpisodes: wakeEpisodes ?? this.wakeEpisodes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (start.present) {
      map['start'] = Variable<DateTime>(start.value);
    }
    if (end.present) {
      map['end'] = Variable<DateTime>(end.value);
    }
    if (night.present) {
      map['night'] = Variable<DateTime>(night.value);
    }
    if (asleepMinutes.present) {
      map['asleep_minutes'] = Variable<int>(asleepMinutes.value);
    }
    if (inBedMinutes.present) {
      map['in_bed_minutes'] = Variable<int>(inBedMinutes.value);
    }
    if (deepMinutes.present) {
      map['deep_minutes'] = Variable<int>(deepMinutes.value);
    }
    if (lightMinutes.present) {
      map['light_minutes'] = Variable<int>(lightMinutes.value);
    }
    if (remMinutes.present) {
      map['rem_minutes'] = Variable<int>(remMinutes.value);
    }
    if (awakeMinutes.present) {
      map['awake_minutes'] = Variable<int>(awakeMinutes.value);
    }
    if (latencyMinutes.present) {
      map['latency_minutes'] = Variable<int>(latencyMinutes.value);
    }
    if (wakeEpisodes.present) {
      map['wake_episodes'] = Variable<int>(wakeEpisodes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SleepSessionsCompanion(')
          ..write('start: $start, ')
          ..write('end: $end, ')
          ..write('night: $night, ')
          ..write('asleepMinutes: $asleepMinutes, ')
          ..write('inBedMinutes: $inBedMinutes, ')
          ..write('deepMinutes: $deepMinutes, ')
          ..write('lightMinutes: $lightMinutes, ')
          ..write('remMinutes: $remMinutes, ')
          ..write('awakeMinutes: $awakeMinutes, ')
          ..write('latencyMinutes: $latencyMinutes, ')
          ..write('wakeEpisodes: $wakeEpisodes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SleepStageSegmentsTable extends SleepStageSegments
    with TableInfo<$SleepStageSegmentsTable, SleepStageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SleepStageSegmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionStartMeta = const VerificationMeta(
    'sessionStart',
  );
  @override
  late final GeneratedColumn<DateTime> sessionStart = GeneratedColumn<DateTime>(
    'session_start',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stageMeta = const VerificationMeta('stage');
  @override
  late final GeneratedColumn<int> stage = GeneratedColumn<int>(
    'stage',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minutesMeta = const VerificationMeta(
    'minutes',
  );
  @override
  late final GeneratedColumn<int> minutes = GeneratedColumn<int>(
    'minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    timestamp,
    sessionStart,
    stage,
    minutes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sleep_stage_segments';
  @override
  VerificationContext validateIntegrity(
    Insertable<SleepStageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('session_start')) {
      context.handle(
        _sessionStartMeta,
        sessionStart.isAcceptableOrUnknown(
          data['session_start']!,
          _sessionStartMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionStartMeta);
    }
    if (data.containsKey('stage')) {
      context.handle(
        _stageMeta,
        stage.isAcceptableOrUnknown(data['stage']!, _stageMeta),
      );
    } else if (isInserting) {
      context.missing(_stageMeta);
    }
    if (data.containsKey('minutes')) {
      context.handle(
        _minutesMeta,
        minutes.isAcceptableOrUnknown(data['minutes']!, _minutesMeta),
      );
    } else if (isInserting) {
      context.missing(_minutesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {timestamp};
  @override
  SleepStageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SleepStageRow(
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      sessionStart: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}session_start'],
      )!,
      stage: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stage'],
      )!,
      minutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minutes'],
      )!,
    );
  }

  @override
  $SleepStageSegmentsTable createAlias(String alias) {
    return $SleepStageSegmentsTable(attachedDatabase, alias);
  }
}

class SleepStageRow extends DataClass implements Insertable<SleepStageRow> {
  final DateTime timestamp;
  final DateTime sessionStart;
  final int stage;
  final int minutes;
  const SleepStageRow({
    required this.timestamp,
    required this.sessionStart,
    required this.stage,
    required this.minutes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['session_start'] = Variable<DateTime>(sessionStart);
    map['stage'] = Variable<int>(stage);
    map['minutes'] = Variable<int>(minutes);
    return map;
  }

  SleepStageSegmentsCompanion toCompanion(bool nullToAbsent) {
    return SleepStageSegmentsCompanion(
      timestamp: Value(timestamp),
      sessionStart: Value(sessionStart),
      stage: Value(stage),
      minutes: Value(minutes),
    );
  }

  factory SleepStageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SleepStageRow(
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      sessionStart: serializer.fromJson<DateTime>(json['sessionStart']),
      stage: serializer.fromJson<int>(json['stage']),
      minutes: serializer.fromJson<int>(json['minutes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'sessionStart': serializer.toJson<DateTime>(sessionStart),
      'stage': serializer.toJson<int>(stage),
      'minutes': serializer.toJson<int>(minutes),
    };
  }

  SleepStageRow copyWith({
    DateTime? timestamp,
    DateTime? sessionStart,
    int? stage,
    int? minutes,
  }) => SleepStageRow(
    timestamp: timestamp ?? this.timestamp,
    sessionStart: sessionStart ?? this.sessionStart,
    stage: stage ?? this.stage,
    minutes: minutes ?? this.minutes,
  );
  SleepStageRow copyWithCompanion(SleepStageSegmentsCompanion data) {
    return SleepStageRow(
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      sessionStart: data.sessionStart.present
          ? data.sessionStart.value
          : this.sessionStart,
      stage: data.stage.present ? data.stage.value : this.stage,
      minutes: data.minutes.present ? data.minutes.value : this.minutes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SleepStageRow(')
          ..write('timestamp: $timestamp, ')
          ..write('sessionStart: $sessionStart, ')
          ..write('stage: $stage, ')
          ..write('minutes: $minutes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(timestamp, sessionStart, stage, minutes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SleepStageRow &&
          other.timestamp == this.timestamp &&
          other.sessionStart == this.sessionStart &&
          other.stage == this.stage &&
          other.minutes == this.minutes);
}

class SleepStageSegmentsCompanion extends UpdateCompanion<SleepStageRow> {
  final Value<DateTime> timestamp;
  final Value<DateTime> sessionStart;
  final Value<int> stage;
  final Value<int> minutes;
  final Value<int> rowid;
  const SleepStageSegmentsCompanion({
    this.timestamp = const Value.absent(),
    this.sessionStart = const Value.absent(),
    this.stage = const Value.absent(),
    this.minutes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SleepStageSegmentsCompanion.insert({
    required DateTime timestamp,
    required DateTime sessionStart,
    required int stage,
    required int minutes,
    this.rowid = const Value.absent(),
  }) : timestamp = Value(timestamp),
       sessionStart = Value(sessionStart),
       stage = Value(stage),
       minutes = Value(minutes);
  static Insertable<SleepStageRow> custom({
    Expression<DateTime>? timestamp,
    Expression<DateTime>? sessionStart,
    Expression<int>? stage,
    Expression<int>? minutes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (timestamp != null) 'timestamp': timestamp,
      if (sessionStart != null) 'session_start': sessionStart,
      if (stage != null) 'stage': stage,
      if (minutes != null) 'minutes': minutes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SleepStageSegmentsCompanion copyWith({
    Value<DateTime>? timestamp,
    Value<DateTime>? sessionStart,
    Value<int>? stage,
    Value<int>? minutes,
    Value<int>? rowid,
  }) {
    return SleepStageSegmentsCompanion(
      timestamp: timestamp ?? this.timestamp,
      sessionStart: sessionStart ?? this.sessionStart,
      stage: stage ?? this.stage,
      minutes: minutes ?? this.minutes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (sessionStart.present) {
      map['session_start'] = Variable<DateTime>(sessionStart.value);
    }
    if (stage.present) {
      map['stage'] = Variable<int>(stage.value);
    }
    if (minutes.present) {
      map['minutes'] = Variable<int>(minutes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SleepStageSegmentsCompanion(')
          ..write('timestamp: $timestamp, ')
          ..write('sessionStart: $sessionStart, ')
          ..write('stage: $stage, ')
          ..write('minutes: $minutes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DailyScoresTable extends DailyScores
    with TableInfo<$DailyScoresTable, DailyScoreRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyScoresTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _algorithmMeta = const VerificationMeta(
    'algorithm',
  );
  @override
  late final GeneratedColumn<String> algorithm = GeneratedColumn<String>(
    'algorithm',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('legacy-v1'),
  );
  static const VerificationMeta _calculatedAtMeta = const VerificationMeta(
    'calculatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> calculatedAt = GeneratedColumn<DateTime>(
    'calculated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<int> kind = GeneratedColumn<int>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<int> value = GeneratedColumn<int>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _availabilityMeta = const VerificationMeta(
    'availability',
  );
  @override
  late final GeneratedColumn<int> availability = GeneratedColumn<int>(
    'availability',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nightsRecordedMeta = const VerificationMeta(
    'nightsRecorded',
  );
  @override
  late final GeneratedColumn<int> nightsRecorded = GeneratedColumn<int>(
    'nights_recorded',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _summaryMeta = const VerificationMeta(
    'summary',
  );
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _contributorsMeta = const VerificationMeta(
    'contributors',
  );
  @override
  late final GeneratedColumn<String> contributors = GeneratedColumn<String>(
    'contributors',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    algorithm,
    calculatedAt,
    date,
    kind,
    value,
    availability,
    nightsRecorded,
    summary,
    contributors,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_scores';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyScoreRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('algorithm')) {
      context.handle(
        _algorithmMeta,
        algorithm.isAcceptableOrUnknown(data['algorithm']!, _algorithmMeta),
      );
    }
    if (data.containsKey('calculated_at')) {
      context.handle(
        _calculatedAtMeta,
        calculatedAt.isAcceptableOrUnknown(
          data['calculated_at']!,
          _calculatedAtMeta,
        ),
      );
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('availability')) {
      context.handle(
        _availabilityMeta,
        availability.isAcceptableOrUnknown(
          data['availability']!,
          _availabilityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_availabilityMeta);
    }
    if (data.containsKey('nights_recorded')) {
      context.handle(
        _nightsRecordedMeta,
        nightsRecorded.isAcceptableOrUnknown(
          data['nights_recorded']!,
          _nightsRecordedMeta,
        ),
      );
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    }
    if (data.containsKey('contributors')) {
      context.handle(
        _contributorsMeta,
        contributors.isAcceptableOrUnknown(
          data['contributors']!,
          _contributorsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {date, kind};
  @override
  DailyScoreRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyScoreRow(
      algorithm: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}algorithm'],
      )!,
      calculatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}calculated_at'],
      ),
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kind'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}value'],
      )!,
      availability: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}availability'],
      )!,
      nightsRecorded: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}nights_recorded'],
      )!,
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      )!,
      contributors: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contributors'],
      )!,
    );
  }

  @override
  $DailyScoresTable createAlias(String alias) {
    return $DailyScoresTable(attachedDatabase, alias);
  }
}

class DailyScoreRow extends DataClass implements Insertable<DailyScoreRow> {
  final String algorithm;
  final DateTime? calculatedAt;
  final DateTime date;

  /// 0 = readiness, 1 = sleep, 2 = activity.
  final int kind;
  final int value;

  /// 0 = ready, 1 = building baseline, 2 = no data.
  final int availability;
  final int nightsRecorded;
  final String summary;

  /// Contributors serialised as JSON. A score you cannot explain later is a
  /// number, not an insight, so the breakdown is stored with the value.
  final String contributors;
  const DailyScoreRow({
    required this.algorithm,
    this.calculatedAt,
    required this.date,
    required this.kind,
    required this.value,
    required this.availability,
    required this.nightsRecorded,
    required this.summary,
    required this.contributors,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['algorithm'] = Variable<String>(algorithm);
    if (!nullToAbsent || calculatedAt != null) {
      map['calculated_at'] = Variable<DateTime>(calculatedAt);
    }
    map['date'] = Variable<DateTime>(date);
    map['kind'] = Variable<int>(kind);
    map['value'] = Variable<int>(value);
    map['availability'] = Variable<int>(availability);
    map['nights_recorded'] = Variable<int>(nightsRecorded);
    map['summary'] = Variable<String>(summary);
    map['contributors'] = Variable<String>(contributors);
    return map;
  }

  DailyScoresCompanion toCompanion(bool nullToAbsent) {
    return DailyScoresCompanion(
      algorithm: Value(algorithm),
      calculatedAt: calculatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(calculatedAt),
      date: Value(date),
      kind: Value(kind),
      value: Value(value),
      availability: Value(availability),
      nightsRecorded: Value(nightsRecorded),
      summary: Value(summary),
      contributors: Value(contributors),
    );
  }

  factory DailyScoreRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyScoreRow(
      algorithm: serializer.fromJson<String>(json['algorithm']),
      calculatedAt: serializer.fromJson<DateTime?>(json['calculatedAt']),
      date: serializer.fromJson<DateTime>(json['date']),
      kind: serializer.fromJson<int>(json['kind']),
      value: serializer.fromJson<int>(json['value']),
      availability: serializer.fromJson<int>(json['availability']),
      nightsRecorded: serializer.fromJson<int>(json['nightsRecorded']),
      summary: serializer.fromJson<String>(json['summary']),
      contributors: serializer.fromJson<String>(json['contributors']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'algorithm': serializer.toJson<String>(algorithm),
      'calculatedAt': serializer.toJson<DateTime?>(calculatedAt),
      'date': serializer.toJson<DateTime>(date),
      'kind': serializer.toJson<int>(kind),
      'value': serializer.toJson<int>(value),
      'availability': serializer.toJson<int>(availability),
      'nightsRecorded': serializer.toJson<int>(nightsRecorded),
      'summary': serializer.toJson<String>(summary),
      'contributors': serializer.toJson<String>(contributors),
    };
  }

  DailyScoreRow copyWith({
    String? algorithm,
    Value<DateTime?> calculatedAt = const Value.absent(),
    DateTime? date,
    int? kind,
    int? value,
    int? availability,
    int? nightsRecorded,
    String? summary,
    String? contributors,
  }) => DailyScoreRow(
    algorithm: algorithm ?? this.algorithm,
    calculatedAt: calculatedAt.present ? calculatedAt.value : this.calculatedAt,
    date: date ?? this.date,
    kind: kind ?? this.kind,
    value: value ?? this.value,
    availability: availability ?? this.availability,
    nightsRecorded: nightsRecorded ?? this.nightsRecorded,
    summary: summary ?? this.summary,
    contributors: contributors ?? this.contributors,
  );
  DailyScoreRow copyWithCompanion(DailyScoresCompanion data) {
    return DailyScoreRow(
      algorithm: data.algorithm.present ? data.algorithm.value : this.algorithm,
      calculatedAt: data.calculatedAt.present
          ? data.calculatedAt.value
          : this.calculatedAt,
      date: data.date.present ? data.date.value : this.date,
      kind: data.kind.present ? data.kind.value : this.kind,
      value: data.value.present ? data.value.value : this.value,
      availability: data.availability.present
          ? data.availability.value
          : this.availability,
      nightsRecorded: data.nightsRecorded.present
          ? data.nightsRecorded.value
          : this.nightsRecorded,
      summary: data.summary.present ? data.summary.value : this.summary,
      contributors: data.contributors.present
          ? data.contributors.value
          : this.contributors,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyScoreRow(')
          ..write('algorithm: $algorithm, ')
          ..write('calculatedAt: $calculatedAt, ')
          ..write('date: $date, ')
          ..write('kind: $kind, ')
          ..write('value: $value, ')
          ..write('availability: $availability, ')
          ..write('nightsRecorded: $nightsRecorded, ')
          ..write('summary: $summary, ')
          ..write('contributors: $contributors')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    algorithm,
    calculatedAt,
    date,
    kind,
    value,
    availability,
    nightsRecorded,
    summary,
    contributors,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyScoreRow &&
          other.algorithm == this.algorithm &&
          other.calculatedAt == this.calculatedAt &&
          other.date == this.date &&
          other.kind == this.kind &&
          other.value == this.value &&
          other.availability == this.availability &&
          other.nightsRecorded == this.nightsRecorded &&
          other.summary == this.summary &&
          other.contributors == this.contributors);
}

class DailyScoresCompanion extends UpdateCompanion<DailyScoreRow> {
  final Value<String> algorithm;
  final Value<DateTime?> calculatedAt;
  final Value<DateTime> date;
  final Value<int> kind;
  final Value<int> value;
  final Value<int> availability;
  final Value<int> nightsRecorded;
  final Value<String> summary;
  final Value<String> contributors;
  final Value<int> rowid;
  const DailyScoresCompanion({
    this.algorithm = const Value.absent(),
    this.calculatedAt = const Value.absent(),
    this.date = const Value.absent(),
    this.kind = const Value.absent(),
    this.value = const Value.absent(),
    this.availability = const Value.absent(),
    this.nightsRecorded = const Value.absent(),
    this.summary = const Value.absent(),
    this.contributors = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailyScoresCompanion.insert({
    this.algorithm = const Value.absent(),
    this.calculatedAt = const Value.absent(),
    required DateTime date,
    required int kind,
    required int value,
    required int availability,
    this.nightsRecorded = const Value.absent(),
    this.summary = const Value.absent(),
    this.contributors = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : date = Value(date),
       kind = Value(kind),
       value = Value(value),
       availability = Value(availability);
  static Insertable<DailyScoreRow> custom({
    Expression<String>? algorithm,
    Expression<DateTime>? calculatedAt,
    Expression<DateTime>? date,
    Expression<int>? kind,
    Expression<int>? value,
    Expression<int>? availability,
    Expression<int>? nightsRecorded,
    Expression<String>? summary,
    Expression<String>? contributors,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (algorithm != null) 'algorithm': algorithm,
      if (calculatedAt != null) 'calculated_at': calculatedAt,
      if (date != null) 'date': date,
      if (kind != null) 'kind': kind,
      if (value != null) 'value': value,
      if (availability != null) 'availability': availability,
      if (nightsRecorded != null) 'nights_recorded': nightsRecorded,
      if (summary != null) 'summary': summary,
      if (contributors != null) 'contributors': contributors,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailyScoresCompanion copyWith({
    Value<String>? algorithm,
    Value<DateTime?>? calculatedAt,
    Value<DateTime>? date,
    Value<int>? kind,
    Value<int>? value,
    Value<int>? availability,
    Value<int>? nightsRecorded,
    Value<String>? summary,
    Value<String>? contributors,
    Value<int>? rowid,
  }) {
    return DailyScoresCompanion(
      algorithm: algorithm ?? this.algorithm,
      calculatedAt: calculatedAt ?? this.calculatedAt,
      date: date ?? this.date,
      kind: kind ?? this.kind,
      value: value ?? this.value,
      availability: availability ?? this.availability,
      nightsRecorded: nightsRecorded ?? this.nightsRecorded,
      summary: summary ?? this.summary,
      contributors: contributors ?? this.contributors,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (algorithm.present) {
      map['algorithm'] = Variable<String>(algorithm.value);
    }
    if (calculatedAt.present) {
      map['calculated_at'] = Variable<DateTime>(calculatedAt.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (kind.present) {
      map['kind'] = Variable<int>(kind.value);
    }
    if (value.present) {
      map['value'] = Variable<int>(value.value);
    }
    if (availability.present) {
      map['availability'] = Variable<int>(availability.value);
    }
    if (nightsRecorded.present) {
      map['nights_recorded'] = Variable<int>(nightsRecorded.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (contributors.present) {
      map['contributors'] = Variable<String>(contributors.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyScoresCompanion(')
          ..write('algorithm: $algorithm, ')
          ..write('calculatedAt: $calculatedAt, ')
          ..write('date: $date, ')
          ..write('kind: $kind, ')
          ..write('value: $value, ')
          ..write('availability: $availability, ')
          ..write('nightsRecorded: $nightsRecorded, ')
          ..write('summary: $summary, ')
          ..write('contributors: $contributors, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DayTagsTable extends DayTags with TableInfo<$DayTagsTable, DayTagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DayTagsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [id, timestamp, kind, note];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'day_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<DayTagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DayTagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DayTagRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
    );
  }

  @override
  $DayTagsTable createAlias(String alias) {
    return $DayTagsTable(attachedDatabase, alias);
  }
}

class DayTagRow extends DataClass implements Insertable<DayTagRow> {
  final int id;
  final DateTime timestamp;
  final String kind;
  final String note;
  const DayTagRow({
    required this.id,
    required this.timestamp,
    required this.kind,
    required this.note,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['kind'] = Variable<String>(kind);
    map['note'] = Variable<String>(note);
    return map;
  }

  DayTagsCompanion toCompanion(bool nullToAbsent) {
    return DayTagsCompanion(
      id: Value(id),
      timestamp: Value(timestamp),
      kind: Value(kind),
      note: Value(note),
    );
  }

  factory DayTagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DayTagRow(
      id: serializer.fromJson<int>(json['id']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      kind: serializer.fromJson<String>(json['kind']),
      note: serializer.fromJson<String>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'kind': serializer.toJson<String>(kind),
      'note': serializer.toJson<String>(note),
    };
  }

  DayTagRow copyWith({
    int? id,
    DateTime? timestamp,
    String? kind,
    String? note,
  }) => DayTagRow(
    id: id ?? this.id,
    timestamp: timestamp ?? this.timestamp,
    kind: kind ?? this.kind,
    note: note ?? this.note,
  );
  DayTagRow copyWithCompanion(DayTagsCompanion data) {
    return DayTagRow(
      id: data.id.present ? data.id.value : this.id,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      kind: data.kind.present ? data.kind.value : this.kind,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DayTagRow(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('kind: $kind, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, timestamp, kind, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DayTagRow &&
          other.id == this.id &&
          other.timestamp == this.timestamp &&
          other.kind == this.kind &&
          other.note == this.note);
}

class DayTagsCompanion extends UpdateCompanion<DayTagRow> {
  final Value<int> id;
  final Value<DateTime> timestamp;
  final Value<String> kind;
  final Value<String> note;
  const DayTagsCompanion({
    this.id = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.kind = const Value.absent(),
    this.note = const Value.absent(),
  });
  DayTagsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime timestamp,
    required String kind,
    this.note = const Value.absent(),
  }) : timestamp = Value(timestamp),
       kind = Value(kind);
  static Insertable<DayTagRow> custom({
    Expression<int>? id,
    Expression<DateTime>? timestamp,
    Expression<String>? kind,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (timestamp != null) 'timestamp': timestamp,
      if (kind != null) 'kind': kind,
      if (note != null) 'note': note,
    });
  }

  DayTagsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? timestamp,
    Value<String>? kind,
    Value<String>? note,
  }) {
    return DayTagsCompanion(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      kind: kind ?? this.kind,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DayTagsCompanion(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('kind: $kind, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $WorkoutsTable extends Workouts
    with TableInfo<$WorkoutsTable, WorkoutRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkoutsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _startMeta = const VerificationMeta('start');
  @override
  late final GeneratedColumn<DateTime> start = GeneratedColumn<DateTime>(
    'start',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMeta = const VerificationMeta('end');
  @override
  late final GeneratedColumn<DateTime> end = GeneratedColumn<DateTime>(
    'end',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stepsMeta = const VerificationMeta('steps');
  @override
  late final GeneratedColumn<int> steps = GeneratedColumn<int>(
    'steps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _caloriesMeta = const VerificationMeta(
    'calories',
  );
  @override
  late final GeneratedColumn<int> calories = GeneratedColumn<int>(
    'calories',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _averageHeartRateMeta = const VerificationMeta(
    'averageHeartRate',
  );
  @override
  late final GeneratedColumn<int> averageHeartRate = GeneratedColumn<int>(
    'average_heart_rate',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _autoDetectedMeta = const VerificationMeta(
    'autoDetected',
  );
  @override
  late final GeneratedColumn<bool> autoDetected = GeneratedColumn<bool>(
    'auto_detected',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("auto_detected" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _peakHeartRateMeta = const VerificationMeta(
    'peakHeartRate',
  );
  @override
  late final GeneratedColumn<int> peakHeartRate = GeneratedColumn<int>(
    'peak_heart_rate',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('steps'),
  );
  static const VerificationMeta _healthRecordKeyMeta = const VerificationMeta(
    'healthRecordKey',
  );
  @override
  late final GeneratedColumn<String> healthRecordKey = GeneratedColumn<String>(
    'health_record_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _confirmedMeta = const VerificationMeta(
    'confirmed',
  );
  @override
  late final GeneratedColumn<bool> confirmed = GeneratedColumn<bool>(
    'confirmed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("confirmed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _dismissedMeta = const VerificationMeta(
    'dismissed',
  );
  @override
  late final GeneratedColumn<bool> dismissed = GeneratedColumn<bool>(
    'dismissed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dismissed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _featuresJsonMeta = const VerificationMeta(
    'featuresJson',
  );
  @override
  late final GeneratedColumn<String> featuresJson = GeneratedColumn<String>(
    'features_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _caloriesFromHeartRateMeta =
      const VerificationMeta('caloriesFromHeartRate');
  @override
  late final GeneratedColumn<bool> caloriesFromHeartRate =
      GeneratedColumn<bool>(
        'calories_from_heart_rate',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("calories_from_heart_rate" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  @override
  List<GeneratedColumn> get $columns => [
    start,
    end,
    kind,
    steps,
    calories,
    averageHeartRate,
    autoDetected,
    peakHeartRate,
    origin,
    healthRecordKey,
    confirmed,
    dismissed,
    confidence,
    featuresJson,
    caloriesFromHeartRate,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workouts';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('start')) {
      context.handle(
        _startMeta,
        start.isAcceptableOrUnknown(data['start']!, _startMeta),
      );
    } else if (isInserting) {
      context.missing(_startMeta);
    }
    if (data.containsKey('end')) {
      context.handle(
        _endMeta,
        end.isAcceptableOrUnknown(data['end']!, _endMeta),
      );
    } else if (isInserting) {
      context.missing(_endMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('steps')) {
      context.handle(
        _stepsMeta,
        steps.isAcceptableOrUnknown(data['steps']!, _stepsMeta),
      );
    }
    if (data.containsKey('calories')) {
      context.handle(
        _caloriesMeta,
        calories.isAcceptableOrUnknown(data['calories']!, _caloriesMeta),
      );
    }
    if (data.containsKey('average_heart_rate')) {
      context.handle(
        _averageHeartRateMeta,
        averageHeartRate.isAcceptableOrUnknown(
          data['average_heart_rate']!,
          _averageHeartRateMeta,
        ),
      );
    }
    if (data.containsKey('auto_detected')) {
      context.handle(
        _autoDetectedMeta,
        autoDetected.isAcceptableOrUnknown(
          data['auto_detected']!,
          _autoDetectedMeta,
        ),
      );
    }
    if (data.containsKey('peak_heart_rate')) {
      context.handle(
        _peakHeartRateMeta,
        peakHeartRate.isAcceptableOrUnknown(
          data['peak_heart_rate']!,
          _peakHeartRateMeta,
        ),
      );
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    }
    if (data.containsKey('health_record_key')) {
      context.handle(
        _healthRecordKeyMeta,
        healthRecordKey.isAcceptableOrUnknown(
          data['health_record_key']!,
          _healthRecordKeyMeta,
        ),
      );
    }
    if (data.containsKey('confirmed')) {
      context.handle(
        _confirmedMeta,
        confirmed.isAcceptableOrUnknown(data['confirmed']!, _confirmedMeta),
      );
    }
    if (data.containsKey('dismissed')) {
      context.handle(
        _dismissedMeta,
        dismissed.isAcceptableOrUnknown(data['dismissed']!, _dismissedMeta),
      );
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    }
    if (data.containsKey('features_json')) {
      context.handle(
        _featuresJsonMeta,
        featuresJson.isAcceptableOrUnknown(
          data['features_json']!,
          _featuresJsonMeta,
        ),
      );
    }
    if (data.containsKey('calories_from_heart_rate')) {
      context.handle(
        _caloriesFromHeartRateMeta,
        caloriesFromHeartRate.isAcceptableOrUnknown(
          data['calories_from_heart_rate']!,
          _caloriesFromHeartRateMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {start};
  @override
  WorkoutRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutRow(
      start: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start'],
      )!,
      end: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      steps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}steps'],
      )!,
      calories: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}calories'],
      )!,
      averageHeartRate: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}average_heart_rate'],
      ),
      autoDetected: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_detected'],
      )!,
      peakHeartRate: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}peak_heart_rate'],
      ),
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      )!,
      healthRecordKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}health_record_key'],
      ),
      confirmed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}confirmed'],
      )!,
      dismissed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dismissed'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      ),
      featuresJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}features_json'],
      )!,
      caloriesFromHeartRate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}calories_from_heart_rate'],
      )!,
    );
  }

  @override
  $WorkoutsTable createAlias(String alias) {
    return $WorkoutsTable(attachedDatabase, alias);
  }
}

class WorkoutRow extends DataClass implements Insertable<WorkoutRow> {
  final DateTime start;
  final DateTime end;
  final String kind;
  final int steps;
  final int calories;
  final int? averageHeartRate;

  /// Detected automatically from movement rather than logged by hand.
  final bool autoDetected;

  /// Hardest effort of the session, in bpm. What the maximum heart rate is
  /// learned from, so it is kept whatever the session turns out to be.
  final int? peakHeartRate;

  /// How the session came to be on record, by `WorkoutOrigin` name. Decides
  /// what a re-sync may do to it: see `AppDatabase.replaceWorkoutsForDay`.
  final String origin;
  final String? healthRecordKey;

  /// The wearer has said what this was, so `kind` is theirs rather than a
  /// guess, and the session is something the classifier learns from.
  final bool confirmed;

  /// "Not a workout." Kept rather than deleted, so the same stretch is not
  /// found and asked about again on the next sync.
  final bool dismissed;

  /// For a guess: how far ahead of the next-best kind it was.
  final double? confidence;

  /// What the session looked like, as `WorkoutFeatures` JSON. Kept in place of
  /// the samples it was measured from, so a better classifier can be run over
  /// every labelled session without having kept the sensor data.
  final String featuresJson;

  /// Whether `calories` was worked out from heart rate rather than taken from
  /// the ring's step-derived counter.
  final bool caloriesFromHeartRate;
  const WorkoutRow({
    required this.start,
    required this.end,
    required this.kind,
    required this.steps,
    required this.calories,
    this.averageHeartRate,
    required this.autoDetected,
    this.peakHeartRate,
    required this.origin,
    this.healthRecordKey,
    required this.confirmed,
    required this.dismissed,
    this.confidence,
    required this.featuresJson,
    required this.caloriesFromHeartRate,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['start'] = Variable<DateTime>(start);
    map['end'] = Variable<DateTime>(end);
    map['kind'] = Variable<String>(kind);
    map['steps'] = Variable<int>(steps);
    map['calories'] = Variable<int>(calories);
    if (!nullToAbsent || averageHeartRate != null) {
      map['average_heart_rate'] = Variable<int>(averageHeartRate);
    }
    map['auto_detected'] = Variable<bool>(autoDetected);
    if (!nullToAbsent || peakHeartRate != null) {
      map['peak_heart_rate'] = Variable<int>(peakHeartRate);
    }
    map['origin'] = Variable<String>(origin);
    if (!nullToAbsent || healthRecordKey != null) {
      map['health_record_key'] = Variable<String>(healthRecordKey);
    }
    map['confirmed'] = Variable<bool>(confirmed);
    map['dismissed'] = Variable<bool>(dismissed);
    if (!nullToAbsent || confidence != null) {
      map['confidence'] = Variable<double>(confidence);
    }
    map['features_json'] = Variable<String>(featuresJson);
    map['calories_from_heart_rate'] = Variable<bool>(caloriesFromHeartRate);
    return map;
  }

  WorkoutsCompanion toCompanion(bool nullToAbsent) {
    return WorkoutsCompanion(
      start: Value(start),
      end: Value(end),
      kind: Value(kind),
      steps: Value(steps),
      calories: Value(calories),
      averageHeartRate: averageHeartRate == null && nullToAbsent
          ? const Value.absent()
          : Value(averageHeartRate),
      autoDetected: Value(autoDetected),
      peakHeartRate: peakHeartRate == null && nullToAbsent
          ? const Value.absent()
          : Value(peakHeartRate),
      origin: Value(origin),
      healthRecordKey: healthRecordKey == null && nullToAbsent
          ? const Value.absent()
          : Value(healthRecordKey),
      confirmed: Value(confirmed),
      dismissed: Value(dismissed),
      confidence: confidence == null && nullToAbsent
          ? const Value.absent()
          : Value(confidence),
      featuresJson: Value(featuresJson),
      caloriesFromHeartRate: Value(caloriesFromHeartRate),
    );
  }

  factory WorkoutRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutRow(
      start: serializer.fromJson<DateTime>(json['start']),
      end: serializer.fromJson<DateTime>(json['end']),
      kind: serializer.fromJson<String>(json['kind']),
      steps: serializer.fromJson<int>(json['steps']),
      calories: serializer.fromJson<int>(json['calories']),
      averageHeartRate: serializer.fromJson<int?>(json['averageHeartRate']),
      autoDetected: serializer.fromJson<bool>(json['autoDetected']),
      peakHeartRate: serializer.fromJson<int?>(json['peakHeartRate']),
      origin: serializer.fromJson<String>(json['origin']),
      healthRecordKey: serializer.fromJson<String?>(json['healthRecordKey']),
      confirmed: serializer.fromJson<bool>(json['confirmed']),
      dismissed: serializer.fromJson<bool>(json['dismissed']),
      confidence: serializer.fromJson<double?>(json['confidence']),
      featuresJson: serializer.fromJson<String>(json['featuresJson']),
      caloriesFromHeartRate: serializer.fromJson<bool>(
        json['caloriesFromHeartRate'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'start': serializer.toJson<DateTime>(start),
      'end': serializer.toJson<DateTime>(end),
      'kind': serializer.toJson<String>(kind),
      'steps': serializer.toJson<int>(steps),
      'calories': serializer.toJson<int>(calories),
      'averageHeartRate': serializer.toJson<int?>(averageHeartRate),
      'autoDetected': serializer.toJson<bool>(autoDetected),
      'peakHeartRate': serializer.toJson<int?>(peakHeartRate),
      'origin': serializer.toJson<String>(origin),
      'healthRecordKey': serializer.toJson<String?>(healthRecordKey),
      'confirmed': serializer.toJson<bool>(confirmed),
      'dismissed': serializer.toJson<bool>(dismissed),
      'confidence': serializer.toJson<double?>(confidence),
      'featuresJson': serializer.toJson<String>(featuresJson),
      'caloriesFromHeartRate': serializer.toJson<bool>(caloriesFromHeartRate),
    };
  }

  WorkoutRow copyWith({
    DateTime? start,
    DateTime? end,
    String? kind,
    int? steps,
    int? calories,
    Value<int?> averageHeartRate = const Value.absent(),
    bool? autoDetected,
    Value<int?> peakHeartRate = const Value.absent(),
    String? origin,
    Value<String?> healthRecordKey = const Value.absent(),
    bool? confirmed,
    bool? dismissed,
    Value<double?> confidence = const Value.absent(),
    String? featuresJson,
    bool? caloriesFromHeartRate,
  }) => WorkoutRow(
    start: start ?? this.start,
    end: end ?? this.end,
    kind: kind ?? this.kind,
    steps: steps ?? this.steps,
    calories: calories ?? this.calories,
    averageHeartRate: averageHeartRate.present
        ? averageHeartRate.value
        : this.averageHeartRate,
    autoDetected: autoDetected ?? this.autoDetected,
    peakHeartRate: peakHeartRate.present
        ? peakHeartRate.value
        : this.peakHeartRate,
    origin: origin ?? this.origin,
    healthRecordKey: healthRecordKey.present
        ? healthRecordKey.value
        : this.healthRecordKey,
    confirmed: confirmed ?? this.confirmed,
    dismissed: dismissed ?? this.dismissed,
    confidence: confidence.present ? confidence.value : this.confidence,
    featuresJson: featuresJson ?? this.featuresJson,
    caloriesFromHeartRate: caloriesFromHeartRate ?? this.caloriesFromHeartRate,
  );
  WorkoutRow copyWithCompanion(WorkoutsCompanion data) {
    return WorkoutRow(
      start: data.start.present ? data.start.value : this.start,
      end: data.end.present ? data.end.value : this.end,
      kind: data.kind.present ? data.kind.value : this.kind,
      steps: data.steps.present ? data.steps.value : this.steps,
      calories: data.calories.present ? data.calories.value : this.calories,
      averageHeartRate: data.averageHeartRate.present
          ? data.averageHeartRate.value
          : this.averageHeartRate,
      autoDetected: data.autoDetected.present
          ? data.autoDetected.value
          : this.autoDetected,
      peakHeartRate: data.peakHeartRate.present
          ? data.peakHeartRate.value
          : this.peakHeartRate,
      origin: data.origin.present ? data.origin.value : this.origin,
      healthRecordKey: data.healthRecordKey.present
          ? data.healthRecordKey.value
          : this.healthRecordKey,
      confirmed: data.confirmed.present ? data.confirmed.value : this.confirmed,
      dismissed: data.dismissed.present ? data.dismissed.value : this.dismissed,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      featuresJson: data.featuresJson.present
          ? data.featuresJson.value
          : this.featuresJson,
      caloriesFromHeartRate: data.caloriesFromHeartRate.present
          ? data.caloriesFromHeartRate.value
          : this.caloriesFromHeartRate,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutRow(')
          ..write('start: $start, ')
          ..write('end: $end, ')
          ..write('kind: $kind, ')
          ..write('steps: $steps, ')
          ..write('calories: $calories, ')
          ..write('averageHeartRate: $averageHeartRate, ')
          ..write('autoDetected: $autoDetected, ')
          ..write('peakHeartRate: $peakHeartRate, ')
          ..write('origin: $origin, ')
          ..write('healthRecordKey: $healthRecordKey, ')
          ..write('confirmed: $confirmed, ')
          ..write('dismissed: $dismissed, ')
          ..write('confidence: $confidence, ')
          ..write('featuresJson: $featuresJson, ')
          ..write('caloriesFromHeartRate: $caloriesFromHeartRate')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    start,
    end,
    kind,
    steps,
    calories,
    averageHeartRate,
    autoDetected,
    peakHeartRate,
    origin,
    healthRecordKey,
    confirmed,
    dismissed,
    confidence,
    featuresJson,
    caloriesFromHeartRate,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutRow &&
          other.start == this.start &&
          other.end == this.end &&
          other.kind == this.kind &&
          other.steps == this.steps &&
          other.calories == this.calories &&
          other.averageHeartRate == this.averageHeartRate &&
          other.autoDetected == this.autoDetected &&
          other.peakHeartRate == this.peakHeartRate &&
          other.origin == this.origin &&
          other.healthRecordKey == this.healthRecordKey &&
          other.confirmed == this.confirmed &&
          other.dismissed == this.dismissed &&
          other.confidence == this.confidence &&
          other.featuresJson == this.featuresJson &&
          other.caloriesFromHeartRate == this.caloriesFromHeartRate);
}

class WorkoutsCompanion extends UpdateCompanion<WorkoutRow> {
  final Value<DateTime> start;
  final Value<DateTime> end;
  final Value<String> kind;
  final Value<int> steps;
  final Value<int> calories;
  final Value<int?> averageHeartRate;
  final Value<bool> autoDetected;
  final Value<int?> peakHeartRate;
  final Value<String> origin;
  final Value<String?> healthRecordKey;
  final Value<bool> confirmed;
  final Value<bool> dismissed;
  final Value<double?> confidence;
  final Value<String> featuresJson;
  final Value<bool> caloriesFromHeartRate;
  final Value<int> rowid;
  const WorkoutsCompanion({
    this.start = const Value.absent(),
    this.end = const Value.absent(),
    this.kind = const Value.absent(),
    this.steps = const Value.absent(),
    this.calories = const Value.absent(),
    this.averageHeartRate = const Value.absent(),
    this.autoDetected = const Value.absent(),
    this.peakHeartRate = const Value.absent(),
    this.origin = const Value.absent(),
    this.healthRecordKey = const Value.absent(),
    this.confirmed = const Value.absent(),
    this.dismissed = const Value.absent(),
    this.confidence = const Value.absent(),
    this.featuresJson = const Value.absent(),
    this.caloriesFromHeartRate = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutsCompanion.insert({
    required DateTime start,
    required DateTime end,
    required String kind,
    this.steps = const Value.absent(),
    this.calories = const Value.absent(),
    this.averageHeartRate = const Value.absent(),
    this.autoDetected = const Value.absent(),
    this.peakHeartRate = const Value.absent(),
    this.origin = const Value.absent(),
    this.healthRecordKey = const Value.absent(),
    this.confirmed = const Value.absent(),
    this.dismissed = const Value.absent(),
    this.confidence = const Value.absent(),
    this.featuresJson = const Value.absent(),
    this.caloriesFromHeartRate = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : start = Value(start),
       end = Value(end),
       kind = Value(kind);
  static Insertable<WorkoutRow> custom({
    Expression<DateTime>? start,
    Expression<DateTime>? end,
    Expression<String>? kind,
    Expression<int>? steps,
    Expression<int>? calories,
    Expression<int>? averageHeartRate,
    Expression<bool>? autoDetected,
    Expression<int>? peakHeartRate,
    Expression<String>? origin,
    Expression<String>? healthRecordKey,
    Expression<bool>? confirmed,
    Expression<bool>? dismissed,
    Expression<double>? confidence,
    Expression<String>? featuresJson,
    Expression<bool>? caloriesFromHeartRate,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (start != null) 'start': start,
      if (end != null) 'end': end,
      if (kind != null) 'kind': kind,
      if (steps != null) 'steps': steps,
      if (calories != null) 'calories': calories,
      if (averageHeartRate != null) 'average_heart_rate': averageHeartRate,
      if (autoDetected != null) 'auto_detected': autoDetected,
      if (peakHeartRate != null) 'peak_heart_rate': peakHeartRate,
      if (origin != null) 'origin': origin,
      if (healthRecordKey != null) 'health_record_key': healthRecordKey,
      if (confirmed != null) 'confirmed': confirmed,
      if (dismissed != null) 'dismissed': dismissed,
      if (confidence != null) 'confidence': confidence,
      if (featuresJson != null) 'features_json': featuresJson,
      if (caloriesFromHeartRate != null)
        'calories_from_heart_rate': caloriesFromHeartRate,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutsCompanion copyWith({
    Value<DateTime>? start,
    Value<DateTime>? end,
    Value<String>? kind,
    Value<int>? steps,
    Value<int>? calories,
    Value<int?>? averageHeartRate,
    Value<bool>? autoDetected,
    Value<int?>? peakHeartRate,
    Value<String>? origin,
    Value<String?>? healthRecordKey,
    Value<bool>? confirmed,
    Value<bool>? dismissed,
    Value<double?>? confidence,
    Value<String>? featuresJson,
    Value<bool>? caloriesFromHeartRate,
    Value<int>? rowid,
  }) {
    return WorkoutsCompanion(
      start: start ?? this.start,
      end: end ?? this.end,
      kind: kind ?? this.kind,
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      averageHeartRate: averageHeartRate ?? this.averageHeartRate,
      autoDetected: autoDetected ?? this.autoDetected,
      peakHeartRate: peakHeartRate ?? this.peakHeartRate,
      origin: origin ?? this.origin,
      healthRecordKey: healthRecordKey ?? this.healthRecordKey,
      confirmed: confirmed ?? this.confirmed,
      dismissed: dismissed ?? this.dismissed,
      confidence: confidence ?? this.confidence,
      featuresJson: featuresJson ?? this.featuresJson,
      caloriesFromHeartRate:
          caloriesFromHeartRate ?? this.caloriesFromHeartRate,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (start.present) {
      map['start'] = Variable<DateTime>(start.value);
    }
    if (end.present) {
      map['end'] = Variable<DateTime>(end.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (steps.present) {
      map['steps'] = Variable<int>(steps.value);
    }
    if (calories.present) {
      map['calories'] = Variable<int>(calories.value);
    }
    if (averageHeartRate.present) {
      map['average_heart_rate'] = Variable<int>(averageHeartRate.value);
    }
    if (autoDetected.present) {
      map['auto_detected'] = Variable<bool>(autoDetected.value);
    }
    if (peakHeartRate.present) {
      map['peak_heart_rate'] = Variable<int>(peakHeartRate.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (healthRecordKey.present) {
      map['health_record_key'] = Variable<String>(healthRecordKey.value);
    }
    if (confirmed.present) {
      map['confirmed'] = Variable<bool>(confirmed.value);
    }
    if (dismissed.present) {
      map['dismissed'] = Variable<bool>(dismissed.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (featuresJson.present) {
      map['features_json'] = Variable<String>(featuresJson.value);
    }
    if (caloriesFromHeartRate.present) {
      map['calories_from_heart_rate'] = Variable<bool>(
        caloriesFromHeartRate.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutsCompanion(')
          ..write('start: $start, ')
          ..write('end: $end, ')
          ..write('kind: $kind, ')
          ..write('steps: $steps, ')
          ..write('calories: $calories, ')
          ..write('averageHeartRate: $averageHeartRate, ')
          ..write('autoDetected: $autoDetected, ')
          ..write('peakHeartRate: $peakHeartRate, ')
          ..write('origin: $origin, ')
          ..write('healthRecordKey: $healthRecordKey, ')
          ..write('confirmed: $confirmed, ')
          ..write('dismissed: $dismissed, ')
          ..write('confidence: $confidence, ')
          ..write('featuresJson: $featuresJson, ')
          ..write('caloriesFromHeartRate: $caloriesFromHeartRate, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AlarmsTable extends Alarms with TableInfo<$AlarmsTable, AlarmRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AlarmsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _hourMeta = const VerificationMeta('hour');
  @override
  late final GeneratedColumn<int> hour = GeneratedColumn<int>(
    'hour',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minuteMeta = const VerificationMeta('minute');
  @override
  late final GeneratedColumn<int> minute = GeneratedColumn<int>(
    'minute',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weekdayMaskMeta = const VerificationMeta(
    'weekdayMask',
  );
  @override
  late final GeneratedColumn<int> weekdayMask = GeneratedColumn<int>(
    'weekday_mask',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0x7f),
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hour,
    minute,
    weekdayMask,
    enabled,
    label,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'alarms';
  @override
  VerificationContext validateIntegrity(
    Insertable<AlarmRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('hour')) {
      context.handle(
        _hourMeta,
        hour.isAcceptableOrUnknown(data['hour']!, _hourMeta),
      );
    } else if (isInserting) {
      context.missing(_hourMeta);
    }
    if (data.containsKey('minute')) {
      context.handle(
        _minuteMeta,
        minute.isAcceptableOrUnknown(data['minute']!, _minuteMeta),
      );
    } else if (isInserting) {
      context.missing(_minuteMeta);
    }
    if (data.containsKey('weekday_mask')) {
      context.handle(
        _weekdayMaskMeta,
        weekdayMask.isAcceptableOrUnknown(
          data['weekday_mask']!,
          _weekdayMaskMeta,
        ),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AlarmRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AlarmRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      hour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hour'],
      )!,
      minute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minute'],
      )!,
      weekdayMask: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weekday_mask'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
    );
  }

  @override
  $AlarmsTable createAlias(String alias) {
    return $AlarmsTable(attachedDatabase, alias);
  }
}

class AlarmRow extends DataClass implements Insertable<AlarmRow> {
  final int id;
  final int hour;
  final int minute;
  final int weekdayMask;
  final bool enabled;
  final String label;
  const AlarmRow({
    required this.id,
    required this.hour,
    required this.minute,
    required this.weekdayMask,
    required this.enabled,
    required this.label,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['hour'] = Variable<int>(hour);
    map['minute'] = Variable<int>(minute);
    map['weekday_mask'] = Variable<int>(weekdayMask);
    map['enabled'] = Variable<bool>(enabled);
    map['label'] = Variable<String>(label);
    return map;
  }

  AlarmsCompanion toCompanion(bool nullToAbsent) {
    return AlarmsCompanion(
      id: Value(id),
      hour: Value(hour),
      minute: Value(minute),
      weekdayMask: Value(weekdayMask),
      enabled: Value(enabled),
      label: Value(label),
    );
  }

  factory AlarmRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AlarmRow(
      id: serializer.fromJson<int>(json['id']),
      hour: serializer.fromJson<int>(json['hour']),
      minute: serializer.fromJson<int>(json['minute']),
      weekdayMask: serializer.fromJson<int>(json['weekdayMask']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      label: serializer.fromJson<String>(json['label']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'hour': serializer.toJson<int>(hour),
      'minute': serializer.toJson<int>(minute),
      'weekdayMask': serializer.toJson<int>(weekdayMask),
      'enabled': serializer.toJson<bool>(enabled),
      'label': serializer.toJson<String>(label),
    };
  }

  AlarmRow copyWith({
    int? id,
    int? hour,
    int? minute,
    int? weekdayMask,
    bool? enabled,
    String? label,
  }) => AlarmRow(
    id: id ?? this.id,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    weekdayMask: weekdayMask ?? this.weekdayMask,
    enabled: enabled ?? this.enabled,
    label: label ?? this.label,
  );
  AlarmRow copyWithCompanion(AlarmsCompanion data) {
    return AlarmRow(
      id: data.id.present ? data.id.value : this.id,
      hour: data.hour.present ? data.hour.value : this.hour,
      minute: data.minute.present ? data.minute.value : this.minute,
      weekdayMask: data.weekdayMask.present
          ? data.weekdayMask.value
          : this.weekdayMask,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      label: data.label.present ? data.label.value : this.label,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AlarmRow(')
          ..write('id: $id, ')
          ..write('hour: $hour, ')
          ..write('minute: $minute, ')
          ..write('weekdayMask: $weekdayMask, ')
          ..write('enabled: $enabled, ')
          ..write('label: $label')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, hour, minute, weekdayMask, enabled, label);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AlarmRow &&
          other.id == this.id &&
          other.hour == this.hour &&
          other.minute == this.minute &&
          other.weekdayMask == this.weekdayMask &&
          other.enabled == this.enabled &&
          other.label == this.label);
}

class AlarmsCompanion extends UpdateCompanion<AlarmRow> {
  final Value<int> id;
  final Value<int> hour;
  final Value<int> minute;
  final Value<int> weekdayMask;
  final Value<bool> enabled;
  final Value<String> label;
  const AlarmsCompanion({
    this.id = const Value.absent(),
    this.hour = const Value.absent(),
    this.minute = const Value.absent(),
    this.weekdayMask = const Value.absent(),
    this.enabled = const Value.absent(),
    this.label = const Value.absent(),
  });
  AlarmsCompanion.insert({
    this.id = const Value.absent(),
    required int hour,
    required int minute,
    this.weekdayMask = const Value.absent(),
    this.enabled = const Value.absent(),
    this.label = const Value.absent(),
  }) : hour = Value(hour),
       minute = Value(minute);
  static Insertable<AlarmRow> custom({
    Expression<int>? id,
    Expression<int>? hour,
    Expression<int>? minute,
    Expression<int>? weekdayMask,
    Expression<bool>? enabled,
    Expression<String>? label,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hour != null) 'hour': hour,
      if (minute != null) 'minute': minute,
      if (weekdayMask != null) 'weekday_mask': weekdayMask,
      if (enabled != null) 'enabled': enabled,
      if (label != null) 'label': label,
    });
  }

  AlarmsCompanion copyWith({
    Value<int>? id,
    Value<int>? hour,
    Value<int>? minute,
    Value<int>? weekdayMask,
    Value<bool>? enabled,
    Value<String>? label,
  }) {
    return AlarmsCompanion(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      weekdayMask: weekdayMask ?? this.weekdayMask,
      enabled: enabled ?? this.enabled,
      label: label ?? this.label,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (hour.present) {
      map['hour'] = Variable<int>(hour.value);
    }
    if (minute.present) {
      map['minute'] = Variable<int>(minute.value);
    }
    if (weekdayMask.present) {
      map['weekday_mask'] = Variable<int>(weekdayMask.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AlarmsCompanion(')
          ..write('id: $id, ')
          ..write('hour: $hour, ')
          ..write('minute: $minute, ')
          ..write('weekdayMask: $weekdayMask, ')
          ..write('enabled: $enabled, ')
          ..write('label: $label')
          ..write(')'))
        .toString();
  }
}

class $SyncStatesTable extends SyncStates
    with TableInfo<$SyncStatesTable, SyncStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _streamMeta = const VerificationMeta('stream');
  @override
  late final GeneratedColumn<String> stream = GeneratedColumn<String>(
    'stream',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSyncedAtMeta = const VerificationMeta(
    'lastSyncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
    'last_synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [stream, lastSyncedAt, lastError];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stream')) {
      context.handle(
        _streamMeta,
        stream.isAcceptableOrUnknown(data['stream']!, _streamMeta),
      );
    } else if (isInserting) {
      context.missing(_streamMeta);
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
        _lastSyncedAtMeta,
        lastSyncedAt.isAcceptableOrUnknown(
          data['last_synced_at']!,
          _lastSyncedAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {stream};
  @override
  SyncStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateRow(
      stream: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stream'],
      )!,
      lastSyncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_synced_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $SyncStatesTable createAlias(String alias) {
    return $SyncStatesTable(attachedDatabase, alias);
  }
}

class SyncStateRow extends DataClass implements Insertable<SyncStateRow> {
  final String stream;
  final DateTime? lastSyncedAt;
  final String? lastError;
  const SyncStateRow({required this.stream, this.lastSyncedAt, this.lastError});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stream'] = Variable<String>(stream);
    if (!nullToAbsent || lastSyncedAt != null) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  SyncStatesCompanion toCompanion(bool nullToAbsent) {
    return SyncStatesCompanion(
      stream: Value(stream),
      lastSyncedAt: lastSyncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory SyncStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateRow(
      stream: serializer.fromJson<String>(json['stream']),
      lastSyncedAt: serializer.fromJson<DateTime?>(json['lastSyncedAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stream': serializer.toJson<String>(stream),
      'lastSyncedAt': serializer.toJson<DateTime?>(lastSyncedAt),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  SyncStateRow copyWith({
    String? stream,
    Value<DateTime?> lastSyncedAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
  }) => SyncStateRow(
    stream: stream ?? this.stream,
    lastSyncedAt: lastSyncedAt.present ? lastSyncedAt.value : this.lastSyncedAt,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  SyncStateRow copyWithCompanion(SyncStatesCompanion data) {
    return SyncStateRow(
      stream: data.stream.present ? data.stream.value : this.stream,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateRow(')
          ..write('stream: $stream, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stream, lastSyncedAt, lastError);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateRow &&
          other.stream == this.stream &&
          other.lastSyncedAt == this.lastSyncedAt &&
          other.lastError == this.lastError);
}

class SyncStatesCompanion extends UpdateCompanion<SyncStateRow> {
  final Value<String> stream;
  final Value<DateTime?> lastSyncedAt;
  final Value<String?> lastError;
  final Value<int> rowid;
  const SyncStatesCompanion({
    this.stream = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStatesCompanion.insert({
    required String stream,
    this.lastSyncedAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : stream = Value(stream);
  static Insertable<SyncStateRow> custom({
    Expression<String>? stream,
    Expression<DateTime>? lastSyncedAt,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stream != null) 'stream': stream,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStatesCompanion copyWith({
    Value<String>? stream,
    Value<DateTime?>? lastSyncedAt,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return SyncStatesCompanion(
      stream: stream ?? this.stream,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stream.present) {
      map['stream'] = Variable<String>(stream.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStatesCompanion(')
          ..write('stream: $stream, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PreferencesTable extends Preferences
    with TableInfo<$PreferencesTable, PreferenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _onboardingCompleteMeta =
      const VerificationMeta('onboardingComplete');
  @override
  late final GeneratedColumn<bool> onboardingComplete = GeneratedColumn<bool>(
    'onboarding_complete',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("onboarding_complete" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _heightCmMeta = const VerificationMeta(
    'heightCm',
  );
  @override
  late final GeneratedColumn<int> heightCm = GeneratedColumn<int>(
    'height_cm',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(175),
  );
  static const VerificationMeta _weightKgMeta = const VerificationMeta(
    'weightKg',
  );
  @override
  late final GeneratedColumn<int> weightKg = GeneratedColumn<int>(
    'weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(70),
  );
  static const VerificationMeta _ageMeta = const VerificationMeta('age');
  @override
  late final GeneratedColumn<int> age = GeneratedColumn<int>(
    'age',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(30),
  );
  static const VerificationMeta _sexMeta = const VerificationMeta('sex');
  @override
  late final GeneratedColumn<int> sex = GeneratedColumn<int>(
    'sex',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _stepGoalMeta = const VerificationMeta(
    'stepGoal',
  );
  @override
  late final GeneratedColumn<int> stepGoal = GeneratedColumn<int>(
    'step_goal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(8000),
  );
  static const VerificationMeta _sleepGoalMinutesMeta = const VerificationMeta(
    'sleepGoalMinutes',
  );
  @override
  late final GeneratedColumn<int> sleepGoalMinutes = GeneratedColumn<int>(
    'sleep_goal_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(480),
  );
  static const VerificationMeta _calorieGoalMeta = const VerificationMeta(
    'calorieGoal',
  );
  @override
  late final GeneratedColumn<int> calorieGoal = GeneratedColumn<int>(
    'calorie_goal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(500),
  );
  static const VerificationMeta _bedtimeHourMeta = const VerificationMeta(
    'bedtimeHour',
  );
  @override
  late final GeneratedColumn<int> bedtimeHour = GeneratedColumn<int>(
    'bedtime_hour',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(23),
  );
  static const VerificationMeta _bedtimeMinuteMeta = const VerificationMeta(
    'bedtimeMinute',
  );
  @override
  late final GeneratedColumn<int> bedtimeMinute = GeneratedColumn<int>(
    'bedtime_minute',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _bedtimeReminderMeta = const VerificationMeta(
    'bedtimeReminder',
  );
  @override
  late final GeneratedColumn<bool> bedtimeReminder = GeneratedColumn<bool>(
    'bedtime_reminder',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("bedtime_reminder" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _morningSummaryMeta = const VerificationMeta(
    'morningSummary',
  );
  @override
  late final GeneratedColumn<bool> morningSummary = GeneratedColumn<bool>(
    'morning_summary',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("morning_summary" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _moveRemindersMeta = const VerificationMeta(
    'moveReminders',
  );
  @override
  late final GeneratedColumn<bool> moveReminders = GeneratedColumn<bool>(
    'move_reminders',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("move_reminders" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _lowBatteryAlertMeta = const VerificationMeta(
    'lowBatteryAlert',
  );
  @override
  late final GeneratedColumn<bool> lowBatteryAlert = GeneratedColumn<bool>(
    'low_battery_alert',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("low_battery_alert" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _connectionPausedMeta = const VerificationMeta(
    'connectionPaused',
  );
  @override
  late final GeneratedColumn<bool> connectionPaused = GeneratedColumn<bool>(
    'connection_paused',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("connection_paused" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _keepConnectedInBackgroundMeta =
      const VerificationMeta('keepConnectedInBackground');
  @override
  late final GeneratedColumn<bool> keepConnectedInBackground =
      GeneratedColumn<bool>(
        'keep_connected_in_background',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("keep_connected_in_background" IN (0, 1))',
        ),
        defaultValue: const Constant(true),
      );
  static const VerificationMeta _cycleInsightsMeta = const VerificationMeta(
    'cycleInsights',
  );
  @override
  late final GeneratedColumn<bool> cycleInsights = GeneratedColumn<bool>(
    'cycle_insights',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("cycle_insights" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _backfillDaysMeta = const VerificationMeta(
    'backfillDays',
  );
  @override
  late final GeneratedColumn<int> backfillDays = GeneratedColumn<int>(
    'backfill_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(7),
  );
  static const VerificationMeta _themeModeMeta = const VerificationMeta(
    'themeMode',
  );
  @override
  late final GeneratedColumn<int> themeMode = GeneratedColumn<int>(
    'theme_mode',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _healthSyncEnabledMeta = const VerificationMeta(
    'healthSyncEnabled',
  );
  @override
  late final GeneratedColumn<bool> healthSyncEnabled = GeneratedColumn<bool>(
    'health_sync_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("health_sync_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _healthLastMirroredAtMeta =
      const VerificationMeta('healthLastMirroredAt');
  @override
  late final GeneratedColumn<DateTime> healthLastMirroredAt =
      GeneratedColumn<DateTime>(
        'health_last_mirrored_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _healthLastErrorMeta = const VerificationMeta(
    'healthLastError',
  );
  @override
  late final GeneratedColumn<String> healthLastError = GeneratedColumn<String>(
    'health_last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gestureTemplatesJsonMeta =
      const VerificationMeta('gestureTemplatesJson');
  @override
  late final GeneratedColumn<String> gestureTemplatesJson =
      GeneratedColumn<String>(
        'gesture_templates_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _activeWorkoutStartMeta =
      const VerificationMeta('activeWorkoutStart');
  @override
  late final GeneratedColumn<DateTime> activeWorkoutStart =
      GeneratedColumn<DateTime>(
        'active_workout_start',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _activeWorkoutKindMeta = const VerificationMeta(
    'activeWorkoutKind',
  );
  @override
  late final GeneratedColumn<String> activeWorkoutKind =
      GeneratedColumn<String>(
        'active_workout_kind',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    onboardingComplete,
    heightCm,
    weightKg,
    age,
    sex,
    stepGoal,
    sleepGoalMinutes,
    calorieGoal,
    bedtimeHour,
    bedtimeMinute,
    bedtimeReminder,
    morningSummary,
    moveReminders,
    lowBatteryAlert,
    connectionPaused,
    keepConnectedInBackground,
    cycleInsights,
    backfillDays,
    themeMode,
    healthSyncEnabled,
    healthLastMirroredAt,
    healthLastError,
    gestureTemplatesJson,
    activeWorkoutStart,
    activeWorkoutKind,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<PreferenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('onboarding_complete')) {
      context.handle(
        _onboardingCompleteMeta,
        onboardingComplete.isAcceptableOrUnknown(
          data['onboarding_complete']!,
          _onboardingCompleteMeta,
        ),
      );
    }
    if (data.containsKey('height_cm')) {
      context.handle(
        _heightCmMeta,
        heightCm.isAcceptableOrUnknown(data['height_cm']!, _heightCmMeta),
      );
    }
    if (data.containsKey('weight_kg')) {
      context.handle(
        _weightKgMeta,
        weightKg.isAcceptableOrUnknown(data['weight_kg']!, _weightKgMeta),
      );
    }
    if (data.containsKey('age')) {
      context.handle(
        _ageMeta,
        age.isAcceptableOrUnknown(data['age']!, _ageMeta),
      );
    }
    if (data.containsKey('sex')) {
      context.handle(
        _sexMeta,
        sex.isAcceptableOrUnknown(data['sex']!, _sexMeta),
      );
    }
    if (data.containsKey('step_goal')) {
      context.handle(
        _stepGoalMeta,
        stepGoal.isAcceptableOrUnknown(data['step_goal']!, _stepGoalMeta),
      );
    }
    if (data.containsKey('sleep_goal_minutes')) {
      context.handle(
        _sleepGoalMinutesMeta,
        sleepGoalMinutes.isAcceptableOrUnknown(
          data['sleep_goal_minutes']!,
          _sleepGoalMinutesMeta,
        ),
      );
    }
    if (data.containsKey('calorie_goal')) {
      context.handle(
        _calorieGoalMeta,
        calorieGoal.isAcceptableOrUnknown(
          data['calorie_goal']!,
          _calorieGoalMeta,
        ),
      );
    }
    if (data.containsKey('bedtime_hour')) {
      context.handle(
        _bedtimeHourMeta,
        bedtimeHour.isAcceptableOrUnknown(
          data['bedtime_hour']!,
          _bedtimeHourMeta,
        ),
      );
    }
    if (data.containsKey('bedtime_minute')) {
      context.handle(
        _bedtimeMinuteMeta,
        bedtimeMinute.isAcceptableOrUnknown(
          data['bedtime_minute']!,
          _bedtimeMinuteMeta,
        ),
      );
    }
    if (data.containsKey('bedtime_reminder')) {
      context.handle(
        _bedtimeReminderMeta,
        bedtimeReminder.isAcceptableOrUnknown(
          data['bedtime_reminder']!,
          _bedtimeReminderMeta,
        ),
      );
    }
    if (data.containsKey('morning_summary')) {
      context.handle(
        _morningSummaryMeta,
        morningSummary.isAcceptableOrUnknown(
          data['morning_summary']!,
          _morningSummaryMeta,
        ),
      );
    }
    if (data.containsKey('move_reminders')) {
      context.handle(
        _moveRemindersMeta,
        moveReminders.isAcceptableOrUnknown(
          data['move_reminders']!,
          _moveRemindersMeta,
        ),
      );
    }
    if (data.containsKey('low_battery_alert')) {
      context.handle(
        _lowBatteryAlertMeta,
        lowBatteryAlert.isAcceptableOrUnknown(
          data['low_battery_alert']!,
          _lowBatteryAlertMeta,
        ),
      );
    }
    if (data.containsKey('connection_paused')) {
      context.handle(
        _connectionPausedMeta,
        connectionPaused.isAcceptableOrUnknown(
          data['connection_paused']!,
          _connectionPausedMeta,
        ),
      );
    }
    if (data.containsKey('keep_connected_in_background')) {
      context.handle(
        _keepConnectedInBackgroundMeta,
        keepConnectedInBackground.isAcceptableOrUnknown(
          data['keep_connected_in_background']!,
          _keepConnectedInBackgroundMeta,
        ),
      );
    }
    if (data.containsKey('cycle_insights')) {
      context.handle(
        _cycleInsightsMeta,
        cycleInsights.isAcceptableOrUnknown(
          data['cycle_insights']!,
          _cycleInsightsMeta,
        ),
      );
    }
    if (data.containsKey('backfill_days')) {
      context.handle(
        _backfillDaysMeta,
        backfillDays.isAcceptableOrUnknown(
          data['backfill_days']!,
          _backfillDaysMeta,
        ),
      );
    }
    if (data.containsKey('theme_mode')) {
      context.handle(
        _themeModeMeta,
        themeMode.isAcceptableOrUnknown(data['theme_mode']!, _themeModeMeta),
      );
    }
    if (data.containsKey('health_sync_enabled')) {
      context.handle(
        _healthSyncEnabledMeta,
        healthSyncEnabled.isAcceptableOrUnknown(
          data['health_sync_enabled']!,
          _healthSyncEnabledMeta,
        ),
      );
    }
    if (data.containsKey('health_last_mirrored_at')) {
      context.handle(
        _healthLastMirroredAtMeta,
        healthLastMirroredAt.isAcceptableOrUnknown(
          data['health_last_mirrored_at']!,
          _healthLastMirroredAtMeta,
        ),
      );
    }
    if (data.containsKey('health_last_error')) {
      context.handle(
        _healthLastErrorMeta,
        healthLastError.isAcceptableOrUnknown(
          data['health_last_error']!,
          _healthLastErrorMeta,
        ),
      );
    }
    if (data.containsKey('gesture_templates_json')) {
      context.handle(
        _gestureTemplatesJsonMeta,
        gestureTemplatesJson.isAcceptableOrUnknown(
          data['gesture_templates_json']!,
          _gestureTemplatesJsonMeta,
        ),
      );
    }
    if (data.containsKey('active_workout_start')) {
      context.handle(
        _activeWorkoutStartMeta,
        activeWorkoutStart.isAcceptableOrUnknown(
          data['active_workout_start']!,
          _activeWorkoutStartMeta,
        ),
      );
    }
    if (data.containsKey('active_workout_kind')) {
      context.handle(
        _activeWorkoutKindMeta,
        activeWorkoutKind.isAcceptableOrUnknown(
          data['active_workout_kind']!,
          _activeWorkoutKindMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PreferenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PreferenceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      onboardingComplete: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}onboarding_complete'],
      )!,
      heightCm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height_cm'],
      )!,
      weightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weight_kg'],
      )!,
      age: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}age'],
      )!,
      sex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sex'],
      )!,
      stepGoal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}step_goal'],
      )!,
      sleepGoalMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sleep_goal_minutes'],
      )!,
      calorieGoal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}calorie_goal'],
      )!,
      bedtimeHour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bedtime_hour'],
      )!,
      bedtimeMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bedtime_minute'],
      )!,
      bedtimeReminder: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}bedtime_reminder'],
      )!,
      morningSummary: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}morning_summary'],
      )!,
      moveReminders: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}move_reminders'],
      )!,
      lowBatteryAlert: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}low_battery_alert'],
      )!,
      connectionPaused: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}connection_paused'],
      )!,
      keepConnectedInBackground: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}keep_connected_in_background'],
      )!,
      cycleInsights: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}cycle_insights'],
      )!,
      backfillDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}backfill_days'],
      )!,
      themeMode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}theme_mode'],
      )!,
      healthSyncEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}health_sync_enabled'],
      )!,
      healthLastMirroredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}health_last_mirrored_at'],
      ),
      healthLastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}health_last_error'],
      ),
      gestureTemplatesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gesture_templates_json'],
      )!,
      activeWorkoutStart: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}active_workout_start'],
      ),
      activeWorkoutKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}active_workout_kind'],
      ),
    );
  }

  @override
  $PreferencesTable createAlias(String alias) {
    return $PreferencesTable(attachedDatabase, alias);
  }
}

class PreferenceRow extends DataClass implements Insertable<PreferenceRow> {
  final int id;
  final bool onboardingComplete;
  final int heightCm;
  final int weightKg;
  final int age;
  final int sex;
  final int stepGoal;
  final int sleepGoalMinutes;

  /// Active kilocalories, not total daily energy.
  ///
  /// The ring only reports energy derived from steps, so this is compared
  /// against movement alone — never against basal metabolism. The old 2200
  /// default was a whole-day budget, which no step count could ever reach and
  /// which held the activity score near zero for everybody.
  final int calorieGoal;
  final int bedtimeHour;
  final int bedtimeMinute;
  final bool bedtimeReminder;
  final bool morningSummary;
  final bool moveReminders;
  final bool lowBatteryAlert;

  /// Hold the ring's connection while the app is not on screen.
  ///
  /// Android stops an app's process soon after it leaves the foreground, and
  /// a stopped process cannot read the ring: the charge, the day's data and
  /// the moments the ring goes on and off the charger are then seen only when
  /// the app happens to be open. Staying alive costs a standing notification,
  /// so it can be turned off. On by default because without it the rest of
  /// the app is working from a record with most of its days missing.
  final bool connectionPaused;
  final bool keepConnectedInBackground;
  final bool cycleInsights;
  final int backfillDays;
  final int themeMode;

  /// Mirror the local record into Health Connect / Apple Health.
  ///
  /// Off until asked for: besides export, this is the only way data leaves
  /// the device, so it is never something the app starts doing on its own.
  /// Which *types* travel is left to the platform's own permission screen
  /// rather than duplicated here, where the two could disagree.
  final bool healthSyncEnabled;

  /// End of the window last written out. One watermark rather than the
  /// per-stream table [SyncStates] uses: ring streams arrive independently
  /// over separate BLE commands, but the mirror runs as a single pass over a
  /// single window.
  final DateTime? healthLastMirroredAt;
  final String? healthLastError;

  /// JSON array of trained gesture templates for accelerometer matching.
  final String gestureTemplatesJson;

  /// A workout the wearer started in the app and has not yet ended. Held here
  /// rather than in memory so that closing the app does not lose it — what the
  /// ring logged meanwhile is still there to be read once it is finished.
  final DateTime? activeWorkoutStart;

  /// What they said it was, by `WorkoutKind` name, or null for "decide later".
  final String? activeWorkoutKind;
  const PreferenceRow({
    required this.id,
    required this.onboardingComplete,
    required this.heightCm,
    required this.weightKg,
    required this.age,
    required this.sex,
    required this.stepGoal,
    required this.sleepGoalMinutes,
    required this.calorieGoal,
    required this.bedtimeHour,
    required this.bedtimeMinute,
    required this.bedtimeReminder,
    required this.morningSummary,
    required this.moveReminders,
    required this.lowBatteryAlert,
    required this.connectionPaused,
    required this.keepConnectedInBackground,
    required this.cycleInsights,
    required this.backfillDays,
    required this.themeMode,
    required this.healthSyncEnabled,
    this.healthLastMirroredAt,
    this.healthLastError,
    required this.gestureTemplatesJson,
    this.activeWorkoutStart,
    this.activeWorkoutKind,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['onboarding_complete'] = Variable<bool>(onboardingComplete);
    map['height_cm'] = Variable<int>(heightCm);
    map['weight_kg'] = Variable<int>(weightKg);
    map['age'] = Variable<int>(age);
    map['sex'] = Variable<int>(sex);
    map['step_goal'] = Variable<int>(stepGoal);
    map['sleep_goal_minutes'] = Variable<int>(sleepGoalMinutes);
    map['calorie_goal'] = Variable<int>(calorieGoal);
    map['bedtime_hour'] = Variable<int>(bedtimeHour);
    map['bedtime_minute'] = Variable<int>(bedtimeMinute);
    map['bedtime_reminder'] = Variable<bool>(bedtimeReminder);
    map['morning_summary'] = Variable<bool>(morningSummary);
    map['move_reminders'] = Variable<bool>(moveReminders);
    map['low_battery_alert'] = Variable<bool>(lowBatteryAlert);
    map['connection_paused'] = Variable<bool>(connectionPaused);
    map['keep_connected_in_background'] = Variable<bool>(
      keepConnectedInBackground,
    );
    map['cycle_insights'] = Variable<bool>(cycleInsights);
    map['backfill_days'] = Variable<int>(backfillDays);
    map['theme_mode'] = Variable<int>(themeMode);
    map['health_sync_enabled'] = Variable<bool>(healthSyncEnabled);
    if (!nullToAbsent || healthLastMirroredAt != null) {
      map['health_last_mirrored_at'] = Variable<DateTime>(healthLastMirroredAt);
    }
    if (!nullToAbsent || healthLastError != null) {
      map['health_last_error'] = Variable<String>(healthLastError);
    }
    map['gesture_templates_json'] = Variable<String>(gestureTemplatesJson);
    if (!nullToAbsent || activeWorkoutStart != null) {
      map['active_workout_start'] = Variable<DateTime>(activeWorkoutStart);
    }
    if (!nullToAbsent || activeWorkoutKind != null) {
      map['active_workout_kind'] = Variable<String>(activeWorkoutKind);
    }
    return map;
  }

  PreferencesCompanion toCompanion(bool nullToAbsent) {
    return PreferencesCompanion(
      id: Value(id),
      onboardingComplete: Value(onboardingComplete),
      heightCm: Value(heightCm),
      weightKg: Value(weightKg),
      age: Value(age),
      sex: Value(sex),
      stepGoal: Value(stepGoal),
      sleepGoalMinutes: Value(sleepGoalMinutes),
      calorieGoal: Value(calorieGoal),
      bedtimeHour: Value(bedtimeHour),
      bedtimeMinute: Value(bedtimeMinute),
      bedtimeReminder: Value(bedtimeReminder),
      morningSummary: Value(morningSummary),
      moveReminders: Value(moveReminders),
      lowBatteryAlert: Value(lowBatteryAlert),
      connectionPaused: Value(connectionPaused),
      keepConnectedInBackground: Value(keepConnectedInBackground),
      cycleInsights: Value(cycleInsights),
      backfillDays: Value(backfillDays),
      themeMode: Value(themeMode),
      healthSyncEnabled: Value(healthSyncEnabled),
      healthLastMirroredAt: healthLastMirroredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(healthLastMirroredAt),
      healthLastError: healthLastError == null && nullToAbsent
          ? const Value.absent()
          : Value(healthLastError),
      gestureTemplatesJson: Value(gestureTemplatesJson),
      activeWorkoutStart: activeWorkoutStart == null && nullToAbsent
          ? const Value.absent()
          : Value(activeWorkoutStart),
      activeWorkoutKind: activeWorkoutKind == null && nullToAbsent
          ? const Value.absent()
          : Value(activeWorkoutKind),
    );
  }

  factory PreferenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PreferenceRow(
      id: serializer.fromJson<int>(json['id']),
      onboardingComplete: serializer.fromJson<bool>(json['onboardingComplete']),
      heightCm: serializer.fromJson<int>(json['heightCm']),
      weightKg: serializer.fromJson<int>(json['weightKg']),
      age: serializer.fromJson<int>(json['age']),
      sex: serializer.fromJson<int>(json['sex']),
      stepGoal: serializer.fromJson<int>(json['stepGoal']),
      sleepGoalMinutes: serializer.fromJson<int>(json['sleepGoalMinutes']),
      calorieGoal: serializer.fromJson<int>(json['calorieGoal']),
      bedtimeHour: serializer.fromJson<int>(json['bedtimeHour']),
      bedtimeMinute: serializer.fromJson<int>(json['bedtimeMinute']),
      bedtimeReminder: serializer.fromJson<bool>(json['bedtimeReminder']),
      morningSummary: serializer.fromJson<bool>(json['morningSummary']),
      moveReminders: serializer.fromJson<bool>(json['moveReminders']),
      lowBatteryAlert: serializer.fromJson<bool>(json['lowBatteryAlert']),
      connectionPaused: serializer.fromJson<bool>(json['connectionPaused']),
      keepConnectedInBackground: serializer.fromJson<bool>(
        json['keepConnectedInBackground'],
      ),
      cycleInsights: serializer.fromJson<bool>(json['cycleInsights']),
      backfillDays: serializer.fromJson<int>(json['backfillDays']),
      themeMode: serializer.fromJson<int>(json['themeMode']),
      healthSyncEnabled: serializer.fromJson<bool>(json['healthSyncEnabled']),
      healthLastMirroredAt: serializer.fromJson<DateTime?>(
        json['healthLastMirroredAt'],
      ),
      healthLastError: serializer.fromJson<String?>(json['healthLastError']),
      gestureTemplatesJson: serializer.fromJson<String>(
        json['gestureTemplatesJson'],
      ),
      activeWorkoutStart: serializer.fromJson<DateTime?>(
        json['activeWorkoutStart'],
      ),
      activeWorkoutKind: serializer.fromJson<String?>(
        json['activeWorkoutKind'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'onboardingComplete': serializer.toJson<bool>(onboardingComplete),
      'heightCm': serializer.toJson<int>(heightCm),
      'weightKg': serializer.toJson<int>(weightKg),
      'age': serializer.toJson<int>(age),
      'sex': serializer.toJson<int>(sex),
      'stepGoal': serializer.toJson<int>(stepGoal),
      'sleepGoalMinutes': serializer.toJson<int>(sleepGoalMinutes),
      'calorieGoal': serializer.toJson<int>(calorieGoal),
      'bedtimeHour': serializer.toJson<int>(bedtimeHour),
      'bedtimeMinute': serializer.toJson<int>(bedtimeMinute),
      'bedtimeReminder': serializer.toJson<bool>(bedtimeReminder),
      'morningSummary': serializer.toJson<bool>(morningSummary),
      'moveReminders': serializer.toJson<bool>(moveReminders),
      'lowBatteryAlert': serializer.toJson<bool>(lowBatteryAlert),
      'connectionPaused': serializer.toJson<bool>(connectionPaused),
      'keepConnectedInBackground': serializer.toJson<bool>(
        keepConnectedInBackground,
      ),
      'cycleInsights': serializer.toJson<bool>(cycleInsights),
      'backfillDays': serializer.toJson<int>(backfillDays),
      'themeMode': serializer.toJson<int>(themeMode),
      'healthSyncEnabled': serializer.toJson<bool>(healthSyncEnabled),
      'healthLastMirroredAt': serializer.toJson<DateTime?>(
        healthLastMirroredAt,
      ),
      'healthLastError': serializer.toJson<String?>(healthLastError),
      'gestureTemplatesJson': serializer.toJson<String>(gestureTemplatesJson),
      'activeWorkoutStart': serializer.toJson<DateTime?>(activeWorkoutStart),
      'activeWorkoutKind': serializer.toJson<String?>(activeWorkoutKind),
    };
  }

  PreferenceRow copyWith({
    int? id,
    bool? onboardingComplete,
    int? heightCm,
    int? weightKg,
    int? age,
    int? sex,
    int? stepGoal,
    int? sleepGoalMinutes,
    int? calorieGoal,
    int? bedtimeHour,
    int? bedtimeMinute,
    bool? bedtimeReminder,
    bool? morningSummary,
    bool? moveReminders,
    bool? lowBatteryAlert,
    bool? connectionPaused,
    bool? keepConnectedInBackground,
    bool? cycleInsights,
    int? backfillDays,
    int? themeMode,
    bool? healthSyncEnabled,
    Value<DateTime?> healthLastMirroredAt = const Value.absent(),
    Value<String?> healthLastError = const Value.absent(),
    String? gestureTemplatesJson,
    Value<DateTime?> activeWorkoutStart = const Value.absent(),
    Value<String?> activeWorkoutKind = const Value.absent(),
  }) => PreferenceRow(
    id: id ?? this.id,
    onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    heightCm: heightCm ?? this.heightCm,
    weightKg: weightKg ?? this.weightKg,
    age: age ?? this.age,
    sex: sex ?? this.sex,
    stepGoal: stepGoal ?? this.stepGoal,
    sleepGoalMinutes: sleepGoalMinutes ?? this.sleepGoalMinutes,
    calorieGoal: calorieGoal ?? this.calorieGoal,
    bedtimeHour: bedtimeHour ?? this.bedtimeHour,
    bedtimeMinute: bedtimeMinute ?? this.bedtimeMinute,
    bedtimeReminder: bedtimeReminder ?? this.bedtimeReminder,
    morningSummary: morningSummary ?? this.morningSummary,
    moveReminders: moveReminders ?? this.moveReminders,
    lowBatteryAlert: lowBatteryAlert ?? this.lowBatteryAlert,
    connectionPaused: connectionPaused ?? this.connectionPaused,
    keepConnectedInBackground:
        keepConnectedInBackground ?? this.keepConnectedInBackground,
    cycleInsights: cycleInsights ?? this.cycleInsights,
    backfillDays: backfillDays ?? this.backfillDays,
    themeMode: themeMode ?? this.themeMode,
    healthSyncEnabled: healthSyncEnabled ?? this.healthSyncEnabled,
    healthLastMirroredAt: healthLastMirroredAt.present
        ? healthLastMirroredAt.value
        : this.healthLastMirroredAt,
    healthLastError: healthLastError.present
        ? healthLastError.value
        : this.healthLastError,
    gestureTemplatesJson: gestureTemplatesJson ?? this.gestureTemplatesJson,
    activeWorkoutStart: activeWorkoutStart.present
        ? activeWorkoutStart.value
        : this.activeWorkoutStart,
    activeWorkoutKind: activeWorkoutKind.present
        ? activeWorkoutKind.value
        : this.activeWorkoutKind,
  );
  PreferenceRow copyWithCompanion(PreferencesCompanion data) {
    return PreferenceRow(
      id: data.id.present ? data.id.value : this.id,
      onboardingComplete: data.onboardingComplete.present
          ? data.onboardingComplete.value
          : this.onboardingComplete,
      heightCm: data.heightCm.present ? data.heightCm.value : this.heightCm,
      weightKg: data.weightKg.present ? data.weightKg.value : this.weightKg,
      age: data.age.present ? data.age.value : this.age,
      sex: data.sex.present ? data.sex.value : this.sex,
      stepGoal: data.stepGoal.present ? data.stepGoal.value : this.stepGoal,
      sleepGoalMinutes: data.sleepGoalMinutes.present
          ? data.sleepGoalMinutes.value
          : this.sleepGoalMinutes,
      calorieGoal: data.calorieGoal.present
          ? data.calorieGoal.value
          : this.calorieGoal,
      bedtimeHour: data.bedtimeHour.present
          ? data.bedtimeHour.value
          : this.bedtimeHour,
      bedtimeMinute: data.bedtimeMinute.present
          ? data.bedtimeMinute.value
          : this.bedtimeMinute,
      bedtimeReminder: data.bedtimeReminder.present
          ? data.bedtimeReminder.value
          : this.bedtimeReminder,
      morningSummary: data.morningSummary.present
          ? data.morningSummary.value
          : this.morningSummary,
      moveReminders: data.moveReminders.present
          ? data.moveReminders.value
          : this.moveReminders,
      lowBatteryAlert: data.lowBatteryAlert.present
          ? data.lowBatteryAlert.value
          : this.lowBatteryAlert,
      connectionPaused: data.connectionPaused.present
          ? data.connectionPaused.value
          : this.connectionPaused,
      keepConnectedInBackground: data.keepConnectedInBackground.present
          ? data.keepConnectedInBackground.value
          : this.keepConnectedInBackground,
      cycleInsights: data.cycleInsights.present
          ? data.cycleInsights.value
          : this.cycleInsights,
      backfillDays: data.backfillDays.present
          ? data.backfillDays.value
          : this.backfillDays,
      themeMode: data.themeMode.present ? data.themeMode.value : this.themeMode,
      healthSyncEnabled: data.healthSyncEnabled.present
          ? data.healthSyncEnabled.value
          : this.healthSyncEnabled,
      healthLastMirroredAt: data.healthLastMirroredAt.present
          ? data.healthLastMirroredAt.value
          : this.healthLastMirroredAt,
      healthLastError: data.healthLastError.present
          ? data.healthLastError.value
          : this.healthLastError,
      gestureTemplatesJson: data.gestureTemplatesJson.present
          ? data.gestureTemplatesJson.value
          : this.gestureTemplatesJson,
      activeWorkoutStart: data.activeWorkoutStart.present
          ? data.activeWorkoutStart.value
          : this.activeWorkoutStart,
      activeWorkoutKind: data.activeWorkoutKind.present
          ? data.activeWorkoutKind.value
          : this.activeWorkoutKind,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PreferenceRow(')
          ..write('id: $id, ')
          ..write('onboardingComplete: $onboardingComplete, ')
          ..write('heightCm: $heightCm, ')
          ..write('weightKg: $weightKg, ')
          ..write('age: $age, ')
          ..write('sex: $sex, ')
          ..write('stepGoal: $stepGoal, ')
          ..write('sleepGoalMinutes: $sleepGoalMinutes, ')
          ..write('calorieGoal: $calorieGoal, ')
          ..write('bedtimeHour: $bedtimeHour, ')
          ..write('bedtimeMinute: $bedtimeMinute, ')
          ..write('bedtimeReminder: $bedtimeReminder, ')
          ..write('morningSummary: $morningSummary, ')
          ..write('moveReminders: $moveReminders, ')
          ..write('lowBatteryAlert: $lowBatteryAlert, ')
          ..write('connectionPaused: $connectionPaused, ')
          ..write('keepConnectedInBackground: $keepConnectedInBackground, ')
          ..write('cycleInsights: $cycleInsights, ')
          ..write('backfillDays: $backfillDays, ')
          ..write('themeMode: $themeMode, ')
          ..write('healthSyncEnabled: $healthSyncEnabled, ')
          ..write('healthLastMirroredAt: $healthLastMirroredAt, ')
          ..write('healthLastError: $healthLastError, ')
          ..write('gestureTemplatesJson: $gestureTemplatesJson, ')
          ..write('activeWorkoutStart: $activeWorkoutStart, ')
          ..write('activeWorkoutKind: $activeWorkoutKind')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    onboardingComplete,
    heightCm,
    weightKg,
    age,
    sex,
    stepGoal,
    sleepGoalMinutes,
    calorieGoal,
    bedtimeHour,
    bedtimeMinute,
    bedtimeReminder,
    morningSummary,
    moveReminders,
    lowBatteryAlert,
    connectionPaused,
    keepConnectedInBackground,
    cycleInsights,
    backfillDays,
    themeMode,
    healthSyncEnabled,
    healthLastMirroredAt,
    healthLastError,
    gestureTemplatesJson,
    activeWorkoutStart,
    activeWorkoutKind,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PreferenceRow &&
          other.id == this.id &&
          other.onboardingComplete == this.onboardingComplete &&
          other.heightCm == this.heightCm &&
          other.weightKg == this.weightKg &&
          other.age == this.age &&
          other.sex == this.sex &&
          other.stepGoal == this.stepGoal &&
          other.sleepGoalMinutes == this.sleepGoalMinutes &&
          other.calorieGoal == this.calorieGoal &&
          other.bedtimeHour == this.bedtimeHour &&
          other.bedtimeMinute == this.bedtimeMinute &&
          other.bedtimeReminder == this.bedtimeReminder &&
          other.morningSummary == this.morningSummary &&
          other.moveReminders == this.moveReminders &&
          other.lowBatteryAlert == this.lowBatteryAlert &&
          other.connectionPaused == this.connectionPaused &&
          other.keepConnectedInBackground == this.keepConnectedInBackground &&
          other.cycleInsights == this.cycleInsights &&
          other.backfillDays == this.backfillDays &&
          other.themeMode == this.themeMode &&
          other.healthSyncEnabled == this.healthSyncEnabled &&
          other.healthLastMirroredAt == this.healthLastMirroredAt &&
          other.healthLastError == this.healthLastError &&
          other.gestureTemplatesJson == this.gestureTemplatesJson &&
          other.activeWorkoutStart == this.activeWorkoutStart &&
          other.activeWorkoutKind == this.activeWorkoutKind);
}

class PreferencesCompanion extends UpdateCompanion<PreferenceRow> {
  final Value<int> id;
  final Value<bool> onboardingComplete;
  final Value<int> heightCm;
  final Value<int> weightKg;
  final Value<int> age;
  final Value<int> sex;
  final Value<int> stepGoal;
  final Value<int> sleepGoalMinutes;
  final Value<int> calorieGoal;
  final Value<int> bedtimeHour;
  final Value<int> bedtimeMinute;
  final Value<bool> bedtimeReminder;
  final Value<bool> morningSummary;
  final Value<bool> moveReminders;
  final Value<bool> lowBatteryAlert;
  final Value<bool> connectionPaused;
  final Value<bool> keepConnectedInBackground;
  final Value<bool> cycleInsights;
  final Value<int> backfillDays;
  final Value<int> themeMode;
  final Value<bool> healthSyncEnabled;
  final Value<DateTime?> healthLastMirroredAt;
  final Value<String?> healthLastError;
  final Value<String> gestureTemplatesJson;
  final Value<DateTime?> activeWorkoutStart;
  final Value<String?> activeWorkoutKind;
  const PreferencesCompanion({
    this.id = const Value.absent(),
    this.onboardingComplete = const Value.absent(),
    this.heightCm = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.age = const Value.absent(),
    this.sex = const Value.absent(),
    this.stepGoal = const Value.absent(),
    this.sleepGoalMinutes = const Value.absent(),
    this.calorieGoal = const Value.absent(),
    this.bedtimeHour = const Value.absent(),
    this.bedtimeMinute = const Value.absent(),
    this.bedtimeReminder = const Value.absent(),
    this.morningSummary = const Value.absent(),
    this.moveReminders = const Value.absent(),
    this.lowBatteryAlert = const Value.absent(),
    this.connectionPaused = const Value.absent(),
    this.keepConnectedInBackground = const Value.absent(),
    this.cycleInsights = const Value.absent(),
    this.backfillDays = const Value.absent(),
    this.themeMode = const Value.absent(),
    this.healthSyncEnabled = const Value.absent(),
    this.healthLastMirroredAt = const Value.absent(),
    this.healthLastError = const Value.absent(),
    this.gestureTemplatesJson = const Value.absent(),
    this.activeWorkoutStart = const Value.absent(),
    this.activeWorkoutKind = const Value.absent(),
  });
  PreferencesCompanion.insert({
    this.id = const Value.absent(),
    this.onboardingComplete = const Value.absent(),
    this.heightCm = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.age = const Value.absent(),
    this.sex = const Value.absent(),
    this.stepGoal = const Value.absent(),
    this.sleepGoalMinutes = const Value.absent(),
    this.calorieGoal = const Value.absent(),
    this.bedtimeHour = const Value.absent(),
    this.bedtimeMinute = const Value.absent(),
    this.bedtimeReminder = const Value.absent(),
    this.morningSummary = const Value.absent(),
    this.moveReminders = const Value.absent(),
    this.lowBatteryAlert = const Value.absent(),
    this.connectionPaused = const Value.absent(),
    this.keepConnectedInBackground = const Value.absent(),
    this.cycleInsights = const Value.absent(),
    this.backfillDays = const Value.absent(),
    this.themeMode = const Value.absent(),
    this.healthSyncEnabled = const Value.absent(),
    this.healthLastMirroredAt = const Value.absent(),
    this.healthLastError = const Value.absent(),
    this.gestureTemplatesJson = const Value.absent(),
    this.activeWorkoutStart = const Value.absent(),
    this.activeWorkoutKind = const Value.absent(),
  });
  static Insertable<PreferenceRow> custom({
    Expression<int>? id,
    Expression<bool>? onboardingComplete,
    Expression<int>? heightCm,
    Expression<int>? weightKg,
    Expression<int>? age,
    Expression<int>? sex,
    Expression<int>? stepGoal,
    Expression<int>? sleepGoalMinutes,
    Expression<int>? calorieGoal,
    Expression<int>? bedtimeHour,
    Expression<int>? bedtimeMinute,
    Expression<bool>? bedtimeReminder,
    Expression<bool>? morningSummary,
    Expression<bool>? moveReminders,
    Expression<bool>? lowBatteryAlert,
    Expression<bool>? connectionPaused,
    Expression<bool>? keepConnectedInBackground,
    Expression<bool>? cycleInsights,
    Expression<int>? backfillDays,
    Expression<int>? themeMode,
    Expression<bool>? healthSyncEnabled,
    Expression<DateTime>? healthLastMirroredAt,
    Expression<String>? healthLastError,
    Expression<String>? gestureTemplatesJson,
    Expression<DateTime>? activeWorkoutStart,
    Expression<String>? activeWorkoutKind,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (onboardingComplete != null) 'onboarding_complete': onboardingComplete,
      if (heightCm != null) 'height_cm': heightCm,
      if (weightKg != null) 'weight_kg': weightKg,
      if (age != null) 'age': age,
      if (sex != null) 'sex': sex,
      if (stepGoal != null) 'step_goal': stepGoal,
      if (sleepGoalMinutes != null) 'sleep_goal_minutes': sleepGoalMinutes,
      if (calorieGoal != null) 'calorie_goal': calorieGoal,
      if (bedtimeHour != null) 'bedtime_hour': bedtimeHour,
      if (bedtimeMinute != null) 'bedtime_minute': bedtimeMinute,
      if (bedtimeReminder != null) 'bedtime_reminder': bedtimeReminder,
      if (morningSummary != null) 'morning_summary': morningSummary,
      if (moveReminders != null) 'move_reminders': moveReminders,
      if (lowBatteryAlert != null) 'low_battery_alert': lowBatteryAlert,
      if (connectionPaused != null) 'connection_paused': connectionPaused,
      if (keepConnectedInBackground != null)
        'keep_connected_in_background': keepConnectedInBackground,
      if (cycleInsights != null) 'cycle_insights': cycleInsights,
      if (backfillDays != null) 'backfill_days': backfillDays,
      if (themeMode != null) 'theme_mode': themeMode,
      if (healthSyncEnabled != null) 'health_sync_enabled': healthSyncEnabled,
      if (healthLastMirroredAt != null)
        'health_last_mirrored_at': healthLastMirroredAt,
      if (healthLastError != null) 'health_last_error': healthLastError,
      if (gestureTemplatesJson != null)
        'gesture_templates_json': gestureTemplatesJson,
      if (activeWorkoutStart != null)
        'active_workout_start': activeWorkoutStart,
      if (activeWorkoutKind != null) 'active_workout_kind': activeWorkoutKind,
    });
  }

  PreferencesCompanion copyWith({
    Value<int>? id,
    Value<bool>? onboardingComplete,
    Value<int>? heightCm,
    Value<int>? weightKg,
    Value<int>? age,
    Value<int>? sex,
    Value<int>? stepGoal,
    Value<int>? sleepGoalMinutes,
    Value<int>? calorieGoal,
    Value<int>? bedtimeHour,
    Value<int>? bedtimeMinute,
    Value<bool>? bedtimeReminder,
    Value<bool>? morningSummary,
    Value<bool>? moveReminders,
    Value<bool>? lowBatteryAlert,
    Value<bool>? connectionPaused,
    Value<bool>? keepConnectedInBackground,
    Value<bool>? cycleInsights,
    Value<int>? backfillDays,
    Value<int>? themeMode,
    Value<bool>? healthSyncEnabled,
    Value<DateTime?>? healthLastMirroredAt,
    Value<String?>? healthLastError,
    Value<String>? gestureTemplatesJson,
    Value<DateTime?>? activeWorkoutStart,
    Value<String?>? activeWorkoutKind,
  }) {
    return PreferencesCompanion(
      id: id ?? this.id,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      age: age ?? this.age,
      sex: sex ?? this.sex,
      stepGoal: stepGoal ?? this.stepGoal,
      sleepGoalMinutes: sleepGoalMinutes ?? this.sleepGoalMinutes,
      calorieGoal: calorieGoal ?? this.calorieGoal,
      bedtimeHour: bedtimeHour ?? this.bedtimeHour,
      bedtimeMinute: bedtimeMinute ?? this.bedtimeMinute,
      bedtimeReminder: bedtimeReminder ?? this.bedtimeReminder,
      morningSummary: morningSummary ?? this.morningSummary,
      moveReminders: moveReminders ?? this.moveReminders,
      lowBatteryAlert: lowBatteryAlert ?? this.lowBatteryAlert,
      connectionPaused: connectionPaused ?? this.connectionPaused,
      keepConnectedInBackground:
          keepConnectedInBackground ?? this.keepConnectedInBackground,
      cycleInsights: cycleInsights ?? this.cycleInsights,
      backfillDays: backfillDays ?? this.backfillDays,
      themeMode: themeMode ?? this.themeMode,
      healthSyncEnabled: healthSyncEnabled ?? this.healthSyncEnabled,
      healthLastMirroredAt: healthLastMirroredAt ?? this.healthLastMirroredAt,
      healthLastError: healthLastError ?? this.healthLastError,
      gestureTemplatesJson: gestureTemplatesJson ?? this.gestureTemplatesJson,
      activeWorkoutStart: activeWorkoutStart ?? this.activeWorkoutStart,
      activeWorkoutKind: activeWorkoutKind ?? this.activeWorkoutKind,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (onboardingComplete.present) {
      map['onboarding_complete'] = Variable<bool>(onboardingComplete.value);
    }
    if (heightCm.present) {
      map['height_cm'] = Variable<int>(heightCm.value);
    }
    if (weightKg.present) {
      map['weight_kg'] = Variable<int>(weightKg.value);
    }
    if (age.present) {
      map['age'] = Variable<int>(age.value);
    }
    if (sex.present) {
      map['sex'] = Variable<int>(sex.value);
    }
    if (stepGoal.present) {
      map['step_goal'] = Variable<int>(stepGoal.value);
    }
    if (sleepGoalMinutes.present) {
      map['sleep_goal_minutes'] = Variable<int>(sleepGoalMinutes.value);
    }
    if (calorieGoal.present) {
      map['calorie_goal'] = Variable<int>(calorieGoal.value);
    }
    if (bedtimeHour.present) {
      map['bedtime_hour'] = Variable<int>(bedtimeHour.value);
    }
    if (bedtimeMinute.present) {
      map['bedtime_minute'] = Variable<int>(bedtimeMinute.value);
    }
    if (bedtimeReminder.present) {
      map['bedtime_reminder'] = Variable<bool>(bedtimeReminder.value);
    }
    if (morningSummary.present) {
      map['morning_summary'] = Variable<bool>(morningSummary.value);
    }
    if (moveReminders.present) {
      map['move_reminders'] = Variable<bool>(moveReminders.value);
    }
    if (lowBatteryAlert.present) {
      map['low_battery_alert'] = Variable<bool>(lowBatteryAlert.value);
    }
    if (connectionPaused.present) {
      map['connection_paused'] = Variable<bool>(connectionPaused.value);
    }
    if (keepConnectedInBackground.present) {
      map['keep_connected_in_background'] = Variable<bool>(
        keepConnectedInBackground.value,
      );
    }
    if (cycleInsights.present) {
      map['cycle_insights'] = Variable<bool>(cycleInsights.value);
    }
    if (backfillDays.present) {
      map['backfill_days'] = Variable<int>(backfillDays.value);
    }
    if (themeMode.present) {
      map['theme_mode'] = Variable<int>(themeMode.value);
    }
    if (healthSyncEnabled.present) {
      map['health_sync_enabled'] = Variable<bool>(healthSyncEnabled.value);
    }
    if (healthLastMirroredAt.present) {
      map['health_last_mirrored_at'] = Variable<DateTime>(
        healthLastMirroredAt.value,
      );
    }
    if (healthLastError.present) {
      map['health_last_error'] = Variable<String>(healthLastError.value);
    }
    if (gestureTemplatesJson.present) {
      map['gesture_templates_json'] = Variable<String>(
        gestureTemplatesJson.value,
      );
    }
    if (activeWorkoutStart.present) {
      map['active_workout_start'] = Variable<DateTime>(
        activeWorkoutStart.value,
      );
    }
    if (activeWorkoutKind.present) {
      map['active_workout_kind'] = Variable<String>(activeWorkoutKind.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PreferencesCompanion(')
          ..write('id: $id, ')
          ..write('onboardingComplete: $onboardingComplete, ')
          ..write('heightCm: $heightCm, ')
          ..write('weightKg: $weightKg, ')
          ..write('age: $age, ')
          ..write('sex: $sex, ')
          ..write('stepGoal: $stepGoal, ')
          ..write('sleepGoalMinutes: $sleepGoalMinutes, ')
          ..write('calorieGoal: $calorieGoal, ')
          ..write('bedtimeHour: $bedtimeHour, ')
          ..write('bedtimeMinute: $bedtimeMinute, ')
          ..write('bedtimeReminder: $bedtimeReminder, ')
          ..write('morningSummary: $morningSummary, ')
          ..write('moveReminders: $moveReminders, ')
          ..write('lowBatteryAlert: $lowBatteryAlert, ')
          ..write('connectionPaused: $connectionPaused, ')
          ..write('keepConnectedInBackground: $keepConnectedInBackground, ')
          ..write('cycleInsights: $cycleInsights, ')
          ..write('backfillDays: $backfillDays, ')
          ..write('themeMode: $themeMode, ')
          ..write('healthSyncEnabled: $healthSyncEnabled, ')
          ..write('healthLastMirroredAt: $healthLastMirroredAt, ')
          ..write('healthLastError: $healthLastError, ')
          ..write('gestureTemplatesJson: $gestureTemplatesJson, ')
          ..write('activeWorkoutStart: $activeWorkoutStart, ')
          ..write('activeWorkoutKind: $activeWorkoutKind')
          ..write(')'))
        .toString();
  }
}

class $LocalDocumentsTable extends LocalDocuments
    with TableInfo<$LocalDocumentsTable, LocalDocumentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalDocumentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _healthDataMeta = const VerificationMeta(
    'healthData',
  );
  @override
  late final GeneratedColumn<bool> healthData = GeneratedColumn<bool>(
    'health_data',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("health_data" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, payload, healthData, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_documents';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalDocumentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('health_data')) {
      context.handle(
        _healthDataMeta,
        healthData.isAcceptableOrUnknown(data['health_data']!, _healthDataMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  LocalDocumentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalDocumentRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      healthData: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}health_data'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalDocumentsTable createAlias(String alias) {
    return $LocalDocumentsTable(attachedDatabase, alias);
  }
}

class LocalDocumentRow extends DataClass
    implements Insertable<LocalDocumentRow> {
  final String key;
  final String payload;
  final bool healthData;
  final DateTime updatedAt;
  const LocalDocumentRow({
    required this.key,
    required this.payload,
    required this.healthData,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['payload'] = Variable<String>(payload);
    map['health_data'] = Variable<bool>(healthData);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalDocumentsCompanion toCompanion(bool nullToAbsent) {
    return LocalDocumentsCompanion(
      key: Value(key),
      payload: Value(payload),
      healthData: Value(healthData),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalDocumentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalDocumentRow(
      key: serializer.fromJson<String>(json['key']),
      payload: serializer.fromJson<String>(json['payload']),
      healthData: serializer.fromJson<bool>(json['healthData']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'payload': serializer.toJson<String>(payload),
      'healthData': serializer.toJson<bool>(healthData),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalDocumentRow copyWith({
    String? key,
    String? payload,
    bool? healthData,
    DateTime? updatedAt,
  }) => LocalDocumentRow(
    key: key ?? this.key,
    payload: payload ?? this.payload,
    healthData: healthData ?? this.healthData,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalDocumentRow copyWithCompanion(LocalDocumentsCompanion data) {
    return LocalDocumentRow(
      key: data.key.present ? data.key.value : this.key,
      payload: data.payload.present ? data.payload.value : this.payload,
      healthData: data.healthData.present
          ? data.healthData.value
          : this.healthData,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalDocumentRow(')
          ..write('key: $key, ')
          ..write('payload: $payload, ')
          ..write('healthData: $healthData, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, payload, healthData, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalDocumentRow &&
          other.key == this.key &&
          other.payload == this.payload &&
          other.healthData == this.healthData &&
          other.updatedAt == this.updatedAt);
}

class LocalDocumentsCompanion extends UpdateCompanion<LocalDocumentRow> {
  final Value<String> key;
  final Value<String> payload;
  final Value<bool> healthData;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalDocumentsCompanion({
    this.key = const Value.absent(),
    this.payload = const Value.absent(),
    this.healthData = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalDocumentsCompanion.insert({
    required String key,
    required String payload,
    this.healthData = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       payload = Value(payload),
       updatedAt = Value(updatedAt);
  static Insertable<LocalDocumentRow> custom({
    Expression<String>? key,
    Expression<String>? payload,
    Expression<bool>? healthData,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (payload != null) 'payload': payload,
      if (healthData != null) 'health_data': healthData,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalDocumentsCompanion copyWith({
    Value<String>? key,
    Value<String>? payload,
    Value<bool>? healthData,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalDocumentsCompanion(
      key: key ?? this.key,
      payload: payload ?? this.payload,
      healthData: healthData ?? this.healthData,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (healthData.present) {
      map['health_data'] = Variable<bool>(healthData.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalDocumentsCompanion(')
          ..write('key: $key, ')
          ..write('payload: $payload, ')
          ..write('healthData: $healthData, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SampleEvidenceTable extends SampleEvidence
    with TableInfo<$SampleEvidenceTable, SampleEvidenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SampleEvidenceTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _streamMeta = const VerificationMeta('stream');
  @override
  late final GeneratedColumn<String> stream = GeneratedColumn<String>(
    'stream',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firmwareMeta = const VerificationMeta(
    'firmware',
  );
  @override
  late final GeneratedColumn<String> firmware = GeneratedColumn<String>(
    'firmware',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hardwareMeta = const VerificationMeta(
    'hardware',
  );
  @override
  late final GeneratedColumn<String> hardware = GeneratedColumn<String>(
    'hardware',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _definitionMeta = const VerificationMeta(
    'definition',
  );
  @override
  late final GeneratedColumn<String> definition = GeneratedColumn<String>(
    'definition',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _observedAtMeta = const VerificationMeta(
    'observedAt',
  );
  @override
  late final GeneratedColumn<DateTime> observedAt = GeneratedColumn<DateTime>(
    'observed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    stream,
    timestamp,
    firmware,
    hardware,
    definition,
    observedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sample_evidence';
  @override
  VerificationContext validateIntegrity(
    Insertable<SampleEvidenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stream')) {
      context.handle(
        _streamMeta,
        stream.isAcceptableOrUnknown(data['stream']!, _streamMeta),
      );
    } else if (isInserting) {
      context.missing(_streamMeta);
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('firmware')) {
      context.handle(
        _firmwareMeta,
        firmware.isAcceptableOrUnknown(data['firmware']!, _firmwareMeta),
      );
    }
    if (data.containsKey('hardware')) {
      context.handle(
        _hardwareMeta,
        hardware.isAcceptableOrUnknown(data['hardware']!, _hardwareMeta),
      );
    }
    if (data.containsKey('definition')) {
      context.handle(
        _definitionMeta,
        definition.isAcceptableOrUnknown(data['definition']!, _definitionMeta),
      );
    } else if (isInserting) {
      context.missing(_definitionMeta);
    }
    if (data.containsKey('observed_at')) {
      context.handle(
        _observedAtMeta,
        observedAt.isAcceptableOrUnknown(data['observed_at']!, _observedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_observedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {stream, timestamp};
  @override
  SampleEvidenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SampleEvidenceRow(
      stream: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stream'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      firmware: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}firmware'],
      ),
      hardware: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hardware'],
      ),
      definition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}definition'],
      )!,
      observedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}observed_at'],
      )!,
    );
  }

  @override
  $SampleEvidenceTable createAlias(String alias) {
    return $SampleEvidenceTable(attachedDatabase, alias);
  }
}

class SampleEvidenceRow extends DataClass
    implements Insertable<SampleEvidenceRow> {
  final String stream;
  final DateTime timestamp;
  final String? firmware;
  final String? hardware;
  final String definition;
  final DateTime observedAt;
  const SampleEvidenceRow({
    required this.stream,
    required this.timestamp,
    this.firmware,
    this.hardware,
    required this.definition,
    required this.observedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stream'] = Variable<String>(stream);
    map['timestamp'] = Variable<DateTime>(timestamp);
    if (!nullToAbsent || firmware != null) {
      map['firmware'] = Variable<String>(firmware);
    }
    if (!nullToAbsent || hardware != null) {
      map['hardware'] = Variable<String>(hardware);
    }
    map['definition'] = Variable<String>(definition);
    map['observed_at'] = Variable<DateTime>(observedAt);
    return map;
  }

  SampleEvidenceCompanion toCompanion(bool nullToAbsent) {
    return SampleEvidenceCompanion(
      stream: Value(stream),
      timestamp: Value(timestamp),
      firmware: firmware == null && nullToAbsent
          ? const Value.absent()
          : Value(firmware),
      hardware: hardware == null && nullToAbsent
          ? const Value.absent()
          : Value(hardware),
      definition: Value(definition),
      observedAt: Value(observedAt),
    );
  }

  factory SampleEvidenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SampleEvidenceRow(
      stream: serializer.fromJson<String>(json['stream']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      firmware: serializer.fromJson<String?>(json['firmware']),
      hardware: serializer.fromJson<String?>(json['hardware']),
      definition: serializer.fromJson<String>(json['definition']),
      observedAt: serializer.fromJson<DateTime>(json['observedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stream': serializer.toJson<String>(stream),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'firmware': serializer.toJson<String?>(firmware),
      'hardware': serializer.toJson<String?>(hardware),
      'definition': serializer.toJson<String>(definition),
      'observedAt': serializer.toJson<DateTime>(observedAt),
    };
  }

  SampleEvidenceRow copyWith({
    String? stream,
    DateTime? timestamp,
    Value<String?> firmware = const Value.absent(),
    Value<String?> hardware = const Value.absent(),
    String? definition,
    DateTime? observedAt,
  }) => SampleEvidenceRow(
    stream: stream ?? this.stream,
    timestamp: timestamp ?? this.timestamp,
    firmware: firmware.present ? firmware.value : this.firmware,
    hardware: hardware.present ? hardware.value : this.hardware,
    definition: definition ?? this.definition,
    observedAt: observedAt ?? this.observedAt,
  );
  SampleEvidenceRow copyWithCompanion(SampleEvidenceCompanion data) {
    return SampleEvidenceRow(
      stream: data.stream.present ? data.stream.value : this.stream,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      firmware: data.firmware.present ? data.firmware.value : this.firmware,
      hardware: data.hardware.present ? data.hardware.value : this.hardware,
      definition: data.definition.present
          ? data.definition.value
          : this.definition,
      observedAt: data.observedAt.present
          ? data.observedAt.value
          : this.observedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SampleEvidenceRow(')
          ..write('stream: $stream, ')
          ..write('timestamp: $timestamp, ')
          ..write('firmware: $firmware, ')
          ..write('hardware: $hardware, ')
          ..write('definition: $definition, ')
          ..write('observedAt: $observedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    stream,
    timestamp,
    firmware,
    hardware,
    definition,
    observedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SampleEvidenceRow &&
          other.stream == this.stream &&
          other.timestamp == this.timestamp &&
          other.firmware == this.firmware &&
          other.hardware == this.hardware &&
          other.definition == this.definition &&
          other.observedAt == this.observedAt);
}

class SampleEvidenceCompanion extends UpdateCompanion<SampleEvidenceRow> {
  final Value<String> stream;
  final Value<DateTime> timestamp;
  final Value<String?> firmware;
  final Value<String?> hardware;
  final Value<String> definition;
  final Value<DateTime> observedAt;
  final Value<int> rowid;
  const SampleEvidenceCompanion({
    this.stream = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.firmware = const Value.absent(),
    this.hardware = const Value.absent(),
    this.definition = const Value.absent(),
    this.observedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SampleEvidenceCompanion.insert({
    required String stream,
    required DateTime timestamp,
    this.firmware = const Value.absent(),
    this.hardware = const Value.absent(),
    required String definition,
    required DateTime observedAt,
    this.rowid = const Value.absent(),
  }) : stream = Value(stream),
       timestamp = Value(timestamp),
       definition = Value(definition),
       observedAt = Value(observedAt);
  static Insertable<SampleEvidenceRow> custom({
    Expression<String>? stream,
    Expression<DateTime>? timestamp,
    Expression<String>? firmware,
    Expression<String>? hardware,
    Expression<String>? definition,
    Expression<DateTime>? observedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stream != null) 'stream': stream,
      if (timestamp != null) 'timestamp': timestamp,
      if (firmware != null) 'firmware': firmware,
      if (hardware != null) 'hardware': hardware,
      if (definition != null) 'definition': definition,
      if (observedAt != null) 'observed_at': observedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SampleEvidenceCompanion copyWith({
    Value<String>? stream,
    Value<DateTime>? timestamp,
    Value<String?>? firmware,
    Value<String?>? hardware,
    Value<String>? definition,
    Value<DateTime>? observedAt,
    Value<int>? rowid,
  }) {
    return SampleEvidenceCompanion(
      stream: stream ?? this.stream,
      timestamp: timestamp ?? this.timestamp,
      firmware: firmware ?? this.firmware,
      hardware: hardware ?? this.hardware,
      definition: definition ?? this.definition,
      observedAt: observedAt ?? this.observedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stream.present) {
      map['stream'] = Variable<String>(stream.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (firmware.present) {
      map['firmware'] = Variable<String>(firmware.value);
    }
    if (hardware.present) {
      map['hardware'] = Variable<String>(hardware.value);
    }
    if (definition.present) {
      map['definition'] = Variable<String>(definition.value);
    }
    if (observedAt.present) {
      map['observed_at'] = Variable<DateTime>(observedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SampleEvidenceCompanion(')
          ..write('stream: $stream, ')
          ..write('timestamp: $timestamp, ')
          ..write('firmware: $firmware, ')
          ..write('hardware: $hardware, ')
          ..write('definition: $definition, ')
          ..write('observedAt: $observedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncCoverageTable extends SyncCoverage
    with TableInfo<$SyncCoverageTable, CoverageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncCoverageTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _streamMeta = const VerificationMeta('stream');
  @override
  late final GeneratedColumn<String> stream = GeneratedColumn<String>(
    'stream',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requestedDayMeta = const VerificationMeta(
    'requestedDay',
  );
  @override
  late final GeneratedColumn<DateTime> requestedDay = GeneratedColumn<DateTime>(
    'requested_day',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outcomeMeta = const VerificationMeta(
    'outcome',
  );
  @override
  late final GeneratedColumn<String> outcome = GeneratedColumn<String>(
    'outcome',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _observedAtMeta = const VerificationMeta(
    'observedAt',
  );
  @override
  late final GeneratedColumn<DateTime> observedAt = GeneratedColumn<DateTime>(
    'observed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    stream,
    requestedDay,
    outcome,
    observedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_coverage';
  @override
  VerificationContext validateIntegrity(
    Insertable<CoverageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stream')) {
      context.handle(
        _streamMeta,
        stream.isAcceptableOrUnknown(data['stream']!, _streamMeta),
      );
    } else if (isInserting) {
      context.missing(_streamMeta);
    }
    if (data.containsKey('requested_day')) {
      context.handle(
        _requestedDayMeta,
        requestedDay.isAcceptableOrUnknown(
          data['requested_day']!,
          _requestedDayMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requestedDayMeta);
    }
    if (data.containsKey('outcome')) {
      context.handle(
        _outcomeMeta,
        outcome.isAcceptableOrUnknown(data['outcome']!, _outcomeMeta),
      );
    } else if (isInserting) {
      context.missing(_outcomeMeta);
    }
    if (data.containsKey('observed_at')) {
      context.handle(
        _observedAtMeta,
        observedAt.isAcceptableOrUnknown(data['observed_at']!, _observedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_observedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {stream, requestedDay};
  @override
  CoverageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CoverageRow(
      stream: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stream'],
      )!,
      requestedDay: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}requested_day'],
      )!,
      outcome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outcome'],
      )!,
      observedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}observed_at'],
      )!,
    );
  }

  @override
  $SyncCoverageTable createAlias(String alias) {
    return $SyncCoverageTable(attachedDatabase, alias);
  }
}

class CoverageRow extends DataClass implements Insertable<CoverageRow> {
  final String stream;
  final DateTime requestedDay;
  final String outcome;
  final DateTime observedAt;
  const CoverageRow({
    required this.stream,
    required this.requestedDay,
    required this.outcome,
    required this.observedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stream'] = Variable<String>(stream);
    map['requested_day'] = Variable<DateTime>(requestedDay);
    map['outcome'] = Variable<String>(outcome);
    map['observed_at'] = Variable<DateTime>(observedAt);
    return map;
  }

  SyncCoverageCompanion toCompanion(bool nullToAbsent) {
    return SyncCoverageCompanion(
      stream: Value(stream),
      requestedDay: Value(requestedDay),
      outcome: Value(outcome),
      observedAt: Value(observedAt),
    );
  }

  factory CoverageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CoverageRow(
      stream: serializer.fromJson<String>(json['stream']),
      requestedDay: serializer.fromJson<DateTime>(json['requestedDay']),
      outcome: serializer.fromJson<String>(json['outcome']),
      observedAt: serializer.fromJson<DateTime>(json['observedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stream': serializer.toJson<String>(stream),
      'requestedDay': serializer.toJson<DateTime>(requestedDay),
      'outcome': serializer.toJson<String>(outcome),
      'observedAt': serializer.toJson<DateTime>(observedAt),
    };
  }

  CoverageRow copyWith({
    String? stream,
    DateTime? requestedDay,
    String? outcome,
    DateTime? observedAt,
  }) => CoverageRow(
    stream: stream ?? this.stream,
    requestedDay: requestedDay ?? this.requestedDay,
    outcome: outcome ?? this.outcome,
    observedAt: observedAt ?? this.observedAt,
  );
  CoverageRow copyWithCompanion(SyncCoverageCompanion data) {
    return CoverageRow(
      stream: data.stream.present ? data.stream.value : this.stream,
      requestedDay: data.requestedDay.present
          ? data.requestedDay.value
          : this.requestedDay,
      outcome: data.outcome.present ? data.outcome.value : this.outcome,
      observedAt: data.observedAt.present
          ? data.observedAt.value
          : this.observedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CoverageRow(')
          ..write('stream: $stream, ')
          ..write('requestedDay: $requestedDay, ')
          ..write('outcome: $outcome, ')
          ..write('observedAt: $observedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stream, requestedDay, outcome, observedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CoverageRow &&
          other.stream == this.stream &&
          other.requestedDay == this.requestedDay &&
          other.outcome == this.outcome &&
          other.observedAt == this.observedAt);
}

class SyncCoverageCompanion extends UpdateCompanion<CoverageRow> {
  final Value<String> stream;
  final Value<DateTime> requestedDay;
  final Value<String> outcome;
  final Value<DateTime> observedAt;
  final Value<int> rowid;
  const SyncCoverageCompanion({
    this.stream = const Value.absent(),
    this.requestedDay = const Value.absent(),
    this.outcome = const Value.absent(),
    this.observedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncCoverageCompanion.insert({
    required String stream,
    required DateTime requestedDay,
    required String outcome,
    required DateTime observedAt,
    this.rowid = const Value.absent(),
  }) : stream = Value(stream),
       requestedDay = Value(requestedDay),
       outcome = Value(outcome),
       observedAt = Value(observedAt);
  static Insertable<CoverageRow> custom({
    Expression<String>? stream,
    Expression<DateTime>? requestedDay,
    Expression<String>? outcome,
    Expression<DateTime>? observedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stream != null) 'stream': stream,
      if (requestedDay != null) 'requested_day': requestedDay,
      if (outcome != null) 'outcome': outcome,
      if (observedAt != null) 'observed_at': observedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncCoverageCompanion copyWith({
    Value<String>? stream,
    Value<DateTime>? requestedDay,
    Value<String>? outcome,
    Value<DateTime>? observedAt,
    Value<int>? rowid,
  }) {
    return SyncCoverageCompanion(
      stream: stream ?? this.stream,
      requestedDay: requestedDay ?? this.requestedDay,
      outcome: outcome ?? this.outcome,
      observedAt: observedAt ?? this.observedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stream.present) {
      map['stream'] = Variable<String>(stream.value);
    }
    if (requestedDay.present) {
      map['requested_day'] = Variable<DateTime>(requestedDay.value);
    }
    if (outcome.present) {
      map['outcome'] = Variable<String>(outcome.value);
    }
    if (observedAt.present) {
      map['observed_at'] = Variable<DateTime>(observedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncCoverageCompanion(')
          ..write('stream: $stream, ')
          ..write('requestedDay: $requestedDay, ')
          ..write('outcome: $outcome, ')
          ..write('observedAt: $observedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ScoreSnapshotsTable extends ScoreSnapshots
    with TableInfo<$ScoreSnapshotsTable, ScoreSnapshotRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScoreSnapshotsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<int> kind = GeneratedColumn<int>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _algorithmMeta = const VerificationMeta(
    'algorithm',
  );
  @override
  late final GeneratedColumn<String> algorithm = GeneratedColumn<String>(
    'algorithm',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<DateTime> recordedAt = GeneratedColumn<DateTime>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    date,
    kind,
    algorithm,
    payload,
    recordedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'score_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScoreSnapshotRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('algorithm')) {
      context.handle(
        _algorithmMeta,
        algorithm.isAcceptableOrUnknown(data['algorithm']!, _algorithmMeta),
      );
    } else if (isInserting) {
      context.missing(_algorithmMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScoreSnapshotRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScoreSnapshotRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kind'],
      )!,
      algorithm: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}algorithm'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recorded_at'],
      )!,
    );
  }

  @override
  $ScoreSnapshotsTable createAlias(String alias) {
    return $ScoreSnapshotsTable(attachedDatabase, alias);
  }
}

class ScoreSnapshotRow extends DataClass
    implements Insertable<ScoreSnapshotRow> {
  final int id;
  final DateTime date;
  final int kind;
  final String algorithm;
  final String payload;
  final DateTime recordedAt;
  const ScoreSnapshotRow({
    required this.id,
    required this.date,
    required this.kind,
    required this.algorithm,
    required this.payload,
    required this.recordedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['date'] = Variable<DateTime>(date);
    map['kind'] = Variable<int>(kind);
    map['algorithm'] = Variable<String>(algorithm);
    map['payload'] = Variable<String>(payload);
    map['recorded_at'] = Variable<DateTime>(recordedAt);
    return map;
  }

  ScoreSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return ScoreSnapshotsCompanion(
      id: Value(id),
      date: Value(date),
      kind: Value(kind),
      algorithm: Value(algorithm),
      payload: Value(payload),
      recordedAt: Value(recordedAt),
    );
  }

  factory ScoreSnapshotRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScoreSnapshotRow(
      id: serializer.fromJson<int>(json['id']),
      date: serializer.fromJson<DateTime>(json['date']),
      kind: serializer.fromJson<int>(json['kind']),
      algorithm: serializer.fromJson<String>(json['algorithm']),
      payload: serializer.fromJson<String>(json['payload']),
      recordedAt: serializer.fromJson<DateTime>(json['recordedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'date': serializer.toJson<DateTime>(date),
      'kind': serializer.toJson<int>(kind),
      'algorithm': serializer.toJson<String>(algorithm),
      'payload': serializer.toJson<String>(payload),
      'recordedAt': serializer.toJson<DateTime>(recordedAt),
    };
  }

  ScoreSnapshotRow copyWith({
    int? id,
    DateTime? date,
    int? kind,
    String? algorithm,
    String? payload,
    DateTime? recordedAt,
  }) => ScoreSnapshotRow(
    id: id ?? this.id,
    date: date ?? this.date,
    kind: kind ?? this.kind,
    algorithm: algorithm ?? this.algorithm,
    payload: payload ?? this.payload,
    recordedAt: recordedAt ?? this.recordedAt,
  );
  ScoreSnapshotRow copyWithCompanion(ScoreSnapshotsCompanion data) {
    return ScoreSnapshotRow(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      kind: data.kind.present ? data.kind.value : this.kind,
      algorithm: data.algorithm.present ? data.algorithm.value : this.algorithm,
      payload: data.payload.present ? data.payload.value : this.payload,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScoreSnapshotRow(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('kind: $kind, ')
          ..write('algorithm: $algorithm, ')
          ..write('payload: $payload, ')
          ..write('recordedAt: $recordedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, date, kind, algorithm, payload, recordedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScoreSnapshotRow &&
          other.id == this.id &&
          other.date == this.date &&
          other.kind == this.kind &&
          other.algorithm == this.algorithm &&
          other.payload == this.payload &&
          other.recordedAt == this.recordedAt);
}

class ScoreSnapshotsCompanion extends UpdateCompanion<ScoreSnapshotRow> {
  final Value<int> id;
  final Value<DateTime> date;
  final Value<int> kind;
  final Value<String> algorithm;
  final Value<String> payload;
  final Value<DateTime> recordedAt;
  const ScoreSnapshotsCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.kind = const Value.absent(),
    this.algorithm = const Value.absent(),
    this.payload = const Value.absent(),
    this.recordedAt = const Value.absent(),
  });
  ScoreSnapshotsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime date,
    required int kind,
    required String algorithm,
    required String payload,
    required DateTime recordedAt,
  }) : date = Value(date),
       kind = Value(kind),
       algorithm = Value(algorithm),
       payload = Value(payload),
       recordedAt = Value(recordedAt);
  static Insertable<ScoreSnapshotRow> custom({
    Expression<int>? id,
    Expression<DateTime>? date,
    Expression<int>? kind,
    Expression<String>? algorithm,
    Expression<String>? payload,
    Expression<DateTime>? recordedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (kind != null) 'kind': kind,
      if (algorithm != null) 'algorithm': algorithm,
      if (payload != null) 'payload': payload,
      if (recordedAt != null) 'recorded_at': recordedAt,
    });
  }

  ScoreSnapshotsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? date,
    Value<int>? kind,
    Value<String>? algorithm,
    Value<String>? payload,
    Value<DateTime>? recordedAt,
  }) {
    return ScoreSnapshotsCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      kind: kind ?? this.kind,
      algorithm: algorithm ?? this.algorithm,
      payload: payload ?? this.payload,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (kind.present) {
      map['kind'] = Variable<int>(kind.value);
    }
    if (algorithm.present) {
      map['algorithm'] = Variable<String>(algorithm.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<DateTime>(recordedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScoreSnapshotsCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('kind: $kind, ')
          ..write('algorithm: $algorithm, ')
          ..write('payload: $payload, ')
          ..write('recordedAt: $recordedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DevicesTable devices = $DevicesTable(this);
  late final $BatteryReadingsTable batteryReadings = $BatteryReadingsTable(
    this,
  );
  late final $HeartRateSamplesTable heartRateSamples = $HeartRateSamplesTable(
    this,
  );
  late final $SpO2SamplesTable spO2Samples = $SpO2SamplesTable(this);
  late final $HrvSamplesTable hrvSamples = $HrvSamplesTable(this);
  late final $StressSamplesTable stressSamples = $StressSamplesTable(this);
  late final $TemperatureSamplesTable temperatureSamples =
      $TemperatureSamplesTable(this);
  late final $ActivityIntervalsTable activityIntervals =
      $ActivityIntervalsTable(this);
  late final $SleepSessionsTable sleepSessions = $SleepSessionsTable(this);
  late final $SleepStageSegmentsTable sleepStageSegments =
      $SleepStageSegmentsTable(this);
  late final $DailyScoresTable dailyScores = $DailyScoresTable(this);
  late final $DayTagsTable dayTags = $DayTagsTable(this);
  late final $WorkoutsTable workouts = $WorkoutsTable(this);
  late final $AlarmsTable alarms = $AlarmsTable(this);
  late final $SyncStatesTable syncStates = $SyncStatesTable(this);
  late final $PreferencesTable preferences = $PreferencesTable(this);
  late final $LocalDocumentsTable localDocuments = $LocalDocumentsTable(this);
  late final $SampleEvidenceTable sampleEvidence = $SampleEvidenceTable(this);
  late final $SyncCoverageTable syncCoverage = $SyncCoverageTable(this);
  late final $ScoreSnapshotsTable scoreSnapshots = $ScoreSnapshotsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    devices,
    batteryReadings,
    heartRateSamples,
    spO2Samples,
    hrvSamples,
    stressSamples,
    temperatureSamples,
    activityIntervals,
    sleepSessions,
    sleepStageSegments,
    dailyScores,
    dayTags,
    workouts,
    alarms,
    syncStates,
    preferences,
    localDocuments,
    sampleEvidence,
    syncCoverage,
    scoreSnapshots,
  ];
}

typedef $$DevicesTableCreateCompanionBuilder =
    DevicesCompanion Function({
      required String deviceId,
      required String name,
      required DateTime pairedAt,
      Value<DateTime?> lastConnectedAt,
      Value<String?> firmwareRevision,
      Value<String?> hardwareRevision,
      Value<int?> battery,
      Value<DateTime?> batteryReadAt,
      Value<String?> finish,
      Value<bool> charging,
      Value<bool> isActive,
      Value<int> rowid,
    });
typedef $$DevicesTableUpdateCompanionBuilder =
    DevicesCompanion Function({
      Value<String> deviceId,
      Value<String> name,
      Value<DateTime> pairedAt,
      Value<DateTime?> lastConnectedAt,
      Value<String?> firmwareRevision,
      Value<String?> hardwareRevision,
      Value<int?> battery,
      Value<DateTime?> batteryReadAt,
      Value<String?> finish,
      Value<bool> charging,
      Value<bool> isActive,
      Value<int> rowid,
    });

class $$DevicesTableFilterComposer
    extends Composer<_$AppDatabase, $DevicesTable> {
  $$DevicesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get pairedAt => $composableBuilder(
    column: $table.pairedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastConnectedAt => $composableBuilder(
    column: $table.lastConnectedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get firmwareRevision => $composableBuilder(
    column: $table.firmwareRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hardwareRevision => $composableBuilder(
    column: $table.hardwareRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get battery => $composableBuilder(
    column: $table.battery,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get batteryReadAt => $composableBuilder(
    column: $table.batteryReadAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get finish => $composableBuilder(
    column: $table.finish,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get charging => $composableBuilder(
    column: $table.charging,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DevicesTableOrderingComposer
    extends Composer<_$AppDatabase, $DevicesTable> {
  $$DevicesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get pairedAt => $composableBuilder(
    column: $table.pairedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastConnectedAt => $composableBuilder(
    column: $table.lastConnectedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get firmwareRevision => $composableBuilder(
    column: $table.firmwareRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hardwareRevision => $composableBuilder(
    column: $table.hardwareRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get battery => $composableBuilder(
    column: $table.battery,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get batteryReadAt => $composableBuilder(
    column: $table.batteryReadAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get finish => $composableBuilder(
    column: $table.finish,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get charging => $composableBuilder(
    column: $table.charging,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DevicesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DevicesTable> {
  $$DevicesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get pairedAt =>
      $composableBuilder(column: $table.pairedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastConnectedAt => $composableBuilder(
    column: $table.lastConnectedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get firmwareRevision => $composableBuilder(
    column: $table.firmwareRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get hardwareRevision => $composableBuilder(
    column: $table.hardwareRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get battery =>
      $composableBuilder(column: $table.battery, builder: (column) => column);

  GeneratedColumn<DateTime> get batteryReadAt => $composableBuilder(
    column: $table.batteryReadAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get finish =>
      $composableBuilder(column: $table.finish, builder: (column) => column);

  GeneratedColumn<bool> get charging =>
      $composableBuilder(column: $table.charging, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);
}

class $$DevicesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DevicesTable,
          DeviceRow,
          $$DevicesTableFilterComposer,
          $$DevicesTableOrderingComposer,
          $$DevicesTableAnnotationComposer,
          $$DevicesTableCreateCompanionBuilder,
          $$DevicesTableUpdateCompanionBuilder,
          (DeviceRow, BaseReferences<_$AppDatabase, $DevicesTable, DeviceRow>),
          DeviceRow,
          PrefetchHooks Function()
        > {
  $$DevicesTableTableManager(_$AppDatabase db, $DevicesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DevicesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DevicesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DevicesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> deviceId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> pairedAt = const Value.absent(),
                Value<DateTime?> lastConnectedAt = const Value.absent(),
                Value<String?> firmwareRevision = const Value.absent(),
                Value<String?> hardwareRevision = const Value.absent(),
                Value<int?> battery = const Value.absent(),
                Value<DateTime?> batteryReadAt = const Value.absent(),
                Value<String?> finish = const Value.absent(),
                Value<bool> charging = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DevicesCompanion(
                deviceId: deviceId,
                name: name,
                pairedAt: pairedAt,
                lastConnectedAt: lastConnectedAt,
                firmwareRevision: firmwareRevision,
                hardwareRevision: hardwareRevision,
                battery: battery,
                batteryReadAt: batteryReadAt,
                finish: finish,
                charging: charging,
                isActive: isActive,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String deviceId,
                required String name,
                required DateTime pairedAt,
                Value<DateTime?> lastConnectedAt = const Value.absent(),
                Value<String?> firmwareRevision = const Value.absent(),
                Value<String?> hardwareRevision = const Value.absent(),
                Value<int?> battery = const Value.absent(),
                Value<DateTime?> batteryReadAt = const Value.absent(),
                Value<String?> finish = const Value.absent(),
                Value<bool> charging = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DevicesCompanion.insert(
                deviceId: deviceId,
                name: name,
                pairedAt: pairedAt,
                lastConnectedAt: lastConnectedAt,
                firmwareRevision: firmwareRevision,
                hardwareRevision: hardwareRevision,
                battery: battery,
                batteryReadAt: batteryReadAt,
                finish: finish,
                charging: charging,
                isActive: isActive,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DevicesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DevicesTable,
      DeviceRow,
      $$DevicesTableFilterComposer,
      $$DevicesTableOrderingComposer,
      $$DevicesTableAnnotationComposer,
      $$DevicesTableCreateCompanionBuilder,
      $$DevicesTableUpdateCompanionBuilder,
      (DeviceRow, BaseReferences<_$AppDatabase, $DevicesTable, DeviceRow>),
      DeviceRow,
      PrefetchHooks Function()
    >;
typedef $$BatteryReadingsTableCreateCompanionBuilder =
    BatteryReadingsCompanion Function({
      required DateTime timestamp,
      required int level,
      Value<bool> charging,
      Value<int> rowid,
    });
typedef $$BatteryReadingsTableUpdateCompanionBuilder =
    BatteryReadingsCompanion Function({
      Value<DateTime> timestamp,
      Value<int> level,
      Value<bool> charging,
      Value<int> rowid,
    });

class $$BatteryReadingsTableFilterComposer
    extends Composer<_$AppDatabase, $BatteryReadingsTable> {
  $$BatteryReadingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get charging => $composableBuilder(
    column: $table.charging,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BatteryReadingsTableOrderingComposer
    extends Composer<_$AppDatabase, $BatteryReadingsTable> {
  $$BatteryReadingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get charging => $composableBuilder(
    column: $table.charging,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BatteryReadingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BatteryReadingsTable> {
  $$BatteryReadingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<int> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<bool> get charging =>
      $composableBuilder(column: $table.charging, builder: (column) => column);
}

class $$BatteryReadingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BatteryReadingsTable,
          BatteryReadingRow,
          $$BatteryReadingsTableFilterComposer,
          $$BatteryReadingsTableOrderingComposer,
          $$BatteryReadingsTableAnnotationComposer,
          $$BatteryReadingsTableCreateCompanionBuilder,
          $$BatteryReadingsTableUpdateCompanionBuilder,
          (
            BatteryReadingRow,
            BaseReferences<
              _$AppDatabase,
              $BatteryReadingsTable,
              BatteryReadingRow
            >,
          ),
          BatteryReadingRow,
          PrefetchHooks Function()
        > {
  $$BatteryReadingsTableTableManager(
    _$AppDatabase db,
    $BatteryReadingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BatteryReadingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BatteryReadingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BatteryReadingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> timestamp = const Value.absent(),
                Value<int> level = const Value.absent(),
                Value<bool> charging = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BatteryReadingsCompanion(
                timestamp: timestamp,
                level: level,
                charging: charging,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime timestamp,
                required int level,
                Value<bool> charging = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BatteryReadingsCompanion.insert(
                timestamp: timestamp,
                level: level,
                charging: charging,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BatteryReadingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BatteryReadingsTable,
      BatteryReadingRow,
      $$BatteryReadingsTableFilterComposer,
      $$BatteryReadingsTableOrderingComposer,
      $$BatteryReadingsTableAnnotationComposer,
      $$BatteryReadingsTableCreateCompanionBuilder,
      $$BatteryReadingsTableUpdateCompanionBuilder,
      (
        BatteryReadingRow,
        BaseReferences<_$AppDatabase, $BatteryReadingsTable, BatteryReadingRow>,
      ),
      BatteryReadingRow,
      PrefetchHooks Function()
    >;
typedef $$HeartRateSamplesTableCreateCompanionBuilder =
    HeartRateSamplesCompanion Function({
      required DateTime timestamp,
      required int bpm,
      Value<int> source,
      Value<int> rowid,
    });
typedef $$HeartRateSamplesTableUpdateCompanionBuilder =
    HeartRateSamplesCompanion Function({
      Value<DateTime> timestamp,
      Value<int> bpm,
      Value<int> source,
      Value<int> rowid,
    });

class $$HeartRateSamplesTableFilterComposer
    extends Composer<_$AppDatabase, $HeartRateSamplesTable> {
  $$HeartRateSamplesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bpm => $composableBuilder(
    column: $table.bpm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HeartRateSamplesTableOrderingComposer
    extends Composer<_$AppDatabase, $HeartRateSamplesTable> {
  $$HeartRateSamplesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bpm => $composableBuilder(
    column: $table.bpm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HeartRateSamplesTableAnnotationComposer
    extends Composer<_$AppDatabase, $HeartRateSamplesTable> {
  $$HeartRateSamplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<int> get bpm =>
      $composableBuilder(column: $table.bpm, builder: (column) => column);

  GeneratedColumn<int> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);
}

class $$HeartRateSamplesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HeartRateSamplesTable,
          HeartRateRow,
          $$HeartRateSamplesTableFilterComposer,
          $$HeartRateSamplesTableOrderingComposer,
          $$HeartRateSamplesTableAnnotationComposer,
          $$HeartRateSamplesTableCreateCompanionBuilder,
          $$HeartRateSamplesTableUpdateCompanionBuilder,
          (
            HeartRateRow,
            BaseReferences<_$AppDatabase, $HeartRateSamplesTable, HeartRateRow>,
          ),
          HeartRateRow,
          PrefetchHooks Function()
        > {
  $$HeartRateSamplesTableTableManager(
    _$AppDatabase db,
    $HeartRateSamplesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HeartRateSamplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HeartRateSamplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HeartRateSamplesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> timestamp = const Value.absent(),
                Value<int> bpm = const Value.absent(),
                Value<int> source = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HeartRateSamplesCompanion(
                timestamp: timestamp,
                bpm: bpm,
                source: source,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime timestamp,
                required int bpm,
                Value<int> source = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HeartRateSamplesCompanion.insert(
                timestamp: timestamp,
                bpm: bpm,
                source: source,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HeartRateSamplesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HeartRateSamplesTable,
      HeartRateRow,
      $$HeartRateSamplesTableFilterComposer,
      $$HeartRateSamplesTableOrderingComposer,
      $$HeartRateSamplesTableAnnotationComposer,
      $$HeartRateSamplesTableCreateCompanionBuilder,
      $$HeartRateSamplesTableUpdateCompanionBuilder,
      (
        HeartRateRow,
        BaseReferences<_$AppDatabase, $HeartRateSamplesTable, HeartRateRow>,
      ),
      HeartRateRow,
      PrefetchHooks Function()
    >;
typedef $$SpO2SamplesTableCreateCompanionBuilder =
    SpO2SamplesCompanion Function({
      required DateTime timestamp,
      required int minValue,
      required int maxValue,
      Value<int> rowid,
    });
typedef $$SpO2SamplesTableUpdateCompanionBuilder =
    SpO2SamplesCompanion Function({
      Value<DateTime> timestamp,
      Value<int> minValue,
      Value<int> maxValue,
      Value<int> rowid,
    });

class $$SpO2SamplesTableFilterComposer
    extends Composer<_$AppDatabase, $SpO2SamplesTable> {
  $$SpO2SamplesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minValue => $composableBuilder(
    column: $table.minValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxValue => $composableBuilder(
    column: $table.maxValue,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SpO2SamplesTableOrderingComposer
    extends Composer<_$AppDatabase, $SpO2SamplesTable> {
  $$SpO2SamplesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minValue => $composableBuilder(
    column: $table.minValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxValue => $composableBuilder(
    column: $table.maxValue,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SpO2SamplesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SpO2SamplesTable> {
  $$SpO2SamplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<int> get minValue =>
      $composableBuilder(column: $table.minValue, builder: (column) => column);

  GeneratedColumn<int> get maxValue =>
      $composableBuilder(column: $table.maxValue, builder: (column) => column);
}

class $$SpO2SamplesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SpO2SamplesTable,
          SpO2Row,
          $$SpO2SamplesTableFilterComposer,
          $$SpO2SamplesTableOrderingComposer,
          $$SpO2SamplesTableAnnotationComposer,
          $$SpO2SamplesTableCreateCompanionBuilder,
          $$SpO2SamplesTableUpdateCompanionBuilder,
          (SpO2Row, BaseReferences<_$AppDatabase, $SpO2SamplesTable, SpO2Row>),
          SpO2Row,
          PrefetchHooks Function()
        > {
  $$SpO2SamplesTableTableManager(_$AppDatabase db, $SpO2SamplesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpO2SamplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpO2SamplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpO2SamplesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> timestamp = const Value.absent(),
                Value<int> minValue = const Value.absent(),
                Value<int> maxValue = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpO2SamplesCompanion(
                timestamp: timestamp,
                minValue: minValue,
                maxValue: maxValue,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime timestamp,
                required int minValue,
                required int maxValue,
                Value<int> rowid = const Value.absent(),
              }) => SpO2SamplesCompanion.insert(
                timestamp: timestamp,
                minValue: minValue,
                maxValue: maxValue,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SpO2SamplesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SpO2SamplesTable,
      SpO2Row,
      $$SpO2SamplesTableFilterComposer,
      $$SpO2SamplesTableOrderingComposer,
      $$SpO2SamplesTableAnnotationComposer,
      $$SpO2SamplesTableCreateCompanionBuilder,
      $$SpO2SamplesTableUpdateCompanionBuilder,
      (SpO2Row, BaseReferences<_$AppDatabase, $SpO2SamplesTable, SpO2Row>),
      SpO2Row,
      PrefetchHooks Function()
    >;
typedef $$HrvSamplesTableCreateCompanionBuilder =
    HrvSamplesCompanion Function({
      required DateTime timestamp,
      required int milliseconds,
      Value<int> rowid,
    });
typedef $$HrvSamplesTableUpdateCompanionBuilder =
    HrvSamplesCompanion Function({
      Value<DateTime> timestamp,
      Value<int> milliseconds,
      Value<int> rowid,
    });

class $$HrvSamplesTableFilterComposer
    extends Composer<_$AppDatabase, $HrvSamplesTable> {
  $$HrvSamplesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get milliseconds => $composableBuilder(
    column: $table.milliseconds,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HrvSamplesTableOrderingComposer
    extends Composer<_$AppDatabase, $HrvSamplesTable> {
  $$HrvSamplesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get milliseconds => $composableBuilder(
    column: $table.milliseconds,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HrvSamplesTableAnnotationComposer
    extends Composer<_$AppDatabase, $HrvSamplesTable> {
  $$HrvSamplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<int> get milliseconds => $composableBuilder(
    column: $table.milliseconds,
    builder: (column) => column,
  );
}

class $$HrvSamplesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HrvSamplesTable,
          HrvRow,
          $$HrvSamplesTableFilterComposer,
          $$HrvSamplesTableOrderingComposer,
          $$HrvSamplesTableAnnotationComposer,
          $$HrvSamplesTableCreateCompanionBuilder,
          $$HrvSamplesTableUpdateCompanionBuilder,
          (HrvRow, BaseReferences<_$AppDatabase, $HrvSamplesTable, HrvRow>),
          HrvRow,
          PrefetchHooks Function()
        > {
  $$HrvSamplesTableTableManager(_$AppDatabase db, $HrvSamplesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HrvSamplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HrvSamplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HrvSamplesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> timestamp = const Value.absent(),
                Value<int> milliseconds = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HrvSamplesCompanion(
                timestamp: timestamp,
                milliseconds: milliseconds,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime timestamp,
                required int milliseconds,
                Value<int> rowid = const Value.absent(),
              }) => HrvSamplesCompanion.insert(
                timestamp: timestamp,
                milliseconds: milliseconds,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HrvSamplesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HrvSamplesTable,
      HrvRow,
      $$HrvSamplesTableFilterComposer,
      $$HrvSamplesTableOrderingComposer,
      $$HrvSamplesTableAnnotationComposer,
      $$HrvSamplesTableCreateCompanionBuilder,
      $$HrvSamplesTableUpdateCompanionBuilder,
      (HrvRow, BaseReferences<_$AppDatabase, $HrvSamplesTable, HrvRow>),
      HrvRow,
      PrefetchHooks Function()
    >;
typedef $$StressSamplesTableCreateCompanionBuilder =
    StressSamplesCompanion Function({
      required DateTime timestamp,
      required int value,
      Value<int> rowid,
    });
typedef $$StressSamplesTableUpdateCompanionBuilder =
    StressSamplesCompanion Function({
      Value<DateTime> timestamp,
      Value<int> value,
      Value<int> rowid,
    });

class $$StressSamplesTableFilterComposer
    extends Composer<_$AppDatabase, $StressSamplesTable> {
  $$StressSamplesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StressSamplesTableOrderingComposer
    extends Composer<_$AppDatabase, $StressSamplesTable> {
  $$StressSamplesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StressSamplesTableAnnotationComposer
    extends Composer<_$AppDatabase, $StressSamplesTable> {
  $$StressSamplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<int> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$StressSamplesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StressSamplesTable,
          StressRow,
          $$StressSamplesTableFilterComposer,
          $$StressSamplesTableOrderingComposer,
          $$StressSamplesTableAnnotationComposer,
          $$StressSamplesTableCreateCompanionBuilder,
          $$StressSamplesTableUpdateCompanionBuilder,
          (
            StressRow,
            BaseReferences<_$AppDatabase, $StressSamplesTable, StressRow>,
          ),
          StressRow,
          PrefetchHooks Function()
        > {
  $$StressSamplesTableTableManager(_$AppDatabase db, $StressSamplesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StressSamplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StressSamplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StressSamplesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> timestamp = const Value.absent(),
                Value<int> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StressSamplesCompanion(
                timestamp: timestamp,
                value: value,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime timestamp,
                required int value,
                Value<int> rowid = const Value.absent(),
              }) => StressSamplesCompanion.insert(
                timestamp: timestamp,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StressSamplesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StressSamplesTable,
      StressRow,
      $$StressSamplesTableFilterComposer,
      $$StressSamplesTableOrderingComposer,
      $$StressSamplesTableAnnotationComposer,
      $$StressSamplesTableCreateCompanionBuilder,
      $$StressSamplesTableUpdateCompanionBuilder,
      (
        StressRow,
        BaseReferences<_$AppDatabase, $StressSamplesTable, StressRow>,
      ),
      StressRow,
      PrefetchHooks Function()
    >;
typedef $$TemperatureSamplesTableCreateCompanionBuilder =
    TemperatureSamplesCompanion Function({
      required DateTime timestamp,
      required double celsius,
      Value<int> rowid,
    });
typedef $$TemperatureSamplesTableUpdateCompanionBuilder =
    TemperatureSamplesCompanion Function({
      Value<DateTime> timestamp,
      Value<double> celsius,
      Value<int> rowid,
    });

class $$TemperatureSamplesTableFilterComposer
    extends Composer<_$AppDatabase, $TemperatureSamplesTable> {
  $$TemperatureSamplesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get celsius => $composableBuilder(
    column: $table.celsius,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TemperatureSamplesTableOrderingComposer
    extends Composer<_$AppDatabase, $TemperatureSamplesTable> {
  $$TemperatureSamplesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get celsius => $composableBuilder(
    column: $table.celsius,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TemperatureSamplesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TemperatureSamplesTable> {
  $$TemperatureSamplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<double> get celsius =>
      $composableBuilder(column: $table.celsius, builder: (column) => column);
}

class $$TemperatureSamplesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TemperatureSamplesTable,
          TemperatureRow,
          $$TemperatureSamplesTableFilterComposer,
          $$TemperatureSamplesTableOrderingComposer,
          $$TemperatureSamplesTableAnnotationComposer,
          $$TemperatureSamplesTableCreateCompanionBuilder,
          $$TemperatureSamplesTableUpdateCompanionBuilder,
          (
            TemperatureRow,
            BaseReferences<
              _$AppDatabase,
              $TemperatureSamplesTable,
              TemperatureRow
            >,
          ),
          TemperatureRow,
          PrefetchHooks Function()
        > {
  $$TemperatureSamplesTableTableManager(
    _$AppDatabase db,
    $TemperatureSamplesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TemperatureSamplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TemperatureSamplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TemperatureSamplesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<DateTime> timestamp = const Value.absent(),
                Value<double> celsius = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemperatureSamplesCompanion(
                timestamp: timestamp,
                celsius: celsius,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime timestamp,
                required double celsius,
                Value<int> rowid = const Value.absent(),
              }) => TemperatureSamplesCompanion.insert(
                timestamp: timestamp,
                celsius: celsius,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TemperatureSamplesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TemperatureSamplesTable,
      TemperatureRow,
      $$TemperatureSamplesTableFilterComposer,
      $$TemperatureSamplesTableOrderingComposer,
      $$TemperatureSamplesTableAnnotationComposer,
      $$TemperatureSamplesTableCreateCompanionBuilder,
      $$TemperatureSamplesTableUpdateCompanionBuilder,
      (
        TemperatureRow,
        BaseReferences<_$AppDatabase, $TemperatureSamplesTable, TemperatureRow>,
      ),
      TemperatureRow,
      PrefetchHooks Function()
    >;
typedef $$ActivityIntervalsTableCreateCompanionBuilder =
    ActivityIntervalsCompanion Function({
      required DateTime timestamp,
      required int steps,
      required int calories,
      required int distanceMeters,
      Value<int> rowid,
    });
typedef $$ActivityIntervalsTableUpdateCompanionBuilder =
    ActivityIntervalsCompanion Function({
      Value<DateTime> timestamp,
      Value<int> steps,
      Value<int> calories,
      Value<int> distanceMeters,
      Value<int> rowid,
    });

class $$ActivityIntervalsTableFilterComposer
    extends Composer<_$AppDatabase, $ActivityIntervalsTable> {
  $$ActivityIntervalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get steps => $composableBuilder(
    column: $table.steps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get calories => $composableBuilder(
    column: $table.calories,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get distanceMeters => $composableBuilder(
    column: $table.distanceMeters,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ActivityIntervalsTableOrderingComposer
    extends Composer<_$AppDatabase, $ActivityIntervalsTable> {
  $$ActivityIntervalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get steps => $composableBuilder(
    column: $table.steps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get calories => $composableBuilder(
    column: $table.calories,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get distanceMeters => $composableBuilder(
    column: $table.distanceMeters,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ActivityIntervalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActivityIntervalsTable> {
  $$ActivityIntervalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<int> get steps =>
      $composableBuilder(column: $table.steps, builder: (column) => column);

  GeneratedColumn<int> get calories =>
      $composableBuilder(column: $table.calories, builder: (column) => column);

  GeneratedColumn<int> get distanceMeters => $composableBuilder(
    column: $table.distanceMeters,
    builder: (column) => column,
  );
}

class $$ActivityIntervalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ActivityIntervalsTable,
          ActivityIntervalRow,
          $$ActivityIntervalsTableFilterComposer,
          $$ActivityIntervalsTableOrderingComposer,
          $$ActivityIntervalsTableAnnotationComposer,
          $$ActivityIntervalsTableCreateCompanionBuilder,
          $$ActivityIntervalsTableUpdateCompanionBuilder,
          (
            ActivityIntervalRow,
            BaseReferences<
              _$AppDatabase,
              $ActivityIntervalsTable,
              ActivityIntervalRow
            >,
          ),
          ActivityIntervalRow,
          PrefetchHooks Function()
        > {
  $$ActivityIntervalsTableTableManager(
    _$AppDatabase db,
    $ActivityIntervalsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActivityIntervalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActivityIntervalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActivityIntervalsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<DateTime> timestamp = const Value.absent(),
                Value<int> steps = const Value.absent(),
                Value<int> calories = const Value.absent(),
                Value<int> distanceMeters = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActivityIntervalsCompanion(
                timestamp: timestamp,
                steps: steps,
                calories: calories,
                distanceMeters: distanceMeters,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime timestamp,
                required int steps,
                required int calories,
                required int distanceMeters,
                Value<int> rowid = const Value.absent(),
              }) => ActivityIntervalsCompanion.insert(
                timestamp: timestamp,
                steps: steps,
                calories: calories,
                distanceMeters: distanceMeters,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ActivityIntervalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ActivityIntervalsTable,
      ActivityIntervalRow,
      $$ActivityIntervalsTableFilterComposer,
      $$ActivityIntervalsTableOrderingComposer,
      $$ActivityIntervalsTableAnnotationComposer,
      $$ActivityIntervalsTableCreateCompanionBuilder,
      $$ActivityIntervalsTableUpdateCompanionBuilder,
      (
        ActivityIntervalRow,
        BaseReferences<
          _$AppDatabase,
          $ActivityIntervalsTable,
          ActivityIntervalRow
        >,
      ),
      ActivityIntervalRow,
      PrefetchHooks Function()
    >;
typedef $$SleepSessionsTableCreateCompanionBuilder =
    SleepSessionsCompanion Function({
      required DateTime start,
      required DateTime end,
      required DateTime night,
      required int asleepMinutes,
      required int inBedMinutes,
      required int deepMinutes,
      required int lightMinutes,
      required int remMinutes,
      required int awakeMinutes,
      required int latencyMinutes,
      required int wakeEpisodes,
      Value<int> rowid,
    });
typedef $$SleepSessionsTableUpdateCompanionBuilder =
    SleepSessionsCompanion Function({
      Value<DateTime> start,
      Value<DateTime> end,
      Value<DateTime> night,
      Value<int> asleepMinutes,
      Value<int> inBedMinutes,
      Value<int> deepMinutes,
      Value<int> lightMinutes,
      Value<int> remMinutes,
      Value<int> awakeMinutes,
      Value<int> latencyMinutes,
      Value<int> wakeEpisodes,
      Value<int> rowid,
    });

class $$SleepSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $SleepSessionsTable> {
  $$SleepSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get start => $composableBuilder(
    column: $table.start,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get end => $composableBuilder(
    column: $table.end,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get night => $composableBuilder(
    column: $table.night,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get asleepMinutes => $composableBuilder(
    column: $table.asleepMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get inBedMinutes => $composableBuilder(
    column: $table.inBedMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deepMinutes => $composableBuilder(
    column: $table.deepMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lightMinutes => $composableBuilder(
    column: $table.lightMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remMinutes => $composableBuilder(
    column: $table.remMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get awakeMinutes => $composableBuilder(
    column: $table.awakeMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get latencyMinutes => $composableBuilder(
    column: $table.latencyMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wakeEpisodes => $composableBuilder(
    column: $table.wakeEpisodes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SleepSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SleepSessionsTable> {
  $$SleepSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get start => $composableBuilder(
    column: $table.start,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get end => $composableBuilder(
    column: $table.end,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get night => $composableBuilder(
    column: $table.night,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get asleepMinutes => $composableBuilder(
    column: $table.asleepMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get inBedMinutes => $composableBuilder(
    column: $table.inBedMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deepMinutes => $composableBuilder(
    column: $table.deepMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lightMinutes => $composableBuilder(
    column: $table.lightMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remMinutes => $composableBuilder(
    column: $table.remMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get awakeMinutes => $composableBuilder(
    column: $table.awakeMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get latencyMinutes => $composableBuilder(
    column: $table.latencyMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wakeEpisodes => $composableBuilder(
    column: $table.wakeEpisodes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SleepSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SleepSessionsTable> {
  $$SleepSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get start =>
      $composableBuilder(column: $table.start, builder: (column) => column);

  GeneratedColumn<DateTime> get end =>
      $composableBuilder(column: $table.end, builder: (column) => column);

  GeneratedColumn<DateTime> get night =>
      $composableBuilder(column: $table.night, builder: (column) => column);

  GeneratedColumn<int> get asleepMinutes => $composableBuilder(
    column: $table.asleepMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get inBedMinutes => $composableBuilder(
    column: $table.inBedMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get deepMinutes => $composableBuilder(
    column: $table.deepMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lightMinutes => $composableBuilder(
    column: $table.lightMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get remMinutes => $composableBuilder(
    column: $table.remMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get awakeMinutes => $composableBuilder(
    column: $table.awakeMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get latencyMinutes => $composableBuilder(
    column: $table.latencyMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get wakeEpisodes => $composableBuilder(
    column: $table.wakeEpisodes,
    builder: (column) => column,
  );
}

class $$SleepSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SleepSessionsTable,
          SleepSessionRow,
          $$SleepSessionsTableFilterComposer,
          $$SleepSessionsTableOrderingComposer,
          $$SleepSessionsTableAnnotationComposer,
          $$SleepSessionsTableCreateCompanionBuilder,
          $$SleepSessionsTableUpdateCompanionBuilder,
          (
            SleepSessionRow,
            BaseReferences<_$AppDatabase, $SleepSessionsTable, SleepSessionRow>,
          ),
          SleepSessionRow,
          PrefetchHooks Function()
        > {
  $$SleepSessionsTableTableManager(_$AppDatabase db, $SleepSessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SleepSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SleepSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SleepSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> start = const Value.absent(),
                Value<DateTime> end = const Value.absent(),
                Value<DateTime> night = const Value.absent(),
                Value<int> asleepMinutes = const Value.absent(),
                Value<int> inBedMinutes = const Value.absent(),
                Value<int> deepMinutes = const Value.absent(),
                Value<int> lightMinutes = const Value.absent(),
                Value<int> remMinutes = const Value.absent(),
                Value<int> awakeMinutes = const Value.absent(),
                Value<int> latencyMinutes = const Value.absent(),
                Value<int> wakeEpisodes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SleepSessionsCompanion(
                start: start,
                end: end,
                night: night,
                asleepMinutes: asleepMinutes,
                inBedMinutes: inBedMinutes,
                deepMinutes: deepMinutes,
                lightMinutes: lightMinutes,
                remMinutes: remMinutes,
                awakeMinutes: awakeMinutes,
                latencyMinutes: latencyMinutes,
                wakeEpisodes: wakeEpisodes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime start,
                required DateTime end,
                required DateTime night,
                required int asleepMinutes,
                required int inBedMinutes,
                required int deepMinutes,
                required int lightMinutes,
                required int remMinutes,
                required int awakeMinutes,
                required int latencyMinutes,
                required int wakeEpisodes,
                Value<int> rowid = const Value.absent(),
              }) => SleepSessionsCompanion.insert(
                start: start,
                end: end,
                night: night,
                asleepMinutes: asleepMinutes,
                inBedMinutes: inBedMinutes,
                deepMinutes: deepMinutes,
                lightMinutes: lightMinutes,
                remMinutes: remMinutes,
                awakeMinutes: awakeMinutes,
                latencyMinutes: latencyMinutes,
                wakeEpisodes: wakeEpisodes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SleepSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SleepSessionsTable,
      SleepSessionRow,
      $$SleepSessionsTableFilterComposer,
      $$SleepSessionsTableOrderingComposer,
      $$SleepSessionsTableAnnotationComposer,
      $$SleepSessionsTableCreateCompanionBuilder,
      $$SleepSessionsTableUpdateCompanionBuilder,
      (
        SleepSessionRow,
        BaseReferences<_$AppDatabase, $SleepSessionsTable, SleepSessionRow>,
      ),
      SleepSessionRow,
      PrefetchHooks Function()
    >;
typedef $$SleepStageSegmentsTableCreateCompanionBuilder =
    SleepStageSegmentsCompanion Function({
      required DateTime timestamp,
      required DateTime sessionStart,
      required int stage,
      required int minutes,
      Value<int> rowid,
    });
typedef $$SleepStageSegmentsTableUpdateCompanionBuilder =
    SleepStageSegmentsCompanion Function({
      Value<DateTime> timestamp,
      Value<DateTime> sessionStart,
      Value<int> stage,
      Value<int> minutes,
      Value<int> rowid,
    });

class $$SleepStageSegmentsTableFilterComposer
    extends Composer<_$AppDatabase, $SleepStageSegmentsTable> {
  $$SleepStageSegmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get sessionStart => $composableBuilder(
    column: $table.sessionStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minutes => $composableBuilder(
    column: $table.minutes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SleepStageSegmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $SleepStageSegmentsTable> {
  $$SleepStageSegmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get sessionStart => $composableBuilder(
    column: $table.sessionStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minutes => $composableBuilder(
    column: $table.minutes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SleepStageSegmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SleepStageSegmentsTable> {
  $$SleepStageSegmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<DateTime> get sessionStart => $composableBuilder(
    column: $table.sessionStart,
    builder: (column) => column,
  );

  GeneratedColumn<int> get stage =>
      $composableBuilder(column: $table.stage, builder: (column) => column);

  GeneratedColumn<int> get minutes =>
      $composableBuilder(column: $table.minutes, builder: (column) => column);
}

class $$SleepStageSegmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SleepStageSegmentsTable,
          SleepStageRow,
          $$SleepStageSegmentsTableFilterComposer,
          $$SleepStageSegmentsTableOrderingComposer,
          $$SleepStageSegmentsTableAnnotationComposer,
          $$SleepStageSegmentsTableCreateCompanionBuilder,
          $$SleepStageSegmentsTableUpdateCompanionBuilder,
          (
            SleepStageRow,
            BaseReferences<
              _$AppDatabase,
              $SleepStageSegmentsTable,
              SleepStageRow
            >,
          ),
          SleepStageRow,
          PrefetchHooks Function()
        > {
  $$SleepStageSegmentsTableTableManager(
    _$AppDatabase db,
    $SleepStageSegmentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SleepStageSegmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SleepStageSegmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SleepStageSegmentsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<DateTime> timestamp = const Value.absent(),
                Value<DateTime> sessionStart = const Value.absent(),
                Value<int> stage = const Value.absent(),
                Value<int> minutes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SleepStageSegmentsCompanion(
                timestamp: timestamp,
                sessionStart: sessionStart,
                stage: stage,
                minutes: minutes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime timestamp,
                required DateTime sessionStart,
                required int stage,
                required int minutes,
                Value<int> rowid = const Value.absent(),
              }) => SleepStageSegmentsCompanion.insert(
                timestamp: timestamp,
                sessionStart: sessionStart,
                stage: stage,
                minutes: minutes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SleepStageSegmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SleepStageSegmentsTable,
      SleepStageRow,
      $$SleepStageSegmentsTableFilterComposer,
      $$SleepStageSegmentsTableOrderingComposer,
      $$SleepStageSegmentsTableAnnotationComposer,
      $$SleepStageSegmentsTableCreateCompanionBuilder,
      $$SleepStageSegmentsTableUpdateCompanionBuilder,
      (
        SleepStageRow,
        BaseReferences<_$AppDatabase, $SleepStageSegmentsTable, SleepStageRow>,
      ),
      SleepStageRow,
      PrefetchHooks Function()
    >;
typedef $$DailyScoresTableCreateCompanionBuilder =
    DailyScoresCompanion Function({
      Value<String> algorithm,
      Value<DateTime?> calculatedAt,
      required DateTime date,
      required int kind,
      required int value,
      required int availability,
      Value<int> nightsRecorded,
      Value<String> summary,
      Value<String> contributors,
      Value<int> rowid,
    });
typedef $$DailyScoresTableUpdateCompanionBuilder =
    DailyScoresCompanion Function({
      Value<String> algorithm,
      Value<DateTime?> calculatedAt,
      Value<DateTime> date,
      Value<int> kind,
      Value<int> value,
      Value<int> availability,
      Value<int> nightsRecorded,
      Value<String> summary,
      Value<String> contributors,
      Value<int> rowid,
    });

class $$DailyScoresTableFilterComposer
    extends Composer<_$AppDatabase, $DailyScoresTable> {
  $$DailyScoresTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get algorithm => $composableBuilder(
    column: $table.algorithm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get calculatedAt => $composableBuilder(
    column: $table.calculatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get availability => $composableBuilder(
    column: $table.availability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nightsRecorded => $composableBuilder(
    column: $table.nightsRecorded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contributors => $composableBuilder(
    column: $table.contributors,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DailyScoresTableOrderingComposer
    extends Composer<_$AppDatabase, $DailyScoresTable> {
  $$DailyScoresTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get algorithm => $composableBuilder(
    column: $table.algorithm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get calculatedAt => $composableBuilder(
    column: $table.calculatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get availability => $composableBuilder(
    column: $table.availability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nightsRecorded => $composableBuilder(
    column: $table.nightsRecorded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contributors => $composableBuilder(
    column: $table.contributors,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailyScoresTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailyScoresTable> {
  $$DailyScoresTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get algorithm =>
      $composableBuilder(column: $table.algorithm, builder: (column) => column);

  GeneratedColumn<DateTime> get calculatedAt => $composableBuilder(
    column: $table.calculatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<int> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<int> get availability => $composableBuilder(
    column: $table.availability,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nightsRecorded => $composableBuilder(
    column: $table.nightsRecorded,
    builder: (column) => column,
  );

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<String> get contributors => $composableBuilder(
    column: $table.contributors,
    builder: (column) => column,
  );
}

class $$DailyScoresTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyScoresTable,
          DailyScoreRow,
          $$DailyScoresTableFilterComposer,
          $$DailyScoresTableOrderingComposer,
          $$DailyScoresTableAnnotationComposer,
          $$DailyScoresTableCreateCompanionBuilder,
          $$DailyScoresTableUpdateCompanionBuilder,
          (
            DailyScoreRow,
            BaseReferences<_$AppDatabase, $DailyScoresTable, DailyScoreRow>,
          ),
          DailyScoreRow,
          PrefetchHooks Function()
        > {
  $$DailyScoresTableTableManager(_$AppDatabase db, $DailyScoresTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyScoresTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyScoresTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyScoresTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> algorithm = const Value.absent(),
                Value<DateTime?> calculatedAt = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<int> kind = const Value.absent(),
                Value<int> value = const Value.absent(),
                Value<int> availability = const Value.absent(),
                Value<int> nightsRecorded = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<String> contributors = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyScoresCompanion(
                algorithm: algorithm,
                calculatedAt: calculatedAt,
                date: date,
                kind: kind,
                value: value,
                availability: availability,
                nightsRecorded: nightsRecorded,
                summary: summary,
                contributors: contributors,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> algorithm = const Value.absent(),
                Value<DateTime?> calculatedAt = const Value.absent(),
                required DateTime date,
                required int kind,
                required int value,
                required int availability,
                Value<int> nightsRecorded = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<String> contributors = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyScoresCompanion.insert(
                algorithm: algorithm,
                calculatedAt: calculatedAt,
                date: date,
                kind: kind,
                value: value,
                availability: availability,
                nightsRecorded: nightsRecorded,
                summary: summary,
                contributors: contributors,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DailyScoresTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyScoresTable,
      DailyScoreRow,
      $$DailyScoresTableFilterComposer,
      $$DailyScoresTableOrderingComposer,
      $$DailyScoresTableAnnotationComposer,
      $$DailyScoresTableCreateCompanionBuilder,
      $$DailyScoresTableUpdateCompanionBuilder,
      (
        DailyScoreRow,
        BaseReferences<_$AppDatabase, $DailyScoresTable, DailyScoreRow>,
      ),
      DailyScoreRow,
      PrefetchHooks Function()
    >;
typedef $$DayTagsTableCreateCompanionBuilder =
    DayTagsCompanion Function({
      Value<int> id,
      required DateTime timestamp,
      required String kind,
      Value<String> note,
    });
typedef $$DayTagsTableUpdateCompanionBuilder =
    DayTagsCompanion Function({
      Value<int> id,
      Value<DateTime> timestamp,
      Value<String> kind,
      Value<String> note,
    });

class $$DayTagsTableFilterComposer
    extends Composer<_$AppDatabase, $DayTagsTable> {
  $$DayTagsTableFilterComposer({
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

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DayTagsTableOrderingComposer
    extends Composer<_$AppDatabase, $DayTagsTable> {
  $$DayTagsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DayTagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DayTagsTable> {
  $$DayTagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);
}

class $$DayTagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DayTagsTable,
          DayTagRow,
          $$DayTagsTableFilterComposer,
          $$DayTagsTableOrderingComposer,
          $$DayTagsTableAnnotationComposer,
          $$DayTagsTableCreateCompanionBuilder,
          $$DayTagsTableUpdateCompanionBuilder,
          (DayTagRow, BaseReferences<_$AppDatabase, $DayTagsTable, DayTagRow>),
          DayTagRow,
          PrefetchHooks Function()
        > {
  $$DayTagsTableTableManager(_$AppDatabase db, $DayTagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DayTagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DayTagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DayTagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> timestamp = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> note = const Value.absent(),
              }) => DayTagsCompanion(
                id: id,
                timestamp: timestamp,
                kind: kind,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime timestamp,
                required String kind,
                Value<String> note = const Value.absent(),
              }) => DayTagsCompanion.insert(
                id: id,
                timestamp: timestamp,
                kind: kind,
                note: note,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DayTagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DayTagsTable,
      DayTagRow,
      $$DayTagsTableFilterComposer,
      $$DayTagsTableOrderingComposer,
      $$DayTagsTableAnnotationComposer,
      $$DayTagsTableCreateCompanionBuilder,
      $$DayTagsTableUpdateCompanionBuilder,
      (DayTagRow, BaseReferences<_$AppDatabase, $DayTagsTable, DayTagRow>),
      DayTagRow,
      PrefetchHooks Function()
    >;
typedef $$WorkoutsTableCreateCompanionBuilder =
    WorkoutsCompanion Function({
      required DateTime start,
      required DateTime end,
      required String kind,
      Value<int> steps,
      Value<int> calories,
      Value<int?> averageHeartRate,
      Value<bool> autoDetected,
      Value<int?> peakHeartRate,
      Value<String> origin,
      Value<String?> healthRecordKey,
      Value<bool> confirmed,
      Value<bool> dismissed,
      Value<double?> confidence,
      Value<String> featuresJson,
      Value<bool> caloriesFromHeartRate,
      Value<int> rowid,
    });
typedef $$WorkoutsTableUpdateCompanionBuilder =
    WorkoutsCompanion Function({
      Value<DateTime> start,
      Value<DateTime> end,
      Value<String> kind,
      Value<int> steps,
      Value<int> calories,
      Value<int?> averageHeartRate,
      Value<bool> autoDetected,
      Value<int?> peakHeartRate,
      Value<String> origin,
      Value<String?> healthRecordKey,
      Value<bool> confirmed,
      Value<bool> dismissed,
      Value<double?> confidence,
      Value<String> featuresJson,
      Value<bool> caloriesFromHeartRate,
      Value<int> rowid,
    });

class $$WorkoutsTableFilterComposer
    extends Composer<_$AppDatabase, $WorkoutsTable> {
  $$WorkoutsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get start => $composableBuilder(
    column: $table.start,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get end => $composableBuilder(
    column: $table.end,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get steps => $composableBuilder(
    column: $table.steps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get calories => $composableBuilder(
    column: $table.calories,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get averageHeartRate => $composableBuilder(
    column: $table.averageHeartRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get autoDetected => $composableBuilder(
    column: $table.autoDetected,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get peakHeartRate => $composableBuilder(
    column: $table.peakHeartRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get healthRecordKey => $composableBuilder(
    column: $table.healthRecordKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get confirmed => $composableBuilder(
    column: $table.confirmed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dismissed => $composableBuilder(
    column: $table.dismissed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get featuresJson => $composableBuilder(
    column: $table.featuresJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get caloriesFromHeartRate => $composableBuilder(
    column: $table.caloriesFromHeartRate,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WorkoutsTableOrderingComposer
    extends Composer<_$AppDatabase, $WorkoutsTable> {
  $$WorkoutsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get start => $composableBuilder(
    column: $table.start,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get end => $composableBuilder(
    column: $table.end,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get steps => $composableBuilder(
    column: $table.steps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get calories => $composableBuilder(
    column: $table.calories,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get averageHeartRate => $composableBuilder(
    column: $table.averageHeartRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get autoDetected => $composableBuilder(
    column: $table.autoDetected,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get peakHeartRate => $composableBuilder(
    column: $table.peakHeartRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get healthRecordKey => $composableBuilder(
    column: $table.healthRecordKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get confirmed => $composableBuilder(
    column: $table.confirmed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dismissed => $composableBuilder(
    column: $table.dismissed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get featuresJson => $composableBuilder(
    column: $table.featuresJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get caloriesFromHeartRate => $composableBuilder(
    column: $table.caloriesFromHeartRate,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WorkoutsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WorkoutsTable> {
  $$WorkoutsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get start =>
      $composableBuilder(column: $table.start, builder: (column) => column);

  GeneratedColumn<DateTime> get end =>
      $composableBuilder(column: $table.end, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get steps =>
      $composableBuilder(column: $table.steps, builder: (column) => column);

  GeneratedColumn<int> get calories =>
      $composableBuilder(column: $table.calories, builder: (column) => column);

  GeneratedColumn<int> get averageHeartRate => $composableBuilder(
    column: $table.averageHeartRate,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get autoDetected => $composableBuilder(
    column: $table.autoDetected,
    builder: (column) => column,
  );

  GeneratedColumn<int> get peakHeartRate => $composableBuilder(
    column: $table.peakHeartRate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<String> get healthRecordKey => $composableBuilder(
    column: $table.healthRecordKey,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get confirmed =>
      $composableBuilder(column: $table.confirmed, builder: (column) => column);

  GeneratedColumn<bool> get dismissed =>
      $composableBuilder(column: $table.dismissed, builder: (column) => column);

  GeneratedColumn<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get featuresJson => $composableBuilder(
    column: $table.featuresJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get caloriesFromHeartRate => $composableBuilder(
    column: $table.caloriesFromHeartRate,
    builder: (column) => column,
  );
}

class $$WorkoutsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WorkoutsTable,
          WorkoutRow,
          $$WorkoutsTableFilterComposer,
          $$WorkoutsTableOrderingComposer,
          $$WorkoutsTableAnnotationComposer,
          $$WorkoutsTableCreateCompanionBuilder,
          $$WorkoutsTableUpdateCompanionBuilder,
          (
            WorkoutRow,
            BaseReferences<_$AppDatabase, $WorkoutsTable, WorkoutRow>,
          ),
          WorkoutRow,
          PrefetchHooks Function()
        > {
  $$WorkoutsTableTableManager(_$AppDatabase db, $WorkoutsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WorkoutsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WorkoutsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WorkoutsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> start = const Value.absent(),
                Value<DateTime> end = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> steps = const Value.absent(),
                Value<int> calories = const Value.absent(),
                Value<int?> averageHeartRate = const Value.absent(),
                Value<bool> autoDetected = const Value.absent(),
                Value<int?> peakHeartRate = const Value.absent(),
                Value<String> origin = const Value.absent(),
                Value<String?> healthRecordKey = const Value.absent(),
                Value<bool> confirmed = const Value.absent(),
                Value<bool> dismissed = const Value.absent(),
                Value<double?> confidence = const Value.absent(),
                Value<String> featuresJson = const Value.absent(),
                Value<bool> caloriesFromHeartRate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutsCompanion(
                start: start,
                end: end,
                kind: kind,
                steps: steps,
                calories: calories,
                averageHeartRate: averageHeartRate,
                autoDetected: autoDetected,
                peakHeartRate: peakHeartRate,
                origin: origin,
                healthRecordKey: healthRecordKey,
                confirmed: confirmed,
                dismissed: dismissed,
                confidence: confidence,
                featuresJson: featuresJson,
                caloriesFromHeartRate: caloriesFromHeartRate,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime start,
                required DateTime end,
                required String kind,
                Value<int> steps = const Value.absent(),
                Value<int> calories = const Value.absent(),
                Value<int?> averageHeartRate = const Value.absent(),
                Value<bool> autoDetected = const Value.absent(),
                Value<int?> peakHeartRate = const Value.absent(),
                Value<String> origin = const Value.absent(),
                Value<String?> healthRecordKey = const Value.absent(),
                Value<bool> confirmed = const Value.absent(),
                Value<bool> dismissed = const Value.absent(),
                Value<double?> confidence = const Value.absent(),
                Value<String> featuresJson = const Value.absent(),
                Value<bool> caloriesFromHeartRate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutsCompanion.insert(
                start: start,
                end: end,
                kind: kind,
                steps: steps,
                calories: calories,
                averageHeartRate: averageHeartRate,
                autoDetected: autoDetected,
                peakHeartRate: peakHeartRate,
                origin: origin,
                healthRecordKey: healthRecordKey,
                confirmed: confirmed,
                dismissed: dismissed,
                confidence: confidence,
                featuresJson: featuresJson,
                caloriesFromHeartRate: caloriesFromHeartRate,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WorkoutsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WorkoutsTable,
      WorkoutRow,
      $$WorkoutsTableFilterComposer,
      $$WorkoutsTableOrderingComposer,
      $$WorkoutsTableAnnotationComposer,
      $$WorkoutsTableCreateCompanionBuilder,
      $$WorkoutsTableUpdateCompanionBuilder,
      (WorkoutRow, BaseReferences<_$AppDatabase, $WorkoutsTable, WorkoutRow>),
      WorkoutRow,
      PrefetchHooks Function()
    >;
typedef $$AlarmsTableCreateCompanionBuilder =
    AlarmsCompanion Function({
      Value<int> id,
      required int hour,
      required int minute,
      Value<int> weekdayMask,
      Value<bool> enabled,
      Value<String> label,
    });
typedef $$AlarmsTableUpdateCompanionBuilder =
    AlarmsCompanion Function({
      Value<int> id,
      Value<int> hour,
      Value<int> minute,
      Value<int> weekdayMask,
      Value<bool> enabled,
      Value<String> label,
    });

class $$AlarmsTableFilterComposer
    extends Composer<_$AppDatabase, $AlarmsTable> {
  $$AlarmsTableFilterComposer({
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

  ColumnFilters<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minute => $composableBuilder(
    column: $table.minute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weekdayMask => $composableBuilder(
    column: $table.weekdayMask,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AlarmsTableOrderingComposer
    extends Composer<_$AppDatabase, $AlarmsTable> {
  $$AlarmsTableOrderingComposer({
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

  ColumnOrderings<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minute => $composableBuilder(
    column: $table.minute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weekdayMask => $composableBuilder(
    column: $table.weekdayMask,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AlarmsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AlarmsTable> {
  $$AlarmsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get hour =>
      $composableBuilder(column: $table.hour, builder: (column) => column);

  GeneratedColumn<int> get minute =>
      $composableBuilder(column: $table.minute, builder: (column) => column);

  GeneratedColumn<int> get weekdayMask => $composableBuilder(
    column: $table.weekdayMask,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);
}

class $$AlarmsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AlarmsTable,
          AlarmRow,
          $$AlarmsTableFilterComposer,
          $$AlarmsTableOrderingComposer,
          $$AlarmsTableAnnotationComposer,
          $$AlarmsTableCreateCompanionBuilder,
          $$AlarmsTableUpdateCompanionBuilder,
          (AlarmRow, BaseReferences<_$AppDatabase, $AlarmsTable, AlarmRow>),
          AlarmRow,
          PrefetchHooks Function()
        > {
  $$AlarmsTableTableManager(_$AppDatabase db, $AlarmsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AlarmsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AlarmsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AlarmsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> hour = const Value.absent(),
                Value<int> minute = const Value.absent(),
                Value<int> weekdayMask = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<String> label = const Value.absent(),
              }) => AlarmsCompanion(
                id: id,
                hour: hour,
                minute: minute,
                weekdayMask: weekdayMask,
                enabled: enabled,
                label: label,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int hour,
                required int minute,
                Value<int> weekdayMask = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<String> label = const Value.absent(),
              }) => AlarmsCompanion.insert(
                id: id,
                hour: hour,
                minute: minute,
                weekdayMask: weekdayMask,
                enabled: enabled,
                label: label,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AlarmsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AlarmsTable,
      AlarmRow,
      $$AlarmsTableFilterComposer,
      $$AlarmsTableOrderingComposer,
      $$AlarmsTableAnnotationComposer,
      $$AlarmsTableCreateCompanionBuilder,
      $$AlarmsTableUpdateCompanionBuilder,
      (AlarmRow, BaseReferences<_$AppDatabase, $AlarmsTable, AlarmRow>),
      AlarmRow,
      PrefetchHooks Function()
    >;
typedef $$SyncStatesTableCreateCompanionBuilder =
    SyncStatesCompanion Function({
      required String stream,
      Value<DateTime?> lastSyncedAt,
      Value<String?> lastError,
      Value<int> rowid,
    });
typedef $$SyncStatesTableUpdateCompanionBuilder =
    SyncStatesCompanion Function({
      Value<String> stream,
      Value<DateTime?> lastSyncedAt,
      Value<String?> lastError,
      Value<int> rowid,
    });

class $$SyncStatesTableFilterComposer
    extends Composer<_$AppDatabase, $SyncStatesTable> {
  $$SyncStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stream => $composableBuilder(
    column: $table.stream,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStatesTable> {
  $$SyncStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stream => $composableBuilder(
    column: $table.stream,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStatesTable> {
  $$SyncStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stream =>
      $composableBuilder(column: $table.stream, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $$SyncStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStatesTable,
          SyncStateRow,
          $$SyncStatesTableFilterComposer,
          $$SyncStatesTableOrderingComposer,
          $$SyncStatesTableAnnotationComposer,
          $$SyncStatesTableCreateCompanionBuilder,
          $$SyncStatesTableUpdateCompanionBuilder,
          (
            SyncStateRow,
            BaseReferences<_$AppDatabase, $SyncStatesTable, SyncStateRow>,
          ),
          SyncStateRow,
          PrefetchHooks Function()
        > {
  $$SyncStatesTableTableManager(_$AppDatabase db, $SyncStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> stream = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStatesCompanion(
                stream: stream,
                lastSyncedAt: lastSyncedAt,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String stream,
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStatesCompanion.insert(
                stream: stream,
                lastSyncedAt: lastSyncedAt,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStatesTable,
      SyncStateRow,
      $$SyncStatesTableFilterComposer,
      $$SyncStatesTableOrderingComposer,
      $$SyncStatesTableAnnotationComposer,
      $$SyncStatesTableCreateCompanionBuilder,
      $$SyncStatesTableUpdateCompanionBuilder,
      (
        SyncStateRow,
        BaseReferences<_$AppDatabase, $SyncStatesTable, SyncStateRow>,
      ),
      SyncStateRow,
      PrefetchHooks Function()
    >;
typedef $$PreferencesTableCreateCompanionBuilder =
    PreferencesCompanion Function({
      Value<int> id,
      Value<bool> onboardingComplete,
      Value<int> heightCm,
      Value<int> weightKg,
      Value<int> age,
      Value<int> sex,
      Value<int> stepGoal,
      Value<int> sleepGoalMinutes,
      Value<int> calorieGoal,
      Value<int> bedtimeHour,
      Value<int> bedtimeMinute,
      Value<bool> bedtimeReminder,
      Value<bool> morningSummary,
      Value<bool> moveReminders,
      Value<bool> lowBatteryAlert,
      Value<bool> connectionPaused,
      Value<bool> keepConnectedInBackground,
      Value<bool> cycleInsights,
      Value<int> backfillDays,
      Value<int> themeMode,
      Value<bool> healthSyncEnabled,
      Value<DateTime?> healthLastMirroredAt,
      Value<String?> healthLastError,
      Value<String> gestureTemplatesJson,
      Value<DateTime?> activeWorkoutStart,
      Value<String?> activeWorkoutKind,
    });
typedef $$PreferencesTableUpdateCompanionBuilder =
    PreferencesCompanion Function({
      Value<int> id,
      Value<bool> onboardingComplete,
      Value<int> heightCm,
      Value<int> weightKg,
      Value<int> age,
      Value<int> sex,
      Value<int> stepGoal,
      Value<int> sleepGoalMinutes,
      Value<int> calorieGoal,
      Value<int> bedtimeHour,
      Value<int> bedtimeMinute,
      Value<bool> bedtimeReminder,
      Value<bool> morningSummary,
      Value<bool> moveReminders,
      Value<bool> lowBatteryAlert,
      Value<bool> connectionPaused,
      Value<bool> keepConnectedInBackground,
      Value<bool> cycleInsights,
      Value<int> backfillDays,
      Value<int> themeMode,
      Value<bool> healthSyncEnabled,
      Value<DateTime?> healthLastMirroredAt,
      Value<String?> healthLastError,
      Value<String> gestureTemplatesJson,
      Value<DateTime?> activeWorkoutStart,
      Value<String?> activeWorkoutKind,
    });

class $$PreferencesTableFilterComposer
    extends Composer<_$AppDatabase, $PreferencesTable> {
  $$PreferencesTableFilterComposer({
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

  ColumnFilters<bool> get onboardingComplete => $composableBuilder(
    column: $table.onboardingComplete,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get heightCm => $composableBuilder(
    column: $table.heightCm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weightKg => $composableBuilder(
    column: $table.weightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get age => $composableBuilder(
    column: $table.age,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stepGoal => $composableBuilder(
    column: $table.stepGoal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sleepGoalMinutes => $composableBuilder(
    column: $table.sleepGoalMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get calorieGoal => $composableBuilder(
    column: $table.calorieGoal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bedtimeHour => $composableBuilder(
    column: $table.bedtimeHour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bedtimeMinute => $composableBuilder(
    column: $table.bedtimeMinute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get bedtimeReminder => $composableBuilder(
    column: $table.bedtimeReminder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get morningSummary => $composableBuilder(
    column: $table.morningSummary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get moveReminders => $composableBuilder(
    column: $table.moveReminders,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get lowBatteryAlert => $composableBuilder(
    column: $table.lowBatteryAlert,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get connectionPaused => $composableBuilder(
    column: $table.connectionPaused,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get keepConnectedInBackground => $composableBuilder(
    column: $table.keepConnectedInBackground,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get cycleInsights => $composableBuilder(
    column: $table.cycleInsights,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get backfillDays => $composableBuilder(
    column: $table.backfillDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get themeMode => $composableBuilder(
    column: $table.themeMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get healthSyncEnabled => $composableBuilder(
    column: $table.healthSyncEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get healthLastMirroredAt => $composableBuilder(
    column: $table.healthLastMirroredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get healthLastError => $composableBuilder(
    column: $table.healthLastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gestureTemplatesJson => $composableBuilder(
    column: $table.gestureTemplatesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get activeWorkoutStart => $composableBuilder(
    column: $table.activeWorkoutStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activeWorkoutKind => $composableBuilder(
    column: $table.activeWorkoutKind,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PreferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $PreferencesTable> {
  $$PreferencesTableOrderingComposer({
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

  ColumnOrderings<bool> get onboardingComplete => $composableBuilder(
    column: $table.onboardingComplete,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get heightCm => $composableBuilder(
    column: $table.heightCm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weightKg => $composableBuilder(
    column: $table.weightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get age => $composableBuilder(
    column: $table.age,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stepGoal => $composableBuilder(
    column: $table.stepGoal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sleepGoalMinutes => $composableBuilder(
    column: $table.sleepGoalMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get calorieGoal => $composableBuilder(
    column: $table.calorieGoal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bedtimeHour => $composableBuilder(
    column: $table.bedtimeHour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bedtimeMinute => $composableBuilder(
    column: $table.bedtimeMinute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get bedtimeReminder => $composableBuilder(
    column: $table.bedtimeReminder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get morningSummary => $composableBuilder(
    column: $table.morningSummary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get moveReminders => $composableBuilder(
    column: $table.moveReminders,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get lowBatteryAlert => $composableBuilder(
    column: $table.lowBatteryAlert,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get connectionPaused => $composableBuilder(
    column: $table.connectionPaused,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get keepConnectedInBackground => $composableBuilder(
    column: $table.keepConnectedInBackground,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get cycleInsights => $composableBuilder(
    column: $table.cycleInsights,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get backfillDays => $composableBuilder(
    column: $table.backfillDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get themeMode => $composableBuilder(
    column: $table.themeMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get healthSyncEnabled => $composableBuilder(
    column: $table.healthSyncEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get healthLastMirroredAt => $composableBuilder(
    column: $table.healthLastMirroredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get healthLastError => $composableBuilder(
    column: $table.healthLastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gestureTemplatesJson => $composableBuilder(
    column: $table.gestureTemplatesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get activeWorkoutStart => $composableBuilder(
    column: $table.activeWorkoutStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activeWorkoutKind => $composableBuilder(
    column: $table.activeWorkoutKind,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PreferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PreferencesTable> {
  $$PreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get onboardingComplete => $composableBuilder(
    column: $table.onboardingComplete,
    builder: (column) => column,
  );

  GeneratedColumn<int> get heightCm =>
      $composableBuilder(column: $table.heightCm, builder: (column) => column);

  GeneratedColumn<int> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => column);

  GeneratedColumn<int> get age =>
      $composableBuilder(column: $table.age, builder: (column) => column);

  GeneratedColumn<int> get sex =>
      $composableBuilder(column: $table.sex, builder: (column) => column);

  GeneratedColumn<int> get stepGoal =>
      $composableBuilder(column: $table.stepGoal, builder: (column) => column);

  GeneratedColumn<int> get sleepGoalMinutes => $composableBuilder(
    column: $table.sleepGoalMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get calorieGoal => $composableBuilder(
    column: $table.calorieGoal,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bedtimeHour => $composableBuilder(
    column: $table.bedtimeHour,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bedtimeMinute => $composableBuilder(
    column: $table.bedtimeMinute,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get bedtimeReminder => $composableBuilder(
    column: $table.bedtimeReminder,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get morningSummary => $composableBuilder(
    column: $table.morningSummary,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get moveReminders => $composableBuilder(
    column: $table.moveReminders,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get lowBatteryAlert => $composableBuilder(
    column: $table.lowBatteryAlert,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get connectionPaused => $composableBuilder(
    column: $table.connectionPaused,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get keepConnectedInBackground => $composableBuilder(
    column: $table.keepConnectedInBackground,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get cycleInsights => $composableBuilder(
    column: $table.cycleInsights,
    builder: (column) => column,
  );

  GeneratedColumn<int> get backfillDays => $composableBuilder(
    column: $table.backfillDays,
    builder: (column) => column,
  );

  GeneratedColumn<int> get themeMode =>
      $composableBuilder(column: $table.themeMode, builder: (column) => column);

  GeneratedColumn<bool> get healthSyncEnabled => $composableBuilder(
    column: $table.healthSyncEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get healthLastMirroredAt => $composableBuilder(
    column: $table.healthLastMirroredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get healthLastError => $composableBuilder(
    column: $table.healthLastError,
    builder: (column) => column,
  );

  GeneratedColumn<String> get gestureTemplatesJson => $composableBuilder(
    column: $table.gestureTemplatesJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get activeWorkoutStart => $composableBuilder(
    column: $table.activeWorkoutStart,
    builder: (column) => column,
  );

  GeneratedColumn<String> get activeWorkoutKind => $composableBuilder(
    column: $table.activeWorkoutKind,
    builder: (column) => column,
  );
}

class $$PreferencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PreferencesTable,
          PreferenceRow,
          $$PreferencesTableFilterComposer,
          $$PreferencesTableOrderingComposer,
          $$PreferencesTableAnnotationComposer,
          $$PreferencesTableCreateCompanionBuilder,
          $$PreferencesTableUpdateCompanionBuilder,
          (
            PreferenceRow,
            BaseReferences<_$AppDatabase, $PreferencesTable, PreferenceRow>,
          ),
          PreferenceRow,
          PrefetchHooks Function()
        > {
  $$PreferencesTableTableManager(_$AppDatabase db, $PreferencesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PreferencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PreferencesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<bool> onboardingComplete = const Value.absent(),
                Value<int> heightCm = const Value.absent(),
                Value<int> weightKg = const Value.absent(),
                Value<int> age = const Value.absent(),
                Value<int> sex = const Value.absent(),
                Value<int> stepGoal = const Value.absent(),
                Value<int> sleepGoalMinutes = const Value.absent(),
                Value<int> calorieGoal = const Value.absent(),
                Value<int> bedtimeHour = const Value.absent(),
                Value<int> bedtimeMinute = const Value.absent(),
                Value<bool> bedtimeReminder = const Value.absent(),
                Value<bool> morningSummary = const Value.absent(),
                Value<bool> moveReminders = const Value.absent(),
                Value<bool> lowBatteryAlert = const Value.absent(),
                Value<bool> connectionPaused = const Value.absent(),
                Value<bool> keepConnectedInBackground = const Value.absent(),
                Value<bool> cycleInsights = const Value.absent(),
                Value<int> backfillDays = const Value.absent(),
                Value<int> themeMode = const Value.absent(),
                Value<bool> healthSyncEnabled = const Value.absent(),
                Value<DateTime?> healthLastMirroredAt = const Value.absent(),
                Value<String?> healthLastError = const Value.absent(),
                Value<String> gestureTemplatesJson = const Value.absent(),
                Value<DateTime?> activeWorkoutStart = const Value.absent(),
                Value<String?> activeWorkoutKind = const Value.absent(),
              }) => PreferencesCompanion(
                id: id,
                onboardingComplete: onboardingComplete,
                heightCm: heightCm,
                weightKg: weightKg,
                age: age,
                sex: sex,
                stepGoal: stepGoal,
                sleepGoalMinutes: sleepGoalMinutes,
                calorieGoal: calorieGoal,
                bedtimeHour: bedtimeHour,
                bedtimeMinute: bedtimeMinute,
                bedtimeReminder: bedtimeReminder,
                morningSummary: morningSummary,
                moveReminders: moveReminders,
                lowBatteryAlert: lowBatteryAlert,
                connectionPaused: connectionPaused,
                keepConnectedInBackground: keepConnectedInBackground,
                cycleInsights: cycleInsights,
                backfillDays: backfillDays,
                themeMode: themeMode,
                healthSyncEnabled: healthSyncEnabled,
                healthLastMirroredAt: healthLastMirroredAt,
                healthLastError: healthLastError,
                gestureTemplatesJson: gestureTemplatesJson,
                activeWorkoutStart: activeWorkoutStart,
                activeWorkoutKind: activeWorkoutKind,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<bool> onboardingComplete = const Value.absent(),
                Value<int> heightCm = const Value.absent(),
                Value<int> weightKg = const Value.absent(),
                Value<int> age = const Value.absent(),
                Value<int> sex = const Value.absent(),
                Value<int> stepGoal = const Value.absent(),
                Value<int> sleepGoalMinutes = const Value.absent(),
                Value<int> calorieGoal = const Value.absent(),
                Value<int> bedtimeHour = const Value.absent(),
                Value<int> bedtimeMinute = const Value.absent(),
                Value<bool> bedtimeReminder = const Value.absent(),
                Value<bool> morningSummary = const Value.absent(),
                Value<bool> moveReminders = const Value.absent(),
                Value<bool> lowBatteryAlert = const Value.absent(),
                Value<bool> connectionPaused = const Value.absent(),
                Value<bool> keepConnectedInBackground = const Value.absent(),
                Value<bool> cycleInsights = const Value.absent(),
                Value<int> backfillDays = const Value.absent(),
                Value<int> themeMode = const Value.absent(),
                Value<bool> healthSyncEnabled = const Value.absent(),
                Value<DateTime?> healthLastMirroredAt = const Value.absent(),
                Value<String?> healthLastError = const Value.absent(),
                Value<String> gestureTemplatesJson = const Value.absent(),
                Value<DateTime?> activeWorkoutStart = const Value.absent(),
                Value<String?> activeWorkoutKind = const Value.absent(),
              }) => PreferencesCompanion.insert(
                id: id,
                onboardingComplete: onboardingComplete,
                heightCm: heightCm,
                weightKg: weightKg,
                age: age,
                sex: sex,
                stepGoal: stepGoal,
                sleepGoalMinutes: sleepGoalMinutes,
                calorieGoal: calorieGoal,
                bedtimeHour: bedtimeHour,
                bedtimeMinute: bedtimeMinute,
                bedtimeReminder: bedtimeReminder,
                morningSummary: morningSummary,
                moveReminders: moveReminders,
                lowBatteryAlert: lowBatteryAlert,
                connectionPaused: connectionPaused,
                keepConnectedInBackground: keepConnectedInBackground,
                cycleInsights: cycleInsights,
                backfillDays: backfillDays,
                themeMode: themeMode,
                healthSyncEnabled: healthSyncEnabled,
                healthLastMirroredAt: healthLastMirroredAt,
                healthLastError: healthLastError,
                gestureTemplatesJson: gestureTemplatesJson,
                activeWorkoutStart: activeWorkoutStart,
                activeWorkoutKind: activeWorkoutKind,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PreferencesTable,
      PreferenceRow,
      $$PreferencesTableFilterComposer,
      $$PreferencesTableOrderingComposer,
      $$PreferencesTableAnnotationComposer,
      $$PreferencesTableCreateCompanionBuilder,
      $$PreferencesTableUpdateCompanionBuilder,
      (
        PreferenceRow,
        BaseReferences<_$AppDatabase, $PreferencesTable, PreferenceRow>,
      ),
      PreferenceRow,
      PrefetchHooks Function()
    >;
typedef $$LocalDocumentsTableCreateCompanionBuilder =
    LocalDocumentsCompanion Function({
      required String key,
      required String payload,
      Value<bool> healthData,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LocalDocumentsTableUpdateCompanionBuilder =
    LocalDocumentsCompanion Function({
      Value<String> key,
      Value<String> payload,
      Value<bool> healthData,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LocalDocumentsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalDocumentsTable> {
  $$LocalDocumentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get healthData => $composableBuilder(
    column: $table.healthData,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalDocumentsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalDocumentsTable> {
  $$LocalDocumentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get healthData => $composableBuilder(
    column: $table.healthData,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalDocumentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalDocumentsTable> {
  $$LocalDocumentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<bool> get healthData => $composableBuilder(
    column: $table.healthData,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalDocumentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalDocumentsTable,
          LocalDocumentRow,
          $$LocalDocumentsTableFilterComposer,
          $$LocalDocumentsTableOrderingComposer,
          $$LocalDocumentsTableAnnotationComposer,
          $$LocalDocumentsTableCreateCompanionBuilder,
          $$LocalDocumentsTableUpdateCompanionBuilder,
          (
            LocalDocumentRow,
            BaseReferences<
              _$AppDatabase,
              $LocalDocumentsTable,
              LocalDocumentRow
            >,
          ),
          LocalDocumentRow,
          PrefetchHooks Function()
        > {
  $$LocalDocumentsTableTableManager(
    _$AppDatabase db,
    $LocalDocumentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalDocumentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalDocumentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalDocumentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<bool> healthData = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalDocumentsCompanion(
                key: key,
                payload: payload,
                healthData: healthData,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String payload,
                Value<bool> healthData = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalDocumentsCompanion.insert(
                key: key,
                payload: payload,
                healthData: healthData,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalDocumentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalDocumentsTable,
      LocalDocumentRow,
      $$LocalDocumentsTableFilterComposer,
      $$LocalDocumentsTableOrderingComposer,
      $$LocalDocumentsTableAnnotationComposer,
      $$LocalDocumentsTableCreateCompanionBuilder,
      $$LocalDocumentsTableUpdateCompanionBuilder,
      (
        LocalDocumentRow,
        BaseReferences<_$AppDatabase, $LocalDocumentsTable, LocalDocumentRow>,
      ),
      LocalDocumentRow,
      PrefetchHooks Function()
    >;
typedef $$SampleEvidenceTableCreateCompanionBuilder =
    SampleEvidenceCompanion Function({
      required String stream,
      required DateTime timestamp,
      Value<String?> firmware,
      Value<String?> hardware,
      required String definition,
      required DateTime observedAt,
      Value<int> rowid,
    });
typedef $$SampleEvidenceTableUpdateCompanionBuilder =
    SampleEvidenceCompanion Function({
      Value<String> stream,
      Value<DateTime> timestamp,
      Value<String?> firmware,
      Value<String?> hardware,
      Value<String> definition,
      Value<DateTime> observedAt,
      Value<int> rowid,
    });

class $$SampleEvidenceTableFilterComposer
    extends Composer<_$AppDatabase, $SampleEvidenceTable> {
  $$SampleEvidenceTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stream => $composableBuilder(
    column: $table.stream,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get firmware => $composableBuilder(
    column: $table.firmware,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hardware => $composableBuilder(
    column: $table.hardware,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get observedAt => $composableBuilder(
    column: $table.observedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SampleEvidenceTableOrderingComposer
    extends Composer<_$AppDatabase, $SampleEvidenceTable> {
  $$SampleEvidenceTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stream => $composableBuilder(
    column: $table.stream,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get firmware => $composableBuilder(
    column: $table.firmware,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hardware => $composableBuilder(
    column: $table.hardware,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get observedAt => $composableBuilder(
    column: $table.observedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SampleEvidenceTableAnnotationComposer
    extends Composer<_$AppDatabase, $SampleEvidenceTable> {
  $$SampleEvidenceTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stream =>
      $composableBuilder(column: $table.stream, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<String> get firmware =>
      $composableBuilder(column: $table.firmware, builder: (column) => column);

  GeneratedColumn<String> get hardware =>
      $composableBuilder(column: $table.hardware, builder: (column) => column);

  GeneratedColumn<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get observedAt => $composableBuilder(
    column: $table.observedAt,
    builder: (column) => column,
  );
}

class $$SampleEvidenceTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SampleEvidenceTable,
          SampleEvidenceRow,
          $$SampleEvidenceTableFilterComposer,
          $$SampleEvidenceTableOrderingComposer,
          $$SampleEvidenceTableAnnotationComposer,
          $$SampleEvidenceTableCreateCompanionBuilder,
          $$SampleEvidenceTableUpdateCompanionBuilder,
          (
            SampleEvidenceRow,
            BaseReferences<
              _$AppDatabase,
              $SampleEvidenceTable,
              SampleEvidenceRow
            >,
          ),
          SampleEvidenceRow,
          PrefetchHooks Function()
        > {
  $$SampleEvidenceTableTableManager(
    _$AppDatabase db,
    $SampleEvidenceTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SampleEvidenceTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SampleEvidenceTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SampleEvidenceTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> stream = const Value.absent(),
                Value<DateTime> timestamp = const Value.absent(),
                Value<String?> firmware = const Value.absent(),
                Value<String?> hardware = const Value.absent(),
                Value<String> definition = const Value.absent(),
                Value<DateTime> observedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SampleEvidenceCompanion(
                stream: stream,
                timestamp: timestamp,
                firmware: firmware,
                hardware: hardware,
                definition: definition,
                observedAt: observedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String stream,
                required DateTime timestamp,
                Value<String?> firmware = const Value.absent(),
                Value<String?> hardware = const Value.absent(),
                required String definition,
                required DateTime observedAt,
                Value<int> rowid = const Value.absent(),
              }) => SampleEvidenceCompanion.insert(
                stream: stream,
                timestamp: timestamp,
                firmware: firmware,
                hardware: hardware,
                definition: definition,
                observedAt: observedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SampleEvidenceTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SampleEvidenceTable,
      SampleEvidenceRow,
      $$SampleEvidenceTableFilterComposer,
      $$SampleEvidenceTableOrderingComposer,
      $$SampleEvidenceTableAnnotationComposer,
      $$SampleEvidenceTableCreateCompanionBuilder,
      $$SampleEvidenceTableUpdateCompanionBuilder,
      (
        SampleEvidenceRow,
        BaseReferences<_$AppDatabase, $SampleEvidenceTable, SampleEvidenceRow>,
      ),
      SampleEvidenceRow,
      PrefetchHooks Function()
    >;
typedef $$SyncCoverageTableCreateCompanionBuilder =
    SyncCoverageCompanion Function({
      required String stream,
      required DateTime requestedDay,
      required String outcome,
      required DateTime observedAt,
      Value<int> rowid,
    });
typedef $$SyncCoverageTableUpdateCompanionBuilder =
    SyncCoverageCompanion Function({
      Value<String> stream,
      Value<DateTime> requestedDay,
      Value<String> outcome,
      Value<DateTime> observedAt,
      Value<int> rowid,
    });

class $$SyncCoverageTableFilterComposer
    extends Composer<_$AppDatabase, $SyncCoverageTable> {
  $$SyncCoverageTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stream => $composableBuilder(
    column: $table.stream,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get requestedDay => $composableBuilder(
    column: $table.requestedDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get observedAt => $composableBuilder(
    column: $table.observedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncCoverageTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncCoverageTable> {
  $$SyncCoverageTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stream => $composableBuilder(
    column: $table.stream,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get requestedDay => $composableBuilder(
    column: $table.requestedDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get observedAt => $composableBuilder(
    column: $table.observedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncCoverageTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncCoverageTable> {
  $$SyncCoverageTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stream =>
      $composableBuilder(column: $table.stream, builder: (column) => column);

  GeneratedColumn<DateTime> get requestedDay => $composableBuilder(
    column: $table.requestedDay,
    builder: (column) => column,
  );

  GeneratedColumn<String> get outcome =>
      $composableBuilder(column: $table.outcome, builder: (column) => column);

  GeneratedColumn<DateTime> get observedAt => $composableBuilder(
    column: $table.observedAt,
    builder: (column) => column,
  );
}

class $$SyncCoverageTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncCoverageTable,
          CoverageRow,
          $$SyncCoverageTableFilterComposer,
          $$SyncCoverageTableOrderingComposer,
          $$SyncCoverageTableAnnotationComposer,
          $$SyncCoverageTableCreateCompanionBuilder,
          $$SyncCoverageTableUpdateCompanionBuilder,
          (
            CoverageRow,
            BaseReferences<_$AppDatabase, $SyncCoverageTable, CoverageRow>,
          ),
          CoverageRow,
          PrefetchHooks Function()
        > {
  $$SyncCoverageTableTableManager(_$AppDatabase db, $SyncCoverageTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncCoverageTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncCoverageTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncCoverageTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> stream = const Value.absent(),
                Value<DateTime> requestedDay = const Value.absent(),
                Value<String> outcome = const Value.absent(),
                Value<DateTime> observedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncCoverageCompanion(
                stream: stream,
                requestedDay: requestedDay,
                outcome: outcome,
                observedAt: observedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String stream,
                required DateTime requestedDay,
                required String outcome,
                required DateTime observedAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncCoverageCompanion.insert(
                stream: stream,
                requestedDay: requestedDay,
                outcome: outcome,
                observedAt: observedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncCoverageTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncCoverageTable,
      CoverageRow,
      $$SyncCoverageTableFilterComposer,
      $$SyncCoverageTableOrderingComposer,
      $$SyncCoverageTableAnnotationComposer,
      $$SyncCoverageTableCreateCompanionBuilder,
      $$SyncCoverageTableUpdateCompanionBuilder,
      (
        CoverageRow,
        BaseReferences<_$AppDatabase, $SyncCoverageTable, CoverageRow>,
      ),
      CoverageRow,
      PrefetchHooks Function()
    >;
typedef $$ScoreSnapshotsTableCreateCompanionBuilder =
    ScoreSnapshotsCompanion Function({
      Value<int> id,
      required DateTime date,
      required int kind,
      required String algorithm,
      required String payload,
      required DateTime recordedAt,
    });
typedef $$ScoreSnapshotsTableUpdateCompanionBuilder =
    ScoreSnapshotsCompanion Function({
      Value<int> id,
      Value<DateTime> date,
      Value<int> kind,
      Value<String> algorithm,
      Value<String> payload,
      Value<DateTime> recordedAt,
    });

class $$ScoreSnapshotsTableFilterComposer
    extends Composer<_$AppDatabase, $ScoreSnapshotsTable> {
  $$ScoreSnapshotsTableFilterComposer({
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

  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get algorithm => $composableBuilder(
    column: $table.algorithm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ScoreSnapshotsTableOrderingComposer
    extends Composer<_$AppDatabase, $ScoreSnapshotsTable> {
  $$ScoreSnapshotsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get algorithm => $composableBuilder(
    column: $table.algorithm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ScoreSnapshotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScoreSnapshotsTable> {
  $$ScoreSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<int> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get algorithm =>
      $composableBuilder(column: $table.algorithm, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );
}

class $$ScoreSnapshotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScoreSnapshotsTable,
          ScoreSnapshotRow,
          $$ScoreSnapshotsTableFilterComposer,
          $$ScoreSnapshotsTableOrderingComposer,
          $$ScoreSnapshotsTableAnnotationComposer,
          $$ScoreSnapshotsTableCreateCompanionBuilder,
          $$ScoreSnapshotsTableUpdateCompanionBuilder,
          (
            ScoreSnapshotRow,
            BaseReferences<
              _$AppDatabase,
              $ScoreSnapshotsTable,
              ScoreSnapshotRow
            >,
          ),
          ScoreSnapshotRow,
          PrefetchHooks Function()
        > {
  $$ScoreSnapshotsTableTableManager(
    _$AppDatabase db,
    $ScoreSnapshotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScoreSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScoreSnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScoreSnapshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<int> kind = const Value.absent(),
                Value<String> algorithm = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> recordedAt = const Value.absent(),
              }) => ScoreSnapshotsCompanion(
                id: id,
                date: date,
                kind: kind,
                algorithm: algorithm,
                payload: payload,
                recordedAt: recordedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime date,
                required int kind,
                required String algorithm,
                required String payload,
                required DateTime recordedAt,
              }) => ScoreSnapshotsCompanion.insert(
                id: id,
                date: date,
                kind: kind,
                algorithm: algorithm,
                payload: payload,
                recordedAt: recordedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ScoreSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScoreSnapshotsTable,
      ScoreSnapshotRow,
      $$ScoreSnapshotsTableFilterComposer,
      $$ScoreSnapshotsTableOrderingComposer,
      $$ScoreSnapshotsTableAnnotationComposer,
      $$ScoreSnapshotsTableCreateCompanionBuilder,
      $$ScoreSnapshotsTableUpdateCompanionBuilder,
      (
        ScoreSnapshotRow,
        BaseReferences<_$AppDatabase, $ScoreSnapshotsTable, ScoreSnapshotRow>,
      ),
      ScoreSnapshotRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DevicesTableTableManager get devices =>
      $$DevicesTableTableManager(_db, _db.devices);
  $$BatteryReadingsTableTableManager get batteryReadings =>
      $$BatteryReadingsTableTableManager(_db, _db.batteryReadings);
  $$HeartRateSamplesTableTableManager get heartRateSamples =>
      $$HeartRateSamplesTableTableManager(_db, _db.heartRateSamples);
  $$SpO2SamplesTableTableManager get spO2Samples =>
      $$SpO2SamplesTableTableManager(_db, _db.spO2Samples);
  $$HrvSamplesTableTableManager get hrvSamples =>
      $$HrvSamplesTableTableManager(_db, _db.hrvSamples);
  $$StressSamplesTableTableManager get stressSamples =>
      $$StressSamplesTableTableManager(_db, _db.stressSamples);
  $$TemperatureSamplesTableTableManager get temperatureSamples =>
      $$TemperatureSamplesTableTableManager(_db, _db.temperatureSamples);
  $$ActivityIntervalsTableTableManager get activityIntervals =>
      $$ActivityIntervalsTableTableManager(_db, _db.activityIntervals);
  $$SleepSessionsTableTableManager get sleepSessions =>
      $$SleepSessionsTableTableManager(_db, _db.sleepSessions);
  $$SleepStageSegmentsTableTableManager get sleepStageSegments =>
      $$SleepStageSegmentsTableTableManager(_db, _db.sleepStageSegments);
  $$DailyScoresTableTableManager get dailyScores =>
      $$DailyScoresTableTableManager(_db, _db.dailyScores);
  $$DayTagsTableTableManager get dayTags =>
      $$DayTagsTableTableManager(_db, _db.dayTags);
  $$WorkoutsTableTableManager get workouts =>
      $$WorkoutsTableTableManager(_db, _db.workouts);
  $$AlarmsTableTableManager get alarms =>
      $$AlarmsTableTableManager(_db, _db.alarms);
  $$SyncStatesTableTableManager get syncStates =>
      $$SyncStatesTableTableManager(_db, _db.syncStates);
  $$PreferencesTableTableManager get preferences =>
      $$PreferencesTableTableManager(_db, _db.preferences);
  $$LocalDocumentsTableTableManager get localDocuments =>
      $$LocalDocumentsTableTableManager(_db, _db.localDocuments);
  $$SampleEvidenceTableTableManager get sampleEvidence =>
      $$SampleEvidenceTableTableManager(_db, _db.sampleEvidence);
  $$SyncCoverageTableTableManager get syncCoverage =>
      $$SyncCoverageTableTableManager(_db, _db.syncCoverage);
  $$ScoreSnapshotsTableTableManager get scoreSnapshots =>
      $$ScoreSnapshotsTableTableManager(_db, _db.scoreSnapshots);
}
