import '../localization/app_localizations.dart';
import 'json_values.dart';
import 'pay_change_models.dart';

export 'pay_change_models.dart';

enum AccountKind { admin, driver, worker }

bool isAdministratorRole(String code) =>
    code == 'admin' || code == 'super_admin';

AccountKind accountKindFor(Iterable<String> roles) {
  if (roles.any(isAdministratorRole)) return AccountKind.admin;
  if (roles.contains('driver')) return AccountKind.driver;
  return AccountKind.worker;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.login,
    required this.firstName,
    required this.lastName,
    required this.roles,
    this.email,
    this.phone,
    this.city,
    this.address,
    this.isHome = false,
    this.homeMonthlyFeeMinor = 0,
    this.avatarUrl,
    this.workplaceId,
    this.workplaceName,
    this.routeId,
    this.routeName,
    this.employmentStartedOn,
    this.locale = 'ru',
    this.theme = 'light',
    this.hourlyRateMinor = 0,
    this.agencyHourlyRateMinor,
    this.fixedMonthlySalaryMinor,
    this.temporaryPassword,
    this.active = true,
    this.updatedAt,
  });

  final String id;
  final String login;
  final String? email;
  final String firstName;
  final String lastName;
  final List<String> roles;
  final String? phone;
  final String? city;
  final String? address;
  final bool isHome;
  final int homeMonthlyFeeMinor;
  final String? avatarUrl;
  final String? workplaceId;
  final String? workplaceName;
  final String? routeId;
  final String? routeName;
  final String? employmentStartedOn;
  final String locale;
  final String theme;

  /// Employee-facing hourly rate. This field deliberately retains its legacy
  /// name so existing API clients and imports stay compatible.
  final int hourlyRateMinor;

  /// Agency rate is returned only in administrator-authorized user payloads.
  /// It must never be rendered by an employee workspace.
  final int? agencyHourlyRateMinor;

  /// Administrator-only fixed monthly salary used for driver accounts.
  /// Driver session payloads intentionally omit this value.
  final int? fixedMonthlySalaryMinor;

  /// Administrator-only copy of the temporary credential. Production stores
  /// it encrypted and never uses it as the authentication verifier.
  final String? temporaryPassword;
  final bool active;

  /// The version of the record as it was read: sent back with a change, so
  /// that the server refuses the change when somebody changed the record
  /// meanwhile. Null when it is not known.
  final String? updatedAt;

  String get displayName => '$firstName $lastName'.trim();
  String get initials {
    final first = firstName.isEmpty ? '' : firstName[0];
    final last = lastName.isEmpty ? '' : lastName[0];
    return '$first$last'.toUpperCase();
  }

  AccountKind get kind => accountKindFor(roles);
  bool get isAdmin => roles.any(isAdministratorRole);
  bool get isSuperAdmin => roles.contains('super_admin');
  /// The pay of the account as one label: by the hour, or by the month for a
  /// worker paid a fixed amount.
  String get hourlyRateLabel => (fixedMonthlySalaryMinor ?? 0) > 0
      ? fixedMonthlySalaryLabel
      : S.current.m610(formatKc(hourlyRateMinor));
  String get fixedMonthlySalaryLabel =>
      S.current.m53(formatKc(fixedMonthlySalaryMinor ?? 0));
  String? get agencyHourlyRateLabel => agencyHourlyRateMinor == null
      ? null
      : S.current.m610(formatKc(agencyHourlyRateMinor!));

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final fullName = '${json['fullName'] ?? json['full_name'] ?? ''}'.trim();
    final nameParts = fullName.split(RegExp(r'\s+'));
    final rawRate = json['hourlyRateMinor'] ?? json['hourly_rate_minor'];
    final rawAgencyRate =
        json['agencyHourlyRateMinor'] ?? json['agency_hourly_rate_minor'];
    final rawFixedSalary =
        json['fixedMonthlySalaryMinor'] ?? json['fixed_monthly_salary_minor'];
    return AppUser(
      id: '${json['id'] ?? ''}',
      login: '${json['login'] ?? ''}',
      email: json['email'] as String?,
      firstName:
          '${json['firstName'] ?? json['first_name'] ?? (nameParts.firstOrNull ?? '')}',
      lastName:
          '${json['lastName'] ?? json['last_name'] ?? (nameParts.length > 1 ? nameParts.skip(1).join(' ') : '')}',
      roles: rawRoles is List
          ? rawRoles
                .map(
                  (role) => role is Map
                      ? '${role['code'] ?? role['slug'] ?? ''}'
                      : '$role',
                )
                .where((role) => role.isNotEmpty)
                .toList(growable: false)
          : <String>['worker'],
      phone: json['phone'] as String?,
      city: json['city'] as String?,
      address: json['address'] as String?,
      isHome: json['isHome'] as bool? ?? false,
      homeMonthlyFeeMinor: _jsonInt(
        json['homeMonthlyFeeMinor'] ?? json['home_monthly_fee_minor'],
      ),
      avatarUrl: json['avatarUrl']?.toString(),
      workplaceId: json['workplaceId']?.toString(),
      workplaceName:
          (json['workplaceName'] ?? json['workplace_name']) as String?,
      routeId: json['routeId']?.toString(),
      routeName: (json['routeName'] ?? json['route_name']) as String?,
      employmentStartedOn:
          (json['employmentStartedOn'] ?? json['employment_started_on'])
              as String?,
      locale: '${json['locale'] ?? 'ru'}',
      theme: '${json['theme'] ?? 'light'}',
      hourlyRateMinor: _jsonInt(rawRate),
      agencyHourlyRateMinor: _jsonNullableInt(rawAgencyRate),
      fixedMonthlySalaryMinor: _jsonNullableInt(rawFixedSalary),
      temporaryPassword: json['temporaryPassword'] as String?,
      active: (json['active'] ?? json['isActive']) as bool? ?? true,
      updatedAt: textOrNull(json['updatedAt']),
    );
  }
}

class UserImportSummary {
  const UserImportSummary({
    required this.total,
    required this.created,
    required this.updated,
  });

  final int total;
  final int created;
  final int updated;

  factory UserImportSummary.fromJson(Map<String, dynamic> json) =>
      UserImportSummary(
        total: _jsonInt(json['total']),
        created: _jsonInt(json['created']),
        updated: _jsonInt(json['updated']),
      );
}

enum PayrollFileFormat { xlsx, pdf }

class RoleDefinition {
  const RoleDefinition({
    required this.id,
    required this.slug,
    required this.name,
    this.isSystem = false,
  });

  final String id;
  final String slug;
  final String name;
  final bool isSystem;

  factory RoleDefinition.fromJson(Map<String, dynamic> json) => RoleDefinition(
    id: '${json['id'] ?? ''}',
    slug: '${json['slug'] ?? json['code'] ?? ''}',
    name: '${json['name'] ?? ''}',
    isSystem: json['isSystem'] as bool? ?? false,
  );
}

