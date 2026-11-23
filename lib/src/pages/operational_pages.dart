import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../app_controller.dart';
import '../localization/app_localizations.dart';
import '../localization/driver_location_sharing.dart';
import '../models/advance_rules.dart';
import '../models/extra_shift.dart';
import '../models/models.dart';
import '../models/transport_models.dart';
import '../widgets/app_dialog.dart';
import '../widgets/driver/driver_shift_trips.dart';
import '../widgets/driver/driver_tracking.dart';
import '../widgets/employee/employee_mobile.dart';
import '../widgets/employee/overtime_request_dialog.dart';
import '../widgets/employee/schedule_export_button.dart';
import '../widgets/keyboard_action.dart';
import '../widgets/page_widgets.dart';
import '../widgets/payment_timing.dart';
import '../widgets/theme/theme.dart';
import 'payroll_history_page.dart';
import 'shift_history_page.dart';
import '../widgets/app_date_picker.dart';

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
      // A lunch added to the day is not paid.
      final baseMinutes =
          ((day.baseShift?.paidDurationMinutes ?? 0) - day.extraBreakMinutes)
              .clamp(0, 1440);
      final extraMinutes = day.approvedExtras.fold<int>(0, (sum, request) {
        final type = controller.shiftTypes
            .where((item) => item.name == request.shiftTypeName)
            .firstOrNull;
        return sum +
            (type != null && shiftHasEnded(day.date, type, now)
                ? type.paidDurationMinutes
                : 0);
      });
      final completedBase =
          day.baseShift != null && shiftHasEnded(day.date, day.baseShift!, now)
          ? baseMinutes
          : 0;
      return total + completedBase + extraMinutes;
    });
    final accruedShifts = monthDays.fold<int>(0, (total, day) {
      final base = day.baseShift;
      final completedBase = base != null && shiftHasEnded(day.date, base, now)
          ? 1
          : 0;
      final completedExtras = day.approvedExtras.where((request) {
        final type = controller.shiftTypes
            .where((item) => item.name == request.shiftTypeName)
            .firstOrNull;
        return type != null && shiftHasEnded(day.date, type, now);
      }).length;
      return total + completedBase + completedExtras;
    });
    final accruedGrossIncomeMinor = accruedMinutes * user.hourlyRateMinor ~/ 60;
    final fallbackPayableIncome =
        accruedGrossIncomeMinor - (user.isHome ? user.homeMonthlyFeeMinor : 0);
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
    // Advances are counted by the server's payroll only.
    final displayedAdvanceDeduction = hasPayroll
        ? personalPayroll.advanceDeductionMinor
        : 0;
    // What an administrator took off: the payroll names each amount, its day
    // and the reason the administrator wrote.
    final salaryDeductions = user.employmentStartedOn == null
        ? const <SalaryDeductionAmount>[]
        : personalPayroll?.salaryDeductions ?? const <SalaryDeductionAmount>[];
    final displayedSalaryDeduction = user.employmentStartedOn == null
        ? 0
        : personalPayroll?.salaryDeductionMinor ?? 0;
    // And what an administrator added, told the same way.
    final salaryAdditions = user.employmentStartedOn == null
        ? const <SalaryDeductionAmount>[]
        : personalPayroll?.salaryAdditions ?? const <SalaryDeductionAmount>[];
    final displayedSalaryAddition = user.employmentStartedOn == null
        ? 0
        : personalPayroll?.salaryAdditionMinor ?? 0;
    String deductedOn(SalaryDeductionAmount item) {
      final day = DateTime.tryParse(item.deductedOn);
      return day == null
          ? item.deductedOn
          : DateFormat(
              'd MMMM',
              Localizations.localeOf(context).languageCode,
            ).format(day);
    }

    final displayedPayableIncome = hasPayroll
        ? personalPayroll.workerTotalIncomeMinor
        : fallbackPayableIncome;
    final displayedAccruedShifts = hasPayroll
        ? personalPayroll.accrued.totalShiftCount
        : accruedShifts;
    final displayedAccruedMinutes = hasPayroll
        ? personalPayroll.accrued.totalMinutes
        : accruedMinutes;
    // The stop of the worker today and the trip he rides today. The server
    // lists a worker only the trips he is a passenger of, each with the stop
    // of that very trip he uses.
    final myStop = controller.myStop;
    // Counted by the server when the team directory was read.
    final teamCount = controller.teamOnShiftCount ?? 0;
    final todayTransport = _preferredBoardingTrip(
      _workerTrips(controller.driverAssignments, now).where((trip) {
        final arrival = _myTime(trip);
        return arrival != null && dateOnly(arrival) == dateOnly(now);
      }).toList(),
    );
    final tripStop = todayTransport?.myStop;
    // When today's bus reaches the worker's stop; null while no trip is
    // assigned for today, or the trip does not pass the worker's stop.
    final todayBusTime = tripStop == null
        ? null
        : todayTransport!.arrivalLabelAtStop(tripStop.stopId);
    final boardingStopName = tripStop?.name ?? myStop?.stopName;
    final boardingStopLabel = tripStop == null
        ? myStop?.stopLabel
        : [
            tripStop.name,
            tripStop.addressLabel,
          ].where((part) => part.isNotEmpty).join(' · ');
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
        // Under the housing, without a word: the details say what it is.
        if (displayedSalaryDeduction > 0)
          '${formatKc(displayedSalaryDeduction)} Kč',
        if (user.employmentStartedOn != null && displayedAdvanceDeduction > 0)
          '${formatKc(displayedAdvanceDeduction)} Kč · ${S.of(context).advance}',
      ],
      additions: [
        if (displayedSalaryAddition > 0)
          '${formatKc(displayedSalaryAddition)} Kč',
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
      final s = S.of(context);
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final busAt = tripStop == null
          ? null
          : todayTransport?.arrivalAtStop(tripStop.stopId);
      final busIn = busAt?.difference(now);
      final stopName = boardingStopName;
      Widget quick(
        String key,
        IconData icon,
        String label,
        VoidCallback? onTap,
      ) {
        final brand = theme.brightness == Brightness.dark
            ? colors.primary
            : BcPalette.brandPurple;
        return Expanded(
          child: Opacity(
            opacity: onTap == null ? .5 : 1,
            child: Card(
              child: InkWell(
                key: ValueKey(key),
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 88),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 12,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: brand.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(icon, size: 18, color: brand),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: colors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }

      return PageLayout(
        title: s.mobileGreeting(user.firstName),
        titleTrailing: mobileHeaderAction,
        children: [
          ?absenceBanner,
          _ShiftHero(
            day: displayedDay,
            nextDay: nextDay,
            user: user,
            // Today's bus sits inside the shift card and opens the commute.
            footer: Material(
              color: Colors.white.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const ValueKey('mobile-boarding-card'),
                onTap: () => mobile.navigate(1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final countdown = busIn == null || busIn.isNegative
                          ? null
                          : busIn.inMinutes < 90
                          ? s.homeInMinutes(busIn.inMinutes)
                          : s.homeInHours(busIn.inHours);
                      const countdownStyle = TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      );
                      // "In 45 min" stands beside the bus time; on a screen
                      // too narrow to leave that time readable it goes below.
                      var beside = false;
                      if (countdown != null) {
                        final scaler = MediaQuery.textScalerOf(context);
                        final painter = TextPainter(
                          text: TextSpan(
                            text: countdown,
                            style: DefaultTextStyle.of(
                              context,
                            ).style.merge(countdownStyle),
                          ),
                          maxLines: 1,
                          textDirection: Directionality.of(context),
                          textScaler: scaler,
                        )..layout();
                        beside =
                            constraints.maxWidth -
                                20 -
                                10 -
                                8 -
                                painter.width.ceilToDouble() >=
                            scaler.scale(_minBusTimeWidth);
                        painter.dispose();
                      }
                      return Row(
                        children: [
                          const Icon(
                            Icons.directions_bus_outlined,
                            size: 20,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  // Today's trip only; without one the
                                  // card says the time is still open.
                                  todayBusTime == null
                                      ? s.homeBusNotAssigned
                                      : s.homeBusAt(todayBusTime),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  stopName == null ? s.m493 : s.m529(stopName),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFDDD6FE),
                                    fontSize: 12.5,
                                  ),
                                ),
                                if (countdown != null && !beside)
                                  Text(
                                    countdown,
                                    key: const ValueKey('home-bus-countdown'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: countdownStyle,
                                  ),
                              ],
                            ),
                          ),
                          if (countdown != null && beside) ...[
                            const SizedBox(width: 8),
                            Text(
                              countdown,
                              key: const ValueKey('home-bus-countdown'),
                              style: countdownStyle,
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            s.adminQuickActions.toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              letterSpacing: .5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              quick(
                'home-quick-shift',
                Icons.add_rounded,
                s.m483,
                // An extra shift repeats the worker's shift at a workplace.
                user.workplaceId == null
                    ? null
                    : () => showExtraShiftRequestDialog(context, controller),
              ),
              const SizedBox(width: 10),
              quick(
                'home-quick-overtime',
                Icons.schedule_rounded,
                s.m218,
                () => showOvertimeRequestDialog(context, controller),
              ),
              const SizedBox(width: 10),
              quick(
                'home-quick-advance',
                Icons.account_balance_wallet_outlined,
                s.advance,
                () => showAdvanceRequestDialog(context, controller),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: requestsButton),
              const SizedBox(width: 8),
              // All shifts: an icon here; the PDF export stays on the
              // schedule page itself.
              IconButton(
                key: const ValueKey('worker-shift-history'),
                tooltip: s.scheduleHistory,
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => ShiftHistoryPage(controller: controller),
                  ),
                ),
                icon: const Icon(Icons.calendar_month_outlined),
              ),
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
                const Divider(height: 1),
                MobileDetailRow(
                  icon: Icons.more_time_rounded,
                  label: S.of(context).m489,
                  note: formatWorkedMinutes(
                    personalPayroll?.overtime.minutes ?? 0,
                  ),
                  value:
                      '${formatKc(personalPayroll?.overtime.workerGrossIncomeMinor ?? 0)} Kč',
                ),
                if (user.isHome) ...[
                  const Divider(height: 1),
                  MobileDetailRow(
                    icon: Icons.home_work_outlined,
                    label: S.of(context).m490,
                    note: S.of(context).housingSetByAdmin,
                    value: '−${formatKc(user.homeMonthlyFeeMinor)} Kč',
                  ),
                ],
                for (final item in salaryDeductions) ...[
                  const Divider(height: 1),
                  MobileDetailRow(
                    key: ValueKey(
                      'home-deducted-${salaryDeductions.indexOf(item)}',
                    ),
                    icon: Icons.remove_circle_outline_rounded,
                    label: S.of(context).deductionByAdmin,
                    detail: item.comment.isEmpty ? null : item.comment,
                    note: deductedOn(item),
                    value: '−${formatKc(item.amountMinor)} Kč',
                    deducted: true,
                  ),
                ],
                for (final item in salaryAdditions) ...[
                  const Divider(height: 1),
                  MobileDetailRow(
                    key: ValueKey(
                      'home-added-${salaryAdditions.indexOf(item)}',
                    ),
                    icon: Icons.add_circle_outline_rounded,
                    label: S.of(context).additionByAdmin,
                    detail: item.comment.isEmpty ? null : item.comment,
                    note: deductedOn(item),
                    value: '+${formatKc(item.amountMinor)} Kč',
                    added: true,
                  ),
                ],
              ],
            ),
          ),
          SectionHeader(trailing: historyButton),
          if (controller.pendingShiftRequest case final waiting?) ...[
            const SizedBox(height: 16),
            _PendingShiftRequestCard(request: waiting),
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
        if (controller.pendingShiftRequest case final waiting?) ...[
          const SizedBox(height: 16),
          _PendingShiftRequestCard(request: waiting),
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
            if (displayedSalaryDeduction > 0)
              MetricCard(
                key: const ValueKey('home-deducted-card'),
                icon: Icons.remove_circle_outline_rounded,
                value: '−${formatKc(displayedSalaryDeduction)} Kč',
                label: S.of(context).deductionByAdmin,
                // A line a deduction: its day and what it was taken for.
                note: [
                  for (final item in salaryDeductions)
                    [
                      deductedOn(item),
                      if (item.comment.isNotEmpty) item.comment,
                    ].join(' · '),
                ].join('\n'),
                iconColor: Theme.of(context).colorScheme.error,
              ),
            if (displayedSalaryAddition > 0)
              MetricCard(
                key: const ValueKey('home-added-card'),
                icon: Icons.add_circle_outline_rounded,
                value: '+${formatKc(displayedSalaryAddition)} Kč',
                label: S.of(context).additionByAdmin,
                // A line an addition: its day and what it was given for.
                note: [
                  for (final item in salaryAdditions)
                    [
                      deductedOn(item),
                      if (item.comment.isNotEmpty) item.comment,
                    ].join(' · '),
                ].join('\n'),
                iconColor: salaryAdditionColor(context),
              ),
            MetricCard(
              key: const ValueKey('home-bus-card'),
              icon: Icons.directions_bus_rounded,
              value: todayBusTime ?? '—',
              label: S.of(context).m492,
              // Without a stop there is nothing to schedule; with a stop
              // but no trip today the card says the time is still open.
              note: boardingStopLabel == null
                  ? S.of(context).m493
                  : todayBusTime == null
                  ? S.of(context).homeBusNotAssigned
                  : boardingStopLabel,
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
    this.footer,
  });

  final ShiftScheduleDay? day;
  final ShiftScheduleDay? nextDay;
  final AppUser user;

  /// Shown at the bottom of the phone card: today's bus.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // An extra shift on a day off is the shift of that day.
    final shift = day?.workedShift;
    String named(ShiftType shift) => shift.isExtra
        ? '${shift.name} · ${S.of(context).scheduleExceptionExtra}'
        : shift.name;
    // A common day off without a shift set by hand is named by its name.
    final dayOff = shift == null ? day?.commonDayOff : null;
    final absence = day?.isNoShow == true
        ? S.of(context).noShow
        : day?.absenceReason == 'sick_leave'
        ? S.of(context).sickLeave
        : dayOff?.name;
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
        ? dayOff != null && absence == dayOff.name
              ? S
                    .of(context)
                    .commonDayOffStatus(
                      dayOff.isPaid
                          ? S.of(context).commonDayOffPaid
                          : S.of(context).commonDayOffUnpaid,
                    )
              : absence ?? ''
        : finished
        ? S.of(context).m501
        : started
        ? S.of(context).m502
        : S.of(context).m503(start!.difference(now).inHours.clamp(0, 72));
    final nextShift = nextDay?.workedShift;
    final nextLabel = nextShift == null
        ? S.of(context).m504
        : S.of(context).m505(nextDay!.date, named(nextShift));

    if (EmployeeMobileScope.maybeOf(context) != null) {
      const soft = Color(0xFFDDD6FE);
      final workplace = shift?.workplaceName ?? user.workplaceName;
      return ClipRRect(
        key: const ValueKey('mobile-shift-hero'),
        borderRadius: BorderRadius.circular(22),
        child: ColoredBox(
          color: const Color(0xFF4C1D95),
          child: Stack(
            children: [
              // The brand monogram, barely visible in the corner.
              Positioned(
                right: -14,
                bottom: -34,
                child: ExcludeSemantics(
                  child: Text(
                    'BC',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 150,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -8,
                      color: Colors.white.withValues(alpha: .07),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            S.of(context).homeShiftToday.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: soft,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: .5,
                            ),
                          ),
                        ),
                        if (workplace != null) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: soft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                workplace,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF4C1D95),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 10,
                      runSpacing: 2,
                      children: [
                        Text(
                          day?.scheduleLabel ?? absence ?? S.of(context).m506,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontSize: 32,
                                height: 1.05,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.7,
                              ),
                        ),
                        if (shift != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              named(shift),
                              style: const TextStyle(color: soft, fontSize: 14),
                            ),
                          ),
                      ],
                    ),
                    // Overtime moved to the salary of a later month says it
                    // is paid separately.
                    if ((day?.overtimeMinutes ?? 0) > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        day!.overtimeLine,
                        key: const ValueKey('shift-hero-overtime'),
                        style: _whiteMuted(context),
                      ),
                    ],
                    if (status.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        status,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (shift != null) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(8),
                        backgroundColor: Colors.white.withValues(alpha: .18),
                        color: const Color(0xFFE0CFFF),
                        semanticsLabel: status,
                      ),
                      // Every lunch of the day, and what the whole day is
                      // paid for, its overtime included.
                      if (day!.breakMinutes > 0) ...[
                        const SizedBox(height: 8),
                        Text(
                          day!.lunchLine,
                          key: const ValueKey('shift-hero-paid'),
                          style: _whiteMuted(context),
                        ),
                      ],
                    ],
                    if (shift == null || finished) ...[
                      const SizedBox(height: 8),
                      Text(nextLabel, style: _whiteMuted(context)),
                    ],
                    if (footer case final footer?) ...[
                      const SizedBox(height: 12),
                      footer,
                    ],
                  ],
                ),
              ),
            ],
          ),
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
                label: shift == null
                    ? absence ?? S.of(context).m276
                    : named(shift),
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
                  day!.overtimeLine,
                  key: const ValueKey('shift-hero-overtime'),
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
              if (shift != null && day!.breakMinutes > 0) ...[
                const SizedBox(height: 8),
                Text(
                  day!.lunchLine,
                  key: const ValueKey('shift-hero-paid'),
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
                  Text(
                    day?.displayedStartClock ?? '—',
                    style: _whiteMuted(context),
                  ),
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
    final shift = day.workedShift;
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
    final shift = day.workedShift;
    if (shift == null || identical(day, excluding)) continue;
    if (_shiftStart(day, shift).isAfter(now)) return day;
  }
  return null;
}

