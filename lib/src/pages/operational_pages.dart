import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../localization/app_localizations.dart';
import '../localization/driver_location_sharing.dart';
import '../models/models.dart';
import '../models/transport_models.dart';
import '../widgets/app_dialog.dart';
import '../widgets/driver/driver_shift_trips.dart';
import '../widgets/driver/driver_tracking.dart';
import '../widgets/employee/employee_mobile.dart';
import '../widgets/employee/schedule_export_button.dart';
import '../widgets/page_widgets.dart';
import '../widgets/payment_timing.dart';
import 'payroll_history_page.dart';
import 'shift_history_page.dart';

class WorkerHomePage extends StatelessWidget {
  const WorkerHomePage({
    super.key,
    required this.user,
    required this.controller,
    required this.onRequests,
    this.mobileHeaderAction,
  });

  final AppUser user;
  final AppController controller;
  final VoidCallback onRequests;
  final Widget? mobileHeaderAction;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final schedule = controller.shiftSchedule;
    final activeDay = _activeShiftDay(schedule, now);
    final today = schedule?.on(now);
    final displayedDay = activeDay ?? today;
    final nextDay = _nextShiftDay(schedule, now, excluding: displayedDay);
    final approvedExtras =
        schedule?.items
            .expand((day) => day.approvedExtras)
            .toList(growable: false) ??
        const <ShiftRequest>[];
    final monthDays =
        schedule?.items
            .where((day) {
              final date = DateTime.tryParse(day.date);
              return date != null &&
                  date.year == now.year &&
                  date.month == now.month;
            })
            .toList(growable: false) ??
        const <ShiftScheduleDay>[];
    final accruedMinutes = monthDays.fold<int>(0, (total, day) {
      final baseMinutes = day.baseShift?.paidDurationMinutes ?? 0;
      final extraMinutes = day.approvedExtras.fold<int>(0, (sum, request) {
        final type = controller.shiftTypes
            .where((item) => item.name == request.shiftTypeName)
            .firstOrNull;
        return sum +
            (type != null && _shiftHasEnded(day.date, type, now)
                ? type.paidDurationMinutes
                : 0);
      });
      final completedBase =
          day.baseShift != null && _shiftHasEnded(day.date, day.baseShift!, now)
          ? baseMinutes
          : 0;
      return total + completedBase + extraMinutes;
    });
    final accruedShifts = monthDays.fold<int>(0, (total, day) {
      final base = day.baseShift;
      final completedBase = base != null && _shiftHasEnded(day.date, base, now)
          ? 1
          : 0;
      final completedExtras = day.approvedExtras.where((request) {
        final type = controller.shiftTypes
            .where((item) => item.name == request.shiftTypeName)
            .firstOrNull;
        return type != null && _shiftHasEnded(day.date, type, now);
      }).length;
      return total + completedBase + completedExtras;
    });
    final accruedGrossIncomeMinor = accruedMinutes * user.hourlyRateMinor ~/ 60;
    final fallbackAdvanceDeduction = _approvedAdvancesForMonth(
      controller.advanceRequests,
      now,
    );
    final fallbackPayableIncome =
        accruedGrossIncomeMinor -
        (user.isHome ? user.homeMonthlyFeeMinor : 0) -
        fallbackAdvanceDeduction;
    final personalPayroll = controller.myPayrollReport?.items
        .where((row) => row.userId == user.id)
        .firstOrNull;
    final hasPayroll = personalPayroll != null;
    final displayedGrossIncome = hasPayroll
        ? personalPayroll.workerGrossBeforeHousingMinor
        : accruedGrossIncomeMinor;
    final displayedHousingDeduction = hasPayroll
        ? personalPayroll.housingDeductionMinor
        : user.isHome
        ? user.homeMonthlyFeeMinor
        : 0;
    final displayedAdvanceDeduction = hasPayroll
        ? personalPayroll.advanceDeductionMinor
        : fallbackAdvanceDeduction;
    final displayedPayableIncome = hasPayroll
        ? personalPayroll.workerTotalIncomeMinor
        : fallbackPayableIncome;
    final displayedAccruedShifts = hasPayroll
        ? personalPayroll.accrued.totalShiftCount
        : accruedShifts;
    final displayedAccruedMinutes = hasPayroll
        ? personalPayroll.accrued.totalMinutes
        : accruedMinutes;
    final boardingAssignment = controller.myRouteStopAssignment;
    var transportRoute = controller.routes
        .where((route) => route.id == boardingAssignment?.routeId)
        .firstOrNull;
    var boardingStop = transportRoute?.allStops
        .where((stop) => stop.id == boardingAssignment?.routeStopId)
        .firstOrNull;
    final teamCount =
        controller.directoryFeed?.items
            .where((person) => !person.isSelf && person.sameShift)
            .length ??
        0;
    final todayTransport = _preferredBoardingTrip(
      _workerTrips(
        controller,
        transportRoute?.id,
        controller.driverAssignments,
        now,
      ).where((trip) {
        final arrival =
            boardingStop == null ||
                boardingStop.direction != trip.transportDirection
            ? trip.departureDateTime
            : trip.arrivalForStop(
                boardingStop.id,
                boardingStop.plannedOffsetMinutes,
              );
        return arrival != null && dateOnly(arrival) == dateOnly(now);
      }).toList(),
      boardingStop,
    );