class Workplace {
  const Workplace({
    required this.id,
    required this.name,
    this.city,
    this.address,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String? city;
  final String? address;

  /// The version read; see [AppUser.updatedAt].
  final String? updatedAt;

  factory Workplace.fromJson(Map<String, dynamic> json) => Workplace(
    id: '${json['id'] ?? ''}',
    name: '${json['name'] ?? ''}',
    city: json['city'] as String?,
    address: json['address'] as String?,
    updatedAt: textOrNull(json['updatedAt']),
  );
}

class ShiftType {
  const ShiftType({
    required this.id,
    required this.code,
    required this.name,
    required this.startTime,
    required this.durationMinutes,
    this.breakMinutes = 0,
    this.agencyHourlyRateMinor,
    this.agencyHourlyBonusMinor = 0,
    this.overtimeHourlyRateMinor,
    this.workingWeekdays = const [1, 2, 3, 4, 5, 6, 7],
    this.useWeekdayPriority = false,
    this.endTime,
    this.workplaceId,
    this.workplaceName,
    this.isExtra = false,
    this.active = true,
    this.updatedAt,
  });

  final String id;
  final String code;
  final String name;
  final String startTime;
  final String? endTime;
  final int durationMinutes;
  final int breakMinutes;
  final int? agencyHourlyRateMinor;
  final int agencyHourlyBonusMinor;

  /// What an hour of overtime on this shift is paid; null: the employee's
  /// own hourly rate. Administrators only.
  final int? overtimeHourlyRateMinor;
  final List<int> workingWeekdays;
  final bool useWeekdayPriority;
  final String? workplaceId;
  final String? workplaceName;
  final bool isExtra;
  final bool active;

  /// The version read; see [AppUser.updatedAt].
  final String? updatedAt;

  factory ShiftType.fromJson(Map<String, dynamic> json) => ShiftType(
    id: '${json['id'] ?? ''}',
    code: '${json['code'] ?? ''}',
    name: '${json['name'] ?? ''}',
    agencyHourlyRateMinor: _jsonNullableInt(json['agencyHourlyRateMinor']),
    agencyHourlyBonusMinor: _jsonInt(json['agencyHourlyBonusMinor']),
    overtimeHourlyRateMinor: _jsonNullableInt(json['overtimeHourlyRateMinor']),
    useWeekdayPriority: json['useWeekdayPriority'] as bool? ?? false,
    startTime: '${json['startTime'] ?? json['start_time'] ?? ''}',
    endTime: (json['endTime'] ?? json['end_time'])?.toString(),
    durationMinutes:
        ((json['durationMinutes'] ?? json['duration_minutes']) as num?)
            ?.toInt() ??
        0,
    breakMinutes:
        ((json['breakMinutes'] ?? json['break_minutes']) as num?)?.toInt() ?? 0,
    workingWeekdays:
        (json['workingWeekdays'] ?? json['working_weekdays']) is List
        ? ((json['workingWeekdays'] ?? json['working_weekdays']) as List)
              .whereType<num>()
              .map((value) => value.toInt())
              .where((value) => value >= 1 && value <= 7)
              .toSet()
              .toList(growable: false)
        : const [1, 2, 3, 4, 5, 6, 7],
    workplaceId: json['workplaceId']?.toString(),
    workplaceName: (json['workplaceName'] ?? json['workplace_name'])
        ?.toString(),
    isExtra: (json['isExtra'] ?? json['is_extra']) as bool? ?? false,
    active: (json['isActive'] ?? json['active']) as bool? ?? true,
    updatedAt: textOrNull(json['updatedAt']),
  );

  String get scheduleLabel {
    final parts = startTime.split(':');
    final hour = int.tryParse(parts.first) ?? 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final end = (hour * 60 + minute + durationMinutes) % (24 * 60);
    String two(int value) => value.toString().padLeft(2, '0');
    final normalizedEnd = endTime == null
        ? '${two(end ~/ 60)}:${two(end % 60)}'
        : normalizeClockText(
            endTime!,
            fallback: '${two(end ~/ 60)}:${two(end % 60)}',
          );
    return '${two(hour)}:${two(minute)} — $normalizedEnd';
  }

  int get paidDurationMinutes =>
      (durationMinutes - breakMinutes).clamp(0, durationMinutes).toInt();

  String get plannedEndClock {
    final parts = startTime.split(':').map(int.parse).toList();
    final end = (parts[0] * 60 + parts[1] + durationMinutes) % 1440;
    return '${(end ~/ 60).toString().padLeft(2, '0')}:${(end % 60).toString().padLeft(2, '0')}';
  }
}

class ShiftTypeInput {
  const ShiftTypeInput({
    required this.code,
    required this.name,
    required this.startTime,
    required this.endTime,
    this.breakMinutes = 0,
    this.agencyHourlyRateMinor,
    this.agencyHourlyBonusMinor = 0,
    this.overtimeHourlyRateMinor,
    this.workingWeekdays = const [1, 2, 3, 4, 5, 6, 7],
    this.useWeekdayPriority = false,
    this.workplaceId,
    this.isExtra = false,
    this.active = true,
  });

  final String code;
  final String name;
  final String startTime;
  final String endTime;
  final int breakMinutes;
  final int? agencyHourlyRateMinor;
  final int agencyHourlyBonusMinor;
  final int? overtimeHourlyRateMinor;
  final List<int> workingWeekdays;
  final bool useWeekdayPriority;
  final String? workplaceId;
  final bool isExtra;
  final bool active;

  Map<String, dynamic> toJson() => {
    'code': code.trim().toLowerCase(),
    'name': name.trim(),
    'startTime': normalizeClockText(startTime),
    'endTime': normalizeClockText(endTime),
    'breakMinutes': breakMinutes,
    'agencyHourlyRateMinor': agencyHourlyRateMinor,
    'agencyHourlyBonusMinor': agencyHourlyBonusMinor,
    'overtimeHourlyRateMinor': overtimeHourlyRateMinor,
    'workingWeekdays': workingWeekdays,
    'useWeekdayPriority': useWeekdayPriority,
    'workplaceId': workplaceId,
    'isExtra': isExtra,
    'isActive': active,
  };
}

class ShiftRequest {
  const ShiftRequest({
    required this.id,
    required this.shiftTypeName,
    required this.workDate,
    required this.status,
    this.userName,
    this.userInitials,
    this.requestNote,
    this.userId,
    this.createdAt,
    this.reviewedAt,
    this.reviewNote,
    this.startTime,
    this.durationMinutes,
    this.breakMinutes = 0,
    this.workplaceName,
  });

  final String id;
  final String? userName;
  final String? userInitials;
  final String shiftTypeName;
  final String workDate;
  final String status;
  final String? requestNote;
  final String? userId;
  final String? createdAt;
  final String? reviewedAt;
  final String? reviewNote;

  /// Schedule responses include the assigned times, including personal overrides.
  final String? startTime;
  final int? durationMinutes;
  final int breakMinutes;
  final String? workplaceName;

  int get paidDurationMinutes =>
      ((durationMinutes ?? 0) - breakMinutes).clamp(0, durationMinutes ?? 0);

  String? get scheduleLabel {
    final start = parseClockMinutes(startTime ?? '');
    final duration = durationMinutes;
    if (start == null || duration == null) return null;
    final end = (start + duration) % 1440;
    return '$startTime — ${(end ~/ 60).toString().padLeft(2, '0')}:${(end % 60).toString().padLeft(2, '0')}';
  }

  factory ShiftRequest.fromJson(Map<String, dynamic> json) => ShiftRequest(
    id: '${json['id'] ?? ''}',
    userName: json['userName']?.toString(),
    userInitials: json['userInitials']?.toString(),
    shiftTypeName: '${json['shiftTypeName'] ?? json['shiftName'] ?? ''}',
    workDate: '${json['workDate'] ?? json['work_date'] ?? ''}',
    status: '${json['approvalStatus'] ?? json['status'] ?? 'pending'}',
    requestNote: json['requestNote']?.toString(),
    userId: textOrNull(json['userId']?.toString()),
    createdAt: textOrNull(json['createdAt']?.toString()),
    reviewedAt: textOrNull(json['reviewedAt']?.toString()),
    reviewNote: textOrNull(json['reviewNote']?.toString()),
    startTime: textOrNull(json['startTime']?.toString()),
    durationMinutes: _jsonNullableInt(json['durationMinutes']),
    breakMinutes: _jsonInt(json['breakMinutes']),
    workplaceName: textOrNull(json['workplaceName']?.toString()),
  );
}

enum AdvanceRequestStatus { pending, approved, rejected }

AdvanceRequestStatus advanceRequestStatusFromWire(Object? value) =>
    switch (value?.toString()) {
      'approved' => AdvanceRequestStatus.approved,
      'rejected' => AdvanceRequestStatus.rejected,
      _ => AdvanceRequestStatus.pending,
    };

class AdvanceRequest {
  const AdvanceRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.amountMinor,
    required this.status,
    required this.requestedAt,
    this.userLogin,
    this.salaryMonth,
    this.requestNote,
    this.reviewedAt,
    this.reviewedBy,
    this.reviewerName,
    this.reviewNote,
  });

  final String id;
  final String userId;
  final String userName;
  final String? userLogin;
  final int amountMinor;

  /// The month whose salary the advance is taken from, `YYYY-MM`: the month
  /// of the request, or the one before it while that salary was unpaid.
  final String? salaryMonth;
  final AdvanceRequestStatus status;
  final String requestedAt;
  final String? requestNote;
  final String? reviewedAt;
  final String? reviewedBy;
  final String? reviewerName;
  final String? reviewNote;

  factory AdvanceRequest.fromJson(Map<String, dynamic> json) => AdvanceRequest(
    id: '${json['id'] ?? ''}',
    userId: '${json['userId'] ?? ''}',
    userName: '${json['userName'] ?? ''}',
    userLogin: textOrNull(json['userLogin']?.toString()),
    amountMinor: _jsonInt(json['amountMinor']),
    salaryMonth: textOrNull(json['salaryMonth']?.toString()),
    status: advanceRequestStatusFromWire(json['status']),
    requestedAt: '${json['requestedAt'] ?? ''}',
    requestNote: textOrNull(json['requestNote']?.toString()),
    reviewedAt: textOrNull(json['reviewedAt']?.toString()),
    reviewedBy: textOrNull(json['reviewedBy']?.toString()),
    reviewerName: textOrNull(json['reviewerName']?.toString()),
    reviewNote: textOrNull(json['reviewNote']?.toString()),
  );
}

