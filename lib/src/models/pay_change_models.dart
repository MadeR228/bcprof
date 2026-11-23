/// Common days off, overtime of a whole shift and changes of the salary of a
/// group, as the server sends and takes them.
library;

import 'announcement_models.dart';
import 'json_values.dart';

int _int(Object? value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

int? _nullableInt(Object? value) => value == null ? null : _int(value);

/// What a day of a schedule says of the common day off that falls on it.
class CommonDayOffMark {
  const CommonDayOffMark({
    required this.id,
    required this.name,
    required this.isPaid,
  });

  final String id;
  final String name;
  final bool isPaid;

  static CommonDayOffMark? fromJson(Object? json) {
    if (json is! Map) return null;
    final name = textOrNull(json['name']);
    if (name == null) return null;
    return CommonDayOffMark(
      id: '${json['id'] ?? ''}',
      name: name,
      isPaid: json['isPaid'] == true,
    );
  }
}

/// A workplace or a person a day off is for, with the name to show.
class NamedRef {
  const NamedRef({required this.id, required this.name});

  final String id;
  final String name;
}

/// Days without shifts by the cycle for everyone, for the people of some
/// workplaces or for some people. A shift set for one of the days by hand
/// stays.
class CommonDayOff {
  const CommonDayOff({
    required this.id,
    required this.name,
    required this.startsOn,
    required this.endsOn,
    required this.isPaid,
    this.forEveryone = false,
    this.workplaces = const [],
    this.users = const [],
    this.updatedAt,
  });

  final String id;
  final String name;

  /// `YYYY-MM-DD`, both included.
  final String startsOn, endsOn;
  final bool isPaid;
  final bool forEveryone;
  final List<NamedRef> workplaces;
  final List<NamedRef> users;

  /// The version read; see [AppUser.updatedAt].
  final String? updatedAt;

  int get dayCount =>
      DateTime.parse(endsOn).difference(DateTime.parse(startsOn)).inDays + 1;

  factory CommonDayOff.fromJson(Map<String, dynamic> json) => CommonDayOff(
    id: '${json['id'] ?? ''}',
    name: '${json['name'] ?? ''}',
    startsOn: '${json['startsOn'] ?? ''}',
    endsOn: '${json['endsOn'] ?? ''}',
    isPaid: json['isPaid'] == true,
    forEveryone: json['forEveryone'] == true,
    workplaces: [
      for (final item in objectList(json['workplaces']))
        NamedRef(id: '${item['id'] ?? ''}', name: '${item['name'] ?? ''}'),
    ],
    users: [
      for (final item in objectList(json['users']))
        NamedRef(id: '${item['id'] ?? ''}', name: '${item['fullName'] ?? ''}'),
    ],
    updatedAt: textOrNull(json['updatedAt']),
  );
}

/// A day off as the administrator saves it: for everyone, for
/// [workplaceIds] or for [userIds] - one of the three.
class CommonDayOffInput {
  const CommonDayOffInput({
    required this.name,
    required this.startsOn,
    required this.endsOn,
    required this.isPaid,
    this.forEveryone = false,
    this.workplaceIds = const [],
    this.userIds = const [],
  });

  final String name;
  final String startsOn, endsOn;
  final bool isPaid;
  final bool forEveryone;
  final List<String> workplaceIds;
  final List<String> userIds;

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'startsOn': startsOn,
    'endsOn': endsOn,
    'isPaid': isPaid,
    'forEveryone': forEveryone,
    'workplaceIds': forEveryone ? const <String>[] : workplaceIds,
    'userIds': forEveryone ? const <String>[] : userIds,
  };
}

/// Somebody who works a shift on a day, as overtime for that shift lists
/// them.
class ShiftDayWorker {
  const ShiftDayWorker({
    required this.userId,
    required this.fullName,
    required this.login,
    this.hourlyRateMinor,
  });

  final String userId, fullName, login;

  /// Their own rate; null when they are paid by the month.
  final int? hourlyRateMinor;

  factory ShiftDayWorker.fromJson(Map<String, dynamic> json) => ShiftDayWorker(
    userId: '${json['userId'] ?? ''}',
    fullName: '${json['fullName'] ?? ''}',
    login: '${json['login'] ?? ''}',
    hourlyRateMinor: _nullableInt(json['hourlyRateMinor']),
  );
}

/// The people of one shift on one day, and the overtime rate of the shift.
class ShiftDayOvertimePreview {
  const ShiftDayOvertimePreview({
    required this.items,
    this.overtimeHourlyRateMinor,
  });