    transportRoute = transportRoute?.forDirection(
      todayTransport?.transportDirection,
    );
    boardingStop = transportRoute?.stops
        .where((stop) => stop.id == boardingAssignment?.routeStopId)
        .firstOrNull;
    final mobile = EmployeeMobileScope.maybeOf(context);
    final incomeCard = MetricCard(
      icon: Icons.payments_outlined,
      value: user.employmentStartedOn == null
          ? '—'
          : '${formatKc(displayedGrossIncome)} Kč',
      deduction:
          user.employmentStartedOn != null && displayedHousingDeduction > 0
          ? S.of(context).m201(formatKc(displayedHousingDeduction))
          : null,
      deductions: [
        if (user.employmentStartedOn != null && displayedAdvanceDeduction > 0)
          '${formatKc(displayedAdvanceDeduction)} Kč · ${S.of(context).advance}',
      ],
      label: user.employmentStartedOn == null
          ? S.of(context).m486
          : S.of(context).m202(formatKc(displayedPayableIncome)),
      note: user.employmentStartedOn == null
          ? S.of(context).m487
          : S
                .of(context)
                .m488(
                  user.hourlyRateLabel,
                  displayedAccruedShifts,
                  formatWorkedMinutes(displayedAccruedMinutes),
                ),
      iconColor: const Color(0xFF0F766E),
    );
    final lastNoShow = controller.shiftSchedule?.items
        .where((d) => d.isNoShow)
        .lastOrNull;
    final absenceBanner = lastNoShow == null
        ? null
        : Card(
            child: ListTile(
              leading: Icon(
                Icons.person_off_outlined,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(S.of(context).noShow),
              subtitle: Text(lastNoShow.date),
            ),
          );
    final requestsButton = FilledButton.tonalIcon(
      key: const ValueKey('worker-requests'),
      onPressed: onRequests,
      icon: const Icon(Icons.inbox_outlined, size: 20),
      label: Text(S.of(context).requestsNav),
    );
    final historyButton = TextButton.icon(
      key: const ValueKey('worker-payroll-history'),
      onPressed: () => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => PayrollHistoryPage(controller: controller),
        ),
      ),
      icon: const Icon(Icons.history_rounded, size: 20),
      label: Text(S.of(context).payrollHistory),
    );
    final scheduleButton = OutlinedButton.icon(
      key: const ValueKey('worker-shift-history'),
      onPressed: () => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => ShiftHistoryPage(controller: controller),
        ),
      ),
      icon: const Icon(Icons.calendar_month_outlined, size: 20),
      label: Text(S.of(context).scheduleHistory),
    );
    if (mobile != null) {
      return PageLayout(
        title: S.of(context).mobileGreeting(user.firstName),
        titleTrailing: mobileHeaderAction,
        subtitle: _todayLabel(),
        children: [
          ?absenceBanner,
          _ShiftHero(day: displayedDay, nextDay: nextDay, user: user),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: scheduleButton),
          const SizedBox(height: 16),
          _MobileBoardingCard(
            route: transportRoute,
            stop: boardingStop,
            boardingAssignment: boardingAssignment,
            trip: todayTransport,
            onTap: () => mobile.navigate(1),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: requestsButton),
              const SizedBox(width: 8),
              ScheduleExportButton(controller: controller),
              const SizedBox(width: 8),
              IconButton(
                key: const ValueKey('worker-team-shortcut'),
                tooltip: S.of(context).team,
                onPressed: () => mobile.navigate(2),
                icon: const Icon(Icons.groups_2_outlined),
              ),
            ],
          ),
          const SizedBox(height: 24),
          incomeCard,
          const SizedBox(height: 8),
          SalaryPaymentDatesCard(
            dates: controller.myPayrollReport?.paymentDates ?? const [],
            currentWorkplaceId: user.workplaceId,
          ),
          const SizedBox(height: 8),
          DeferredOvertimeCard(
            items: personalPayroll?.deferredOvertime ?? const [],
          ),
          if (displayedAdvanceDeduction > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: MobileDetailRow(
                icon: Icons.account_balance_wallet_outlined,
                label: S.of(context).advanceTaken,
                value: '${formatKc(displayedAdvanceDeduction)} Kč',
              ),
            ),
          const SizedBox(height: 8),
          Card(
            child: ExpansionTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text(S.of(context).mobileIncomeDetails),
              children: [
                MobileDetailRow(
                  icon: Icons.more_time_rounded,
                  label: S.of(context).m489,
                  value:
                      '${formatKc(personalPayroll?.overtime.workerGrossIncomeMinor ?? 0)} Kč · ${formatWorkedMinutes(personalPayroll?.overtime.minutes ?? 0)}',
                ),
                if (user.isHome)
                  MobileDetailRow(
                    icon: Icons.home_work_outlined,
                    label: S.of(context).m490,
                    value:
                        '${formatKc(user.homeMonthlyFeeMinor)} Kč · ${S.of(context).m491}',
                  ),
              ],
            ),
          ),
          SectionHeader(trailing: historyButton),
          if (controller.pendingShiftRequests.isNotEmpty) ...[
            const SizedBox(height: 16),
            _PendingShiftRequestCard(
              request: controller.pendingShiftRequests.first,
            ),
          ],
          if (approvedExtras.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  for (final request in approvedExtras)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 4,
                      ),
                      leading: const CircleAvatar(
                        child: Icon(Icons.add_task_rounded),
                      ),
                      title: Text(S.of(context).m484(request.shiftTypeName)),
                      subtitle: Text(S.of(context).m235(request.workDate)),
                      trailing: StatusPill(
                        label: S.of(context).m485,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      );
    }
    return PageLayout(
      title: S.of(context).m481(user.firstName),
      subtitle: _todayLabel(),
      actions: [
        scheduleButton,
        ScheduleExportButton(controller: controller),
        requestsButton,
      ],
      children: [
        ?absenceBanner,
        _ShiftHero(day: displayedDay, nextDay: nextDay, user: user),
        if (controller.pendingShiftRequests.isNotEmpty) ...[
          const SizedBox(height: 16),
          _PendingShiftRequestCard(
            request: controller.pendingShiftRequests.first,
          ),
        ],
        if (approvedExtras.isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                for (final request in approvedExtras)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 4,
                    ),
                    leading: const CircleAvatar(
                      child: Icon(Icons.add_task_rounded),
                    ),
                    title: Text(S.of(context).m484(request.shiftTypeName)),
                    subtitle: Text(S.of(context).m235(request.workDate)),
                    trailing: StatusPill(
                      label: S.of(context).m485,
                      color: Color(0xFF0F766E),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        Align(alignment: Alignment.centerRight, child: historyButton),
        DeferredOvertimeCard(
          items: personalPayroll?.deferredOvertime ?? const [],
        ),
        const SizedBox(height: 20),
        ResponsiveGrid(
          children: [
            incomeCard,
            MetricCard(
              icon: Icons.more_time_rounded,
              value:
                  '${formatKc(personalPayroll?.overtime.workerGrossIncomeMinor ?? 0)} Kč',
              label: S.of(context).m489,
              note: S
                  .of(context)
                  .m205(
                    personalPayroll?.overtime.assignmentCount ?? 0,
                    formatWorkedMinutes(personalPayroll?.overtime.minutes ?? 0),
                  ),
              iconColor: const Color(0xFF7C3AED),
            ),
            if (user.isHome)
              MetricCard(
                icon: Icons.home_work_outlined,
                value: '${formatKc(user.homeMonthlyFeeMinor)} Kč',
                label: S.of(context).m490,
                note: S.of(context).m491,
                iconColor: const Color(0xFF6D28D9),
              ),
            MetricCard(
              icon: Icons.directions_bus_rounded,
              value: _boardingArrivalTime(
                route: transportRoute,
                stop: boardingStop,
                assignment: boardingAssignment,
                trip: todayTransport,
              ),
              label: S.of(context).m492,
              note:
                  boardingStop?.placeLabel ??
                  boardingAssignment?.stopLabel ??
                  S.of(context).m493,
            ),
            MetricCard(
              icon: Icons.groups_2_outlined,
              value: teamCount == 0 ? '—' : '$teamCount',
              label: S.of(context).m494,
              note: teamCount == 0 ? S.of(context).m495 : S.of(context).m496,
              iconColor: Color(0xFF2563EB),
            ),
          ],
        ),
        const SizedBox(height: 24),
        SalaryPaymentDatesCard(
          dates: controller.myPayrollReport?.paymentDates ?? const [],
          currentWorkplaceId: user.workplaceId,
        ),
      ],
    );
  }
}