class ShiftRotationPlan {
  const ShiftRotationPlan({
    required this.id,
    required this.userId,
    required this.effectiveFrom,
    required this.workingWeekdays,
    required this.steps,
    this.typeDaysOnly = false,
    this.workplaceId,
    this.workplaceName,
    this.employmentStartedOn,
    this.effectiveUntil,
    this.stopReason,
    this.resumeOn,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String effectiveFrom;

  /// ISO weekdays: Monday = 1, Sunday = 7.
  final List<int> workingWeekdays;
  final List<ShiftType> steps;
  final bool typeDaysOnly;
  final String? workplaceId;
  final String? workplaceName;
  final String? employmentStartedOn;

  /// Exclusive boundary: no work on or after this date in this version.
  final String? effectiveUntil;
  final String? stopReason;
  final String? resumeOn;

  /// The version read; see [AppUser.updatedAt].
  final String? updatedAt;

  bool appliesOn(String date) =>
      effectiveFrom.compareTo(date) <= 0 &&
      (effectiveUntil == null || date.compareTo(effectiveUntil!) < 0);

  ShiftRotationPlan closeOn(String? until, String? reason, {String? resumes}) =>
      ShiftRotationPlan(
        id: id,
        userId: userId,
        effectiveFrom: effectiveFrom,
        workingWeekdays: workingWeekdays,
        steps: steps,
        typeDaysOnly: typeDaysOnly,
        workplaceId: workplaceId,
        workplaceName: workplaceName,
        employmentStartedOn: employmentStartedOn,
        effectiveUntil: until,
        stopReason: reason,
        resumeOn: resumes,
        updatedAt: updatedAt,
      );

  ShiftRotationPlan withSteps(List<ShiftType> value) => ShiftRotationPlan(
    id: id,
    userId: userId,
    effectiveFrom: effectiveFrom,
    workingWeekdays: workingWeekdays,
    steps: value,
    typeDaysOnly: typeDaysOnly,
    workplaceId: workplaceId,
    workplaceName: workplaceName,
    employmentStartedOn: employmentStartedOn,
    effectiveUntil: effectiveUntil,
    stopReason: stopReason,
    resumeOn: resumeOn,
    updatedAt: updatedAt,
  );

  ShiftRotationPlan withEffectiveFrom(String value) => ShiftRotationPlan(
    id: id,
    userId: userId,
    effectiveFrom: value,
    workingWeekdays: workingWeekdays,
    steps: steps,
    typeDaysOnly: typeDaysOnly,
    workplaceId: workplaceId,
    workplaceName: workplaceName,
    employmentStartedOn: employmentStartedOn,
    effectiveUntil: effectiveUntil,
    stopReason: stopReason,
    resumeOn: resumeOn,
    updatedAt: updatedAt,
  );

  factory ShiftRotationPlan.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['steps'];
    return ShiftRotationPlan(
      id: '${json['id'] ?? ''}',
      userId: '${json['userId'] ?? json['user_id'] ?? ''}',
      effectiveFrom: '${json['effectiveFrom'] ?? json['effective_from'] ?? ''}',
      typeDaysOnly: json['typeDaysOnly'] == true,
      workplaceId: json['workplaceId'] as String?,
      workplaceName: json['workplaceName'] as String?,
      employmentStartedOn: json['employmentStartedOn'] as String?,
      effectiveUntil: json['effectiveUntil'] as String?,
      stopReason: json['stopReason'] as String?,
      resumeOn: json['resumeOn'] as String?,
      updatedAt: textOrNull(json['updatedAt']),
      workingWeekdays:
          (json['workingWeekdays'] ?? json['working_weekdays']) is List
          ? ((json['workingWeekdays'] ?? json['working_weekdays']) as List)
                .whereType<num>()
                .map((value) => value.toInt())
                .where((value) => value >= 1 && value <= 7)
                .toSet()
                .toList(growable: false)
          : const [1, 2, 3, 4, 5],
      steps: rawSteps is List
          ? rawSteps
                .whereType<Map>()
                .map((raw) {
                  final step = Map<String, dynamic>.from(raw);
                  final nested = step['shiftType'];
                  return ShiftType.fromJson(
                    nested is Map ? Map<String, dynamic>.from(nested) : step,
                  );
                })
                .toList(growable: false)
          : const [],
    );
  }
}

class ShiftScheduleOverride {
  const ShiftScheduleOverride({
    required this.id,
    required this.isDayOff,
    this.shiftType,
  });

  final String id;
  final bool isDayOff;
  final ShiftType? shiftType;

  factory ShiftScheduleOverride.fromJson(Map<String, dynamic> json) {
    final rawShiftType = json['shiftType'];
    return ShiftScheduleOverride(
      id: '${json['id'] ?? ''}',
      isDayOff: json['isDayOff'] as bool? ?? rawShiftType == null,
      shiftType: rawShiftType is Map
          ? ShiftType.fromJson(Map<String, dynamic>.from(rawShiftType))
          : null,
    );
  }
}

class SickLeaveRequest {
  const SickLeaveRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.from,
    required this.through,
    required this.status,
    required this.requestedAt,
    this.requestNote,
    this.reviewNote,
    this.reviewedAt,
    this.hasPhoto = false,
  });
  final String id, userId, userName, from, through, status, requestedAt;
  final String? requestNote, reviewNote, reviewedAt;
  final bool hasPhoto;
  factory SickLeaveRequest.fromJson(Map<String, dynamic> j) => SickLeaveRequest(
    id: j['id'] as String,
    userId: j['userId'] as String,
    userName: j['userName'] as String,
    from: j['from'] as String,
    through: j['through'] as String,
    status: j['status'] as String,
    requestedAt: j['requestedAt'] as String,
    requestNote: j['requestNote'] as String?,
    reviewNote: j['reviewNote'] as String?,
    reviewedAt: j['reviewedAt'] as String?,
    hasPhoto: j['hasPhoto'] == true,
  );
}

class ShiftScheduleDay {
  const ShiftScheduleDay({
    required this.date,
    required this.baseShift,
    required this.approvedExtras,
    this.override,
    this.absenceReason,
    this.resumesOn,
    this.overtimeMinutes = 0,
    this.overtimeBeforeMinutes = 0,
    this.overtimeDeferredMinutes = 0,
    this.extraBreakMinutes = 0,
    this.workplaceName,
    this.commonDayOff,
  });

  final String date;
  final ShiftType? baseShift;
  final List<ShiftRequest> approvedExtras;
  final ShiftScheduleOverride? override;
  final String? absenceReason, resumesOn;
  final String? workplaceName;

  /// The common day off that falls on this day. It takes the shift of the
  /// cycle; a shift set for the day by hand stays in [baseShift].
  final CommonDayOffMark? commonDayOff;

  /// Separate from the regular shift to avoid counting overtime twice in pay.
  final int overtimeMinutes;

  /// Part of overtimeMinutes worked before the planned start.
  final int overtimeBeforeMinutes;

  /// Part of overtimeMinutes paid with the salary of a later month.
  final int overtimeDeferredMinutes;

  /// A lunch an administrator added to this day's shift, on top of the
  /// break of the shift type. It is not paid.
  final int extraBreakMinutes;

  /// Every break of the day together: the shift's own and the added one.
  int get breakMinutes => (workedShift?.breakMinutes ?? 0) + extraBreakMinutes;

  /// What the whole day is paid for: the shift less its breaks, and all of
  /// its overtime - also the overtime moved to the salary of a later month,
  /// which [overtimeLine] marks as paid separately.
  int get paidMinutes {
    final shift = workedShift;
    final shiftMinutes = shift == null
        ? 0
        : (shift.paidDurationMinutes - extraBreakMinutes).clamp(
            0,
            shift.durationMinutes,
          );
    return shiftMinutes + overtimeMinutes;
  }

  /// The overtime of the day as one line; see [overtimeLineOf].
  String get overtimeLine =>
      overtimeLineOf(overtimeMinutes, overtimeDeferredMinutes);

  /// The lunches of the day and what it is paid for, as one line.
  String get lunchLine => lunchPaidLine(
    shiftBreakMinutes: workedShift?.breakMinutes ?? 0,
    extraBreakMinutes: extraBreakMinutes,
    paidMinutes: paidMinutes,
  );

  /// The first approved extra shift of the day as a shift with its own
  /// times; nothing when the day has none or its times are not known.
  ShiftType? get extraShift {
    for (final extra in approvedExtras) {
      final start = extra.startTime, duration = extra.durationMinutes;
      if (start == null || duration == null) continue;
      return ShiftType(
        id: extra.id,
        code: '',
        name: extra.shiftTypeName,
        startTime: start,
        durationMinutes: duration,
        breakMinutes: extra.breakMinutes,
        workplaceName: extra.workplaceName,
        isExtra: true,
      );
    }
    return null;
  }

  /// The shift worked on the day: the regular one or, on a day off, the
  /// extra shift - a shift like any other, however it came about.
  ShiftType? get workedShift => baseShift ?? extraShift;

  int get displayedDurationMinutes =>
      (workedShift?.durationMinutes ?? 0) + overtimeMinutes;
  String? get displayedStartClock {
    final shift = workedShift;
    if (shift == null) return null;
    final start =
        ((parseClockMinutes(shift.startTime) ?? 0) -
            overtimeBeforeMinutes +
            1440) %
        1440;
    return '${(start ~/ 60).toString().padLeft(2, '0')}:${(start % 60).toString().padLeft(2, '0')}';
  }

  String? get displayedEndClock {
    final shift = workedShift;
    if (shift == null) return null;
    final end =
        ((parseClockMinutes(shift.startTime) ?? 0) +
            displayedDurationMinutes -
            overtimeBeforeMinutes) %
        1440;
    return '${(end ~/ 60).toString().padLeft(2, '0')}:${(end % 60).toString().padLeft(2, '0')}';
  }

