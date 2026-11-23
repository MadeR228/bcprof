import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/transport_models.dart';
import '../../pages/admin/admin_shift_pages.dart';
import '../app_date_picker.dart';
import '../page_widgets.dart';
import '../payment_timing.dart';

/// Opens what an administrator wants to know about one employee without
/// walking between pages: the salary of a month, the shift and the transport
/// of a day, and the actions on them. [roleLabel] names the account's role.
Future<void> showUserDetailsDialog(
  BuildContext context,
  AppController controller,
  AppUser user, {
  required String roleLabel,
}) => showDialog<void>(
  context: context,
  builder: (_) => UserDetailsDialog(
    controller: controller,
    user: user,
    roleLabel: roleLabel,
  ),
);

class UserDetailsDialog extends StatefulWidget {
  const UserDetailsDialog({
    super.key,
    required this.controller,
    required this.user,
    required this.roleLabel,
  });

  final AppController controller;
  final AppUser user;
  final String roleLabel;

  @override
  State<UserDetailsDialog> createState() => _UserDetailsDialogState();
}

/// The dialog reads its own data and keeps it to itself: nothing a page
/// shows - the month of «Смены», its report - is touched.
class _UserDetailsDialogState extends State<UserDetailsDialog> {
  static const _payableFill = Color(0xFF4C1D95);
  static const _payableSoft = Color(0xFFDDD6FE);

  late DateTime _month;
  late DateTime _day;

  PayrollRow? _row;
  List<SalaryDeduction> _deductions = const [];
  bool _payrollLoading = true;
  bool _payrollFailed = false;
  int _payrollGeneration = 0;

  ShiftScheduleDay? _scheduleDay;
  List<DriverAssignment> _trips = const [];
  bool _dayLoading = true;
  bool _dayFailed = false;
  bool _tripsFailed = false;
  int _dayGeneration = 0;

  bool _busy = false;

