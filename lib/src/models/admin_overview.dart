/// The runs of days an overview can be asked for; the last of them is today.
const overviewPeriods = [7, 30, 90];

/// The run of days an overview covers unless another one is chosen.
const overviewDefaultDays = 30;

int _int(Object? value) => (value as num?)?.toInt() ?? 0;

String _text(Object? value) => value?.toString() ?? '';

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};

List<T> _list<T>(Object? value, T Function(Map<String, dynamic> json) item) => [
  for (final entry in value is List ? value : const <Object?>[])
    if (entry is Map) item(Map<String, dynamic>.from(entry)),
];

/// One kind of shift worked today: how many are on its schedule and how many
/// of them work it.
class OverviewShiftLine {
  const OverviewShiftLine({
    required this.shiftTypeId,
    required this.name,
    required this.startTime,
    required this.endTime,
    this.scheduled = 0,
    this.working = 0,
  });

  final String shiftTypeId;
  final String name;

  /// `HH:MM`.
  final String startTime;
  final String endTime;
  final int scheduled;
  final int working;

  factory OverviewShiftLine.fromJson(Map<String, dynamic> json) =>
      OverviewShiftLine(
        shiftTypeId: _text(json['shiftTypeId']),
        name: _text(json['name']),
        startTime: _text(json['startTime']),
        endTime: _text(json['endTime']),
        scheduled: _int(json['scheduled']),
        working: _int(json['working']),
      );
}

/// Where the workers stand today.
class OverviewToday {
  const OverviewToday({
    this.scheduled = 0,
    this.working = 0,
    this.sickLeave = 0,
    this.vacation = 0,
    this.noShow = 0,
    this.off = 0,
    this.shifts = const [],
  });

  /// Workers with a shift today, those who miss it included.
  final int scheduled;
  final int working;
  final int sickLeave;
  final int vacation;
  final int noShow;

  /// Workers without a shift today.
  final int off;

  /// The kinds of shift worked today, the earliest first.
  final List<OverviewShiftLine> shifts;

  /// Everybody the figures of today count.
  int get people => working + sickLeave + vacation + noShow + off;

  /// Shifts of today nobody came to.
  int get missing => scheduled > working ? scheduled - working : 0;

  factory OverviewToday.fromJson(Map<String, dynamic> json) => OverviewToday(
    scheduled: _int(json['scheduled']),
    working: _int(json['working']),
    sickLeave: _int(json['sickLeave']),
    vacation: _int(json['vacation']),
    noShow: _int(json['noShow']),
    off: _int(json['off']),
    shifts: _list(json['shifts'], OverviewShiftLine.fromJson),
  );
}

/// The hours of one day, or of several days counted together.
class OverviewDay {
  const OverviewDay({
    required this.date,
    this.plannedMinutes = 0,
    this.workedMinutes = 0,
    this.overtimeMinutes = 0,
  });

  /// The day, or the first of the days counted together, as `YYYY-MM-DD`.
  final String date;

  /// Paid minutes of the shifts on the schedule, a day missed included.
  final int plannedMinutes;

  /// Those of them whose shift is over and was not missed.
  final int workedMinutes;
  final int overtimeMinutes;

  factory OverviewDay.fromJson(Map<String, dynamic> json) => OverviewDay(
    date: _text(json['date']),
    plannedMinutes: _int(json['plannedMinutes']),
    workedMinutes: _int(json['workedMinutes']),
    overtimeMinutes: _int(json['overtimeMinutes']),
  );
}

/// The hours of the period against its schedule, in all and day by day.
class OverviewHours {
  const OverviewHours({
    this.plannedMinutes = 0,
    this.workedMinutes = 0,
    this.overtimeMinutes = 0,
    this.daily = const [],
  });

  final int plannedMinutes;
  final int workedMinutes;
  final int overtimeMinutes;

  /// Every day of the period, the oldest first.
  final List<OverviewDay> daily;