  String? get scheduleLabel =>
      workedShift == null ? null : '$displayedStartClock — $displayedEndClock';
  bool get isNoShow => absenceReason == 'no_show';

  factory ShiftScheduleDay.fromJson(Map<String, dynamic> json) {
    final rawBase = json['baseShift'];
    final rawExtras = json['approvedExtraAssignments'];
    final rawOverride = json['override'];
    return ShiftScheduleDay(
      date: '${json['date'] ?? ''}',
      absenceReason: json['absenceReason'] as String?,
      resumesOn: json['resumesOn'] as String?,
      overtimeMinutes: _jsonInt(json['overtimeMinutes']),
      // The early part can never exceed the overtime that is still assigned.
      overtimeBeforeMinutes: _jsonInt(
        json['overtimeBeforeMinutes'],
      ).clamp(0, _jsonInt(json['overtimeMinutes'])),
      overtimeDeferredMinutes: _jsonInt(
        json['overtimeDeferredMinutes'],
      ).clamp(0, _jsonInt(json['overtimeMinutes'])),
      extraBreakMinutes: _jsonInt(json['extraBreakMinutes']).clamp(0, 1440),
      workplaceName: textOrNull(json['workplaceName']?.toString()),
      commonDayOff: CommonDayOffMark.fromJson(json['commonDayOff']),
      baseShift: rawBase is Map
          ? ShiftType.fromJson(Map<String, dynamic>.from(rawBase))
          : null,
      approvedExtras: rawExtras is List
          ? rawExtras
                .whereType<Map>()
                .map(
                  (raw) =>
                      ShiftRequest.fromJson(Map<String, dynamic>.from(raw)),
                )
                .toList(growable: false)
          : const [],
      override: rawOverride is Map
          ? ShiftScheduleOverride.fromJson(
              Map<String, dynamic>.from(rawOverride),
            )
          : null,
    );
  }
}

class ShiftSchedule {
  const ShiftSchedule({
    required this.userId,
    required this.from,
    required this.days,
    required this.items,
    this.historyStartedOn,
  });

  final String userId;
  final String from;
  final int days;
  final List<ShiftScheduleDay> items;
  final String? historyStartedOn;

  factory ShiftSchedule.fromJson(Map<String, dynamic> json) => ShiftSchedule(
    userId: '${json['userId'] ?? ''}',
    from: '${json['from'] ?? ''}',
    days: _jsonInt(json['days']),
    historyStartedOn: textOrNull(json['historyStartedOn']?.toString()),
    items: (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map((raw) => ShiftScheduleDay.fromJson(Map<String, dynamic>.from(raw)))
        .toList(growable: false),
  );

  ShiftScheduleDay? on(DateTime date) {
    final key = dateOnly(date);
    return items.where((item) => item.date == key).firstOrNull;
  }

  ShiftScheduleDay? get nextBaseShiftDay => items
      .where((item) => item.baseShift != null)
      .skipWhile((item) => item.date == dateOnly(DateTime.now()))
      .firstOrNull;
}

class PayrollRow {
  const PayrollRow({
    required this.userId,
    required this.userName,
    this.isDriver = false,
    required this.hourlyRateMinor,
    this.fixedMonthlySalaryMinor = 0,
    this.fixedSalaryIncomeMinor = 0,
    this.fixedPay,
    this.paidDayOffMinutes = 0,
    required this.plannedShiftCount,
    this.plannedRegularShiftCount = 0,
    this.plannedExtraShiftCount = 0,
    required this.plannedMinutes,
    required this.plannedIncomeMinor,
    required this.actualWorkdayCount,
    required this.actualWorkedMinutes,
    required this.actualIncomeMinor,
    this.accrued = const PayrollAccruedSummary(),
    this.overtime = const PayrollOvertimeSummary(),
    this.deferredOvertime = const [],
    this.housingDeductionMinor = 0,
    this.advanceDeductionMinor = 0,
    this.salaryDeductionMinor = 0,
    this.salaryDeductions = const [],
    this.salaryAdditionMinor = 0,
    this.salaryAdditions = const [],
    this.workerTotalIncomeMinor = 0,
    this.agencyHourlyRateMinor,
    this.agencyActualIncomeMinor,
    this.agencyTotalIncomeMinor,
  });

  final String userId;
  final String userName;
  final bool isDriver;
  final int hourlyRateMinor;
  final int fixedMonthlySalaryMinor;
  final int fixedSalaryIncomeMinor;

  /// A worker paid by the month: the amount and how many days of the report
  /// it is paid for. Its share already stands in the planned and accrued pay.
  final FixedPay? fixedPay;

  /// Of the planned minutes, those of paid common days off.
  final int paidDayOffMinutes;
  final int plannedShiftCount;
  final int plannedRegularShiftCount;
  final int plannedExtraShiftCount;
  final int plannedMinutes;
  final int plannedIncomeMinor;
  final int actualWorkdayCount;
  final int actualWorkedMinutes;
  final int actualIncomeMinor;

  /// Scheduled shifts whose real end time has already passed. Unlike
  /// [plannedShiftCount], these values never include future shifts.
  final PayrollAccruedSummary accrued;

  /// Overtime is available to both the employee and the administrator, but
  /// only its worker-side values are present in an employee response.
  final PayrollOvertimeSummary overtime;

  /// Earned overtime reserved for a later payment month, not current payable.
  final List<DeferredOvertime> deferredOvertime;

  /// Monthly housing charges included in the selected report period.
  final int housingDeductionMinor;

  /// Confirmed advances included in the selected report period.
  final int advanceDeductionMinor;

  /// What an administrator took off the salary in the report period; the
  /// sum of [salaryDeductions].
  final int salaryDeductionMinor;

  /// Each of those amounts with its day and the reason the administrator
  /// wrote.
  final List<SalaryDeductionAmount> salaryDeductions;

  /// What an administrator added to the salary in the report period; the
  /// sum of [salaryAdditions].
  final int salaryAdditionMinor;

  /// Each of those amounts with its day and the reason the administrator
  /// wrote.
  final List<SalaryDeductionAmount> salaryAdditions;

  /// The total payable after overtime, housing, confirmed advances and what
  /// an administrator took off or added.
  final int workerTotalIncomeMinor;

  int get workerGrossBeforeHousingMinor => isDriver
      ? fixedSalaryIncomeMinor
      : accrued.grossIncomeMinor + overtime.workerGrossIncomeMinor;

  /// Administrator-only fields. They remain nullable because `/me` payroll
  /// responses intentionally omit agency economics.
  final int? agencyHourlyRateMinor;
  final int? agencyActualIncomeMinor;
  final int? agencyTotalIncomeMinor;