class _PendingShiftRequestCard extends StatelessWidget {
  const _PendingShiftRequestCard({required this.request});

  final ShiftRequest request;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.all(18),
      leading: const CircleAvatar(child: Icon(Icons.pending_actions_outlined)),
      title: Text(S.of(context).m498(request.shiftTypeName)),
      subtitle: Text(S.of(context).m235(request.workDate)),
      trailing: StatusPill(label: S.of(context).m499, color: Color(0xFFD97706)),
    ),
  );
}

class _ShiftHero extends StatelessWidget {
  const _ShiftHero({
    required this.day,
    required this.nextDay,
    required this.user,
  });

  final ShiftScheduleDay? day;
  final ShiftScheduleDay? nextDay;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final shift = day?.baseShift;
    final absence = day?.isNoShow == true
        ? S.of(context).noShow
        : day?.absenceReason == 'sick_leave'
        ? S.of(context).sickLeave
        : null;
    final start = day == null || shift == null
        ? null
        : _shiftStart(day!, shift);
    final end = start?.add(Duration(minutes: day!.displayedDurationMinutes));
    final progress = start == null || end == null
        ? 0.0
        : (now.difference(start).inMinutes / end.difference(start).inMinutes)
              .clamp(0.0, 1.0);
    final started = start != null && !now.isBefore(start);
    final finished = end != null && !now.isBefore(end);
    final status = shift == null
        ? absence ?? ''
        : finished
        ? S.of(context).m501
        : started
        ? S.of(context).m502
        : S.of(context).m503(start!.difference(now).inHours.clamp(0, 72));
    final nextLabel = nextDay?.baseShift == null
        ? S.of(context).m504
        : S.of(context).m505(nextDay!.date, nextDay!.baseShift!.name);