  /// The days as a chart shows them: one bar a day, or one a week once the
  /// days are too many to tell apart. A week starts on a Monday.
  List<OverviewDay> get bars {
    if (daily.length <= 31) return daily;
    final weeks = <OverviewDay>[];
    for (final day in daily) {
      final date = DateTime.tryParse(day.date);
      final last = weeks.isEmpty ? null : weeks.last;
      if (last == null || date == null || date.weekday == DateTime.monday) {
        weeks.add(day);
      } else {
        weeks[weeks.length - 1] = OverviewDay(
          date: last.date,
          plannedMinutes: last.plannedMinutes + day.plannedMinutes,
          workedMinutes: last.workedMinutes + day.workedMinutes,
          overtimeMinutes: last.overtimeMinutes + day.overtimeMinutes,
        );
      }
    }
    return weeks;
  }

  /// Whether [bars] stand for weeks rather than days.
  bool get byWeek => daily.length > 31;

  factory OverviewHours.fromJson(Map<String, dynamic> json) => OverviewHours(
    plannedMinutes: _int(json['plannedMinutes']),
    workedMinutes: _int(json['workedMinutes']),
    overtimeMinutes: _int(json['overtimeMinutes']),
    daily: _list(json['daily'], OverviewDay.fromJson),
  );
}

/// The hours of the period at one workplace.
class OverviewWorkplace {
  const OverviewWorkplace({
    this.workplaceId,
    this.name,
    this.people = 0,
    this.plannedMinutes = 0,
    this.workedMinutes = 0,
  });

  final String? workplaceId;
  final String? name;

  /// Workers with at least one shift there in the period.
  final int people;
  final int plannedMinutes;
  final int workedMinutes;

  factory OverviewWorkplace.fromJson(Map<String, dynamic> json) =>
      OverviewWorkplace(
        workplaceId: json['workplaceId']?.toString(),
        name: json['name']?.toString(),
        people: _int(json['people']),
        plannedMinutes: _int(json['plannedMinutes']),
        workedMinutes: _int(json['workedMinutes']),
      );
}

/// Somebody with overtime in the period.
class OverviewOvertime {
  const OverviewOvertime({
    required this.userId,
    required this.fullName,
    this.minutes = 0,
  });

  final String userId;
  final String fullName;
  final int minutes;

  factory OverviewOvertime.fromJson(Map<String, dynamic> json) =>
      OverviewOvertime(
        userId: _text(json['userId']),
        fullName: _text(json['fullName']),
        minutes: _int(json['minutes']),
      );
}

/// What the current month has earned so far: the totals of its payroll
/// report.
class OverviewPayroll {
  const OverviewPayroll({
    this.month = '',
    this.currency = 'CZK',
    this.accruedMinor = 0,
    this.payableMinor = 0,
    this.advanceMinor = 0,
    this.housingMinor = 0,
    this.deductionMinor = 0,
  });

  /// `YYYY-MM`.
  final String month;
  final String currency;

  /// Earned before anything is held back.
  final int accruedMinor;

  /// What is left to pay out.
  final int payableMinor;
  final int advanceMinor;
  final int housingMinor;

  /// Taken off the salaries by administrators.
  final int deductionMinor;

  factory OverviewPayroll.fromJson(Map<String, dynamic> json) =>
      OverviewPayroll(
        month: _text(json['month']),
        currency: json['currency']?.toString() ?? 'CZK',
        accruedMinor: _int(json['accruedMinor']),
        payableMinor: _int(json['payableMinor']),
        advanceMinor: _int(json['advanceMinor']),
        housingMinor: _int(json['housingMinor']),
        deductionMinor: _int(json['deductionMinor']),
      );
}

/// The requests of one week by kind.
class OverviewWeek {
  const OverviewWeek({
    required this.weekStart,
    this.advance = 0,
    this.shift = 0,
    this.overtime = 0,
    this.sickLeave = 0,
  });

