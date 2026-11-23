import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_controller.dart';
import '../localization/app_localizations.dart';
import '../models/models.dart';
import '../widgets/employee/schedule_export_button.dart';
import '../widgets/payment_timing.dart';
import '../widgets/theme/surface_theme.dart';

/// History is page-local so changing months never changes the home schedule.
class ShiftHistoryPage extends StatefulWidget {
  const ShiftHistoryPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<ShiftHistoryPage> createState() => _ShiftHistoryPageState();
}

class _ShiftHistoryPageState extends State<ShiftHistoryPage> {
  late final String? _userId;
  late final String? _token;
  ShiftSchedule? _homeSchedule;
  ShiftSchedule? _schedule;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _firstMonth = DateTime(1900);
  bool _loading = true;
  bool _shiftsOnly = false;
  bool _closing = false;
  String? _error;
  int _generation = 0;
  Timer? _refreshTimer;

  bool get _sameSession =>
      mounted &&
      widget.controller.sameSession(
        token: _token,
        userId: _userId,
        kind: AccountKind.worker,
      );

  DateTime get _currentMonth =>
      DateTime(DateTime.now().year, DateTime.now().month);

  DateTime get _lastMonth =>
      DateTime(DateTime.now().year, DateTime.now().month + 1);

  @override
  void initState() {
    super.initState();
    _userId = widget.controller.currentUser?.id;
    _token = widget.controller.token;
    _homeSchedule = widget.controller.shiftSchedule;
    widget.controller.addListener(_controllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _controllerChanged() {
    if (!_sameSession) {
      if (_closing) return;
      _closing = true;
      _generation++;
      _refreshTimer?.cancel();
      if (mounted) setState(() => _schedule = null);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      });
      return;
    }
    final latest = widget.controller.shiftSchedule;
    if (identical(latest, _homeSchedule)) return;
    _homeSchedule = latest;
    _refreshTimer?.cancel();
    _refreshTimer = Timer(const Duration(milliseconds: 250), _load);
  }

  @override
  void dispose() {
    _generation++;
    _refreshTimer?.cancel();
    widget.controller.removeListener(_controllerChanged);
    super.dispose();
  }