  factory PayrollRow.fromJson(Map<String, dynamic> json) {
    final planned = json['planned'] is Map
        ? Map<String, dynamic>.from(json['planned'] as Map)
        : json;
    final actual = json['actual'] is Map
        ? Map<String, dynamic>.from(json['actual'] as Map)
        : json;
    final overtime = json['overtime'] is Map
        ? PayrollOvertimeSummary.fromJson(
            Map<String, dynamic>.from(json['overtime'] as Map),
          )
        : const PayrollOvertimeSummary();
    final actualIncomeMinor = _jsonInt(
      actual['grossIncomeMinor'] ?? json['actualIncomeMinor'],
    );
    final actualWorkdayCount = _jsonInt(
      actual['workLogCount'] ?? json['actualWorkdayCount'],
    );
    final actualWorkedMinutes = _jsonInt(
      actual['workedMinutes'] ?? json['actualWorkedMinutes'],
    );
    final accrued = json['accrued'] is Map
        ? PayrollAccruedSummary.fromJson(
            Map<String, dynamic>.from(json['accrued'] as Map),
          )
        : PayrollAccruedSummary(
            totalShiftCount: _jsonInt(
              json['accruedShiftCount'] ?? actualWorkdayCount,
            ),
            totalMinutes: _jsonInt(
              json['accruedMinutes'] ?? actualWorkedMinutes,
            ),
            grossIncomeMinor: _jsonInt(
              json['accruedIncomeMinor'] ?? actualIncomeMinor,
            ),
          );
    final housingDeductionMinor = _jsonInt(json['housingDeductionMinor']);
    final advanceDeductionMinor = _jsonInt(json['advanceDeductionMinor']);
    final salaryDeductions = (json['salaryDeductions'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (item) =>
              SalaryDeductionAmount.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
    final salaryDeductionMinor = _jsonInt(
      json['salaryDeductionMinor'] ??
          salaryDeductions.fold<int>(0, (sum, item) => sum + item.amountMinor),
    );
    final salaryAdditions = (json['salaryAdditions'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (item) =>
              SalaryDeductionAmount.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
    final salaryAdditionMinor = _jsonInt(
      json['salaryAdditionMinor'] ??
          salaryAdditions.fold<int>(0, (sum, item) => sum + item.amountMinor),
    );
    return PayrollRow(
      userId: '${json['userId'] ?? ''}',
      userName: '${json['userName'] ?? json['fullName'] ?? ''}',
      isDriver: json['isDriver'] as bool? ?? false,
      hourlyRateMinor: _jsonInt(json['hourlyRateMinor']),
      fixedMonthlySalaryMinor: _jsonInt(json['fixedMonthlySalaryMinor']),
      fixedSalaryIncomeMinor: _jsonInt(json['fixedSalaryIncomeMinor']),
      fixedPay: FixedPay.fromJson(json['fixedPay']),
      paidDayOffMinutes: _jsonInt(json['paidDayOffMinutes']),
      plannedShiftCount: _jsonInt(
        planned['totalShiftCount'] ??
            json['plannedShiftCount'] ??
            json['plannedShifts'],
      ),
      plannedRegularShiftCount: _jsonInt(planned['regularShiftCount']),
      plannedExtraShiftCount: _jsonInt(planned['extraShiftCount']),
      plannedMinutes: _jsonInt(
        planned['totalMinutes'] ?? json['plannedMinutes'],
      ),
      plannedIncomeMinor: _jsonInt(
        planned['grossIncomeMinor'] ?? json['plannedIncomeMinor'],
      ),
      actualWorkdayCount: actualWorkdayCount,
      actualWorkedMinutes: actualWorkedMinutes,
      actualIncomeMinor: actualIncomeMinor,
      accrued: accrued,
      overtime: overtime,
      deferredOvertime: (json['deferredOvertime'] as List? ?? const [])
          .map(
            (item) => DeferredOvertime.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      housingDeductionMinor: housingDeductionMinor,
      advanceDeductionMinor: advanceDeductionMinor,
      salaryDeductionMinor: salaryDeductionMinor,
      salaryDeductions: salaryDeductions,
      salaryAdditionMinor: salaryAdditionMinor,
      salaryAdditions: salaryAdditions,
      workerTotalIncomeMinor: _jsonInt(
        json['workerTotalIncomeMinor'] ??
            ((json['isDriver'] as bool? ?? false)
                ? _jsonInt(json['fixedSalaryIncomeMinor']) -
                      housingDeductionMinor -
                      advanceDeductionMinor -
                      salaryDeductionMinor +
                      salaryAdditionMinor
                : accrued.grossIncomeMinor +
                      overtime.workerGrossIncomeMinor -
                      housingDeductionMinor -
                      advanceDeductionMinor -
                      salaryDeductionMinor +
                      salaryAdditionMinor),
      ),
      agencyHourlyRateMinor: _jsonNullableInt(json['agencyHourlyRateMinor']),
      agencyActualIncomeMinor: _jsonNullableInt(
        json['agencyActualIncomeMinor'],
      ),
      agencyTotalIncomeMinor: _jsonNullableInt(json['agencyTotalIncomeMinor']),
    );
  }
}

/// The monthly amount of a worker paid by the month, and how many days of a
/// report it is paid for: the days of employment, less unpaid days off.
class FixedPay {
  const FixedPay({
    required this.monthlyMinor,
    required this.paidDays,
    required this.periodDays,
  });

  final int monthlyMinor, paidDays, periodDays;

  static FixedPay? fromJson(Object? json) => json is Map
      ? FixedPay(
          monthlyMinor: _jsonInt(json['monthlyMinor']),
          paidDays: _jsonInt(json['paidDays']),
          periodDays: _jsonInt(json['periodDays']),
        )
      : null;
}

/// An amount an administrator took off a salary, as a payroll report names
/// it: with the day it counts from and the reason, which the employee is
/// shown too.
class SalaryDeductionAmount {
  const SalaryDeductionAmount({
    required this.amountMinor,
    required this.deductedOn,
    this.comment = '',
  });

  final int amountMinor;

  /// `YYYY-MM-DD`.
  final String deductedOn;

  /// Why it was taken; empty from a server that does not send it.
  final String comment;

  factory SalaryDeductionAmount.fromJson(Map<String, dynamic> json) =>
      SalaryDeductionAmount(
        amountMinor: _jsonInt(json['amountMinor']),
        deductedOn: '${json['deductedOn'] ?? ''}',
        comment: '${json['comment'] ?? ''}'.trim(),
      );
}

/// Money an administrator took off the salary of one employee, or added to
/// it, as administrators see it: with the reason, who did it and whether it
/// was taken back.
class SalaryDeduction {
  const SalaryDeduction({
    required this.id,
    required this.userId,
    required this.userName,
    required this.month,
    required this.amountMinor,
    required this.comment,
    required this.createdAt,
    this.isAddition = false,
    this.createdByName,
    this.cancelledAt,
    this.cancelledByName,
    this.cancellable = false,
  });

  final String id;
  final String userId;
  final String userName;

  /// Added to the salary rather than taken off it.
  final bool isAddition;

  /// The salary it is taken from, `YYYY-MM`.
  final String month;
  final int amountMinor;

  /// Why it was taken. The employee is shown it with the amount.
  final String comment;
  final String createdAt;
  final String? createdByName;
  final String? cancelledAt;
  final String? cancelledByName;

  /// Whether it can still be taken back: it was not, and its salary has not
  /// been paid.
  final bool cancellable;

  bool get isCancelled => cancelledAt != null;
  DateTime? get createdDateTime => DateTime.tryParse(createdAt)?.toLocal();
  DateTime? get cancelledDateTime =>
      cancelledAt == null ? null : DateTime.tryParse(cancelledAt!)?.toLocal();

  factory SalaryDeduction.fromJson(Map<String, dynamic> json) =>
      SalaryDeduction(
        id: '${json['id'] ?? ''}',
        userId: '${json['userId'] ?? ''}',
        userName: '${json['userName'] ?? ''}',
        isAddition: json['kind'] == 'addition',
        month: '${json['month'] ?? ''}',
        amountMinor: _jsonInt(json['amountMinor']),
        comment: '${json['comment'] ?? ''}',
        createdAt: '${json['createdAt'] ?? ''}',
        createdByName: textOrNull(json['createdByName']?.toString()),
        cancelledAt: textOrNull(json['cancelledAt']?.toString()),
        cancelledByName: textOrNull(json['cancelledByName']?.toString()),
        cancellable: json['cancellable'] as bool? ?? false,
      );
}

/// What an administrator asks to take off a salary, or to add to it.
class SalaryDeductionInput {
  const SalaryDeductionInput({
    required this.userId,
    required this.month,
    required this.amountMinor,
    required this.comment,
    this.isAddition = false,
  });

  final String userId;

  /// `YYYY-MM`.
  final String month;
  final int amountMinor;
  final String comment;
  final bool isAddition;

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'kind': isAddition ? 'addition' : 'deduction',
    'month': month,
    'amountMinor': amountMinor,
    'comment': comment.trim(),
  };
}

class PayrollAccruedSummary {
  const PayrollAccruedSummary({
    this.regularShiftCount = 0,
    this.extraShiftCount = 0,
    this.totalShiftCount = 0,
    this.regularMinutes = 0,
    this.extraMinutes = 0,
    this.totalMinutes = 0,
    this.grossIncomeMinor = 0,
    this.agencyGrossIncomeMinor,
  });

  final int regularShiftCount;
  final int extraShiftCount;
  final int totalShiftCount;
  final int regularMinutes;
  final int extraMinutes;
  final int totalMinutes;
  final int grossIncomeMinor;
  final int? agencyGrossIncomeMinor;

  factory PayrollAccruedSummary.fromJson(Map<String, dynamic> json) =>
      PayrollAccruedSummary(
        regularShiftCount: _jsonInt(json['regularShiftCount']),
        extraShiftCount: _jsonInt(json['extraShiftCount']),
        totalShiftCount: _jsonInt(json['totalShiftCount']),
        regularMinutes: _jsonInt(json['regularMinutes']),
        extraMinutes: _jsonInt(json['extraMinutes']),
        totalMinutes: _jsonInt(json['totalMinutes']),
        grossIncomeMinor: _jsonInt(json['grossIncomeMinor']),
        agencyGrossIncomeMinor: _jsonNullableInt(
          json['agencyGrossIncomeMinor'],
        ),
      );
}

class PayrollOvertimeSummary {
  const PayrollOvertimeSummary({
    this.assignmentCount = 0,
    this.minutes = 0,
    this.workerGrossIncomeMinor = 0,
    this.agencyGrossIncomeMinor,
  });

  final int assignmentCount;
  final int minutes;
  final int workerGrossIncomeMinor;

  /// Omitted from the employee-safe report response.
  final int? agencyGrossIncomeMinor;

  factory PayrollOvertimeSummary.fromJson(Map<String, dynamic> json) =>
      PayrollOvertimeSummary(
        assignmentCount: _jsonInt(json['assignmentCount']),
        minutes: _jsonInt(json['minutes']),
        workerGrossIncomeMinor: _jsonInt(json['workerGrossIncomeMinor']),
        agencyGrossIncomeMinor: _jsonNullableInt(
          json['agencyGrossIncomeMinor'],
        ),
      );
}

class DeferredOvertime {
  const DeferredOvertime({required this.paymentMonth, required this.summary});
  final String paymentMonth;
  final PayrollOvertimeSummary summary;
  factory DeferredOvertime.fromJson(Map<String, dynamic> json) =>
      DeferredOvertime(
        paymentMonth: '${json['paymentMonth']}',
        summary: PayrollOvertimeSummary.fromJson(json),
      );
}

class OvertimeRequest {
  const OvertimeRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.workDate,
    required this.shiftName,
    required this.plannedStartTime,
    required this.plannedEndTime,
    required this.actualEndTime,
    required this.minutes,
    required this.status,
    required this.requestedAt,
    this.requestNote,
    this.actualStartTime,
    this.reviewNote,
    this.reviewedAt,
    this.overtimeAssignmentId,
  });
  final String id,
      userId,
      userName,
      workDate,
      shiftName,
      plannedStartTime,
      plannedEndTime,
      actualEndTime,
      status,
      requestedAt;
  final int minutes;
  final String? actualStartTime;
  final String? requestNote, reviewNote, reviewedAt, overtimeAssignmentId;

  factory OvertimeRequest.fromJson(Map<String, dynamic> json) =>
      OvertimeRequest(
        id: '${json['id']}',
        userId: '${json['userId']}',
        userName: '${json['userName'] ?? ''}',
        workDate: '${json['workDate']}',
        shiftName: '${json['shiftName'] ?? ''}',
        plannedStartTime: '${json['plannedStartTime']}',
        plannedEndTime: '${json['plannedEndTime']}',
        actualStartTime: textOrNull(json['actualStartTime']?.toString()),
        actualEndTime: '${json['actualEndTime']}',
        minutes: _jsonInt(json['minutes']),
        status: '${json['status'] ?? 'pending'}',
        requestedAt: '${json['requestedAt']}',
        requestNote: textOrNull(json['requestNote']?.toString()),
        reviewNote: textOrNull(json['reviewNote']?.toString()),
        reviewedAt: textOrNull(json['reviewedAt']?.toString()),
        overtimeAssignmentId: textOrNull(
          json['overtimeAssignmentId']?.toString(),
        ),
      );
}

class OvertimeAssignment {
  const OvertimeAssignment({
    required this.id,
    required this.userId,
    required this.userName,
    required this.workDate,
    required this.minutes,
    required this.workerHourlyRateMinor,
    required this.workerIncomeMinor,
    required this.agencyHourlyRateMinor,
    required this.agencyIncomeMinor,
    required this.createdAt,
    required this.updatedAt,
    this.note,
    this.cancelledAt,
    this.paymentMonth,
    this.beforeMinutes = 0,
  });

  final String id;
  final String userId;
  final String userName;
  final String workDate;
  final int minutes;

  /// Of [minutes], what was worked before the planned start of the shift;
  /// the rest lies after its planned end.
  final int beforeMinutes;
  final int workerHourlyRateMinor;
  final int workerIncomeMinor;
  final int agencyHourlyRateMinor;
  final int agencyIncomeMinor;
  final String? note;
  final String? cancelledAt;
  final String createdAt;
  final String updatedAt;
  final String? paymentMonth;

  String get effectivePaymentMonth => paymentMonth ?? workDate.substring(0, 7);
  String get payrollDate => effectivePaymentMonth == workDate.substring(0, 7)
      ? workDate
      : '$effectivePaymentMonth-01';

  bool get isCancelled => cancelledAt != null;

  factory OvertimeAssignment.fromJson(Map<String, dynamic> json) =>
      OvertimeAssignment(
        id: '${json['id'] ?? ''}',
        userId: '${json['userId'] ?? ''}',
        userName: '${json['userName'] ?? json['fullName'] ?? ''}',
        workDate: '${json['workDate'] ?? ''}',
        paymentMonth: json['paymentMonth'] as String?,
        minutes: _jsonInt(json['minutes']),
        beforeMinutes: _jsonInt(
          json['beforeMinutes'],
        ).clamp(0, _jsonInt(json['minutes'])),
        workerHourlyRateMinor: _jsonInt(json['workerHourlyRateMinor']),
        workerIncomeMinor: _jsonInt(json['workerIncomeMinor']),
        agencyHourlyRateMinor: _jsonInt(json['agencyHourlyRateMinor']),
        agencyIncomeMinor: _jsonInt(json['agencyIncomeMinor']),
        note: textOrNull(json['note']?.toString()),
        cancelledAt: json['cancelledAt']?.toString(),
        createdAt: '${json['createdAt'] ?? ''}',
        updatedAt: '${json['updatedAt'] ?? ''}',
      );
}

/// Overtime an administrator assigns: by the hours the shift of the day was
/// really worked ([actualEndTime], and [actualStartTime] when it began early),
/// the way a worker asks for it, or in [minutes] on a day without a shift.
class OvertimeAssignmentInput {
  const OvertimeAssignmentInput({
    required this.userId,
    required this.workDate,
    this.minutes,
    this.actualStartTime,
    this.actualEndTime,
    this.note,
    this.paymentMonth,
    this.hourlyRateMinor,
  }) : assert((minutes == null) != (actualEndTime == null));

  final String userId;
  final DateTime workDate;
  final int? minutes;

  /// `HH:MM`; null when the shift began at the planned time.
  final String? actualStartTime;

  /// `HH:MM`; the planned end when only the start was moved.
  final String? actualEndTime;
  final String? note;
  final String? paymentMonth;

  /// What an hour of this overtime is paid, in hellers; null for the rate of
  /// the shift, else the employee's own.
  final int? hourlyRateMinor;

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'workDate': dateOnly(workDate),
    if (actualEndTime != null) ...{
      if (actualStartTime != null) 'actualStartTime': actualStartTime,
      'actualEndTime': actualEndTime,
    } else
      'minutes': minutes,
    if (paymentMonth != null) 'paymentMonth': paymentMonth,
    if (textOrNull(note) != null) 'note': textOrNull(note),
    if (hourlyRateMinor != null) 'hourlyRateMinor': hourlyRateMinor,
  };
}

class OvertimeAssignmentUpdate {
  const OvertimeAssignmentUpdate({
    this.workDate,
    this.minutes,
    this.actualStartTime,
    this.actualEndTime,
    this.note,
    this.clearNote = false,
    this.paymentMonth,
    this.rate,
  }) : assert(minutes == null || actualEndTime == null);