    if (EmployeeMobileScope.maybeOf(context) != null) {
      return Container(
        key: const ValueKey('mobile-shift-hero'),
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [Color(0xFF7433D9), Color(0xFF492099)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: StatusPill(
                    label: shift?.name ?? absence ?? S.of(context).m276,
                    color: Colors.white,
                    icon: shift == null
                        ? Icons.weekend_outlined
                        : Icons.schedule_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.calendar_month_outlined,
                  color: Color(0xFFCDB6F4),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              day?.scheduleLabel ?? absence ?? S.of(context).m506,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontSize: 32,
                letterSpacing: -.7,
              ),
            ),
            const SizedBox(height: 6),
            if ((day?.overtimeMinutes ?? 0) > 0)
              Text(
                S
                    .of(context)
                    .scheduleOvertime(
                      formatWorkedMinutes(day!.overtimeMinutes),
                    ),
                style: _whiteMuted(context),
              ),
            Text(
              shift?.workplaceName ?? user.workplaceName ?? S.of(context).m507,
              style: const TextStyle(color: Color(0xFFE6DBFA), fontSize: 14),
            ),
            Text(
              status,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (shift != null) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                borderRadius: BorderRadius.circular(8),
                backgroundColor: Colors.white.withValues(alpha: .18),
                color: const Color(0xFFE0CFFF),
                semanticsLabel: status,
              ),
              if (shift.breakMinutes > 0) ...[
                const SizedBox(height: 10),
                Text(
                  S
                      .of(context)
                      .m508(
                        shift.breakMinutes,
                        formatWorkedMinutes(shift.paidDurationMinutes),
                      ),
                  style: _whiteMuted(context),
                ),
              ],
            ],
            if (shift == null || finished) ...[
              const SizedBox(height: 10),
              Text(nextLabel, style: _whiteMuted(context)),
            ],
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6D28D9), Color(0xFF4F46E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6D28D9).withValues(alpha: .22),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatusPill(
                label: shift?.name ?? absence ?? S.of(context).m276,
                color: Colors.white,
                icon: shift == null
                    ? Icons.weekend_outlined
                    : Icons.schedule_outlined,
              ),
              const SizedBox(height: 18),
              Text(
                day?.scheduleLabel ?? absence ?? S.of(context).m506,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontSize: compact ? 28 : 34,
                ),
              ),
              const SizedBox(height: 8),
              if ((day?.overtimeMinutes ?? 0) > 0)
                Text(
                  S
                      .of(context)
                      .scheduleOvertime(
                        formatWorkedMinutes(day!.overtimeMinutes),
                      ),
                  style: _whiteMuted(context),
                ),
              Text(
                shift?.workplaceName ??
                    user.workplaceName ??
                    S.of(context).m507,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.white.withValues(alpha: .82),
                ),
              ),
              if (shift != null && shift.breakMinutes > 0) ...[
                const SizedBox(height: 8),
                Text(
                  S
                      .of(context)
                      .m508(
                        shift.breakMinutes,
                        formatWorkedMinutes(shift.paidDurationMinutes),
                      ),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: .82),
                  ),
                ),
              ],
            ],
          );
          final timeline = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    shift == null ? '—' : '${(progress * 100).round()}%',
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge?.copyWith(color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  minHeight: 8,
                  value: progress,
                  backgroundColor: Colors.white.withValues(alpha: .20),
                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(shift?.startTime ?? '—', style: _whiteMuted(context)),
                  Text(
                    day?.displayedEndClock ?? '—',
                    style: _whiteMuted(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(nextLabel, style: _whiteMuted(context)),
            ],
          );
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [details, const SizedBox(height: 28), timeline],
            );
          }
          return Row(
            children: [
              Expanded(child: details),
              const SizedBox(width: 40),
              Expanded(child: timeline),
            ],
          );
        },
      ),
    );
  }

  TextStyle? _whiteMuted(BuildContext context) => Theme.of(
    context,
  ).textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: .75));
}

ShiftScheduleDay? _activeShiftDay(ShiftSchedule? schedule, DateTime now) {
  if (schedule == null) return null;
  for (final day in schedule.items) {
    final shift = day.baseShift;
    if (shift == null) continue;
    final start = _shiftStart(day, shift);
    final end = start.add(Duration(minutes: day.displayedDurationMinutes));
    if (!now.isBefore(start) && now.isBefore(end)) return day;
  }
  return null;
}

ShiftScheduleDay? _nextShiftDay(
  ShiftSchedule? schedule,
  DateTime now, {
  ShiftScheduleDay? excluding,
}) {
  if (schedule == null) return null;
  for (final day in schedule.items) {
    final shift = day.baseShift;
    if (shift == null || identical(day, excluding)) continue;
    if (_shiftStart(day, shift).isAfter(now)) return day;
  }
  return null;
}

DateTime _shiftStart(ShiftScheduleDay day, ShiftType shift) {
  final date = DateTime.tryParse(day.date) ?? DateTime.now();
  final minutes = parseClockMinutes(shift.startTime) ?? 0;
  return DateTime(date.year, date.month, date.day, minutes ~/ 60, minutes % 60);
}

String _boardingArrivalTime({
  required TransportRoute? route,
  required RouteStop? stop,
  required UserRouteStopAssignment? assignment,
  DriverAssignment? trip,
}) {
  final stopId = stop?.id ?? assignment?.routeStopId;
  final tripOffset =
      stop?.plannedOffsetMinutes ?? assignment?.plannedOffsetMinutes;
  if (trip != null && stopId != null && tripOffset != null) {
    return trip.arrivalLabelForStop(stopId, tripOffset);
  }
  final publishedTime = stop?.arrivalTime ?? assignment?.arrivalTime;
  if (publishedTime?.trim().isNotEmpty == true) return publishedTime!;
  final offset = stop?.plannedOffsetMinutes ?? assignment?.plannedOffsetMinutes;
  if (route == null || offset == null) return '—';
  return arrivalTimeFromOffset(route.plannedDepartureTime, offset);
}

class _MobileBoardingCard extends StatelessWidget {
  const _MobileBoardingCard({
    super.key,
    this.route,
    this.stop,
    this.boardingAssignment,
    this.trip,
    this.onTap,
    this.date,
    this.onPreviousDate,
    this.onNextDate,
    this.onPickDate,
    this.tripNumber,
    this.tripCount,
    this.onPreviousTrip,
    this.onNextTrip,
  });

  final TransportRoute? route;
  final RouteStop? stop;
  final UserRouteStopAssignment? boardingAssignment;
  final DriverAssignment? trip;
  final VoidCallback? onTap;

  /// When set, a date switcher shares the line with the stop.
  final DateTime? date;
  final VoidCallback? onPreviousDate, onNextDate, onPickDate;
  final int? tripNumber, tripCount;