  /// The Monday of the week, `YYYY-MM-DD`.
  final String weekStart;
  final int advance;
  final int shift;
  final int overtime;
  final int sickLeave;

  int get total => advance + shift + overtime + sickLeave;

  factory OverviewWeek.fromJson(Map<String, dynamic> json) => OverviewWeek(
    weekStart: _text(json['weekStart']),
    advance: _int(json['advance']),
    shift: _int(json['shift']),
    overtime: _int(json['overtime']),
    sickLeave: _int(json['sickLeave']),
  );
}

/// The requests: those waiting for a decision, and how many were made week
/// by week.
class OverviewRequests {
  const OverviewRequests({
    this.pending = 0,
    this.pendingAdvance = 0,
    this.pendingShift = 0,
    this.pendingOvertime = 0,
    this.pendingSickLeave = 0,
    this.olderThanTwoDays = 0,
    this.weekly = const [],
    this.reviewed = 0,
    this.approved = 0,
  });

  final int pending;
  final int pendingAdvance;
  final int pendingShift;
  final int pendingOvertime;
  final int pendingSickLeave;

  /// Those of the waiting ones made more than two days ago.
  final int olderThanTwoDays;

  /// The weeks shown, the current one last.
  final List<OverviewWeek> weekly;

  /// Of the requests made in those weeks: how many were decided, and how
  /// many of the decided were approved.
  final int reviewed;
  final int approved;

  /// The share of approved among the decided, in percent; null while
  /// nothing has been decided.
  int? get approvedPercent =>
      reviewed <= 0 ? null : (approved * 100 / reviewed).round();

  factory OverviewRequests.fromJson(Map<String, dynamic> json) {
    final pending = _map(json['pending']);
    return OverviewRequests(
      pending: _int(pending['total']),
      pendingAdvance: _int(pending['advance']),
      pendingShift: _int(pending['shift']),
      pendingOvertime: _int(pending['overtime']),
      pendingSickLeave: _int(pending['sickLeave']),
      olderThanTwoDays: _int(pending['olderThanTwoDays']),
      weekly: _list(json['weekly'], OverviewWeek.fromJson),
      reviewed: _int(json['reviewed']),
      approved: _int(json['approved']),
    );
  }
}

/// What an administrator looks at first: who works today, the hours of the
/// last days against the schedule, the money of the month and the requests.
/// The server counts all of it; no list is read for it.
class AdminOverview {
  const AdminOverview({
    required this.date,
    required this.days,
    this.from = '',
    this.to = '',
    this.today = const OverviewToday(),
    this.hours = const OverviewHours(),
    this.workplaces = const [],
    this.overtimeTop = const [],
    this.payroll = const OverviewPayroll(),
    this.requests = const OverviewRequests(),
  });

  /// The day the figures were counted on, `YYYY-MM-DD`.
  final String date;

  /// How many days the period covers; [date] is the last of them.
  final int days;
  final String from;
  final String to;
  final OverviewToday today;
  final OverviewHours hours;

  /// The workplaces with shifts in the period, the busiest first.
  final List<OverviewWorkplace> workplaces;

  /// The people with the most overtime in the period.
  final List<OverviewOvertime> overtimeTop;
  final OverviewPayroll payroll;
  final OverviewRequests requests;

  factory AdminOverview.fromJson(Map<String, dynamic> json) => AdminOverview(
    date: _text(json['date']),
    days: _int(json['days']),
    from: _text(json['from']),
    to: _text(json['to']),
    today: OverviewToday.fromJson(_map(json['today'])),
    hours: OverviewHours.fromJson(_map(json['hours'])),
    workplaces: _list(json['workplaces'], OverviewWorkplace.fromJson),
    overtimeTop: _list(json['overtimeTop'], OverviewOvertime.fromJson),
    payroll: OverviewPayroll.fromJson(_map(json['payroll'])),
    requests: OverviewRequests.fromJson(_map(json['requests'])),
  );
}
