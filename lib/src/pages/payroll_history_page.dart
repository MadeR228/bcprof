import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../localization/app_localizations.dart';
import '../models/models.dart';
import '../widgets/page_widgets.dart';
import '../widgets/payment_timing.dart';
import '../widgets/theme/surface_theme.dart';

/// Own reports stay local to this route; browsing history never changes home pay.
class PayrollHistoryPage extends StatefulWidget {
  const PayrollHistoryPage({super.key, required this.controller});
  final AppController controller;
  @override
  State<PayrollHistoryPage> createState() => _PayrollHistoryPageState();
}

class _PayrollHistoryPageState extends State<PayrollHistoryPage> {
  late final String? _userId;
  late String? _currentWorkplaceId;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month - 1);
  PayrollReport? _report;
  bool _loading = true;
  String? _error;
  int _generation = 0;
  bool get _sameUser =>
      mounted &&
      widget.controller.currentUser?.id == _userId &&
      widget.controller.activeExperienceKind == AccountKind.worker;

  @override
  void initState() {
    super.initState();
    _userId = widget.controller.currentUser?.id;
    _currentWorkplaceId = widget.controller.currentUser?.workplaceId;
    widget.controller.addListener(_checkSession);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _checkSession() {
    if (!_sameUser) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      });
      return;
    }
    final workplaceId = widget.controller.currentUser?.workplaceId;
    if (_currentWorkplaceId != workplaceId) {
      _currentWorkplaceId = workplaceId;
      _load();
    }
  }

  @override
  void dispose() {
    _generation++;
    widget.controller.removeListener(_checkSession);
    super.dispose();
  }

  Future<void> _load() async {
    final token = widget.controller.token;
    if (!_sameUser || token == null) return;
    final generation = ++_generation;
    bool valid() =>
        _sameUser &&
        generation == _generation &&
        token == widget.controller.token;
    setState(() {
      _loading = true;
      _error = null;
      _report = null;
    });
    try {
      final report = await widget.controller.repository.getMyPayrollReport(
        token,
        from: _month,
        to: DateTime(_month.year, _month.month + 1, 0),
      );
      if (valid()) setState(() => _report = report);
    } on RepositoryException catch (error) {
      if (valid()) setState(() => _error = error.message);
    } catch (_) {
      if (valid()) {
        setState(() => _error = S.of(context).payrollHistoryLoadFailed);
      }
    } finally {
      if (valid()) setState(() => _loading = false);
    }
  }

  Future<void> _selectMonth(DateTime month) async {
    setState(() => _month = month);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!_sameUser) return const SizedBox.shrink();
    final s = S.of(context);
    final row = _report?.items
        .where((item) => item.userId == _userId)
        .firstOrNull;
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    final paymentDate =
        currentWorkplacePaymentDates(
              _report?.paymentDates ?? const [],
              _currentWorkplaceId,
            )
            .where(
              (date) => date.salaryMonth == dateOnly(_month).substring(0, 7),
            )
            .firstOrNull;
    return Theme(
      data: compactSurfaceTheme(Theme.of(context)),
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.payrollHistory, style: const TextStyle(fontSize: 18)),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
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
                          onPressed:
                              _loading ||
                                  _month.year <= 1900 && _month.month == 1
                              ? null
                              : () => _selectMonth(
                                  DateTime(_month.year, _month.month - 1),
                                ),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const ValueKey('payroll-history-month'),
                            icon: const Icon(Icons.calendar_month_outlined),
                            label: Text(
                              paymentMonthLabel(
                                context,
                                dateOnly(_month).substring(0, 7),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            onPressed: _loading
                                ? null
                                : () async {
                                    final month = await showPaymentMonthPicker(
                                      context,
                                      initialMonth: _month,
                                      firstMonth: DateTime(1900),
                                      lastMonth: currentMonth,
                                      title: s.payrollReportMonth,
                                    );
                                    if (month != null && _sameUser) {
                                      await _selectMonth(month);
                                    }
                                  },
                          ),
                        ),
                        IconButton(
                          tooltip: s.m225,
                          onPressed: _loading || !_month.isBefore(currentMonth)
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
                            icon: const Icon(Icons.refresh),
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).refreshIndicatorSemanticLabel,
                            onPressed: _load,
                          ),
                        ),
                      ),
                    if (!_loading && _error == null && row == null)
                      Text(s.m227),
                    if (row != null) ...[
                      MetricCard(
                        key: const ValueKey('payroll-history-total'),
                        icon: Icons.payments_outlined,
                        value:
                            '${formatKc(row.workerGrossBeforeHousingMinor)} Kč',
                        deduction: row.housingDeductionMinor > 0
                            ? s.m201(formatKc(row.housingDeductionMinor))
                            : null,
                        deductions: [
                          // Without a reason: the list below names it.
                          if (row.salaryDeductionMinor > 0)
                            '${formatKc(row.salaryDeductionMinor)} Kč',
                          if (row.advanceDeductionMinor > 0)
                            '${formatKc(row.advanceDeductionMinor)} Kč · ${s.advance}',
                        ],
                        additions: [
                          if (row.salaryAdditionMinor > 0)
                            '${formatKc(row.salaryAdditionMinor)} Kč',
                        ],
                        label: s.m202(formatKc(row.workerTotalIncomeMinor)),
                        note: s.payrollHistoryShifts(
                          row.accrued.totalShiftCount,
                          formatWorkedMinutes(row.accrued.totalMinutes),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Card(
                        child: Column(
                          children: [
                            ListTile(
                              title: Text(s.payrollShiftEarnings),
                              subtitle: Text(
                                '${formatKc(row.accrued.grossIncomeMinor)} Kč',
                              ),
                            ),
                            ListTile(
                              title: Text(s.m218),
                              subtitle: Text(
                                '${formatKc(row.overtime.workerGrossIncomeMinor)} Kč · ${formatWorkedMinutes(row.overtime.minutes)}',
                              ),
                            ),
                            ListTile(
                              title: Text(s.m490),
                              subtitle: Text(
                                '−${formatKc(row.housingDeductionMinor)} Kč',
                              ),
                            ),
                            // Each deduction with its day and what it was
                            // taken for; the sum alone where a server does
                            // not list them.
                            for (final item in row.salaryDeductions)
                              ListTile(
                                key: ValueKey(
                                  'payroll-history-deducted-${row.salaryDeductions.indexOf(item)}',
                                ),
                                title: Text(s.deductionByAdmin),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '−${formatKc(item.amountMinor)} Kč',
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.error,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      [
                                        if (DateTime.tryParse(item.deductedOn)
                                            case final day?)
                                          MaterialLocalizations.of(
                                            context,
                                          ).formatMediumDate(day),
                                        if (item.comment.isNotEmpty)
                                          item.comment,
                                      ].join(' · '),
                                    ),
                                  ],
                                ),
                              ),
                            if (row.salaryDeductions.isEmpty &&
                                row.salaryDeductionMinor > 0)
                              ListTile(
                                key: const ValueKey('payroll-history-deducted'),
                                title: Text(s.deductionByAdmin),
                                subtitle: Text(
                                  '−${formatKc(row.salaryDeductionMinor)} Kč',
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            // Each addition the same way, in the colour of
                            // a gain.
                            for (final item in row.salaryAdditions)
                              ListTile(
                                key: ValueKey(
                                  'payroll-history-added-${row.salaryAdditions.indexOf(item)}',
                                ),
                                title: Text(s.additionByAdmin),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '+${formatKc(item.amountMinor)} Kč',
                                      style: TextStyle(
                                        color: salaryAdditionColor(context),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      [
                                        if (DateTime.tryParse(item.deductedOn)
                                            case final day?)
                                          MaterialLocalizations.of(
                                            context,
                                          ).formatMediumDate(day),
                                        if (item.comment.isNotEmpty)
                                          item.comment,
                                      ].join(' · '),
                                    ),
                                  ],
                                ),
                              ),
                            ListTile(
                              title: Text(s.advanceTaken),
                              subtitle: Text(
                                '−${formatKc(row.advanceDeductionMinor)} Kč',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (paymentDate case final date?)
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.event_available_outlined),
                            title: Text(
                              date.workplaceName ?? s.salaryPaymentTitle,
                            ),
                            subtitle: Text(
                              s.overtimePaymentLabel(
                                MaterialLocalizations.of(
                                  context,
                                ).formatMediumDate(
                                  DateTime.parse(date.paymentOn),
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      DeferredOvertimeCard(items: row.deferredOvertime),
                      const SizedBox(height: 8),
                      Text(
                        s.payrollHistoryHint,
                        style: Theme.of(context).textTheme.bodySmall,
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