  Future<void> _load() async {
    if (!_sameSession) return;
    final generation = ++_generation;
    final month = _month;
    bool valid() => _sameSession && generation == _generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final schedule = await widget.controller.repository.getShiftSchedule(
        _token!,
        from: month,
        days: DateTime(month.year, month.month + 1, 0).day,
      );
      if (!valid()) return;
      if (schedule.userId != _userId) throw StateError('Unexpected schedule');
      final startedOn = DateTime.tryParse(schedule.historyStartedOn ?? '');
      var firstMonth = startedOn == null
          ? DateTime(1900)
          : DateTime(startedOn.year, startedOn.month);
      if (firstMonth.isAfter(_lastMonth)) firstMonth = _lastMonth;
      if (month.isBefore(firstMonth)) {
        setState(() => _firstMonth = firstMonth);
        await _selectMonth(firstMonth);
        return;
      }
      setState(() {
        _schedule = schedule;
        // Never limit history to the current job's employment date.
        _firstMonth = firstMonth;
      });
    } on RepositoryException catch (error) {
      if (valid()) setState(() => _error = error.message);
    } catch (_) {
      if (valid()) {
        setState(() => _error = S.of(context).scheduleHistoryLoadFailed);
      }
    } finally {
      if (valid()) setState(() => _loading = false);
    }
  }

  Future<void> _selectMonth(DateTime month) async {
    if (!_sameSession ||
        month.isBefore(_firstMonth) ||
        month.isAfter(_lastMonth)) {
      return;
    }
    _refreshTimer?.cancel();
    setState(() {
      _month = DateTime(month.year, month.month);
      _schedule = null;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!_sameSession) return const SizedBox.shrink();
    final s = S.of(context);
    final days = _schedule?.items ?? const <ShiftScheduleDay>[];
    final visibleDays = days
        .where(
          (day) =>
              !_shiftsOnly ||
              day.baseShift != null ||
              day.approvedExtras.isNotEmpty ||
              day.isNoShow,
        )
        .toList();
    final shifts = days.fold<int>(
      0,
      (sum, day) =>
          sum + (day.baseShift == null ? 0 : 1) + day.approvedExtras.length,
    );
    // A lunch added to a day is not paid.
    final paidMinutes = days.fold<int>(
      0,
      (sum, day) =>
          sum +
          ((day.baseShift?.paidDurationMinutes ?? 0) +
                  day.approvedExtras.fold<int>(
                    0,
                    (total, extra) => total + extra.paidDurationMinutes,
                  ) -
                  day.extraBreakMinutes)
              .clamp(0, 1 << 20),
    );
    final overtime = days.fold<int>(0, (sum, day) => sum + day.overtimeMinutes);
    // The part of it moved to the salary of a later month.
    final overtimeDeferred = days.fold<int>(
      0,
      (sum, day) => sum + day.overtimeDeferredMinutes,
    );
    return Theme(
      data: compactSurfaceTheme(Theme.of(context)),
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.scheduleHistory, style: TextStyle(fontSize: 18)),
          actions: [
            ScheduleExportButton(
              controller: widget.controller,
              initialMonth: _month,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: s.m224,
                          onPressed: !_month.isAfter(_firstMonth)
                              ? null
                              : () => _selectMonth(
                                  DateTime(_month.year, _month.month - 1),
                                ),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const ValueKey('shift-history-month'),
                            icon: const Icon(Icons.calendar_month_outlined),
                            label: Text(
                              MaterialLocalizations.of(
                                context,
                              ).formatMonthYear(_month),
                              textAlign: TextAlign.center,
                            ),
                            onPressed: () async {
                              final month = await showPaymentMonthPicker(
                                context,
                                initialMonth: _month,
                                firstMonth: _firstMonth,
                                lastMonth: _lastMonth,
                                title: s.scheduleHistoryMonth,
                              );
                              if (month != null && _sameSession) {
                                await _selectMonth(month);
                              }
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: s.m225,
                          onPressed: !_month.isBefore(_lastMonth)
                              ? null
                              : () => _selectMonth(
                                  DateTime(_month.year, _month.month + 1),
                                ),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_loading) const LinearProgressIndicator(),
                    if (_error != null)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.error_outline),
                          title: Text(_error!),
                          trailing: IconButton(
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).refreshIndicatorSemanticLabel,
                            onPressed: _load,
                            icon: const Icon(Icons.refresh),
                          ),
                        ),
                      ),
                    if (_schedule != null && _error == null) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (_month.isAfter(_currentMonth))
                            Chip(label: Text(s.scheduleHistoryPlanned)),
                          Text(
                            s.payrollHistoryShifts(
                              shifts,
                              formatWorkedMinutes(paidMinutes),
                            ),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          FilterChip(
                            label: Text(s.scheduleHistoryOnlyShifts),
                            selected: _shiftsOnly,
                            onSelected: (value) =>
                                setState(() => _shiftsOnly = value),
                          ),
                        ],
                      ),
                      if (overtime > 0)
                        Text(overtimeLineOf(overtime, overtimeDeferred)),
                      const SizedBox(height: 12),
                      if (visibleDays.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            s.scheduleHistoryEmpty,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      for (final day in visibleDays)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _ScheduleDayCard(
                            day: day,
                            historyStartedOn: _schedule!.historyStartedOn,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScheduleDayCard extends StatelessWidget {
  const _ScheduleDayCard({required this.day, this.historyStartedOn});

  final ShiftScheduleDay day;
  final String? historyStartedOn;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final date = DateTime.parse(day.date);
    final today = day.date == dateOnly(DateTime.now());
    final shift = day.baseShift;
    final hasWork = shift != null || day.approvedExtras.isNotEmpty;
    final color = day.isNoShow
        ? colors.error
        : hasWork
        ? colors.primary
        : colors.onSurfaceVariant;
    final status = switch (day.absenceReason) {
      'no_show' => s.noShow,
      'vacation' => s.rotationVacation,
      'sick_leave' => s.sickLeave,
      'dismissal' => s.rotationDismissal,
      _ =>
        historyStartedOn != null && day.date.compareTo(historyStartedOn!) < 0
            ? s.scheduleBeforeEmployment
            : day.commonDayOff != null
            ? s.commonDayOffLine(
                day.commonDayOff!.name,
                day.commonDayOff!.isPaid
                    ? s.commonDayOffPaid
                    : s.commonDayOffUnpaid,
              )
            : s.m276,
    };
    return Card(
      shape: today
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: colors.primary),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Text(
                    '${date.day}',
                    style: text.titleLarge?.copyWith(color: color),
                  ),
                  Text(
                    DateFormat.E(
                      Localizations.localeOf(context).languageCode,
                    ).format(date),
                    style: text.labelSmall?.copyWith(color: color),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    MaterialLocalizations.of(context).formatFullDate(date),
                    style: text.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (!hasWork)
                    Text(
                      status,
                      style: text.titleSmall?.copyWith(color: color),
                    ),
                  if (shift != null) ...[
                    Text(shift.name, style: text.titleSmall),
                    Text(
                      day.scheduleLabel ?? shift.scheduleLabel,
                      style: text.titleMedium?.copyWith(color: colors.primary),
                    ),
                    if ((day.workplaceName ?? shift.workplaceName)
                        case final workplace?)
                      Text(workplace, style: text.bodySmall),
                    // The lunch added to the day counts with the shift's
                    // own, and the overtime of the day is paid time too.
                    Text(
                      day.lunchLine,
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (day.overtimeMinutes > 0)
                    Text(
                      day.overtimeLine,
                      style: text.bodySmall?.copyWith(color: colors.primary),
                    ),
                  for (final extra in day.approvedExtras) ...[
                    if (shift != null || extra != day.approvedExtras.first)
                      const SizedBox(height: 10),
                    Text(
                      s.scheduleHistoryExtra(extra.shiftTypeName),
                      style: text.titleSmall,
                    ),
                    if (extra.scheduleLabel case final times?)
                      Text(times, style: text.titleMedium),
                    if (extra.workplaceName case final workplace?)
                      Text(workplace, style: text.bodySmall),
                    if (extra.durationMinutes != null)
                      Text(
                        // On a day off the extra shift is the shift of the
                        // day: the added lunch and the overtime are its own.
                        shift == null &&
                                extra == day.approvedExtras.first &&
                                extra.startTime != null
                            ? day.lunchLine
                            : s.m508(
                                extra.breakMinutes,
                                formatWorkedMinutes(extra.paidDurationMinutes),
                              ),
                        style: text.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
