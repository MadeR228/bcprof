import 'models.dart';

int rotationVacationNextStep(ShiftRotationPlan plan, DateTime from) {
  if (plan.steps.isEmpty) return 0;
  for (var offset = 1; offset <= 4000; offset++) {
    final date = DateTime(from.year, from.month, from.day - offset);
    if (dateOnly(date).compareTo(plan.effectiveFrom) < 0) break;
    final index = rotationDayStepIndex(
      DateTime.parse(plan.effectiveFrom),
      date,
      plan.steps,
      plan.workingWeekdays,
      typeDaysOnly: plan.typeDaysOnly,
    );
    if (index != null &&
        plan.steps[index].workingWeekdays.contains(date.weekday)) {
      return (index + 1) % plan.steps.length;
    }
  }
  return 0;
}

// Keep in sync with server/src/shift_rotation.ts. Dates here are civil dates;
// UTC arithmetic avoids daylight-saving changes shortening a calendar day.
int? rotationDayStepIndex(
  DateTime effectiveFrom,
  DateTime date,
  List<ShiftType> steps,
  List<int> planWorkingWeekdays, {
  bool typeDaysOnly = false,
  bool includeDaysOff = false,
}) {
  final days = calendarDayDifference(effectiveFrom, date);
  if (steps.isEmpty || days < 0) return null;
  if (!typeDaysOnly && !steps.any((step) => step.useWeekdayPriority)) {
    return (days ~/ 7) % steps.length;
  }
  final legacyAnchor = effectiveFrom.weekday;
  final orderedDays = [
    for (final step in steps)
      if (!typeDaysOnly || step.useWeekdayPriority)
        step.workingWeekdays
      else
        ([...step.workingWeekdays]..sort()),
  ];
  final anchors = [
    for (var index = 0; index < steps.length; index++)
      typeDaysOnly || steps[index].useWeekdayPriority
          ? orderedDays[index].firstOrNull ?? legacyAnchor
          : legacyAnchor,
  ];
  var initialOffset = (typeDaysOnly
      ? -((legacyAnchor - anchors.first) % 7)
      : (anchors.first - legacyAnchor) % 7);
  if (typeDaysOnly) {
    var lastOffset = 0;
    for (var i = 1; i < orderedDays.first.length; i++) {
      final delta = (orderedDays.first[i] - orderedDays.first[i - 1]) % 7;
      lastOffset += delta == 0 ? 7 : delta;
    }
    if (-initialOffset > lastOffset) initialOffset += 7;
  }
  final elapsed = days - initialOffset;
  if (elapsed < 0) return null;
  final occurrences = <int, int>{};
  final stageStarts = <int>[];
  var start = 0;
  for (var index = 0; index < steps.length; index++) {
    stageStarts.add(start);
    final step = steps[index];
    final anchor = anchors[index];
    var lastOffset = 0;
    var lastWeekday = anchor;
    if (typeDaysOnly || step.useWeekdayPriority) {
      for (var rank = 0; rank < orderedDays[index].length; rank++) {
        final weekday = orderedDays[index][rank];
        if (rank > 0) {
          final delta = (weekday - lastWeekday) % 7;
          lastOffset += delta == 0 ? 7 : delta;
        }
        occurrences[start + lastOffset] = index;
        lastWeekday = weekday;
      }
    } else {
      var found = false;
      for (var offset = 0; offset < 7; offset++) {
        final weekday = (anchor - 1 + offset) % 7 + 1;
        if (step.workingWeekdays.contains(weekday) &&
            planWorkingWeekdays.contains(weekday)) {
          occurrences[start + offset] = index;
          lastOffset = offset;
          lastWeekday = weekday;
          found = true;
        }
      }
      if (!found) {
        lastOffset = 6;
        lastWeekday = (anchor + 5) % 7 + 1;
      }
    }
    final delta = (anchors[(index + 1) % steps.length] - lastWeekday) % 7;
    start += lastOffset + (delta == 0 ? 7 : delta);
  }
  final offset = elapsed % start;
  if (includeDaysOff) {
    return stageStarts.lastIndexWhere((stageStart) => stageStart <= offset);
  }
  return occurrences[offset];
}