  final List<ShiftDayWorker> items;

  /// The rate set for the shift type; null when none is.
  final int? overtimeHourlyRateMinor;

  factory ShiftDayOvertimePreview.fromJson(Map<String, dynamic> json) {
    final shiftType = json['shiftType'];
    return ShiftDayOvertimePreview(
      items: [
        for (final item in objectList(json['items']))
          ShiftDayWorker.fromJson(item),
      ],
      overtimeHourlyRateMinor: shiftType is Map
          ? _nullableInt(shiftType['overtimeHourlyRateMinor'])
          : null,
    );
  }
}

/// Overtime for the people of one shift on one day: the hours they really
/// worked, the rate of the day and the rates of single people.
class ShiftDayOvertimeInput {
  const ShiftDayOvertimeInput({
    required this.workDate,
    required this.shiftTypeId,
    required this.actualEndTime,
    required this.people,
    this.workplaceId,
    this.actualStartTime,
    this.paymentMonth,
    this.hourlyRateMinor,
    this.note,
  });

  final DateTime workDate;
  final String shiftTypeId;
  final String? workplaceId;
  final String? actualStartTime;
  final String actualEndTime;

  /// `YYYY-MM`.
  final String? paymentMonth;

  /// The rate of the day for everyone; null keeps the shift's.
  final int? hourlyRateMinor;

  /// Who is given the overtime, each with a rate of their own or null.
  final Map<String, int?> people;
  final String? note;

  Map<String, dynamic> toJson() {
    final date = workDate.toIso8601String().substring(0, 10);
    return {
      'workDate': date,
      'shiftTypeId': shiftTypeId,
      'workplaceId': ?workplaceId,
      'actualStartTime': ?actualStartTime,
      'actualEndTime': actualEndTime,
      'paymentMonth': ?paymentMonth,
      'hourlyRateMinor': hourlyRateMinor,
      if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
      'people': [
        for (final entry in people.entries)
          {'userId': entry.key, 'hourlyRateMinor': entry.value},
      ],
    };
  }
}

/// What overtime of a shift came to.
class ShiftDayOvertimeResult {
  const ShiftDayOvertimeResult({
    required this.count,
    required this.minutes,
    required this.workerIncomeMinor,
  });

  final int count, minutes, workerIncomeMinor;

  factory ShiftDayOvertimeResult.fromJson(Map<String, dynamic> json) =>
      ShiftDayOvertimeResult(
        count: _int(json['count']),
        minutes: _int(json['minutes']),
        workerIncomeMinor: _int(json['workerIncomeMinor']),
      );
}

/// Somebody whose salary a change for a group reaches. [open] is false when
/// that salary was paid already and is left alone.
class SalaryGroupRecipient {
  const SalaryGroupRecipient({
    required this.id,
    required this.fullName,
    required this.login,
    this.workplaceName,
    this.open = true,
  });

  final String id, fullName, login;
  final String? workplaceName;
  final bool open;

  factory SalaryGroupRecipient.fromJson(Map<String, dynamic> json) =>
      SalaryGroupRecipient(
        id: '${json['id'] ?? ''}',
        fullName: '${json['fullName'] ?? ''}',
        login: '${json['login'] ?? ''}',
        workplaceName: textOrNull(json['workplaceName']),
        open: json['open'] != false,
      );
}

/// One amount taken off, or added to, the salary of [month] of everybody in
/// [audience].
class SalaryGroupInput {
  const SalaryGroupInput({
    required this.month,
    required this.amountMinor,
    required this.comment,
    required this.audience,
    this.isAddition = false,
  });

  final String month;
  final int amountMinor;
  final String comment;
  final AnnouncementAudience audience;
  final bool isAddition;

  Map<String, dynamic> toJson() => {
    'kind': isAddition ? 'addition' : 'deduction',
    'month': month,
    'amountMinor': amountMinor,
    'comment': comment.trim(),
    'audience': audience.toJson(),
  };
}

/// What a change for a group came to: how many salaries were changed, and
/// how many were paid already and left alone.
class SalaryGroupResult {
  const SalaryGroupResult({required this.count, required this.skipped});

  final int count, skipped;

  factory SalaryGroupResult.fromJson(Map<String, dynamic> json) =>
      SalaryGroupResult(
        count: _int(json['count']),
        skipped: _int(json['skipped']),
      );
}
