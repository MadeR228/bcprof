import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../localization/app_localizations.dart';
import '../models/models.dart';

/// The hours a shift was really worked, where they differ from the planned
/// ones: an earlier start, a later end. The overtime is what lies between
/// them and the planned hours. A worker asks for overtime with them and an
/// administrator assigns it with them.
@immutable
class OvertimeTimes {
  const OvertimeTimes({this.start, this.end});

  /// The hours that hold [minutes] of overtime around [shift], of which
  /// [beforeMinutes] lie before it starts.
  factory OvertimeTimes.around(
    ShiftType shift, {
    required int minutes,
    int beforeMinutes = 0,
  }) {
    final before = beforeMinutes.clamp(0, minutes);
    final after = minutes - before;
    TimeOfDay at(int clockMinutes) {
      final wrapped = (clockMinutes % 1440 + 1440) % 1440;
      return TimeOfDay(hour: wrapped ~/ 60, minute: wrapped % 60);
    }

    return OvertimeTimes(
      start: before > 0 ? at(_minutesOf(shift.startTime) - before) : null,
      end: after > 0 ? at(_minutesOf(shift.plannedEndClock) + after) : null,
    );
  }

  /// When work began, if earlier than planned.
  final TimeOfDay? start;

  /// When work ended, if later than planned.
  final TimeOfDay? end;

  bool get isEmpty => start == null && end == null;

  /// Minutes worked before the planned start of [shift].
  int before(ShiftType shift) {
    final time = start;
    if (time == null) return 0;
    return (_minutesOf(shift.startTime) - time.hour * 60 - time.minute + 1440) %
        1440;
  }

  /// Minutes worked after the planned end of [shift].
  int after(ShiftType shift) {
    final time = end;
    if (time == null) return 0;
    return (time.hour * 60 +
            time.minute -
            _minutesOf(shift.plannedEndClock) +
            1440) %
        1440;
  }

  /// All of the overtime; null while no hour was named.
  int? minutes(ShiftType shift) =>
      isEmpty ? null : before(shift) + after(shift);

  /// Whether the hours name overtime that can be taken: 1 to 720 minutes.
  bool isValidFor(ShiftType shift) {
    final total = minutes(shift);
    return total != null && total > 0 && total <= 720;
  }

  /// `HH:MM` of the start; null when the shift began as planned.
  String? get startClock => start == null ? null : overtimeClock(start!);

  /// `HH:MM` of the end: the planned one when only the start was moved.
  String endClock(ShiftType shift) =>
      end == null ? shift.plannedEndClock : overtimeClock(end!);

  OvertimeTimes withStart(TimeOfDay? value) =>
      OvertimeTimes(start: value, end: end);
  OvertimeTimes withEnd(TimeOfDay? value) =>
      OvertimeTimes(start: start, end: value);
}

int _minutesOf(String clock) {
  final parts = clock.split(':').map(int.parse).toList();
  return parts[0] * 60 + parts[1];
}