  final DateTime? workDate;
  final int? minutes;

  /// The hours the shift was worked, in place of [minutes]; see
  /// [OvertimeAssignmentInput].
  final String? actualStartTime;
  final String? actualEndTime;
  final String? note;
  final bool clearNote;
  final String? paymentMonth;

  /// A rate set anew: `(rate: hellers)`, or `(rate: null)` for the one it
  /// would be given now - the shift's, else the employee's own. Null keeps
  /// the rate it has.
  final ({int? rate})? rate;

  Map<String, dynamic> toJson() => {
    if (rate case final changed?) 'hourlyRateMinor': changed.rate,
    if (workDate != null) 'workDate': dateOnly(workDate!),
    if (minutes != null) 'minutes': minutes,
    if (actualEndTime != null) ...{
      // Sent even when null: the shift began at the planned time.
      'actualStartTime': actualStartTime,
      'actualEndTime': actualEndTime,
    },
    if (paymentMonth != null) 'paymentMonth': paymentMonth,
    if (clearNote)
      'note': null
    else if (textOrNull(note) != null)
      'note': textOrNull(note),
  };
}

class PayrollReport {
  const PayrollReport({
    required this.from,
    required this.to,
    required this.items,
    this.currency = 'CZK',
    this.paymentDates = const [],
  });

  final String from;
  final String to;
  final String currency;
  final List<PayrollRow> items;
  final List<SalaryPaymentDate> paymentDates;

  factory PayrollReport.fromJson(Map<String, dynamic> json) => PayrollReport(
    from: '${json['from'] ?? ''}',
    to: '${json['to'] ?? ''}',
    currency: '${json['currency'] ?? 'CZK'}',
    paymentDates: (json['paymentDates'] as List? ?? const [])
        .map(
          (item) => SalaryPaymentDate(
            salaryMonth: '${item['salaryMonth']}',
            paymentOn: '${item['paymentOn']}',
            workplaceId: item['workplaceId']?.toString(),
            workplaceName: item['workplaceName']?.toString(),
          ),
        )
        .toList(),
    items: (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map((raw) => PayrollRow.fromJson(Map<String, dynamic>.from(raw)))
        .toList(growable: false),
  );
}

class SalaryPaymentDate {
  const SalaryPaymentDate({
    required this.salaryMonth,
    required this.paymentOn,
    this.workplaceId,
    this.workplaceName,
  });
  final String salaryMonth;
  final String paymentOn;
  final String? workplaceId;
  final String? workplaceName;
}

class WorkLog {
  const WorkLog({
    required this.id,
    required this.clockedInAt,
    required this.status,
    this.clockedOutAt,
    this.workedMinutes = 0,
    this.hourlyRateMinor = 0,
    this.grossIncomeMinor = 0,
  });

  final String id;
  final String clockedInAt;
  final String? clockedOutAt;
  final int workedMinutes;
  final int hourlyRateMinor;
  final int grossIncomeMinor;
  final String status;