  /// Narrowest stop-name column accepted beside the date switcher.
  static const _minStopNameWidth = 96.0;
  final VoidCallback? onPreviousTrip, onNextTrip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = Text(
      S.of(context).m512,
      style: Theme.of(
        context,
      ).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
    );
    final stopName = Text(
      stop?.name ?? boardingAssignment?.stopName ?? S.of(context).m513,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleMedium,
    );
    final stopBlock = Row(
      children: [
        const MobileIconBadge(icon: Icons.directions_bus_rounded),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [label, const SizedBox(height: 3), stopName],
          ),
        ),
        if (onTap != null) const Icon(Icons.chevron_right_rounded),
      ],
    );
    final selectedDate = date;
    return Card(
      child: InkWell(
        key: const ValueKey('mobile-boarding-card'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (selectedDate == null)
                stopBlock
              else
                LayoutBuilder(
                  key: const ValueKey('mobile-boarding-header'),
                  builder: (context, constraints) {
                    final switcher = TripDateSwitcher(
                      date: selectedDate,
                      showIcon: false,
                      compact: true,
                      onPrevious: onPreviousDate ?? () {},
                      onNext: onNextDate ?? () {},
                      onPick: onPickDate ?? () {},
                    );
                    // Badge, stop and switcher share one line; only a screen
                    // too narrow for a readable stop name moves the switcher up.
                    final nameWidth =
                        constraints.maxWidth -
                        40 -
                        12 -
                        8 -
                        TripDateSwitcher.widthFor(
                          context,
                          selectedDate,
                          compact: true,
                        );
                    // The label must stay on one line beside the switcher.
                    final labelPainter = TextPainter(
                      text: TextSpan(text: label.data, style: label.style),
                      maxLines: 1,
                      textDirection: Directionality.of(context),
                      textScaler: MediaQuery.textScalerOf(context),
                    )..layout();
                    final labelWidth = labelPainter.width.ceilToDouble();
                    labelPainter.dispose();
                    final minName = math.max(
                      MediaQuery.textScalerOf(context).scale(_minStopNameWidth),
                      labelWidth,
                    );
                    if (nameWidth >= minName) {
                      return Row(
                        children: [
                          Expanded(child: stopBlock),
                          const SizedBox(width: 8),
                          switcher,
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: switcher,
                        ),
                        const SizedBox(height: 10),
                        stopBlock,
                      ],
                    );
                  },
                ),
              const SizedBox(height: 12),
              Text(
                (stop == null
                        ? null
                        : [stop!.address, stop!.city]
                              .whereType<String>()
                              .where((value) => value.isNotEmpty)
                              .join(' · ')) ??
                    boardingAssignment?.stopLabel ??
                    S.of(context).m493,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              if (route != null) ...[
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _boardingArrivalTime(
                            route: route,
                            stop: stop,
                            assignment: boardingAssignment,
                            trip: trip,
                          ),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(color: scheme.primary),
                        ),
                        if ((trip?.delayMinutes ?? 0) > 0)
                          Text(
                            '+${trip!.delayMinutes} ${S.of(context).m330}',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: scheme.error),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        trip == null
                            ? S.of(context).mobileScheduledArrival
                            : '${trip!.serviceDate} · ${trip!.shiftTypeName ?? route!.code}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                if (trip != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${trip!.driverName} · ${trip!.vehicleDisplayName}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
              if ((tripCount ?? 0) > 1) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 6),
                Row(
                  children: [
                    IconButton(
                      tooltip: S.of(context).transportPreviousTrip,
                      onPressed: onPreviousTrip,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        '${tripNumber ?? 1} / $tripCount',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    IconButton(
                      tooltip: S.of(context).transportNextTrip,
                      onPressed: onNextTrip,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

List<DriverAssignment> _workerTrips(
  AppController controller,
  String? routeId,
  List<DriverAssignment> source,
  DateTime selectedDate,
) {
  final selectedDay = dateOnly(selectedDate);
  final trips = source.where((trip) {
    if (trip.serviceDate != selectedDay) return false;
    if (trip.routeId != routeId ||
        trip.status == DriverAssignmentStatus.cancelled) {
      return false;
    }
    if (trip.shiftTypeId == null) return true;
    final date = DateTime.tryParse(trip.shiftWorkDate ?? trip.serviceDate);
    final day = date == null ? null : controller.shiftSchedule?.on(date);
    return day == null ||
        day.baseShift?.id == trip.shiftTypeId ||
        day.approvedExtras.any(
          (extra) => extra.shiftTypeName == trip.shiftTypeName,
        );
  }).toList();
  trips.sort((a, b) => a.departureAt.compareTo(b.departureAt));
  return trips;
}

DriverAssignment? _preferredBoardingTrip(
  List<DriverAssignment> trips,
  RouteStop? stop,
) {
  final now = DateTime.now();
  DateTime? arrival(DriverAssignment trip) =>
      stop == null || stop.direction != trip.transportDirection
      ? trip.departureDateTime
      : trip.arrivalForStop(stop.id, stop.plannedOffsetMinutes);
  return trips
          .where((trip) => trip.status == DriverAssignmentStatus.inProgress)
          .firstOrNull ??
      trips
          .where((trip) => arrival(trip)?.isBefore(now) == false)
          .firstOrNull ??
      trips.lastOrNull;
}

String _tripDepartureLabel(DriverAssignment? trip, String fallback) {
  final departure = trip?.departureDateTime;
  return departure == null
      ? fallback
      : '${departure.hour.toString().padLeft(2, '0')}:${departure.minute.toString().padLeft(2, '0')}';
}

class TransportPage extends StatefulWidget {
  const TransportPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<TransportPage> createState() => _TransportPageState();
}

class _TransportPageState extends State<TransportPage> {
  String? selectedTripId;
  DateTime selectedDate = DateTime.now();
  List<DriverAssignment>? _selectedDayTrips;
  bool _dateLoading = false;
  String? _dateError;
  Timer? _refreshTimer;
  double _swipeDistance = 0;
  int _slideDirection = 1;
  late List<DriverAssignment> _observedTrips;

  void _onControllerUpdate() {
    if (!mounted ||
        identical(_observedTrips, widget.controller.driverAssignments)) {
      return;
    }
    _observedTrips = widget.controller.driverAssignments;
    _loadSelectedDate();
  }

  @override
  void initState() {
    super.initState();
    _observedTrips = widget.controller.driverAssignments;
    widget.controller.addListener(_onControllerUpdate);
    _loadSelectedDate();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _loadSelectedDate(),
    );
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerUpdate);
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant TransportPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerUpdate);
      _observedTrips = widget.controller.driverAssignments;
      widget.controller.addListener(_onControllerUpdate);
      _loadSelectedDate();
    }
  }

  Future<void> _loadSelectedDate() async {
    final token = widget.controller.token;
    if (token == null) return;
    final requested = selectedDate;
    setState(() {
      _dateLoading = true;
      _dateError = null;
    });
    try {
      final schedule = await widget.controller.repository.getDriverAssignments(
        token,
        from: requested,
        to: requested,
      );
      if (mounted && dateOnly(requested) == dateOnly(selectedDate)) {
        final prior = _selectedDayTrips
            ?.where((trip) => trip.id == selectedTripId)
            .firstOrNull;
        final updated = schedule.items
            .where((trip) => trip.id == selectedTripId)
            .firstOrNull;
        setState(() {
          _selectedDayTrips = schedule.items;
          if (updated == null ||
              (prior != null &&
                  prior.status != DriverAssignmentStatus.completed &&
                  updated.status == DriverAssignmentStatus.completed)) {
            selectedTripId = null;
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _dateError = S.of(context).m462);
    } finally {
      if (mounted) setState(() => _dateLoading = false);
    }
  }

  void _changeDate(DateTime date) {
    setState(() {
      selectedDate = date;
      _selectedDayTrips = null;
      selectedTripId = null;
    });
    _loadSelectedDate();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date != null && mounted) _changeDate(date);
  }

  void _stepTrip(List<DriverAssignment> trips, String? currentId, int delta) {
    if (trips.length < 2) return;
    final index = trips.indexWhere((trip) => trip.id == currentId);
    final next = (index < 0 ? 0 : index) + delta;
    if (next < 0 || next >= trips.length) return;
    setState(() {
      _slideDirection = delta < 0 ? -1 : 1;
      selectedTripId = trips[next].id;
    });
  }

  @override
  Widget build(BuildContext context) {
    final routes = widget.controller.routes;
    final boardingAssignment = widget.controller.myRouteStopAssignment;
    final baseRoute = routes
        .where((item) => item.id == boardingAssignment?.routeId)
        .firstOrNull;
    final trips = _workerTrips(
      widget.controller,
      baseRoute?.id,
      _selectedDayTrips ?? widget.controller.driverAssignments,
      selectedDate,
    );
    final assignment =
        trips.where((item) => item.id == selectedTripId).firstOrNull ??
        trips
            .where((trip) => trip.status == DriverAssignmentStatus.inProgress)
            .firstOrNull ??
        trips
            .where((trip) => trip.status == DriverAssignmentStatus.scheduled)
            .firstOrNull ??
        trips.lastOrNull;
    final tripIndex = trips.indexWhere((trip) => trip.id == assignment?.id);
    final route = assignment == null
        ? null
        : baseRoute?.forDirection(assignment.transportDirection);
    final boardingStop = route?.stops
        .where((item) => item.id == boardingAssignment?.routeStopId)
        .firstOrNull;

    final sliderCard = GestureDetector(
      onHorizontalDragStart: (_) => _swipeDistance = 0,
      onHorizontalDragUpdate: (details) =>
          _swipeDistance += details.primaryDelta ?? 0,
      onHorizontalDragEnd: (_) {
        if (_swipeDistance.abs() >= 36) {
          _stepTrip(trips, assignment?.id, _swipeDistance < 0 ? 1 : -1);
        }
        _swipeDistance = 0;
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (child, animation) => SlideTransition(
          position: Tween<Offset>(
            begin: Offset(_slideDirection * .06, 0),
            end: Offset.zero,
          ).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: _MobileBoardingCard(
          key: ValueKey('boarding-${dateOnly(selectedDate)}-${assignment?.id}'),
          route: route,
          stop: boardingStop,
          boardingAssignment: boardingAssignment,
          trip: assignment,
          date: selectedDate,
          onPreviousDate: () =>
              _changeDate(selectedDate.subtract(const Duration(days: 1))),
          onNextDate: () =>
              _changeDate(selectedDate.add(const Duration(days: 1))),
          onPickDate: _pickDate,
          tripNumber: tripIndex < 0 ? null : tripIndex + 1,
          tripCount: trips.length,
          onPreviousTrip: tripIndex > 0
              ? () => _stepTrip(trips, assignment?.id, -1)
              : null,
          onNextTrip: tripIndex >= 0 && tripIndex < trips.length - 1
              ? () => _stepTrip(trips, assignment?.id, 1)
              : null,
        ),
      ),
    );
    final sliderContent = Column(
      children: [
        sliderCard,
        if (_dateLoading) const LinearProgressIndicator(),
        if (_dateError != null)
          Text(
            _dateError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
    if (EmployeeMobileScope.maybeOf(context) != null) {
      return PageLayout(
        title: S.of(context).m518,
        subtitle: route?.label ?? S.of(context).m519,
        children: [
          sliderContent,
          const SizedBox(height: 16),
          DriverTrackingMapCard(controller: widget.controller),
          if (route != null) ...[
            const SizedBox(height: 16),
            Card(
              child: ExpansionTile(
                leading: const Icon(Icons.alt_route_outlined),
                title: Text(S.of(context).mobileRouteDetails),
                children: [
                  if (route.stops.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(S.of(context).m531),
                    ),
                  for (final stop in route.stops)
                    _ScheduledStopTile(
                      stop: stop,
                      departureTime: route.plannedDepartureTime,
                      trip: assignment,
                      isBoardingStop: stop.id == boardingStop?.id,
                    ),
                ],
              ),
            ),
          ],
        ],
      );
    }
    return PageLayout(
      title: S.of(context).m518,
      subtitle: boardingAssignment == null
          ? S.of(context).m519
          : route == null
          ? S.of(context).m520
          : S
                .of(context)
                .m521(
                  route.label,
                  _tripDepartureLabel(assignment, route.plannedDepartureTime),
                ),
      actions: [
        StatusPill(
          label: boardingAssignment == null || route == null
              ? S.of(context).m522
              : S.of(context).m510,
          color: boardingAssignment == null || route == null
              ? const Color(0xFFD97706)
              : const Color(0xFF0F766E),
          icon: Icons.schedule_outlined,
        ),
      ],
      children: [
        sliderContent,
        const SizedBox(height: 16),
        DriverTrackingMapCard(controller: widget.controller),
        if (route != null) ...[
          const SizedBox(height: 24),
          SectionHeader(title: S.of(context).mobileRouteDetails),
          Card(
            child: route.stops.isEmpty
                ? ListTile(
                    contentPadding: EdgeInsets.all(20),
                    title: Text(S.of(context).m531),
                  )
                : Column(
                    children: [
                      for (
                        var index = 0;
                        index < route.stops.length;
                        index++
                      ) ...[
                        _ScheduledStopTile(
                          stop: route.stops[index],
                          trip: assignment,
                          departureTime: route.plannedDepartureTime,
                          isBoardingStop:
                              route.stops[index].id == boardingStop?.id,
                        ),
                        if (index < route.stops.length - 1)
                          const Divider(height: 1),
                      ],
                    ],
                  ),
          ),
        ],
      ],
    );
  }
}

class _ScheduledStopTile extends StatelessWidget {
  const _ScheduledStopTile({
    required this.stop,
    required this.departureTime,
    this.isBoardingStop = false,
    this.trip,
  });

  final RouteStop stop;
  final String departureTime;
  final bool isBoardingStop;
  final DriverAssignment? trip;

  @override
  Widget build(BuildContext context) {
    if (EmployeeMobileScope.maybeOf(context) != null) {
      final scheme = Theme.of(context).colorScheme;
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 16,
              child: Text(
                '${stop.order}',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stop.name,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [stop.address, stop.city]
                        .whereType<String>()
                        .where((value) => value.isNotEmpty)
                        .join(' · '),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            trip?.arrivalLabelForStop(
                                  stop.id,
                                  stop.plannedOffsetMinutes,
                                ) ??
                                stop.arrivalTime ??
                                arrivalTimeFromOffset(
                                  departureTime,
                                  stop.plannedOffsetMinutes,
                                ),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: scheme.primary),
                          ),
                          if ((trip?.delayMinutes ?? 0) > 0)
                            Text(
                              '+${trip!.delayMinutes} ${S.of(context).m330}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: scheme.error),
                            ),
                        ],
                      ),
                      if (isBoardingStop)
                        StatusPill(
                          label: S.of(context).m534,
                          color: scheme.primary,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: CircleAvatar(
        backgroundColor: isBoardingStop
            ? Theme.of(context).colorScheme.primaryContainer
            : null,
        child: Text('${stop.order}'),
      ),
      title: Text(stop.name),
      subtitle: Text(
        [
          stop.address,
          stop.city,
        ].whereType<String>().where((value) => value.isNotEmpty).join(' · '),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (isBoardingStop) ...[
            StatusPill(
              label: S.of(context).m534,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 12),
          ],
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                trip?.arrivalLabelForStop(stop.id, stop.plannedOffsetMinutes) ??
                    stop.arrivalTime ??
                    arrivalTimeFromOffset(
                      departureTime,
                      stop.plannedOffsetMinutes,
                    ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if ((trip?.delayMinutes ?? 0) > 0)
                Text(
                  '+${trip!.delayMinutes} ${S.of(context).m330}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class DriverRoutePage extends StatelessWidget {
  const DriverRoutePage({
    super.key,
    required this.controller,
    this.mobileHeaderAction,
    this.onShowPassengers,
  });

  final AppController controller;
  final Widget? mobileHeaderAction;
  final void Function(DriverAssignment, List<TransportPassenger>)?
  onShowPassengers;

  @override
  Widget build(BuildContext context) {
    final user = controller.currentUser!;
    final isMobile = EmployeeMobileScope.maybeOf(context) != null;
    return PageLayout(
      title: S.of(context).mobileGreeting(user.firstName),
      titleTrailing: isMobile ? mobileHeaderAction : null,
      subtitle: _todayLabel(),
      // Web: PageLayout puts `actions` in an outer Row, to the right of the
      // whole heading (name + date), and drops them under the heading on
      // narrow windows. `titleTrailing` would only sit on the name's line.
      // Fixed width: the button gets unbounded width inside that Row.
      actions: isMobile
          ? const []
          : [
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SizedBox(
                  width: 220,
                  child: DriverWorkdayButton(controller: controller),
                ),
              ),
            ],
      children: [
        // Mobile keeps the full-width button in the body as before.
        if (isMobile) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SizedBox(
                width: double.infinity,
                child: DriverWorkdayButton(controller: controller),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        DriverShiftTrips(
          controller: controller,
          onShowPassengers: onShowPassengers,
        ),
      ],
    );
  }
}

Future<void> showExtraShiftRequestDialog(
  BuildContext pageContext,
  AppController controller,
  List<ShiftType> shiftTypes,
) async {
  var date = DateTime.now().add(const Duration(days: 2));
  var typeId = shiftTypes.first.id;
  var requestNote = '';
  await showDialog<void>(
    context: pageContext,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AppDialog(
        icon: Icons.event_available_outlined,
        title: Text(S.of(context).m559),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: typeId,
              decoration: InputDecoration(labelText: S.of(context).m560),
              items: [
                for (final type in shiftTypes)
                  DropdownMenuItem(
                    value: type.id,
                    child: Text(
                      '${type.name} · ${type.scheduleLabel}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => typeId = value ?? typeId),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () async {
                final selected = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 90)),
                );
                if (context.mounted && selected != null) {
                  setState(() => date = selected);
                }
              },
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(S.of(context).m235(_dateLabel(date))),
            ),
            const SizedBox(height: 14),
            TextField(
              onChanged: (value) => requestNote = value,
              maxLength: 500,
              maxLines: 2,
              decoration: InputDecoration(labelText: S.of(context).m314),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: controller.actionLoading
                ? null
                : () => Navigator.pop(context),
            child: Text(S.of(context).m62),
          ),
          FilledButton(
            onPressed: controller.actionLoading
                ? null
                : () async {
                    final created = await controller.requestExtraShift(
                      shiftTypeId: typeId,
                      workDate: date,
                      requestNote: requestNote,
                    );
                    if (!context.mounted) return;
                    if (created) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(pageContext).showSnackBar(
                        SnackBar(content: Text(S.of(context).m561)),
                      );
                    }
                  },
            child: Text(S.of(context).m562),
          ),
        ],
      ),
    ),
  );
}

Future<void> showAdvanceRequestDialog(
  BuildContext pageContext,
  AppController controller,
) async {
  final created = await showDialog<bool>(
    context: pageContext,
    builder: (context) => _AdvanceRequestDialog(controller: controller),
  );
  if (created == true && pageContext.mounted) {
    ScaffoldMessenger.of(pageContext).showSnackBar(
      SnackBar(content: Text(S.of(pageContext).advanceRequestSaved)),
    );
  }
}

class _AdvanceRequestDialog extends StatefulWidget {
  const _AdvanceRequestDialog({required this.controller});
  final AppController controller;

  @override
  State<_AdvanceRequestDialog> createState() => _AdvanceRequestDialogState();
}

class _AdvanceRequestDialogState extends State<_AdvanceRequestDialog> {
  final amountController = TextEditingController();
  final noteController = TextEditingController();
  String? validationError;
  String? saveError;
  bool saving = false;

  @override
  void dispose() {
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (saving || widget.controller.actionLoading) return;
    final amountMinor = parseKcMinor(amountController.text);
    if (amountMinor == null || amountMinor < 1 || amountMinor > 100000000) {
      setState(() => validationError = S.of(context).advanceAmountInvalid);
      return;
    }
    setState(() {
      saving = true;
      validationError = null;
      saveError = null;
    });
    final created = await widget.controller.requestAdvance(
      amountMinor: amountMinor,
      requestNote: noteController.text,
    );
    if (!mounted) return;
    if (widget.controller.currentUser == null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else if (created) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        saving = false;
        saveError = widget.controller.error ?? S.of(context).m626;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AppDialog(
      icon: Icons.account_balance_wallet_outlined,
      title: Text(S.of(context).requestAdvance),
      scrollable: true,
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              S.of(context).advanceRequestHint,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            TextField(
              key: const ValueKey('advance-amount'),
              controller: amountController,
              enabled: !saving,
              textInputAction: TextInputAction.next,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              autofocus: true,
              decoration: InputDecoration(
                labelText: S.of(context).advanceAmount,
                errorText: validationError,
                suffixText: 'Kč',
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('advance-note'),
              controller: noteController,
              enabled: !saving,
              maxLength: 1_000,
              maxLines: 2,
              decoration: InputDecoration(labelText: S.of(context).advanceNote),
            ),
            if (saveError case final error?) ...[
              const SizedBox(height: 12),
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: Text(S.of(context).m62),
        ),
        FilledButton(
          key: const ValueKey('advance-submit'),
          onPressed: saving ? null : _submit,
          child: saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(S.of(context).requestAdvance),
        ),
      ],
    ),
  );
}

int _approvedAdvancesForMonth(List<AdvanceRequest> requests, DateTime date) {
  return requests
      .where((request) {
        final reviewed = DateTime.tryParse(request.reviewedAt ?? '')?.toLocal();
        return request.status == AdvanceRequestStatus.approved &&
            reviewed != null &&
            reviewed.year == date.year &&
            reviewed.month == date.month;
      })
      .fold<int>(0, (total, request) => total + request.amountMinor);
}

String _dateLabel(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year}';

bool _shiftHasEnded(String workDate, ShiftType shift, DateTime now) {
  final date = DateTime.tryParse(workDate);
  final parts = shift.startTime.split(':');
  if (date == null || parts.length != 2) return false;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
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

String _todayLabel() {
  final weekdays = [
    S.current.m563,
    S.current.m564,
    S.current.m565,
    S.current.m566,
    S.current.m567,
    S.current.m568,
    S.current.m569,
  ];
  final months = [
    S.current.m570,
    S.current.m571,
    S.current.m572,
    S.current.m573,
    S.current.m574,
    S.current.m575,
    S.current.m576,
    S.current.m577,
    S.current.m578,
    S.current.m579,
    S.current.m580,
    S.current.m581,
  ];
  final now = DateTime.now();
  return '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
}