/// `HH:MM`.
String overtimeClock(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

/// "3 ч", "45 мин" or "2 ч 30 мин".
String overtimeDurationLabel(S s, int minutes) => [
  if (minutes >= 60) '${minutes ~/ 60} ${s.overtimeHoursUnit}',
  if (minutes % 60 > 0 || minutes == 0) '${minutes % 60} ${s.m330}',
].join(' ');

/// The day of the shift overtime belongs to, with the shift of that day:
/// its name over its planned hours. A tap chooses another day.
class OvertimeShiftDateField extends StatelessWidget {
  const OvertimeShiftDateField({
    super.key,
    required this.date,
    required this.shift,
    required this.onTap,
  });

  final DateTime date;

  /// The shift of [date]; null while it is not known or the day has none.
  final ShiftType? shift;

  /// Null while the day cannot be changed.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shift = this.shift;
    final label = DateFormat(
      'EEEE, d MMMM',
      Localizations.localeOf(context).toLanguageTag(),
    ).format(date);
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 20,
                  color: colors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        s.overtimeShiftDate,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        label.isEmpty
                            ? label
                            : label[0].toUpperCase() + label.substring(1),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (shift != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        key: const ValueKey('overtime-shift-label'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        // The name over the planned time.
                        child: Text(
                          '${shift.name} ·\n${normalizeClockText(shift.startTime)}–${shift.plannedEndClock}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The overtime of one shift, named by the hours it was really worked: the
/// shift as a bar with the overtime before and after it, a start and an end
/// to choose - by the clock or with the quick amounts - and what they add up
/// to.
class OvertimeTimesEditor extends StatelessWidget {
  const OvertimeTimesEditor({
    super.key,
    required this.shift,
    required this.times,
    required this.onChanged,
    required this.totalLabel,
    required this.emptyHint,
    this.enabled = true,
  });

  final ShiftType shift;
  final OvertimeTimes times;
  final ValueChanged<OvertimeTimes> onChanged;

  /// What the total is: waiting for a decision, or being assigned.
  final String totalLabel;

  /// Shown in place of the total while no hour was named.
  final String emptyHint;
  final bool enabled;

  List<int> get _plannedStart =>
      shift.startTime.split(':').map(int.parse).toList();
  List<int> get _plannedEnd =>
      shift.plannedEndClock.split(':').map(int.parse).toList();

  /// The start is moved earlier, the end later.
  void _shiftBy({required bool before, required int hours}) {
    final planned = before ? _plannedStart : _plannedEnd;
    final time = hours == 0
        ? null
        : TimeOfDay(
            hour: (planned[0] + (before ? -hours : hours) + 24) % 24,
            minute: planned[1],
          );
    onChanged(before ? times.withStart(time) : times.withEnd(time));
  }

  Future<void> _pickTime(BuildContext context, {required bool before}) async {
    final planned = before ? _plannedStart : _plannedEnd;
    final time = await showTimePicker(
      context: context,
      initialTime:
          (before ? times.start : times.end) ??
          TimeOfDay(hour: planned[0], minute: planned[1]),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (!context.mounted || time == null) return;
    // Picking the planned time clears the field.
    final cleared = time.hour == planned[0] && time.minute == planned[1];
    final chosen = cleared ? null : time;
    onChanged(before ? times.withStart(chosen) : times.withEnd(chosen));
  }

  /// One side of the shift: the chosen time and the quick choices.
  Widget _side(BuildContext context, {required bool before}) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final time = before ? times.start : times.end;
    final worked = before ? times.before(shift) : times.after(shift);
    Widget quick(int hours) {
      final selected = hours == 0
          ? time == null
          : time != null && worked == hours * 60;
      // "None" is marked more quietly than a chosen amount.
      final fill = !selected
          ? colors.surface
          : hours == 0
          ? colors.surfaceContainerHighest
          : colors.primary;
      return Expanded(
        child: Material(
          key: hours == 0
              ? ValueKey(before ? 'overtime-before-none' : 'overtime-add-none')
              : ValueKey(
                  before ? 'overtime-before-$hours' : 'overtime-add-$hours',
                ),
          color: fill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: selected
                ? BorderSide.none
                : BorderSide(color: colors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled
                ? () => _shiftBy(before: before, hours: hours)
                : null,
            child: SizedBox(
              height: 44,
              child: Center(
                child: Text(
                  hours == 0
                      ? s.overtimeNone
                      : before
                      ? '−$hours ${s.overtimeHoursUnit}'
                      : s.overtimePlusHours(hours),
                  maxLines: 1,
                  softWrap: false,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: !selected
                        ? (hours == 0 ? colors.onSurfaceVariant : null)
                        : hours == 0
                        ? colors.onSurface
                        : colors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    (before ? s.overtimeBefore : s.overtimeAfter).toUpperCase(),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Material(
                      key: ValueKey(
                        before
                            ? 'overtime-actual-start'
                            : 'overtime-actual-end',
                      ),
                      color: time == null
                          ? colors.surface
                          : colors.primary.withValues(alpha: .12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: time == null
                              ? colors.outlineVariant
                              : colors.primary,
                          width: time == null ? 1 : 2,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: enabled
                            ? () => _pickTime(context, before: before)
                            : null,
                        child: SizedBox(
                          height: 44,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 16,
                                  color: time == null
                                      ? colors.onSurfaceVariant
                                      : colors.primary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    time == null
                                        ? s.overtimePickTime
                                        : overtimeClock(time),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: time == null
                                        ? theme.textTheme.bodyMedium?.copyWith(
                                            fontWeight: FontWeight.w500,
                                            color: colors.onSurfaceVariant,
                                          )
                                        : theme.textTheme.titleMedium?.copyWith(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final hours in [0, 1, 2, 4]) ...[
                  if (hours > 0) const SizedBox(width: 6),
                  quick(hours),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The shift as a bar, with the overtime before and after it.
  Widget _bar(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const overtime = Color(0xFFC98A2B);
    final before = times.before(shift);
    final after = times.after(shift);
    final edge = theme.textTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w600,
      color: theme.brightness == Brightness.dark
          ? const Color(0xFFF0D9A8)
          : const Color(0xFF7A5210),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          key: const ValueKey('overtime-bar'),
          borderRadius: BorderRadius.circular(7),
          child: SizedBox(
            height: 14,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (before > 0)
                  Expanded(
                    flex: before,
                    child: const ColoredBox(color: overtime),
                  ),
                Expanded(
                  flex: shift.durationMinutes < 1 ? 1 : shift.durationMinutes,
                  child: ColoredBox(color: colors.primary),
                ),
                if (after > 0)
                  Expanded(
                    flex: after,
                    child: const ColoredBox(color: overtime),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            if (before > 0) Text(overtimeClock(times.start!), style: edge),
            Expanded(
              child: Text(
                s.overtimeBarShift(
                  normalizeClockText(shift.startTime),
                  shift.plannedEndClock,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            if (after > 0) Text(overtimeClock(times.end!), style: edge),
          ],
        ),
      ],
    );
  }

  /// What the named hours add up to, or what to do while none are named.
  Widget _total(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final minutes = times.minutes(shift);
    if (minutes == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: colors.outline),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Text(
            emptyHint,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 13,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    if (!times.isValidFor(shift)) {
      return Text(
        s.overtimeInvalidTime,
        key: const ValueKey('overtime-request-total'),
        style: theme.textTheme.bodyMedium?.copyWith(color: colors.error),
      );
    }
    final before = times.before(shift);
    final after = times.after(shift);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    totalLabel.toUpperCase(),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      letterSpacing: .5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (before > 0)
                        s.overtimeBreakdownBefore(
                          overtimeDurationLabel(s, before),
                        ),
                      if (after > 0)
                        s.overtimeBreakdownAfter(
                          overtimeDurationLabel(s, after),
                        ),
                    ].join(' + '),
                    key: const ValueKey('overtime-request-breakdown'),
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              overtimeDurationLabel(s, minutes),
              key: const ValueKey('overtime-request-total'),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      _bar(context),
      const SizedBox(height: 14),
      _side(context, before: true),
      const SizedBox(height: 14),
      _side(context, before: false),
      const SizedBox(height: 14),
      _total(context),
    ],
  );
}