  bool get isOpen => status == 'open' && clockedOutAt == null;

  factory WorkLog.fromJson(Map<String, dynamic> json) => WorkLog(
    id: '${json['id'] ?? ''}',
    clockedInAt: '${json['clockedInAt'] ?? json['clocked_in_at'] ?? ''}',
    clockedOutAt: json['clockedOutAt']?.toString(),
    workedMinutes: _jsonInt(json['workedMinutes'] ?? json['worked_minutes']),
    hourlyRateMinor: _jsonInt(
      json['hourlyRateMinor'] ?? json['hourly_rate_minor'],
    ),
    grossIncomeMinor: _jsonInt(
      json['grossIncomeMinor'] ?? json['gross_income_minor'],
    ),
    status: '${json['status'] ?? ''}',
  );
}

class WorkdaySnapshot {
  const WorkdaySnapshot({required this.current, required this.items});

  final WorkLog? current;
  final List<WorkLog> items;
}

class DriverLocation {
  const DriverLocation({
    required this.driverId,
    required this.latitude,
    required this.longitude,
    required this.capturedAt,
    required this.receivedAt,
    this.driverName,
    this.avatarUrl,
    this.routeId,
    this.routeCode,
    this.routeName,
    this.driverAssignmentId,
    this.accuracyMeters,
    this.headingDegrees,
    this.speedKph,
  });

  final String driverId;
  final String? driverName;
  final String? avatarUrl;
  final String? routeId;
  final String? routeCode;
  final String? routeName;
  final String? driverAssignmentId;
  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final double? headingDegrees;
  final double? speedKph;
  final String capturedAt;
  final String receivedAt;

  DateTime? get capturedDateTime => DateTime.tryParse(capturedAt)?.toLocal();
  String get displayName => driverName?.trim().isNotEmpty == true
      ? driverName!.trim()
      : S.current.m177;
  String get routeLabel {
    final values = [routeCode, routeName]
        .whereType<String>()
        .where((value) => value.trim().isNotEmpty)
        .toList(growable: false);
    return values.isEmpty ? S.current.m611 : values.join(' · ');
  }

  /// This position with what a change of it names: a key it carries replaces
  /// the value here, also with null; a key it leaves out keeps it.
  DriverLocation mergedWith(Map<String, dynamic> json) {
    String? text(String key, String? current) =>
        json.containsKey(key) ? json[key]?.toString() : current;
    double? number(String key, double? current) =>
        json.containsKey(key) ? _nullableJsonDouble(json[key]) : current;
    return DriverLocation(
      driverId: driverId,
      driverName: text('driverName', driverName),
      avatarUrl: text('avatarUrl', avatarUrl),
      routeId: text('routeId', routeId),
      routeCode: text('routeCode', routeCode),
      routeName: text('routeName', routeName),
      driverAssignmentId: text('driverAssignmentId', driverAssignmentId),
      latitude: json.containsKey('latitude')
          ? _jsonDouble(json['latitude'])
          : latitude,
      longitude: json.containsKey('longitude')
          ? _jsonDouble(json['longitude'])
          : longitude,
      accuracyMeters: number('accuracyMeters', accuracyMeters),
      headingDegrees: number('headingDegrees', headingDegrees),
      speedKph: number('speedKph', speedKph),
      capturedAt: json.containsKey('capturedAt')
          ? '${json['capturedAt'] ?? ''}'
          : capturedAt,
      receivedAt: json.containsKey('receivedAt')
          ? '${json['receivedAt'] ?? ''}'
          : receivedAt,
    );
  }

  factory DriverLocation.fromJson(Map<String, dynamic> json) => DriverLocation(
    driverId: '${json['driverId'] ?? ''}',
    driverName: json['driverName']?.toString(),
    avatarUrl: json['avatarUrl']?.toString(),
    routeId: json['routeId']?.toString(),
    routeCode: json['routeCode']?.toString(),
    routeName: json['routeName']?.toString(),
    driverAssignmentId: json['driverAssignmentId']?.toString(),
    latitude: _jsonDouble(json['latitude']),
    longitude: _jsonDouble(json['longitude']),
    accuracyMeters: _nullableJsonDouble(json['accuracyMeters']),
    headingDegrees: _nullableJsonDouble(json['headingDegrees']),
    speedKph: _nullableJsonDouble(json['speedKph']),
    capturedAt: '${json['capturedAt'] ?? ''}',
    receivedAt: '${json['receivedAt'] ?? ''}',
  );
}

class DriverTrackingFeed {
  const DriverTrackingFeed({
    required this.generatedAt,
    required this.freshnessSeconds,
    required this.items,
  });

  final String generatedAt;
  final int freshnessSeconds;
  final List<DriverLocation> items;

  factory DriverTrackingFeed.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return DriverTrackingFeed(
      generatedAt: '${json['generatedAt'] ?? ''}',
      freshnessSeconds: _jsonInt(json['freshnessSeconds']),
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) =>
                      DriverLocation.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList(growable: false)
          : const [],
    );
  }
}

class DriverTrackingState {
  const DriverTrackingState({
    required this.sharingEnabled,
    required this.workdayOpen,
    this.updatedAt,
    this.location,
  });

  final bool sharingEnabled;
  final bool workdayOpen;
  final String? updatedAt;
  final DriverLocation? location;

  factory DriverTrackingState.fromJson(Map<String, dynamic> json) {
    final rawLocation = json['location'];
    return DriverTrackingState(
      sharingEnabled: json['sharingEnabled'] as bool? ?? false,
      workdayOpen: json['workdayOpen'] as bool? ?? false,
      updatedAt: json['updatedAt']?.toString(),
      location: rawLocation is Map
          ? DriverLocation.fromJson(Map<String, dynamic>.from(rawLocation))
          : null,
    );
  }
}

class DriverLocationInput {
  const DriverLocationInput({
    required this.latitude,
    required this.longitude,
    required this.capturedAt,
    this.accuracyMeters,
    this.headingDegrees,
    this.speedKph,
  });

  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final double? headingDegrees;
  final double? speedKph;
  final DateTime capturedAt;

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'accuracyMeters': accuracyMeters,
    'headingDegrees': headingDegrees,
    'speedKph': speedKph,
    'capturedAt': capturedAt.toUtc().toIso8601String(),
  };
}

class CreateUserInput {
  const CreateUserInput({
    required this.login,
    required this.password,
    required this.firstName,
    required this.lastName,
    required this.roleSlug,
    required this.roleId,
    required this.hourlyRateMinor,
    this.agencyHourlyRateMinor = 0,
    this.fixedMonthlySalaryMinor = 0,
    this.roleSlugs = const [],
    this.roleIds = const [],
    this.email,
    this.phone,
    this.city,
    this.address,
    this.isHome = false,
    this.homeMonthlyFeeMinor = 0,
    this.workplaceId,
    this.routeId,
    this.employmentStartedOn,
  });

  final String login;
  final String? email;
  final String password;
  final String firstName;
  final String lastName;
  final String roleSlug;
  final String roleId;
  final List<String> roleSlugs;
  final List<String> roleIds;
  final int hourlyRateMinor;
  final int agencyHourlyRateMinor;
  final int fixedMonthlySalaryMinor;
  final String? phone;
  final String? city;
  final String? address;
  final bool isHome;
  final int homeMonthlyFeeMinor;
  final String? workplaceId;
  final String? routeId;
  final String? employmentStartedOn;

  List<String> get resolvedRoleSlugs => [roleSlug];
  List<String> get resolvedRoleIds => [roleId];
  bool get hasDriverRole => roleSlug == 'driver';

  Map<String, dynamic> toJson() => {
    'login': login.trim().toLowerCase(),
    'email': _emptyToNull(email),
    'password': password,
    'fullName': '$firstName $lastName'.trim(),
    'roleIds': resolvedRoleIds,
    'hourlyRateMinor': hasDriverRole ? 0 : hourlyRateMinor,
    'agencyHourlyRateMinor': hasDriverRole ? 0 : agencyHourlyRateMinor,
    // Drivers are paid by the month, and so may a worker be.
    'fixedMonthlySalaryMinor': fixedMonthlySalaryMinor,
    'phone': phone?.trim(),
    'city': city?.trim(),
    'address': address?.trim(),
    'isHome': isHome,
    'homeMonthlyFeeMinor': isHome ? homeMonthlyFeeMinor : 0,
    if (!hasDriverRole) 'workplaceId': workplaceId,
    'employmentStartedOn': employmentStartedOn,
  };
}

class UpdateUserInput {
  const UpdateUserInput({
    required this.login,
    required this.firstName,
    required this.lastName,
    required this.roleSlug,
    required this.roleId,
    required this.active,
    required this.hourlyRateMinor,
    this.agencyHourlyRateMinor = 0,
    this.fixedMonthlySalaryMinor = 0,
    this.roleSlugs = const [],
    this.roleIds = const [],
    this.email,
    this.phone,
    this.city,
    this.address,
    this.isHome = false,
    this.homeMonthlyFeeMinor = 0,
    this.workplaceId,
    this.routeId,
    this.employmentStartedOn,
    this.password,
  });

