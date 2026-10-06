import 'models.dart';

/// How far around the requested date a regular shift is searched for.
const extraShiftLookupDays = 28;

/// Why an extra shift cannot be requested; values are the API error codes.
enum ExtraShiftProblem {
  onWorkday('extra_shift_on_workday'),
  unavailable('extra_shift_unavailable'),
  exists('extra_shift_exists'),
  noSchedule('extra_shift_no_schedule');

  const ExtraShiftProblem(this.code);
  final String code;
}

/// An extra shift repeats the worker's own regular shift on a day off: the
/// shift of the nearest regular working day, looking back first and then
/// ahead. Mirrors `server/src/extra_shift.ts`.
class ExtraShiftResolution {
  const ExtraShiftResolution.shift(ShiftType this.shift, String this.sourceDate)
    : problem = null;
  const ExtraShiftResolution.problem(ExtraShiftProblem this.problem)
    : shift = null,
      sourceDate = null;

  final ShiftType? shift;

  /// The regular working day the shift was taken from.
  final String? sourceDate;
  final ExtraShiftProblem? problem;
}

/// [days] is a schedule window that contains [workDate] (`YYYY-MM-DD`).
ExtraShiftResolution resolveExtraShift(
  List<ShiftScheduleDay> days,
  String workDate,
) {
  final index = days.indexWhere((day) => day.date == workDate);
  if (index < 0) {
    return const ExtraShiftResolution.problem(ExtraShiftProblem.noSchedule);
  }
  final requested = days[index];
  if (requested.absenceReason != null) {
    return const ExtraShiftResolution.problem(ExtraShiftProblem.unavailable);
  }
  if (requested.baseShift != null) {
    return const ExtraShiftResolution.problem(ExtraShiftProblem.onWorkday);
  }
  if (requested.approvedExtras.isNotEmpty) {
    return const ExtraShiftResolution.problem(ExtraShiftProblem.exists);
  }
  for (var i = index - 1; i >= 0; i--) {
    if (days[i].baseShift case final shift?) {
      return ExtraShiftResolution.shift(shift, days[i].date);
    }
  }
  for (var i = index + 1; i < days.length; i++) {
    if (days[i].baseShift case final shift?) {
      return ExtraShiftResolution.shift(shift, days[i].date);
    }
  }
  return const ExtraShiftResolution.problem(ExtraShiftProblem.noSchedule);
}
