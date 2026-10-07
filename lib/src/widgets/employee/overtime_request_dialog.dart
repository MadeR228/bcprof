import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../app_dialog.dart';
import '../app_date_picker.dart';

Future<void> showOvertimeRequestDialog(
  BuildContext context,
  AppController controller,
) async {
  final sent = await showDialog<bool>(
    context: context,
    builder: (_) => _OvertimeRequestDialog(controller: controller),
  );
  if (context.mounted && sent == true) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(S.of(context).overtimeRequestSent)));
  }
}

class _OvertimeRequestDialog extends StatefulWidget {
  const _OvertimeRequestDialog({required this.controller});
  final AppController controller;
  @override
  State<_OvertimeRequestDialog> createState() => _OvertimeRequestDialogState();
}

class _OvertimeRequestDialogState extends State<_OvertimeRequestDialog> {
  /// How far ahead a shift can be chosen; the same as for an extra shift.
  static const _daysAhead = 90;

  DateTime _date = DateUtils.dateOnly(DateTime.now());
  ShiftType? _shift;
  TimeOfDay? _actualStart;
  TimeOfDay? _actualEnd;
  String _note = '';
  String? _error;
  bool _loading = true;
  bool _saving = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _loadShift();
  }

  Future<void> _loadShift() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _shift = null;
      _actualStart = null;
      _actualEnd = null;
      _error = null;
    });
    try {
      final schedule = await widget.controller.repository.getShiftSchedule(
        widget.controller.token!,
        from: _date,
        days: 1,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _shift = schedule.items.firstOrNull?.baseShift;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _error = S.of(context).overtimeScheduleFailed;
      });
    }
  }

  List<int> get _plannedStart =>
      _shift!.startTime.split(':').map(int.parse).toList();
  List<int> get _plannedEnd =>
      _shift!.plannedEndClock.split(':').map(int.parse).toList();

  /// Minutes worked before the planned start.
  int get _before {
    final start = _actualStart;
    if (_shift == null || start == null) return 0;
    final planned = _plannedStart;
    return (planned[0] * 60 +
            planned[1] -
            start.hour * 60 -
            start.minute +
            1440) %
        1440;
  }

  /// Minutes worked after the planned end.
  int get _after {
    final end = _actualEnd;
    if (_shift == null || end == null) return 0;
    final planned = _plannedEnd;
    return (end.hour * 60 + end.minute - planned[0] * 60 - planned[1] + 1440) %
        1440;
  }

  int? get _minutes =>
      _shift == null || (_actualStart == null && _actualEnd == null)
      ? null
      : _before + _after;

  Future<void> _submit() async {
    if (_saving ||
        _shift == null ||
        _minutes == null ||
        _minutes! < 1 ||
        _minutes! > 720) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    String clock(TimeOfDay time) =>
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    final actualEnd =
        _actualEnd ??
        TimeOfDay(
          hour: int.parse(_shift!.plannedEndClock.substring(0, 2)),
          minute: int.parse(_shift!.plannedEndClock.substring(3, 5)),
        );
    final success = await widget.controller.requestOvertime(
      workDate: dateOnly(_date),
      actualStartTime: _actualStart == null ? null : clock(_actualStart!),
      actualEndTime: clock(actualEnd),
      requestNote: _note,
    );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? S.of(context).requestReviewFailed;
      });
    }
  }

  String _clock(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  /// "3 ч", "45 мин" or "2 ч 30 мин".
  String _duration(S s, int minutes) => [
    if (minutes >= 60) '${minutes ~/ 60} ${s.overtimeHoursUnit}',
    if (minutes % 60 > 0 || minutes == 0) '${minutes % 60} ${s.m330}',
  ].join(' ');

  /// The start is moved earlier, the end later.
  void _shiftBy({required bool before, required int hours}) {
    final planned = before ? _plannedStart : _plannedEnd;
    final time = hours == 0
        ? null
        : TimeOfDay(
            hour: (planned[0] + (before ? -hours : hours) + 24) % 24,
            minute: planned[1],
          );
    setState(() => before ? _actualStart = time : _actualEnd = time);
  }

  Future<void> _pickTime({required bool before}) async {
    final planned = before ? _plannedStart : _plannedEnd;
    final time = await showTimePicker(
      context: context,
      initialTime:
          (before ? _actualStart : _actualEnd) ??
          TimeOfDay(hour: planned[0], minute: planned[1]),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (!mounted || time == null) return;
    // Picking the planned time clears the field.
    final cleared = time.hour == planned[0] && time.minute == planned[1];
    setState(
      () => before
          ? _actualStart = cleared ? null : time
          : _actualEnd = cleared ? null : time,
    );
  }

  /// One side of the shift: the chosen time and the quick choices.
  Widget _side(BuildContext context, {required bool before}) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final time = before ? _actualStart : _actualEnd;
    final worked = before ? _before : _after;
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
            onTap: _saving
                ? null
                : () => _shiftBy(before: before, hours: hours),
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
                        onTap: _saving ? null : () => _pickTime(before: before),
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
                                        : _clock(time),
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
    final shift = _shift!;
    final before = _before;
    final after = _after;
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
            if (before > 0) Text(_clock(_actualStart!), style: edge),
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
            if (after > 0) Text(_clock(_actualEnd!), style: edge),
          ],
        ),
      ],
    );
  }

  String _dateLabel(BuildContext context) {
    final label = DateFormat(
      'EEEE, d MMMM',
      Localizations.localeOf(context).toLanguageTag(),
    ).format(_date);
    return label.isEmpty ? label : label[0].toUpperCase() + label.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final minutes = _minutes;
    final valid = minutes != null && minutes > 0 && minutes <= 720;
    final shift = _shift;
    return PopScope(
      canPop: !_saving,
      child: AppDialog(
        icon: Icons.more_time_rounded,
        key: const ValueKey('overtime-request-dialog'),
        scrollable: true,
        title: Text(s.requestOvertime),
        content: SizedBox(
          width: 440,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 4),
              Material(
                key: const ValueKey('overtime-request-date'),
                color: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _saving
                      ? null
                      : () async {
                          // A shift still to come can be asked for as
                          // well as one that is over.
                          final today = DateUtils.dateOnly(DateTime.now());
                          final date = await showAppDatePicker(
                            context: context,
                            initialDate: _date,
                            firstDate: DateTime(2000),
                            lastDate: today.add(
                              const Duration(days: _daysAhead),
                            ),
                          );
                          if (!mounted || date == null) return;
                          _date = date;
                          await _loadShift();
                        },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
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
                                  _dateLabel(context),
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
                                    color: colors.primary.withValues(
                                      alpha: .12,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  // The name over the planned time.
                                  child: Text(
                                    '${shift.name} ·\n${normalizeClockText(shift.startTime)}–${shift.plannedEndClock}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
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
              ),
              const SizedBox(height: 14),
              if (_loading)
                const LinearProgressIndicator()
              else if (shift == null)
                Text(_error ?? s.overtimeNoShift)
              else ...[
                _bar(context),
                const SizedBox(height: 14),
                _side(context, before: true),
                const SizedBox(height: 14),
                _side(context, before: false),
                const SizedBox(height: 14),
                if (minutes == null)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: colors.outline),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Text(
                        s.overtimeEmptyHint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else if (!valid)
                  Text(
                    s.overtimeInvalidTime,
                    key: const ValueKey('overtime-request-total'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.error,
                    ),
                  )
                else
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.overtimeTotalLabel.toUpperCase(),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: .5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    if (_before > 0)
                                      s.overtimeBreakdownBefore(
                                        _duration(s, _before),
                                      ),
                                    if (_after > 0)
                                      s.overtimeBreakdownAfter(
                                        _duration(s, _after),
                                      ),
                                  ].join(' + '),
                                  key: const ValueKey(
                                    'overtime-request-breakdown',
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _duration(s, minutes),
                            key: const ValueKey('overtime-request-total'),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const ValueKey('overtime-request-note'),
                  enabled: !_saving,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 1000,
                  onChanged: (value) => _note = value,
                  decoration: InputDecoration(
                    labelText: s.requestOptionalComment,
                    alignLabelWithHint: true,
                  ),
                ),
              ],
              if (_error != null && shift != null)
                Text(_error!, style: TextStyle(color: colors.error)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const ValueKey('overtime-request-submit'),
            onPressed: _saving || _loading || !valid ? null : _submit,
            child: Text(s.requestSend),
          ),
        ],
      ),
    );
  }
}