  final String login;
  final String? email;
  final String firstName;
  final String lastName;
  final String roleSlug;
  final String roleId;
  final List<String> roleSlugs;
  final List<String> roleIds;
  final bool active;
  final int hourlyRateMinor;
  final int agencyHourlyRateMinor;
  final int fixedMonthlySalaryMinor;
  final String? phone;
  final String? city;
  final String? address;
  final bool isHome;
  final int homeMonthlyFeeMinor;
  final String? workplaceId;
  final String? routeId;
  final String? employmentStartedOn;
  final String? password;

  List<String> get resolvedRoleSlugs => [roleSlug];
  List<String> get resolvedRoleIds => [roleId];
  bool get hasDriverRole => roleSlug == 'driver';

  Map<String, dynamic> toJson() => {
    'login': login.trim().toLowerCase(),
    'email': _emptyToNull(email),
    'fullName': '$firstName $lastName'.trim(),
    'roleIds': resolvedRoleIds,
    'isActive': active,
    'hourlyRateMinor': hasDriverRole ? 0 : hourlyRateMinor,
    'agencyHourlyRateMinor': hasDriverRole ? 0 : agencyHourlyRateMinor,
    // Drivers are paid by the month, and so may a worker be.
    'fixedMonthlySalaryMinor': fixedMonthlySalaryMinor,
    'phone': phone?.trim(),
    'city': city?.trim(),
    'address': address?.trim(),
    'isHome': isHome,
    'homeMonthlyFeeMinor': isHome ? homeMonthlyFeeMinor : 0,
    if (!hasDriverRole) 'workplaceId': workplaceId,
    'employmentStartedOn': employmentStartedOn,
    if (password != null) 'password': password,
  };
}

String? _emptyToNull(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed.toLowerCase();
}

int? parseKcMinor(String value) {
  final normalized = value
      .trim()
      .replaceAll(RegExp(r'[\s\u00A0\u202F]'), '')
      .replaceAll(',', '.');
  if (!RegExp(r'^\d{1,6}(?:\.\d{1,2})?$').hasMatch(normalized)) {
    return null;
  }
  final parts = normalized.split('.');
  final crowns = int.parse(parts[0]);
  final heller = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
  return crowns * 100 + heller;
}

/// A `YYYY-MM` salary month in words, with its year when that is not this
/// year: "сентябрь", "декабрь 2025".
String salaryMonthLabel(String month, {DateTime? now}) {
  final match = RegExp(r'^(\d{4})-(\d{2})').firstMatch(month);
  final year = int.tryParse(match?.group(1) ?? '');
  final index = int.tryParse(match?.group(2) ?? '');
  if (year == null || index == null || index < 1 || index > 12) return month;
  final s = S.current;
  final name = [
    s.m339,
    s.m340,
    s.m341,
    s.m342,
    s.m343,
    s.m344,
    s.m345,
    s.m346,
    s.m347,
    s.m348,
    s.m349,
    s.m350,
  ][index - 1];
  return year == (now ?? DateTime.now()).year ? name : '$name $year';
}

String formatKcInput(int minor) {
  final crowns = minor ~/ 100;
  final heller = minor.abs() % 100;
  return heller == 0
      ? crowns.toString()
      : '$crowns,${heller.toString().padLeft(2, '0')}';
}

String formatKc(int minor) {
  final crowns = minor ~/ 100;
  final heller = minor.abs() % 100;
  final grouped = crowns.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ' ',
  );
  return heller == 0
      ? grouped
      : '$grouped,${heller.toString().padLeft(2, '0')}';
}

int plannedWorkdaysThisMonth(DateTime now, String? employmentStartedOn) {
  final startDate = employmentStartedOn == null
      ? null
      : DateTime.tryParse(employmentStartedOn);
  if (startDate == null) return 0;
  final today = DateTime(now.year, now.month, now.day);
  final monthStart = DateTime(now.year, now.month);
  final start = startDate.isAfter(monthStart) ? startDate : monthStart;
  if (start.isAfter(today)) return 0;

  var days = 0;
  for (
    var date = start;
    !date.isAfter(today);
    date = date.add(const Duration(days: 1))
  ) {
    if (date.weekday <= DateTime.friday) days++;
  }
  return days;
}

int _jsonInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

int? _jsonNullableInt(Object? value) => value == null ? null : _jsonInt(value);

double _jsonDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

double? _nullableJsonDouble(Object? value) => value == null
    ? null
    : value is num
    ? value.toDouble()
    : double.tryParse('$value');

String formatWorkedMinutes(int minutes) =>
    S.current.m612(minutes ~/ 60, minutes % 60);

/// Overtime as one line. What an administrator moved to the salary of a
/// later month ([deferredMinutes]) is paid separately from the shift, and
/// the line says so - for all of the overtime or for the part of it.
String overtimeLineOf(int minutes, int deferredMinutes) {
  final total = formatWorkedMinutes(minutes);
  if (deferredMinutes <= 0) return S.current.scheduleOvertime(total);
  if (deferredMinutes >= minutes) {
    return S.current.scheduleOvertimeSeparate(total);
  }
  return S.current.scheduleOvertimePartlySeparate(
    total,
    formatWorkedMinutes(deferredMinutes),
  );
}

/// The lunches of a shift on their own: one by its length, the shift's own
/// and one added to the day by their number and lengths.
String lunchCountLabel({
  required int shiftBreakMinutes,
  required int extraBreakMinutes,
}) => shiftBreakMinutes > 0 && extraBreakMinutes > 0
    ? S.current.lunchesCount(
        2,
        shiftBreakMinutes == extraBreakMinutes
            ? '$shiftBreakMinutes'
            : '$shiftBreakMinutes+$extraBreakMinutes',
      )
    : S.current.lunchLength(shiftBreakMinutes + extraBreakMinutes);

/// The lunches of a shift and what the day is paid for. One lunch is named
/// by its length; the shift's own and one added to the day by their number
/// and lengths: "2 (30 min)" when they are alike, "2 (30+40 min)" when not.
String lunchPaidLine({
  required int shiftBreakMinutes,
  required int extraBreakMinutes,
  required int paidMinutes,
}) {
  final paid = formatWorkedMinutes(paidMinutes);
  if (shiftBreakMinutes > 0 && extraBreakMinutes > 0) {
    return S.current.lunchesPaid(
      2,
      shiftBreakMinutes == extraBreakMinutes
          ? '$shiftBreakMinutes'
          : '$shiftBreakMinutes+$extraBreakMinutes',
      paid,
    );
  }
  return S.current.m508(shiftBreakMinutes + extraBreakMinutes, paid);
}

String dateOnly(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

/// Today as a date, without the time of day.
DateTime startOfToday() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// [text] with its first letter in upper case: dates and names of months
/// come in lower case from the formatters of some languages.
String capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// The words of a search in lower case, as the server matches them: no more
/// than five, every one of which has to occur.
List<String> searchTerms(String search) => search
    .trim()
    .toLowerCase()
    .split(RegExp(r'\s+'))
    .where((term) => term.isNotEmpty)
    .take(5)
    .toList(growable: false);

/// What an employee calls one of the roles the application knows; null for
/// a role an administrator has added, which goes by its own name.
String? knownRoleName(S s, String code) => switch (code) {
  'super_admin' => s.chiefAdministrator,
  'admin' => s.m176,
  'driver' => s.m177,
  'worker' => s.m178,
  _ => null,
};

/// Whether the shift that started at [workDate] is over at [now]. A shift
/// whose start cannot be read is taken as not over.
bool shiftHasEnded(String workDate, ShiftType shift, DateTime now) {
  final date = DateTime.tryParse(workDate);
  final clock = shift.startTime.split(':');
  if (date == null || clock.length != 2) return false;
  final hour = int.tryParse(clock[0]);
  final minute = int.tryParse(clock[1]);
  if (hour == null || minute == null) return false;
  final end = DateTime(
    date.year,
    date.month,
    date.day,
    hour,
    minute,
  ).add(Duration(minutes: shift.durationMinutes));
  return !end.isAfter(now);
}

DateTime mondayOf(DateTime value) {
  final date = DateTime(value.year, value.month, value.day);
  return date.subtract(Duration(days: date.weekday - DateTime.monday));
}

int calendarDayDifference(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

int? parseClockMinutes(String value) {
  final match = RegExp(
    r'^(\d{2}):(\d{2})(?::\d{2})?$',
  ).firstMatch(value.trim());
  if (match == null) return null;
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  return hour < 24 && minute < 60 ? hour * 60 + minute : null;
}

String normalizeClockText(String value, {String fallback = '00:00'}) {
  final minutes = parseClockMinutes(value);
  if (minutes == null) return fallback;
  return '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
}

class Session {
  const Session({required this.token, required this.user});

  final String token;
  final AppUser user;
}

class RepositoryException implements Exception {
  const RepositoryException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  /// Preserve an explicit unauthorized code even if the HTTP status differs,
  /// so an invalid saved session cannot leave the editor stuck after a failure.
  bool get isAuthenticationFailure =>
      statusCode == 401 || code == 'unauthorized';

  @override
  String toString() => message;
}