DateTime _shiftStart(ShiftScheduleDay day, ShiftType shift) {
  final date = DateTime.tryParse(day.date) ?? DateTime.now();
  final minutes = parseClockMinutes(shift.startTime) ?? 0;
  return DateTime(
    date.year,
    date.month,
    date.day,
    minutes ~/ 60,
    minutes % 60,
  ).subtract(Duration(minutes: day.overtimeBeforeMinutes));
}

/// When the bus of [trip] is at the reader's own stop; its departure when
/// the trip has no stop for him.
DateTime? _myTime(DriverAssignment trip) =>
    trip.arrivalAtStop(trip.myStopId) ?? trip.departureDateTime;

class _MobileBoardingCard extends StatelessWidget {
  const _MobileBoardingCard({
    super.key,
    this.stopName,
    this.stopAddress,
    this.trip,
    this.date,
    this.onPreviousDate,
    this.onNextDate,
    this.onPickDate,
    this.tripNumber,
    this.tripCount,
    this.onPreviousTrip,
    this.onNextTrip,
  });

  /// The worker's stop: the one of the trip shown, or the one assigned to
  /// him when no trip is.
  final String? stopName;
  final String? stopAddress;
  final DriverAssignment? trip;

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
      this.stopName ?? S.of(context).m513,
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
      ],
    );
    final selectedDate = date;
    return Card(
      child: KeyedSubtree(
        key: const ValueKey('commute-boarding-card'),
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
                stopAddress?.isNotEmpty == true
                    ? stopAddress!
                    : S.of(context).m493,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              // A time is shown only for a trip assigned on the chosen day.
              if (trip case final trip?) ...[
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
                          // The time at the worker's own stop of this trip.
                          trip.myStopId == null
                              ? '—'
                              : trip.arrivalLabelAtStop(trip.myStopId),
                          key: const ValueKey('commute-my-stop-time'),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(color: scheme.primary),
                        ),
                        if (trip.delayMinutes > 0)
                          Text(
                            '+${trip.delayMinutes} ${S.of(context).m330}',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: scheme.error),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${trip.serviceDate} · ${trip.shiftTypeName ?? trip.routeLabel}\n${trip.inbound ? S.of(context).tripWorkplaceArrival : S.of(context).tripWorkplaceDeparture}: ${trip.clockLabel(trip.workplaceTime)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                if (trip.myStopId == null) ...[
                  const SizedBox(height: 8),
                  Text(
                    S.of(context).commuteNoStopOnTrip,
                    key: const ValueKey('commute-no-stop-on-trip'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: scheme.error),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  '${trip.driverName} · ${trip.vehicleDisplayName}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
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

/// The trips the worker rides on [selectedDate], in the order they leave.
List<DriverAssignment> _workerTrips(
  List<DriverAssignment> source,
  DateTime selectedDate,
) {
  final selectedDay = dateOnly(selectedDate);
  final trips = source
      .where(
        (trip) =>
            trip.isPassenger &&
            trip.serviceDate == selectedDay &&
            trip.status != DriverAssignmentStatus.cancelled,
      )
      .toList();
  trips.sort((a, b) => a.departureAt.compareTo(b.departureAt));
  return trips;
}

DriverAssignment? _preferredBoardingTrip(List<DriverAssignment> trips) {
  final now = DateTime.now();
  return trips
          .where((trip) => trip.status == DriverAssignmentStatus.inProgress)
          .firstOrNull ??
      trips
          .where((trip) => _myTime(trip)?.isBefore(now) == false)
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
    final date = await showAppDatePicker(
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
    final myStop = widget.controller.myStop;
    final trips = _workerTrips(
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
    // The stop of the trip shown that the worker uses, and every point of
    // the trip in the order it is driven.
    final tripStop = assignment?.myStop;
    final points = assignment == null
        ? const <Widget>[]
        : _tripPoints(context, assignment);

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
          stopName: tripStop?.name ?? myStop?.stopName,
          stopAddress: tripStop?.addressLabel ?? myStop?.addressLabel,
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
        subtitle: S.of(context).relativeArrival,
        children: [
          sliderContent,
          const SizedBox(height: 16),
          DriverTrackingMapCard(controller: widget.controller),
          if (assignment != null) ...[
            const SizedBox(height: 16),
            Card(
              child: ExpansionTile(
                key: const ValueKey('commute-trip-points'),
                leading: const Icon(Icons.alt_route_outlined),
                title: Text(S.of(context).tripStops),
                children: points,
              ),
            ),
          ],
        ],
      );
    }
    return PageLayout(
      title: S.of(context).m518,
      subtitle: assignment == null
          ? S.of(context).m519
          : S
                .of(context)
                .m521(
                  assignment.routeLabel,
                  _tripDepartureLabel(assignment, '—'),
                ),
      actions: [
        StatusPill(
          label: assignment == null ? S.of(context).m522 : S.of(context).m510,
          color: assignment == null
              ? const Color(0xFFD97706)
              : const Color(0xFF0F766E),
          icon: Icons.schedule_outlined,
        ),
      ],
      children: [
        sliderContent,
        const SizedBox(height: 16),
        DriverTrackingMapCard(controller: widget.controller),
        if (assignment != null) ...[
          const SizedBox(height: 24),
          SectionHeader(title: S.of(context).tripStops),
          Card(
            key: const ValueKey('commute-trip-points'),
            child: Column(
              children: [
                for (final (index, point) in points.indexed) ...[
                  point,
                  if (index < points.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// The points of a trip in the order they are driven: its stops, with the
  /// workplace last on the way to work and first on the way back.
  List<Widget> _tripPoints(BuildContext context, DriverAssignment trip) {
    final workplace = _TripPointTile(
      key: ValueKey('commute-point-workplace-${trip.id}'),
      number: null,
      name: trip.workplaceName,
      address: trip.workplaceAddressLabel,
      time: trip.clockLabel(trip.workplaceTime),
      delayMinutes: trip.delayMinutes,
    );
    return [
      if (!trip.inbound) workplace,
      for (final (index, stop) in trip.stops.indexed)
        _TripPointTile(
          key: ValueKey('commute-point-${trip.id}-${stop.stopId}'),
          number: index + 1,
          name: stop.name,
          address: stop.addressLabel,
          time: trip.arrivalLabelAtStop(stop.stopId),
          delayMinutes: trip.delayMinutes,
          // Taken from this very trip, not from a list of routes.
          mine: stop.stopId == trip.myStopId,
        ),
      if (trip.inbound) workplace,
    ];
  }
}

/// One point of a trip a worker rides: a stop with the time the bus is
/// there, or the workplace that ends the way to work and starts the way back.
class _TripPointTile extends StatelessWidget {
  const _TripPointTile({
    super.key,
    required this.number,
    required this.name,
    required this.address,
    required this.time,
    required this.delayMinutes,
    this.mine = false,
  });

  /// The place of a stop in the order; null for the workplace.
  final int? number;
  final String name;
  final String address;
  final String time;
  final int delayMinutes;

  /// The worker's own stop of this trip.
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: mine ? scheme.primaryContainer : null,
        child: number == null
            ? const Icon(Icons.factory_outlined, size: 16)
            : Text('$number', style: theme.textTheme.labelMedium),
      ),
      title: Text(name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (address.isNotEmpty) Text(address),
          if (mine)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: StatusPill(
                key: const ValueKey('commute-my-stop'),
                label: S.of(context).m512,
                color: scheme.primary,
              ),
            ),
        ],
      ),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            time,
            style: theme.textTheme.titleMedium?.copyWith(
              color: mine ? scheme.primary : null,
            ),
          ),
          if (delayMinutes > 0)
            Text(
              '+$delayMinutes ${S.of(context).m330}',
              style: theme.textTheme.labelSmall?.copyWith(color: scheme.error),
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
      // A cap on the width: the line of the working day gets unbounded width
      // inside that Row.
      actions: isMobile
          ? const []
          : [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: DriverWorkdayButton(
                  controller: controller,
                  inline: true,
                ),
              ),
            ],
      children: [
        // On a phone the working day has a line of its own over the trips.
        if (isMobile) ...[
          DriverWorkdayButton(controller: controller),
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

/// Requests an extra shift: the worker only picks a day off, and the shift is
/// their own regular one, previewed from the schedule before sending.
Future<void> showExtraShiftRequestDialog(
  BuildContext pageContext,
  AppController controller,
) async {
  final created = await showDialog<bool>(
    context: pageContext,
    builder: (_) => _ExtraShiftRequestDialog(controller: controller),
  );
  if (created == true && pageContext.mounted) {
    ScaffoldMessenger.of(
      pageContext,
    ).showSnackBar(SnackBar(content: Text(S.of(pageContext).m561)));
  }
}

class _ExtraShiftRequestDialog extends StatefulWidget {
  const _ExtraShiftRequestDialog({required this.controller});

  final AppController controller;

  @override
  State<_ExtraShiftRequestDialog> createState() =>
      _ExtraShiftRequestDialogState();
}

class _ExtraShiftRequestDialogState extends State<_ExtraShiftRequestDialog> {
  DateTime _date = DateUtils.dateOnly(
    DateTime.now().add(const Duration(days: 1)),
  );
  ExtraShiftResolution? _resolution;
  String _note = '';
  String? _error;
  bool _loading = true;
  bool _saving = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _preview(findDayOff: true);
  }

  /// Loads the shift the extra shift would repeat. On opening, a working day
  /// is skipped forward to the nearest day off within two weeks.
  Future<void> _preview({bool findDayOff = false}) async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _resolution = null;
      _error = null;
    });
    try {
      final requested = _date;
      var date = requested;
      var resolution = await widget.controller.previewExtraShift(date);
      for (
        var step = 0;
        findDayOff &&
            step < 14 &&
            resolution.problem == ExtraShiftProblem.onWorkday;
        step++
      ) {
        date = date.add(const Duration(days: 1));
        resolution = await widget.controller.previewExtraShift(date);
      }
      if (!mounted || generation != _generation) return;
      // No free day nearby: report the day the worker actually asked about.
      if (findDayOff && resolution.shift == null && date != requested) {
        date = requested;
        resolution = await widget.controller.previewExtraShift(date);
        if (!mounted || generation != _generation) return;
      }
      setState(() {
        _date = date;
        _resolution = resolution;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _error = S.of(context).extraShiftScheduleFailed;
      });
    }
  }

  Future<void> _submit() async {
    if (_saving || _resolution?.shift == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final created = await widget.controller.requestExtraShift(
      workDate: _date,
      requestNote: _note,
    );
    if (!mounted) return;
    if (created) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? S.of(context).e42;
      });
    }
  }

  String _problemText(S s, ExtraShiftProblem problem) => switch (problem) {
    ExtraShiftProblem.onWorkday => s.extraShiftOnWorkday,
    ExtraShiftProblem.unavailable => s.extraShiftUnavailable,
    ExtraShiftProblem.exists => s.extraShiftExists,
    ExtraShiftProblem.noSchedule => s.extraShiftNoSchedule,
  };

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final resolution = _resolution;
    final shift = resolution?.shift;
    final sourceDate = DateTime.tryParse(resolution?.sourceDate ?? '');
    return PopScope(
      canPop: !_saving,
      child: AppDialog(
        key: const ValueKey('extra-shift-request-dialog'),
        icon: Icons.event_available_outlined,
        scrollable: true,
        title: Text(s.m559),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.extraShiftHint),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                key: const ValueKey('extra-shift-date'),
                onPressed: _saving
                    ? null
                    : () async {
                        final today = DateUtils.dateOnly(DateTime.now());
                        final selected = await showAppDatePicker(
                          context: context,
                          initialDate: _date,
                          firstDate: today,
                          lastDate: today.add(const Duration(days: 90)),
                        );
                        if (!mounted || selected == null) return;
                        _date = DateUtils.dateOnly(selected);
                        await _preview();
                      },
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(s.m235(_dateLabel(_date))),
              ),
              const SizedBox(height: 12),
              if (_loading)
                const LinearProgressIndicator()
              else if (shift != null)
                DecoratedBox(
                  key: const ValueKey('extra-shift-preview'),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          color: colors.onPrimaryContainer,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${shift.name} · ${shift.scheduleLabel}',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: colors.onPrimaryContainer,
                                ),
                              ),
                              if (sourceDate != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  s.extraShiftAsRegular(_dateLabel(sourceDate)),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onPrimaryContainer,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (resolution?.problem case final problem?)
                Text(
                  _problemText(s, problem),
                  key: const ValueKey('extra-shift-problem'),
                  style: TextStyle(color: colors.error),
                ),
              if (shift != null) ...[
                const SizedBox(height: 14),
                TextField(
                  key: const ValueKey('extra-shift-note'),
                  enabled: !_saving,
                  onChanged: (value) => _note = value,
                  maxLength: 500,
                  maxLines: 2,
                  keyboardType: multilineKeyboardType,
                  textInputAction: multilineInputAction,
                  decoration: InputDecoration(labelText: s.m314),
                ),
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!, style: TextStyle(color: colors.error)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(s.m62),
          ),
          FilledButton(
            key: const ValueKey('extra-shift-submit'),
            onPressed: _saving || _loading || shift == null ? null : _submit,
            child: Text(s.m562),
          ),
        ],
      ),
    );
  }
}

/// The least room the bus time on the home card needs beside the countdown,
/// before text scaling.
const _minBusTimeWidth = 96.0;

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
  void initState() {
    super.initState();
    // What can be taken changes with every decision, with what is earned and
    // on the day last month's salary is paid; the figures at hand are shown
    // until the fresh ones arrive.
    widget.controller.refreshAdvanceBalance().whenComplete(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  /// The figures of the salary the advance is taken from, as the server
  /// counts them: last month's until it is paid, then this month's. Without
  /// them, this month's are put together from what is at hand; null when the
  /// payroll is not known here either, and the server makes the decision.
  AdvanceBalance? get _balance {
    final controller = widget.controller;
    if (controller.advanceBalance case final counted?) return counted;
    final row = controller.myPayrollReport?.items.firstOrNull;
    if (row == null) return null;
    return AdvanceBalance(
      payableMinor: row.workerTotalIncomeMinor,
      approvedMinor: row.advanceDeductionMinor,
    );
  }

  // Only whole thousands can be requested.
  int? get _available => _balance?.availableRoundMinor;

  String _problemText(S s, AdvanceProblem problem) => switch (problem) {
    AdvanceProblem.notRound => s.advanceNotRound,
    AdvanceProblem.belowMinimum => s.advanceBelowMinimum,
    AdvanceProblem.aboveMaximum => s.advanceAboveMaximum,
    AdvanceProblem.notEarned => s.advanceNotEarned,
    AdvanceProblem.limitReached => s.advanceLimitReached,
    AdvanceProblem.exceedsEarned => s.advanceExceedsEarned,
  };

  /// Why the typed amount cannot be requested, or null when it can.
  String? _problem(S s, int? amountMinor) {
    if (amountMinor == null) return s.advanceAmountInvalid;
    // Earnings unknown here: only the fixed bounds are checked.
    final balance =
        _balance ?? const AdvanceBalance(payableMinor: maxAdvanceMinor);
    final problem = balance.problemFor(amountMinor);
    return problem == null ? null : _problemText(s, problem);
  }

  Future<void> _submit() async {
    if (saving || widget.controller.actionLoading) return;
    final amountMinor = parseKcMinor(amountController.text);
    final problem = _problem(S.of(context), amountMinor);
    if (problem != null) {
      setState(() => validationError = problem);
      return;
    }
    setState(() {
      saving = true;
      validationError = null;
      saveError = null;
    });
    final created = await widget.controller.requestAdvance(
      amountMinor: amountMinor!,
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

  void _setAmount(int minor) => setState(() {
    amountController.text = formatKcInput(minor);
    validationError = null;
  });

  Widget _quick(BuildContext context, String label, int minor, String key) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final available = _available;
    final enabled =
        !saving &&
        minor >= minAdvanceMinor &&
        (available == null || minor <= available);
    final selected = enabled && parseKcMinor(amountController.text) == minor;
    return Expanded(
      child: Opacity(
        opacity: enabled ? 1 : .45,
        child: Material(
          key: ValueKey(key),
          color: selected ? colors.primary : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: selected
                ? BorderSide.none
                : BorderSide(color: colors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? () => _setAmount(minor) : null,
            child: SizedBox(
              height: 44,
              child: Center(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? colors.onPrimary : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final balance = _balance;
    final available = balance?.availableRoundMinor;
    final closedBy = balance?.closedBy;
    final unavailable = closedBy != null;
    // The salary the advance is taken from, and the day it is paid when it
    // is last month's.
    final month = salaryMonthLabel(
      balance?.salaryMonth ?? dateOnly(DateTime.now()).substring(0, 7),
    );
    final paidOn = DateTime.tryParse(balance?.paymentOn ?? '');
    final amountMinor = parseKcMinor(amountController.text);
    final valid = _problem(s, amountMinor) == null;
    final caption = theme.textTheme.labelMedium?.copyWith(
      color: colors.onSurfaceVariant,
      fontWeight: FontWeight.w600,
      letterSpacing: .5,
    );
    return PopScope(
      canPop: !saving,
      child: AppDialog(
        icon: Icons.account_balance_wallet_outlined,
        title: Text(s.requestAdvance),
        scrollable: true,
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 4),
              if (balance != null && available != null) ...[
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.advanceAvailableLabel.toUpperCase(),
                                    style: caption?.copyWith(
                                      color: colors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.advanceAvailableHint(
                                      month,
                                      formatKc(balance.payableMinor),
                                    ),
                                    key: const ValueKey('advance-salary'),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${formatKc(available)} Kč',
                              key: const ValueKey('advance-available'),
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        if (paidOn != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            s.advancePaidOnHint(month, _dateLabel(paidOn)),
                            key: const ValueKey('advance-paid-on'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (unavailable) ...[
                DecoratedBox(
                  key: const ValueKey('advance-unavailable'),
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0xFF33270F)
                        : const Color(0xFFFBF3E4),
                    border: Border.all(color: const Color(0xFFB98A3E)),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: DefaultTextStyle.merge(
                      style: TextStyle(
                        color: dark
                            ? const Color(0xFFF0D9A8)
                            : const Color(0xFF6B4A12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 20,
                            color: dark
                                ? const Color(0xFFF0D9A8)
                                : const Color(0xFF7A5210),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.advanceUnavailableTitle,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  // Not earned yet, or the limit is used up.
                                  closedBy == AdvanceProblem.limitReached
                                      ? s.advanceLimitReached
                                      : s.advanceUnavailableBody,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Opacity(
                opacity: unavailable ? .55 : 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.advanceAmountLabel.toUpperCase(),
                          style: caption,
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          key: const ValueKey('advance-amount'),
                          controller: amountController,
                          enabled: !saving && !unavailable,
                          textInputAction: TextInputAction.next,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) =>
                              setState(() => validationError = null),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: InputDecoration(
                            hintText: '0',
                            errorText: validationError,
                            errorMaxLines: 3,
                            suffixText: 'Kč',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _quick(
                              context,
                              '2 000',
                              200000,
                              'advance-quick-2000',
                            ),
                            const SizedBox(width: 6),
                            _quick(
                              context,
                              '5 000',
                              500000,
                              'advance-quick-5000',
                            ),
                            const SizedBox(width: 6),
                            _quick(
                              context,
                              '10 000',
                              1000000,
                              'advance-quick-10000',
                            ),
                            const SizedBox(width: 6),
                            _quick(
                              context,
                              s.advanceAll,
                              // Unknown earnings: nothing to take in full.
                              available ?? 0,
                              'advance-quick-all',
                            ),
                          ],
                        ),
                        if (available != null && !unavailable) ...[
                          const SizedBox(height: 8),
                          Text(
                            s.advanceRange(
                              formatKc(minAdvanceMinor),
                              formatKc(available),
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (!unavailable) ...[
                if (balance != null && valid) ...[
                  const SizedBox(height: 14),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: colors.outlineVariant),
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
                            child: Text(
                              s.advanceRemaining,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${formatKc(balance.payableMinor - amountMinor!)} Kč',
                            key: const ValueKey('advance-remaining'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                TextField(
                  key: const ValueKey('advance-note'),
                  controller: noteController,
                  enabled: !saving,
                  maxLength: 1_000,
                  maxLines: 2,
                  keyboardType: multilineKeyboardType,
                  textInputAction: multilineInputAction,
                  decoration: InputDecoration(labelText: s.advanceNote),
                ),
              ],
              if (saveError case final error?) ...[
                const SizedBox(height: 12),
                Text(error, style: TextStyle(color: colors.error)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: Text(s.m62),
          ),
          FilledButton(
            key: const ValueKey('advance-submit'),
            onPressed: saving || unavailable ? null : _submit,
            child: saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(s.requestAdvance),
          ),
        ],
      ),
    );
  }
}

String _dateLabel(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year}';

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