  AppController get controller => widget.controller;
  AppUser get user => widget.user;
  bool get _driver => user.kind == AccountKind.driver;
  bool get _worker => user.active && user.roles.contains('worker');
  String get _monthKey => dateOnly(_month).substring(0, 7);

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _day = DateTime(now.year, now.month, now.day);
    _loadPayroll();
    _loadDay();
  }

  Future<void> _loadPayroll() async {
    final generation = ++_payrollGeneration;
    setState(() {
      _payrollLoading = true;
      _payrollFailed = false;
    });
    final token = controller.token;
    try {
      final report = await controller.repository.getPayrollReport(
        token!,
        from: _month,
        to: DateTime(_month.year, _month.month + 1, 0),
        userId: user.id,
      );
      var taken = const <SalaryDeduction>[];
      try {
        taken = (await controller.repository.getSalaryDeductions(
          token,
          _monthKey,
        )).where((item) => item.userId == user.id).toList(growable: false);
      } on RepositoryException catch (exception) {
        // A server from before deductions has none to list.
        if (exception.statusCode != 404) rethrow;
      }
      if (!mounted || generation != _payrollGeneration) return;
      setState(() {
        _row = report.items.where((row) => row.userId == user.id).firstOrNull;
        _deductions = taken;
        _payrollLoading = false;
      });
    } catch (_) {
      if (!mounted || generation != _payrollGeneration) return;
      setState(() {
        _row = null;
        _deductions = const [];
        _payrollLoading = false;
        _payrollFailed = true;
      });
    }
  }

  Future<void> _loadDay() async {
    final generation = ++_dayGeneration;
    setState(() {
      _dayLoading = true;
      _dayFailed = false;
      _tripsFailed = false;
    });
    final token = controller.token;
    final repository = controller.repository;
    ShiftScheduleDay? scheduleDay;
    var trips = const <DriverAssignment>[];
    var tripsFailed = false;
    try {
      if (!_driver) {
        final schedule = await repository.getShiftSchedule(
          token!,
          from: _day,
          days: 1,
          userId: user.id,
        );
        scheduleDay = schedule.items.firstOrNull;
      }
      try {
        trips = _driver
            ? (await repository.getDriverAssignments(
                token!,
                from: _day,
                to: _day,
                driverUserId: user.id,
              )).items
            : await repository.getPassengerTrips(
                token!,
                userId: user.id,
                from: _day,
                to: _day,
              );
      } on RepositoryException {
        // The shift is still worth showing without the transport.
        tripsFailed = true;
      }
      if (!mounted || generation != _dayGeneration) return;
      setState(() {
        _scheduleDay = scheduleDay;
        _trips = trips
            .where((trip) => trip.status != DriverAssignmentStatus.cancelled)
            .toList(growable: false);
        _tripsFailed = tripsFailed;
        _dayLoading = false;
      });
    } catch (_) {
      if (!mounted || generation != _dayGeneration) return;
      setState(() {
        _scheduleDay = null;
        _trips = const [];
        _dayLoading = false;
        _dayFailed = true;
      });
    }
  }

  void _changeMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
    _loadPayroll();
  }

  /// Any month at once, in the dialog the other salary screens choose a
  /// month in; the arrows go on stepping by one.
  Future<void> _pickMonth() async {
    final picked = await showPaymentMonthPicker(
      context,
      initialMonth: _month,
      firstMonth: DateTime(2020),
      title: S.of(context).detailsSalaryMonth,
    );
    if (picked == null || !mounted) return;
    final month = DateTime(picked.year, picked.month);
    if (month == _month) return;
    setState(() => _month = month);
    _loadPayroll();
  }

  Future<void> _pickDay() async {
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 366)),
    );
    if (picked == null || !mounted) return;
    setState(() => _day = DateTime(picked.year, picked.month, picked.day));
    await _loadDay();
  }

  /// Takes money off the salary of the month on screen, or with [addition]
  /// adds money to it.
  Future<void> _deduct({bool addition = false}) async {
    final row = _row;
    if (row == null) return;
    final saved = await showSalaryDeductionDialog(
      context,
      controller,
      row: row,
      month: _monthKey,
      addition: addition,
    );
    if (!saved || !mounted) return;
    await _loadPayroll();
    if (!mounted) return;
    final s = S.of(context);
    showMessage(context, addition ? s.additionSaved : s.deductionSaved);
  }

  Future<void> _cancelDeduction(SalaryDeduction deduction) async {
    final confirmed = await confirmSalaryDeductionCancel(
      context,
      deduction,
      confirmLabel: S.of(context).detailsReturn,
      confirmKey: const ValueKey('user-details-return-confirm'),
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final success = await controller.cancelSalaryDeduction(deduction);
    if (!mounted) return;
    setState(() => _busy = false);
    if (success) await _loadPayroll();
    if (!mounted) return;
    final s = S.of(context);
    showMessage(
      context,
      success
          ? (deduction.isAddition ? s.additionCancelled : s.deductionCancelled)
          : controller.error ??
                (deduction.isAddition
                    ? s.additionCancelFailed
                    : s.deductionCancelFailed),
    );
  }

  Future<void> _assignOvertime() async {
    final saved = await showOvertimeAssignDialog(
      context,
      controller,
      worker: user,
      workDate: _day,
    );
    if (!saved || !mounted) return;
    // The overtime changes both the pay of the month and the day.
    await Future.wait([_loadPayroll(), _loadDay()]);
  }

  /// The buttons wait while a file is prepared and saved.
  Future<void> _whileBusy(Future<void> Function() work) async {
    setState(() => _busy = true);
    try {
      await work();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadPayrollPdf() => _whileBusy(
    () => saveUserPayrollPdf(
      context,
      controller,
      userId: user.id,
      login: user.login,
      month: _month,
    ),
  );

  Future<void> _downloadShiftsPdf() => _whileBusy(
    () =>
        saveShiftSchedulePdf(context, controller, worker: user, month: _month),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final line = Divider(height: 1, color: colors.outlineVariant);

    final content = Padding(
      padding: wide
          ? const EdgeInsets.fromLTRB(24, 20, 24, 24)
          : const EdgeInsets.fromLTRB(16, 18, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _salary(context, wide),
          const SizedBox(height: 22),
          _daySections(context, wide),
          if (_deductions.isNotEmpty) ...[
            const SizedBox(height: 22),
            _deductionList(context, wide),
          ],
          SizedBox(height: wide ? 14 : 22),
          _payable(context, wide),
        ],
      ),
    );

    if (!wide) {
      return Dialog.fullscreen(
        key: const ValueKey('user-details-dialog'),
        backgroundColor: colors.surface,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(context, wide),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _monthSwitcher(context, wide),
              ),
              line,
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      content,
                      line,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                        child: _actions(context, wide),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Dialog(
      key: const ValueKey('user-details-dialog'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: theme.brightness == Brightness.dark
            ? BorderSide(color: colors.outlineVariant)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The switcher stands beside the name, at the right edge.
            _header(context, wide, trailing: _monthSwitcher(context, wide)),
            line,
            Flexible(child: SingleChildScrollView(child: content)),
            line,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: _actions(context, wide),
            ),
          ],
        ),
      ),
    );
  }

  /// The person, with [trailing] between the name and the close button.
  Widget _header(BuildContext context, bool wide, {Widget? trailing}) {
    final colors = Theme.of(context).colorScheme;
    final details = [
      widget.roleLabel,
      user.workplaceName,
      if (_driver)
        user.fixedMonthlySalaryLabel
      else if (!user.isAdmin)
        user.hourlyRateLabel,
    ].whereType<String>().where((part) => part.isNotEmpty).join(' · ');
    return Padding(
      padding: wide
          ? const EdgeInsets.fromLTRB(24, 20, 16, 16)
          : const EdgeInsets.fromLTRB(16, 16, 8, 14),
      child: Row(
        children: [
          CircleAvatar(
            radius: wide ? 24 : 22,
            backgroundColor: colors.primaryContainer,
            foregroundColor: colors.onPrimaryContainer,
            child: Text(
              user.initials,
              style: TextStyle(
                fontSize: wide ? 17 : 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(width: wide ? 14 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName,
                  key: const ValueKey('user-details-name'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: wide ? 20 : 18,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  details,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 16 / 13,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 16), trailing],
          const SizedBox(width: 8),
          IconButton(
            key: const ValueKey('user-details-close'),
            tooltip: S.of(context).m90,
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.close_rounded, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _monthSwitcher(BuildContext context, bool wide) {
    final colors = Theme.of(context).colorScheme;
    final label = InkWell(
      key: const ValueKey('user-details-month-pick'),
      borderRadius: BorderRadius.circular(10),
      onTap: _pickMonth,
      child: SizedBox(
        height: 44,
        child: Center(
          child: Text(
            adminMonthLabel(_month),
            key: const ValueKey('user-details-month'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.onSurface,
            ),
          ),
        ),
      ),
    );
    Widget arrow(String key, String tooltip, IconData icon, int delta) =>
        IconButton(
          key: ValueKey(key),
          tooltip: tooltip,
          onPressed: () => _changeMonth(delta),
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          padding: EdgeInsets.zero,
          style: IconButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: Icon(icon, size: 22, color: colors.onSurface),
        );
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: wide ? MainAxisSize.min : MainAxisSize.max,
        children: [
          arrow(
            'user-details-prev',
            S.of(context).m224,
            Icons.chevron_left_rounded,
            -1,
          ),
          if (wide)
            SizedBox(width: 158, child: label)
          else
            Expanded(child: label),
          arrow(
            'user-details-next',
            S.of(context).m225,
            Icons.chevron_right_rounded,
            1,
          ),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, String text) => Text(
    text.toUpperCase(),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
      letterSpacing: .5,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );

  BoxDecoration _box(BuildContext context) => BoxDecoration(
    border: Border.all(
      color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .7),
    ),
    borderRadius: BorderRadius.circular(16),
  );

  /// What stands in place of a block while it is read, or when it was not.
  Widget _pending(
    BuildContext context, {
    required bool failed,
    required VoidCallback onRetry,
    double height = 96,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: height,
      decoration: _box(context),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: failed
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    S.of(context).detailsLoadFailed,
                    style: TextStyle(fontSize: 14, color: colors.error),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(onPressed: onRetry, child: Text(S.of(context).m606)),
              ],
            )
          : const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
    );
  }

  Widget _salary(BuildContext context, bool wide) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final row = _row;
    final Widget body;
    if (_payrollLoading || _payrollFailed || row == null) {
      body = _payrollLoading || _payrollFailed
          ? _pending(context, failed: _payrollFailed, onRetry: _loadPayroll)
          : Container(
              height: 96,
              decoration: _box(context),
              alignment: Alignment.center,
              child: Text(
                '—',
                style: TextStyle(fontSize: 20, color: colors.onSurfaceVariant),
              ),
            );
    } else {
      final withheld =
          row.housingDeductionMinor +
          row.salaryDeductionMinor +
          row.advanceDeductionMinor;
      final cards = [
        if (!row.isDriver)
          _SalaryCard(
            icon: Icons.calendar_today_outlined,
            tint: const Color(0xFFD97706),
            label: s.detailsPlan,
            value: '${formatKc(row.plannedIncomeMinor)} Kč',
            note: s.m291(
              row.plannedShiftCount,
              formatWorkedMinutes(row.plannedMinutes),
            ),
            showIcon: wide,
          ),
        _SalaryCard(
          icon: Icons.check_circle_outline_rounded,
          tint: const Color(0xFF0F766E),
          label: s.detailsAccrued,
          value: '${formatKc(row.workerGrossBeforeHousingMinor)} Kč',
          note: row.isDriver
              ? s.m292
              : s.m291(
                  row.accrued.totalShiftCount,
                  formatWorkedMinutes(row.accrued.totalMinutes),
                ),
          showIcon: wide,
        ),
        if (!row.isDriver)
          _SalaryCard(
            icon: Icons.more_time_rounded,
            tint: const Color(0xFF6D28D9),
            label: s.adminOvertime,
            value: '${formatKc(row.overtime.workerGrossIncomeMinor)} Kč',
            note: s.m205(
              row.overtime.assignmentCount,
              formatWorkedMinutes(row.overtime.minutes),
            ),
            showIcon: wide,
          ),
        _SalaryCard(
          icon: Icons.remove_circle_outline_rounded,
          tint: colors.error,
          label: s.detailsWithheld,
          value: withheld > 0 ? '−${formatKc(withheld)} Kč' : '0 Kč',
          valueColor: withheld > 0 ? colors.error : null,
          note: [
            if (row.housingDeductionMinor > 0)
              s.detailsHousing(formatKc(row.housingDeductionMinor)),
            if (row.salaryDeductionMinor > 0)
              s.detailsDeductions(formatKc(row.salaryDeductionMinor)),
            if (row.advanceDeductionMinor > 0)
              s.detailsAdvance(formatKc(row.advanceDeductionMinor)),
          ].join(' · '),
          showIcon: wide,
        ),
        // What an administrator added on top, with the reasons given.
        if (row.salaryAdditionMinor > 0)
          _SalaryCard(
            icon: Icons.add_circle_outline_rounded,
            tint: salaryAdditionColor(context),
            label: s.detailsAdded,
            value: '+${formatKc(row.salaryAdditionMinor)} Kč',
            valueColor: salaryAdditionColor(context),
            note: [
              for (final item in row.salaryAdditions)
                if (item.comment.isNotEmpty) item.comment,
            ].join(' · '),
            showIcon: wide,
          ),
      ];
      final perRow = wide ? cards.length : 2;
      final gap = wide ? 12.0 : 10.0;
      body = Column(
        children: [
          for (var start = 0; start < cards.length; start += perRow) ...[
            if (start > 0) SizedBox(height: gap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var index = start; index < start + perRow; index++) ...[
                    if (index > start) SizedBox(width: gap),
                    Expanded(
                      child: index < cards.length
                          ? cards[index]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    }
    return Column(
      key: const ValueKey('user-details-salary'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(context, s.detailsSalaryMonth),
        const SizedBox(height: 10),
        body,
      ],
    );
  }

  String _dayLabel(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final today =
        _day.year == now.year && _day.month == now.month && _day.day == now.day;
    return today
        ? S.of(context).detailsToday(DateFormat('d MMMM', locale).format(_day))
        : DateFormat('EEE, d MMMM yyyy', locale).format(_day);
  }

  Widget _dayField(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: colors.outlineVariant),
    );
    return Material(
      color: colors.surface,
      shape: shape,
      child: InkWell(
        key: const ValueKey('user-details-day'),
        customBorder: shape,
        onTap: _pickDay,
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _dayLabel(context),
                    key: const ValueKey('user-details-day-label'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                Icon(
                  Icons.expand_more_rounded,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _daySections(BuildContext context, bool wide) {
    final s = S.of(context);
    if (_driver) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading(context, s.detailsDriverTrips),
          const SizedBox(height: 10),
          _dayField(context),
          const SizedBox(height: 10),
          _tripList(context),
        ],
      );
    }
    final shift = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(context, s.tripColumnShift),
        const SizedBox(height: 10),
        _dayField(context),
        const SizedBox(height: 10),
        _shiftBox(context),
      ],
    );
    final rides = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(context, s.detailsRides),
        const SizedBox(height: 10),
        _tripList(context),
      ],
    );
    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: shift),
              const SizedBox(width: 24),
              Expanded(child: rides),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [shift, const SizedBox(height: 22), rides],
          );
  }

  Widget _shiftBox(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    if (_dayLoading || _dayFailed) {
      return _pending(
        context,
        failed: _dayFailed,
        onRetry: _loadDay,
        height: 142,
      );
    }
    final day = _scheduleDay;
    final shift = day?.workedShift;
    final String shiftText;
    if (shift != null) {
      shiftText = '${shift.name} · ${shift.scheduleLabel}';
    } else if (day?.isNoShow == true) {
      shiftText = s.noShow;
    } else if (day?.absenceReason == 'sick_leave') {
      shiftText = s.sickLeave;
    } else if (day?.commonDayOff case final off?) {
      shiftText = s.commonDayOffLine(
        off.name,
        off.isPaid ? s.commonDayOffPaid : s.commonDayOffUnpaid,
      );
    } else {
      shiftText = s.m276;
    }
    final overtime = day?.overtimeMinutes ?? 0;
    final before = day?.overtimeBeforeMinutes ?? 0;
    final overtimeText = day == null || overtime <= 0
        ? '—'
        : [
            formatWorkedMinutes(overtime),
            if (before > 0 && day.displayedStartClock != null)
              s.detailsFrom(day.displayedStartClock!),
            if (overtime > before && day.displayedEndClock != null)
              s.detailsUntil(day.displayedEndClock!),
          ].join(' · ');
    final lunchText = day == null || shift == null || day.breakMinutes <= 0
        ? '—'
        : s.detailsLunchValue(
            day.breakMinutes,
            formatWorkedMinutes(day.paidMinutes),
          );
    Widget line(
      String label,
      String value, {
      bool strong = false,
      Color? color,
    }) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 14, color: colors.onSurfaceVariant),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: strong ? FontWeight.w600 : FontWeight.w500,
                color: color ?? colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
    final divider = Divider(
      height: 1,
      color: colors.outlineVariant.withValues(alpha: .7),
    );
    return Container(
      key: const ValueKey('user-details-shift'),
      decoration: _box(context),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          line(s.tripColumnShift, shiftText, strong: true),
          divider,
          line(s.extraBreakResultLunch, lunchText),
          divider,
          line(
            s.adminOvertime,
            overtimeText,
            color: overtime > 0 ? colors.primary : null,
          ),
        ],
      ),
    );
  }

  Widget _tripList(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    if (_dayLoading || _dayFailed || _tripsFailed) {
      return _pending(
        context,
        failed: _dayFailed || _tripsFailed,
        onRetry: _loadDay,
        height: 64,
      );
    }
    if (_trips.isEmpty) {
      return Container(
        key: const ValueKey('user-details-no-rides'),
        constraints: const BoxConstraints(minHeight: 64),
        decoration: _box(context),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Text(
          _driver ? s.detailsNoTrips : s.detailsNoRides,
          style: TextStyle(fontSize: 14, color: colors.onSurfaceVariant),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final trip in _trips) ...[
          if (trip != _trips.first) const SizedBox(height: 10),
          _tripRow(context, trip),
        ],
      ],
    );
  }

  Widget _tripRow(BuildContext context, DriverAssignment trip) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final stop = trip.myStop;
    final String time;
    final List<String> details;
    if (_driver) {
      time = trip.clockLabel(trip.departureDateTime);
      details = [trip.routeLabel, trip.vehicleLabel];
    } else {
      // To work: when the bus is at the person's stop. Back: when it leaves
      // the workplace.
      time = trip.inbound
          ? trip.clockLabel(
              trip.arrivalAtStop(trip.myStopId) ?? trip.departureDateTime,
            )
          : trip.clockLabel(trip.workplaceTime);
      details = [
        if (stop != null)
          trip.inbound
              ? s.detailsRideStop(stop.name)
              : s.detailsRideToStop(stop.name),
        trip.routeLabel,
        s.detailsRideDriver(trip.driverName),
      ];
    }
    return Container(
      key: ValueKey('user-details-trip-${trip.id}'),
      constraints: const BoxConstraints(minHeight: 64),
      decoration: _box(context),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              trip.inbound
                  ? Icons.arrow_forward_rounded
                  : Icons.arrow_back_rounded,
              size: 18,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${trip.inbound ? s.transportInbound : s.transportOutbound} · $time',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  details.where((part) => part.trim().isNotEmpty).join(' · '),
                  style: TextStyle(
                    fontSize: 13,
                    height: 17 / 13,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _deductionList(BuildContext context, bool wide) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).languageCode;
    Widget item(SalaryDeduction deduction) {
      final muted = deduction.isCancelled;
      final created = deduction.createdDateTime;
      final amount = Text(
        '${deduction.isAddition ? '+' : '−'}${formatKc(deduction.amountMinor)} Kč',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: muted
              ? colors.onSurfaceVariant
              : deduction.isAddition
              ? salaryAdditionColor(context)
              : colors.error,
          decoration: muted ? TextDecoration.lineThrough : null,
        ),
      );
      final comment = Text(
        deduction.comment,
        style: TextStyle(
          fontSize: 14,
          height: 18 / 14,
          color: muted ? colors.onSurfaceVariant : colors.onSurface,
        ),
      );
      final meta = Text(
        [
          if (created != null) DateFormat('d MMMM', locale).format(created),
          deduction.createdByName,
        ].whereType<String>().join(' · '),
        style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
      );
      final back = deduction.cancellable && !muted
          ? TextButton(
              key: ValueKey('user-details-return-${deduction.id}'),
              onPressed: _busy ? null : () => _cancelDeduction(deduction),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(s.detailsReturn),
            )
          : null;
      return Padding(
        key: ValueKey('user-details-deduction-${deduction.id}'),
        padding: wide
            ? const EdgeInsets.fromLTRB(14, 4, 6, 4)
            : const EdgeInsets.fromLTRB(14, 12, 6, 6),
        child: wide
            ? ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  children: [
                    amount,
                    const SizedBox(width: 12),
                    Expanded(child: comment),
                    const SizedBox(width: 12),
                    meta,
                    if (back != null) back else const SizedBox(width: 8),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        amount,
                        const SizedBox(width: 10),
                        Expanded(child: comment),
                      ],
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Row(
                      children: [
                        Expanded(child: meta),
                        ?back,
                      ],
                    ),
                  ),
                ],
              ),
      );
    }

    return Column(
      key: const ValueKey('user-details-deductions'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(
          context,
          _deductions.any((item) => item.isAddition)
              ? s.adjustmentsFor(adminMonthName(_month))
              : s.deductionsFor(adminMonthName(_month)),
        ),
        const SizedBox(height: 10),
        DecoratedBox(
          decoration: _box(context),
          child: Column(
            children: [
              for (final deduction in _deductions) ...[
                if (deduction != _deductions.first)
                  Divider(
                    height: 1,
                    color: colors.outlineVariant.withValues(alpha: .7),
                  ),
                item(deduction),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _payable(BuildContext context, bool wide) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final row = _row;
    final amount = row == null || _payrollLoading
        ? '—'
        : '${formatKc(row.workerTotalIncomeMinor)} Kč';
    if (!wide) {
      return Container(
        decoration: BoxDecoration(
          color: _payableFill,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                s.detailsPayable.toUpperCase(),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .5,
                  color: _payableSoft,
                ),
              ),
            ),
            Text(
              amount,
              key: const ValueKey('user-details-payable'),
              style: const TextStyle(
                fontSize: 22,
                height: 26 / 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _heading(context, s.detailsPayable),
        const SizedBox(height: 6),
        Text(
          amount,
          key: const ValueKey('user-details-payable'),
          style: TextStyle(
            fontSize: 22,
            height: 26 / 22,
            fontWeight: FontWeight.w800,
            color: colors.primary,
          ),
        ),
      ],
    );
  }

  Widget _actions(BuildContext context, bool wide) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    const text = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
    final canDeduct =
        !_busy &&
        !_payrollLoading &&
        _row != null &&
        salaryDeductionMonthOpen(_month);
    final deduct = OutlinedButton.icon(
      key: const ValueKey('user-details-deduct'),
      onPressed: canDeduct ? _deduct : null,
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.error,
        side: canDeduct
            ? BorderSide(color: colors.error.withValues(alpha: .4))
            : null,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: shape,
        textStyle: text,
      ),
      icon: const Icon(Icons.remove_circle_outline_rounded, size: 18),
      label: Text(s.deductionAction),
    );
    final addColor = salaryAdditionColor(context);
    final add = OutlinedButton.icon(
      key: const ValueKey('user-details-add'),
      onPressed: canDeduct ? () => _deduct(addition: true) : null,
      style: OutlinedButton.styleFrom(
        foregroundColor: addColor,
        side: canDeduct
            ? BorderSide(color: addColor.withValues(alpha: .4))
            : null,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: shape,
        textStyle: text,
      ),
      icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
      label: Text(s.additionAction),
    );
    final overtime = _worker
        ? FilledButton.icon(
            key: const ValueKey('user-details-overtime'),
            onPressed: _busy ? null : _assignOvertime,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: shape,
              textStyle: text,
            ),
            icon: const Icon(Icons.more_time_rounded, size: 18),
            label: Text(s.m309),
          )
        : null;
    Widget file(String key, String label, VoidCallback onPressed) =>
        OutlinedButton.icon(
          key: ValueKey(key),
          onPressed: _busy ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.onSurface,
            side: BorderSide(color: colors.outlineVariant),
            minimumSize: const Size(0, 48),
            padding: EdgeInsets.symmetric(horizontal: wide ? 16 : 12),
            shape: shape,
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          icon: const Icon(Icons.file_download_outlined, size: 18),
          label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        );
    final payrollPdf = file(
      'user-details-payroll-pdf',
      s.detailsPayrollPdf,
      _downloadPayrollPdf,
    );
    final shiftsPdf = _driver
        ? null
        : file(
            'user-details-shifts-pdf',
            s.detailsShiftsPdf,
            _downloadShiftsPdf,
          );
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (overtime != null) ...[overtime, const SizedBox(height: 10)],
          deduct,
          const SizedBox(height: 10),
          add,
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: payrollPdf),
              if (shiftsPdf != null) ...[
                const SizedBox(width: 10),
                Expanded(child: shiftsPdf),
              ],
            ],
          ),
        ],
      );
    }
    // The files stand apart from the actions, at the other edge; under them
    // where both groups do not fit in one row.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 12,
      runSpacing: 10,
      children: [
        Wrap(spacing: 12, runSpacing: 10, children: [deduct, add, ?overtime]),
        Wrap(spacing: 12, runSpacing: 10, children: [payrollPdf, ?shiftsPdf]),
      ],
    );
  }
}

/// One figure of the salary: what it is, the amount and what it is made of.
class _SalaryCard extends StatelessWidget {
  const _SalaryCard({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
    required this.note,
    required this.showIcon,
    this.valueColor,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;
  final String note;

  /// The badge with the icon is drawn where there is room for it.
  final bool showIcon;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: colors.onSurfaceVariant,
      ),
    );
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant.withValues(alpha: .7)),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: EdgeInsets.all(showIcon ? 14 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showIcon)
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 16, color: tint),
                ),
                const SizedBox(width: 8),
                Expanded(child: name),
              ],
            )
          else
            name,
          SizedBox(height: showIcon ? 6 : 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: showIcon ? 20 : 18,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: valueColor ?? colors.onSurface,
              ),
            ),
          ),
          SizedBox(height: showIcon ? 6 : 5),
          Text(
            note,
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
