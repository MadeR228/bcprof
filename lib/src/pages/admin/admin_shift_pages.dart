import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../api/api_repository.dart';
import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../widgets/admin/admin_components.dart';
import '../../widgets/admin/admin_mobile.dart';
import '../../widgets/page_widgets.dart';
import '../../widgets/payment_timing.dart';

class AdminShiftsPage extends StatefulWidget {
  const AdminShiftsPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<AdminShiftsPage> createState() => _AdminShiftsPageState();
}

class _AdminShiftsPageState extends State<AdminShiftsPage> {
  int _section = 0;
  String _typeQuery = '';
  late DateTime _month;
  final _payrollSearchController = TextEditingController();
  final _overtimeSearchController = TextEditingController();
  String _payrollQuery = '';
  String _overtimeQuery = '';
  String? _salaryWorkplaceId;
  String? _workerId;
  ShiftSchedule? _preview;
  int _requestDecisionsRevision = 0;

  void _onRequestDecisionChanged() {
    final controller = widget.controller;
    if (controller.actionLoading ||
        _requestDecisionsRevision == controller.requestDecisionsRevision) {
      return;
    }
    _requestDecisionsRevision = controller.requestDecisionsRevision;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _reloadPayroll();
      if (!mounted) return;
      final worker = _workers.where((user) => user.id == _workerId).firstOrNull;
      if (worker != null) await _reloadSelectedSchedule(worker);
    });
  }

  List<AppUser> get _workers => widget.controller.users
      .where(
        (user) => user.active && !user.isAdmin && user.roles.contains('worker'),
      )
      .toList(growable: false);

  Iterable<AppUser> _searchWorkers(TextEditingValue value) {
    final query = value.text.trim().toLowerCase();
    if (query.isEmpty) return _workers;
    return _workers.where(
      (worker) => <String?>[
        worker.displayName,
        worker.login,
        worker.workplaceName,
        worker.city,
        worker.phone,
        worker.email,
        worker.address,
      ].whereType<String>().any((field) => field.toLowerCase().contains(query)),
    );
  }

  List<PayrollRow> _filteredPayrollRows(PayrollReport report) {
    final query = _payrollQuery.trim().toLowerCase();
    if (query.isEmpty) return const [];
    return report.items
        .where((row) {
          final user = widget.controller.users
              .where((item) => item.id == row.userId)
              .firstOrNull;
          return <String?>[
            row.userName,
            user?.login,
            user?.workplaceName,
            user?.routeName,
            user?.city,
            user?.phone,
            user?.email,
            user?.address,
          ].whereType<String>().any(
            (field) => field.toLowerCase().contains(query),
          );
        })
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _requestDecisionsRevision = widget.controller.requestDecisionsRevision;
    widget.controller.addListener(_onRequestDecisionChanged);
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _reloadPayroll();
      if (!mounted || _workers.isEmpty) return;
      await _selectWorker(_workers.first.id);
    });
  }

  @override
  void didUpdateWidget(covariant AdminShiftsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onRequestDecisionChanged);
      _requestDecisionsRevision = widget.controller.requestDecisionsRevision;
      widget.controller.addListener(_onRequestDecisionChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onRequestDecisionChanged);
    _payrollSearchController.dispose();
    _overtimeSearchController.dispose();
    super.dispose();
  }

  Future<void> _reloadPayroll() async {
    final from = _month;
    final to = DateTime(_month.year, _month.month + 1, 0);
    await widget.controller.loadPayrollReport(from: from, to: to);
    await widget.controller.loadOvertimeAssignments(from: from, to: to);
  }

  Future<void> _setSalaryPaymentDate() async {
    final month = dateOnly(_month).substring(0, 7);
    final current = widget.controller.payrollReport?.paymentDates
        .where(
          (date) =>
              date.salaryMonth == month &&
              date.workplaceId == _salaryWorkplaceId,
        )
        .firstOrNull;
    final first = DateTime(_month.year, _month.month + 1);
    final selected = await showDatePicker(
      context: context,
      helpText: S
          .of(context)
          .salaryPaymentFor(paymentMonthLabel(context, month)),
      initialDate: current == null
          ? DateTime(first.year, first.month, 17)
          : DateTime.parse(current.paymentOn),
      firstDate: first,
      lastDate: DateTime(2200, 12, 31),
    );
    if (selected == null || !mounted) return;
    if (await widget.controller.setSalaryPaymentDate(
      month,
      selected,
      workplaceId: _salaryWorkplaceId,
    )) {
      await _reloadPayroll();
    }
  }

  Future<void> _reloadOvertimeAndSchedule() async {
    await _reloadPayroll();
    if (!mounted) return;
    final worker = _workers.where((u) => u.id == _workerId).firstOrNull;
    if (worker != null) await _reloadSelectedSchedule(worker);
  }

  Future<void> _changeMonth(int delta) async {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
    await _reloadPayroll();
    final worker = _workers.where((item) => item.id == _workerId).firstOrNull;
    if (worker != null) await _reloadSelectedSchedule(worker);
  }

  Future<void> _downloadPayroll(PayrollFileFormat format) async {
    final from = _month;
    final to = DateTime(_month.year, _month.month + 1, 0);
    final bytes = await widget.controller.downloadPayroll(
      format: format,
      from: from,
      to: to,
    );
    if (!mounted) return;
    if (bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.controller.error ?? S.of(context).m179)),
      );
      return;
    }
    final extension = format.name;
    final saved = await FilePicker.saveFile(
      dialogTitle: S.of(context).m180,
      fileName: 'payroll-${dateOnly(from)}-${dateOnly(to)}.$extension',
      mimeType: format == PayrollFileFormat.xlsx
          ? xlsxContentType
          : pdfContentType,
      bytes: bytes,
    );
    if (!mounted || saved == null) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(S.of(context).m181(extension))));
  }

  Future<void> _downloadUserPayrollPdf(PayrollRow row) async {
    final from = _month;
    final to = DateTime(_month.year, _month.month + 1, 0);
    final bytes = await widget.controller.downloadPayroll(
      format: PayrollFileFormat.pdf,
      from: from,
      to: to,
      userId: row.userId,
    );
    if (!mounted) return;
    if (bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.controller.error ?? S.of(context).m182)),
      );
      return;
    }
    final user = widget.controller.users
        .where((item) => item.id == row.userId)
        .firstOrNull;
    final fileLogin = user?.login ?? row.userId;
    final saved = await FilePicker.saveFile(
      dialogTitle: S.of(context).m183,
      fileName: 'payroll-$fileLogin-${dateOnly(from)}-${dateOnly(to)}.pdf',
      mimeType: pdfContentType,
      bytes: bytes,
    );
    if (!mounted || saved == null) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(S.of(context).m184)));
  }

  Future<void> _selectWorker(String userId) async {
    setState(() => _workerId = userId);
    final user = _workers.where((item) => item.id == userId).firstOrNull;
    if (user == null) return;
    await widget.controller.loadShiftRotations(user);
    await _reloadSelectedSchedule(user);
  }

  Future<void> _reloadSelectedSchedule(AppUser user) async {
    final schedule = await widget.controller.loadUserSchedule(
      user,
      from: _month,
      days: DateTime(_month.year, _month.month + 1, 0).day,
    );
    if (mounted) setState(() => _preview = schedule);
  }

  Future<void> _downloadShiftSchedulePdf(AppUser worker) async {
    final bytes = await widget.controller.downloadShiftSchedulePdf(
      user: worker,
      month: _month,
    );
    if (!mounted) return;
    if (bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.controller.error ?? S.of(context).m185)),
      );
      return;
    }
    final month = '${_month.year}-${_month.month.toString().padLeft(2, '0')}';
    final saved = await FilePicker.saveFile(
      dialogTitle: 'Uložit rozpis směn',
      fileName: 'rozpis-smen-${worker.login}-$month.pdf',
      mimeType: pdfContentType,
      bytes: bytes,
    );
    if (!mounted || saved == null) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(S.of(context).m186)));
  }

  Future<void> _deleteShiftType(ShiftType type) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(S.of(context).m187),
        content: Text(S.of(context).m188(type.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.of(context).m62),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(S.of(context).m59),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await widget.controller.deleteShiftType(type);
    if (!mounted) return;
    if (deleted) {
      final worker = _workers.where((item) => item.id == _workerId).firstOrNull;
      if (worker != null) {
        await widget.controller.loadShiftRotations(worker);
        await _reloadSelectedSchedule(worker);
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? S.of(context).m189
              : widget.controller.error ?? S.of(context).m190,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final mobile = AdminMobileScope.maybeOf(context) != null;
    final visibleTypes = controller.shiftTypes
        .where(
          (type) => '${type.name} ${type.code} ${type.workplaceName ?? ''}'
              .toLowerCase()
              .contains(_typeQuery),
        )
        .toList();
    final selectedWorker = _workers
        .where((user) => user.id == _workerId)
        .firstOrNull;
    final regularTypes = controller.shiftTypes
        .where((type) => !type.isExtra)
        .toList(growable: false);
    final report = controller.payrollReport;
    final selectedSalaryDate = report?.paymentDates
        .where(
          (date) =>
              date.salaryMonth == dateOnly(_month).substring(0, 7) &&
              date.workplaceId == _salaryWorkplaceId,
        )
        .firstOrNull;
    final defaultSalaryDate = report?.paymentDates
        .where(
          (date) =>
              date.salaryMonth == dateOnly(_month).substring(0, 7) &&
              date.workplaceId == null,
        )
        .firstOrNull;
    final filteredPayrollRows = report == null
        ? const <PayrollRow>[]
        : _filteredPayrollRows(report);
    final overtimeQuery = _overtimeQuery.trim().toLowerCase();
    final filteredOvertime = controller.overtimeAssignments.where((assignment) {
      if (overtimeQuery.isEmpty) return false;
      final user = controller.users
          .where((u) => u.id == assignment.userId)
          .firstOrNull;
      return [
        assignment.userName,
        user?.login,
        user?.workplaceName,
        user?.phone,
      ].whereType<String>().any(
        (field) => field.toLowerCase().contains(overtimeQuery),
      );
    }).toList();
    final totalPlanned =
        report?.items.fold<int>(
          0,
          (total, row) => total + row.plannedIncomeMinor,
        ) ??
        0;
    final totalActual =
        report?.items.fold<int>(
          0,
          (total, row) => total + row.workerTotalIncomeMinor,
        ) ??
        0;
    final totalHousing =
        report?.items.fold<int>(
          0,
          (total, row) => total + row.housingDeductionMinor,
        ) ??
        0;
    final totalAdvances =
        report?.items.fold<int>(
          0,
          (total, row) => total + row.advanceDeductionMinor,
        ) ??
        0;
    final totalGross = totalActual + totalHousing + totalAdvances;
    final totalOvertimeMinutes = controller.overtimeAssignments.fold<int>(
      0,
      (total, item) => total + item.minutes,
    );

    final payrollSummary = ResponsiveGrid(
      children: [
        MetricCard(
          icon: Icons.schedule_rounded,
          value: '${controller.shiftTypes.where((type) => type.active).length}',
          label: S.of(context).m196,
          note: S.of(context).m197(regularTypes.length),
        ),
        MetricCard(
          icon: Icons.event_repeat_rounded,
          value: '${_workers.length}',
          label: S.of(context).m198,
          note: S.of(context).m199,
          iconColor: const Color(0xFF2563EB),
        ),
        MetricCard(
          icon: Icons.account_balance_wallet_outlined,
          value: '${formatKc(totalPlanned)} Kč',
          label: S.of(context).m200,
          note: _monthLabel(_month),
          iconColor: const Color(0xFFD97706),
        ),
        MetricCard(
          icon: Icons.verified_outlined,
          value: '${formatKc(totalGross)} Kč',
          deduction: totalHousing > 0
              ? S.of(context).m201(formatKc(totalHousing))
              : null,
          deductions: [
            if (totalAdvances > 0)
              '${formatKc(totalAdvances)} Kč · ${S.of(context).advance}',
          ],
          label: S.of(context).m202(formatKc(totalActual)),
          note: S.of(context).m203,
          iconColor: const Color(0xFF0F766E),
        ),
        MetricCard(
          icon: Icons.more_time_rounded,
          value: formatWorkedMinutes(totalOvertimeMinutes),
          label: S.of(context).m204,
          note: S
              .of(context)
              .m205(controller.overtimeAssignments.length, _monthLabel(_month)),
          iconColor: const Color(0xFF7C3AED),
        ),
      ],
    );
    return PageLayout(
      title: mobile ? S.of(context).shifts : S.of(context).m191,
      subtitle: S.of(context).m192,
      actions: [
        if (!mobile || _section == 3) ...[
          AdminHeaderAction(
            key: const ValueKey('payroll-download-xlsx'),
            onPressed: controller.actionLoading
                ? null
                : () => _downloadPayroll(PayrollFileFormat.xlsx),
            icon: Icons.table_view_outlined,
            label: S.of(context).m193,
          ),
          AdminHeaderAction(
            key: const ValueKey('payroll-download-pdf'),
            onPressed: controller.actionLoading
                ? null
                : () => _downloadPayroll(PayrollFileFormat.pdf),
            icon: Icons.picture_as_pdf_outlined,
            label: S.of(context).m194,
          ),
        ],
        if (!mobile || _section == 0)
          AdminHeaderAction(
            onPressed: controller.actionLoading
                ? null
                : () async {
                    if (await _showShiftTypeDialog(context, controller)) {
                      await _reloadPayroll();
                      if (selectedWorker != null) {
                        await _reloadSelectedSchedule(selectedWorker);
                      }
                    }
                  },
            icon: Icons.add_rounded,
            label: S.of(context).m195,
          ),
      ],
      children: [
        if (mobile) ...[
          AdminSectionTabs(
            keyPrefix: 'admin-shifts-section',
            labels: [
              S.of(context).adminShiftTypes,
              S.of(context).adminSchedule,
              S.of(context).adminOvertime,
              S.of(context).adminReports,
            ],
            selected: _section,
            onSelected: (value) => setState(() => _section = value),
          ),
          if (_section != 0) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: S.of(context).m224,
                      onPressed: controller.actionLoading
                          ? null
                          : () => _changeMonth(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        _monthLabel(_month),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: S.of(context).m225,
                      onPressed: controller.actionLoading
                          ? null
                          : () => _changeMonth(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ],
        if (!mobile || _section == 3) ...[
          if (mobile)
            Card(
              child: ExpansionTile(
                key: const ValueKey('admin-payroll-summary'),
                title: Text(S.of(context).adminPayrollSummary),
                leading: const Icon(Icons.query_stats_rounded),
                childrenPadding: const EdgeInsets.all(12),
                children: [payrollSummary],
              ),
            )
          else
            payrollSummary,
          const SizedBox(height: 32),
        ],
        if (!mobile || _section == 0) ...[
          SectionHeader(
            title: S.of(context).m206,
            subtitle: S.of(context).m207,
          ),
          Material(
            type: MaterialType.transparency,
            child: TextFormField(
              key: const ValueKey('admin-shift-type-search'),
              initialValue: _typeQuery,
              onChanged: (value) =>
                  setState(() => _typeQuery = value.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: S.of(context).adminShiftSearch,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: visibleTypes.isEmpty
                ? ListTile(
                    contentPadding: EdgeInsets.all(20),
                    title: Text(S.of(context).m208),
                  )
                : Column(
                    children: [
                      for (
                        var index = 0;
                        index < visibleTypes.length;
                        index++
                      ) ...[
                        _ShiftTypeTile(
                          type: visibleTypes[index],
                          onEdit: () async {
                            if (await _showShiftTypeDialog(
                              context,
                              controller,
                              type: visibleTypes[index],
                            )) {
                              await _reloadPayroll();
                              if (selectedWorker != null) {
                                await _reloadSelectedSchedule(selectedWorker);
                              }
                            }
                          },
                          onDelete: () => _deleteShiftType(visibleTypes[index]),
                        ),
                        if (index < visibleTypes.length - 1) const Divider(),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 32),
        ],
        if (!mobile || _section == 1) ...[
          SectionHeader(
            title: S.of(context).m209,
            subtitle: S.of(context).m210,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_workers.isEmpty)
                    Text(S.of(context).m211)
                  else
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: mobile ? double.infinity : 320,
                          child: Autocomplete<AppUser>(
                            key: ValueKey('worker-search-${_workerId ?? ''}'),
                            initialValue: TextEditingValue(
                              text:
                                  selectedWorker?.displayName ??
                                  _workers.first.displayName,
                            ),
                            displayStringForOption: (worker) =>
                                worker.displayName,
                            optionsBuilder: _searchWorkers,
                            optionsViewBuilder: (context, onSelected, options) {
                              final workers = options.toList(growable: false);
                              return Align(
                                alignment: Alignment.topLeft,
                                child: Material(
                                  elevation: 6,
                                  borderRadius: BorderRadius.circular(12),
                                  clipBehavior: Clip.antiAlias,
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: mobile
                                          ? MediaQuery.sizeOf(context).width -
                                                72
                                          : 320,
                                      maxHeight: 280,
                                    ),
                                    child: ListView.builder(
                                      padding: EdgeInsets.zero,
                                      shrinkWrap: true,
                                      itemCount: workers.length,
                                      itemBuilder: (context, index) {
                                        final worker = workers[index];
                                        final details = [
                                          '@${worker.login}',
                                          worker.workplaceName,
                                          worker.city,
                                        ].whereType<String>().join(' · ');
                                        return ListTile(
                                          key: ValueKey(
                                            'rotation-worker-option-${worker.id}',
                                          ),
                                          title: Text(worker.displayName),
                                          subtitle: details.isEmpty
                                              ? null
                                              : Text(details),
                                          onTap: () => onSelected(worker),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              );
                            },
                            onSelected: controller.actionLoading
                                ? null
                                : (worker) => _selectWorker(worker.id),
                            fieldViewBuilder:
                                (
                                  context,
                                  textController,
                                  focusNode,
                                  onFieldSubmitted,
                                ) => TextFormField(
                                  key: const ValueKey('rotation-worker-search'),
                                  controller: textController,
                                  focusNode: focusNode,
                                  enabled: !controller.actionLoading,
                                  onFieldSubmitted: (_) => onFieldSubmitted(),
                                  decoration: InputDecoration(
                                    labelText: S.of(context).m212,
                                    hintText: S.of(context).m213,
                                    prefixIcon: Icon(Icons.search_rounded),
                                  ),
                                ),
                          ),
                        ),
                        if (mobile)
                          SizedBox(
                            width: double.infinity,
                            child: Row(
                              children: [
                                for (var action = 0; action < 3; action++) ...[
                                  if (action > 0) const SizedBox(width: 8),
                                  Expanded(
                                    child: Tooltip(
                                      message: [
                                        S.of(context).m214,
                                        S.of(context).m215,
                                        S.of(context).m298,
                                      ][action],
                                      child: FilledButton.tonal(
                                        key: ValueKey(
                                          'schedule-action-$action',
                                        ),
                                        onPressed:
                                            selectedWorker == null ||
                                                controller.actionLoading ||
                                                regularTypes.isEmpty
                                            ? null
                                            : () {
                                                if (action == 0) {
                                                  _showRotationDialog(
                                                    context,
                                                    controller,
                                                    selectedWorker,
                                                  );
                                                } else if (action == 1) {
                                                  _showShiftOverrideDialog(
                                                    context,
                                                    controller,
                                                    selectedWorker,
                                                    regularTypes,
                                                  );
                                                } else {
                                                  _downloadShiftSchedulePdf(
                                                    selectedWorker,
                                                  );
                                                }
                                              },
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              [
                                                Icons.event_repeat_outlined,
                                                Icons.edit_calendar_outlined,
                                                Icons.picture_as_pdf_outlined,
                                              ][action],
                                              size: 18,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              [
                                                S.of(context).adminCycle,
                                                S.of(context).adminDay,
                                                'PDF',
                                              ][action],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          )
                        else ...[
                          FilledButton.tonalIcon(
                            onPressed:
                                selectedWorker == null ||
                                    controller.actionLoading ||
                                    regularTypes.isEmpty
                                ? null
                                : () => _showRotationDialog(
                                    context,
                                    controller,
                                    selectedWorker,
                                  ),
                            icon: const Icon(Icons.edit_calendar_outlined),
                            label: Text(S.of(context).m214),
                          ),
                          OutlinedButton.icon(
                            onPressed:
                                selectedWorker == null ||
                                    controller.actionLoading ||
                                    regularTypes.isEmpty
                                ? null
                                : () => _showShiftOverrideDialog(
                                    context,
                                    controller,
                                    selectedWorker,
                                    regularTypes,
                                  ),
                            icon: const Icon(Icons.edit_calendar_rounded),
                            label: Text(S.of(context).m215),
                          ),
                          OutlinedButton.icon(
                            onPressed:
                                selectedWorker == null ||
                                    controller.actionLoading
                                ? null
                                : () =>
                                      _downloadShiftSchedulePdf(selectedWorker),
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            label: Text(S.of(context).m298),
                          ),
                        ],
                      ],
                    ),
                  if (selectedWorker != null) ...[
                    const SizedBox(height: 18),
                    Text(
                      selectedWorker.employmentStartedOn == null
                          ? S.of(context).m216
                          : S
                                .of(context)
                                .m217(selectedWorker.employmentStartedOn!),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const ValueKey('rotation-interruption'),
                      onPressed:
                          controller.actionLoading ||
                              controller.selectedShiftRotations.isEmpty
                          ? null
                          : () => _showInterruptionDialog(
                              context,
                              controller,
                              selectedWorker,
                            ),
                      icon: const Icon(Icons.event_busy_outlined),
                      label: Text(S.of(context).rotationInterruption),
                    ),
                    _RotationSummary(
                      plans: controller.selectedShiftRotations,
                      onEdit: controller.actionLoading
                          ? null
                          : (plan) => _showInterruptionDialog(
                              context,
                              controller,
                              selectedWorker,
                              editing: plan,
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (selectedWorker != null) ...[
            const SizedBox(height: 20),
            _SchedulePreview(
              schedule: _preview,
              onEdit: (day) => _showShiftOverrideDialog(
                context,
                controller,
                selectedWorker,
                regularTypes,
                initialDay: day,
              ),
              onDelete: (day) => _removeScheduledShift(selectedWorker, day),
              onDeleteExtra: (day, extra) =>
                  _removeApprovedExtraShift(selectedWorker, day, extra),
              onRestore: (day) => _restoreShiftOverride(selectedWorker, day),
              onNoShow: (day) => _toggleNoShow(selectedWorker, day),
            ),
          ],
          const SizedBox(height: 32),
        ],
        if (!mobile || _section == 2) ...[
          SectionHeader(
            title: S.of(context).m218,
            subtitle: S.of(context).m219,
            trailing: AdminHeaderAction(
              key: const ValueKey('overtime-create'),
              onPressed: controller.actionLoading
                  ? null
                  : () async {
                      final saved = await _showOvertimeDialog(
                        context,
                        controller,
                      );
                      if (saved && mounted) await _reloadOvertimeAndSchedule();
                    },
              label: S.of(context).m220,
              icon: Icons.add_rounded,
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: TextFormField(
              key: const ValueKey('overtime-user-search'),
              controller: _overtimeSearchController,
              onChanged: (value) => setState(() => _overtimeQuery = value),
              decoration: InputDecoration(
                labelText: S.of(context).announcementSearch,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _overtimeQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: S.of(context).m230,
                        onPressed: () {
                          _overtimeSearchController.clear();
                          setState(() => _overtimeQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: filteredOvertime.isEmpty
                ? ListTile(
                    contentPadding: EdgeInsets.all(20),
                    leading: Icon(
                      overtimeQuery.isEmpty
                          ? Icons.manage_search_rounded
                          : Icons.search_off_rounded,
                    ),
                    title: Text(
                      overtimeQuery.isEmpty
                          ? S.of(context).m231
                          : S.of(context).m39,
                    ),
                    subtitle: Text(
                      overtimeQuery.isEmpty
                          ? S.of(context).m232
                          : S.of(context).m233,
                    ),
                  )
                : Column(
                    children: [
                      for (
                        var index = 0;
                        index < filteredOvertime.length;
                        index++
                      ) ...[
                        _OvertimeAssignmentTile(
                          assignment: filteredOvertime[index],
                          controller: controller,
                          onChanged: _reloadOvertimeAndSchedule,
                        ),
                        if (index < filteredOvertime.length - 1)
                          const Divider(),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 32),
        ],
        if (!mobile || _section == 3) ...[
          SectionHeader(
            title: S.of(context).m222,
            subtitle: S.of(context).m223,
            trailing: mobile
                ? null
                : Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      IconButton(
                        tooltip: S.of(context).m224,
                        onPressed: controller.actionLoading
                            ? null
                            : () => _changeMonth(-1),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Text(
                        _monthLabel(_month),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      IconButton(
                        tooltip: S.of(context).m225,
                        onPressed: controller.actionLoading
                            ? null
                            : () => _changeMonth(1),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color:
                              ((selectedSalaryDate != null)
                                      ? Theme.of(
                                          context,
                                        ).colorScheme.primaryContainer
                                      : Theme.of(
                                          context,
                                        ).colorScheme.errorContainer)
                                  .withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          (selectedSalaryDate != null)
                              ? Icons.event_available_outlined
                              : Icons.event_busy_outlined,
                          size: 18,
                          color: (selectedSalaryDate != null)
                              ? Theme.of(context).colorScheme.onPrimaryContainer
                              : Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          S.of(context).salaryPaymentTitle,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    S.of(context).salaryPaymentHint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: const ValueKey('salary-payment-workplace'),
                    initialValue: _salaryWorkplaceId ?? '',
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: S.of(context).salaryPaymentScope,
                      prefixIcon: const Icon(Icons.business_outlined),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(S.of(context).salaryPaymentGlobal),
                      ),
                      for (final workplace in controller.workplaces)
                        DropdownMenuItem(
                          value: workplace.id,
                          child: Text(
                            workplace.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: controller.actionLoading
                        ? null
                        : (value) => setState(
                            () =>
                                _salaryWorkplaceId = value == '' ? null : value,
                          ),
                  ),
                  if (_salaryWorkplaceId != null &&
                      selectedSalaryDate == null) ...[
                    const SizedBox(height: 8),
                    Text(
                      defaultSalaryDate == null
                          ? S.of(context).salaryPaymentUnset
                          : S
                                .of(context)
                                .salaryPaymentInherited(
                                  defaultSalaryDate.paymentOn,
                                ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey('salary-payment-date'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            side: BorderSide(
                              color: (selectedSalaryDate != null)
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.outline,
                            ),
                          ),
                          onPressed: controller.actionLoading
                              ? null
                              : _setSalaryPaymentDate,
                          icon: controller.actionLoading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.edit_calendar_outlined,
                                  size: 18,
                                ),
                          label: Text(
                            selectedSalaryDate?.paymentOn ??
                                S.of(context).salaryPaymentUnset,
                            style: TextStyle(
                              fontWeight: (selectedSalaryDate != null)
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                      if (selectedSalaryDate != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: S.of(context).salaryPaymentClear,
                          onPressed: controller.actionLoading
                              ? null
                              : () async {
                                  if (await controller.setSalaryPaymentDate(
                                    dateOnly(_month).substring(0, 7),
                                    null,
                                    workplaceId: _salaryWorkplaceId,
                                  )) {
                                    await _reloadPayroll();
                                  }
                                },
                          icon: const Icon(Icons.close_rounded),
                          style: IconButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: report == null
                ? ListTile(
                    contentPadding: EdgeInsets.all(20),
                    leading: CircularProgressIndicator(),
                    title: Text(S.of(context).m226),
                  )
                : report.items.isEmpty
                ? ListTile(
                    contentPadding: EdgeInsets.all(20),
                    title: Text(S.of(context).m227),
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: TextField(
                          key: const ValueKey('payroll-user-search'),
                          controller: _payrollSearchController,
                          onChanged: (value) =>
                              setState(() => _payrollQuery = value),
                          decoration: InputDecoration(
                            labelText: S.of(context).m228,
                            hintText: S.of(context).m229,
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _payrollQuery.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: S.of(context).m230,
                                    onPressed: () {
                                      _payrollSearchController.clear();
                                      setState(() => _payrollQuery = '');
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                          ),
                        ),
                      ),
                      if (_payrollQuery.trim().isEmpty)
                        ListTile(
                          contentPadding: EdgeInsets.all(20),
                          leading: Icon(Icons.manage_search_rounded),
                          title: Text(S.of(context).m231),
                          subtitle: Text(S.of(context).m232),
                        )
                      else if (filteredPayrollRows.isEmpty)
                        ListTile(
                          contentPadding: EdgeInsets.all(20),
                          leading: Icon(Icons.search_off_rounded),
                          title: Text(S.of(context).m39),
                          subtitle: Text(S.of(context).m233),
                        )
                      else
                        for (
                          var index = 0;
                          index < filteredPayrollRows.length;
                          index++
                        ) ...[
                          _PayrollTile(
                            row: filteredPayrollRows[index],
                            onPayrollPdf: () => _downloadUserPayrollPdf(
                              filteredPayrollRows[index],
                            ),
                            onShiftPdf: () {
                              final user = controller.users
                                  .where(
                                    (item) =>
                                        item.id ==
                                        filteredPayrollRows[index].userId,
                                  )
                                  .firstOrNull;
                              if (user != null) _downloadShiftSchedulePdf(user);
                            },
                          ),
                          if (index < filteredPayrollRows.length - 1)
                            const Divider(),
                        ],
                    ],
                  ),
          ),
        ],
      ],
    );
  }

  Future<void> _showShiftOverrideDialog(
    BuildContext pageContext,
    AppController controller,
    AppUser worker,
    List<ShiftType> regularTypes, {
    ShiftScheduleDay? initialDay,
  }) async {
    var workDate = initialDay == null
        ? DateTime(_month.year, _month.month, 1)
        : DateTime.parse(initialDay.date);
    const dayOffValue = '__day_off__';
    var selection = initialDay?.override?.isDayOff == true
        ? dayOffValue
        : initialDay?.baseShift?.id ?? regularTypes.first.id;
    if (!regularTypes.any((type) => type.id == selection) &&
        selection != dayOffValue) {
      selection = regularTypes.first.id;
    }
    if (selection != dayOffValue &&
        !regularTypes.any(
          (type) =>
              type.id == selection &&
              type.workingWeekdays.contains(workDate.weekday),
        )) {
      selection = dayOffValue;
    }
    ShiftType? selectedType() =>
        regularTypes.where((type) => type.id == selection).firstOrNull;
    String endFor(ShiftType type) {
      if (type.endTime case final end?) return normalizeClockText(end);
      final start = parseClockMinutes(type.startTime) ?? 0;
      final end = (start + type.durationMinutes) % (24 * 60);
      return '${(end ~/ 60).toString().padLeft(2, '0')}:${(end % 60).toString().padLeft(2, '0')}';
    }

    final initialType = initialDay?.baseShift ?? selectedType();
    var startTime = initialType?.startTime ?? '06:00';
    var endTime = initialType == null ? '14:00' : endFor(initialType);

    final saved = await showDialog<bool>(
      context: pageContext,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AdminDialog(
          title: Text(S.of(context).m234(worker.displayName)),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: workDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100, 12, 31),
                    );
                    if (selected != null) {
                      setDialogState(() {
                        workDate = selected;
                        if (selection != dayOffValue &&
                            !regularTypes.any(
                              (type) =>
                                  type.id == selection &&
                                  type.workingWeekdays.contains(
                                    workDate.weekday,
                                  ),
                            )) {
                          selection = dayOffValue;
                        }
                      });
                    }
                  },
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(S.of(context).m235(dateOnly(workDate))),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: ValueKey(
                    'shift-override-${dateOnly(workDate)}-$selection',
                  ),
                  initialValue: selection,
                  decoration: InputDecoration(labelText: S.of(context).m236),
                  items: [
                    DropdownMenuItem(
                      value: dayOffValue,
                      child: Text(S.of(context).m237),
                    ),
                    for (final type in regularTypes)
                      if (type.workingWeekdays.contains(workDate.weekday))
                        DropdownMenuItem(
                          value: type.id,
                          child: Text('${type.name} · ${type.scheduleLabel}'),
                        ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() {
                        selection = value;
                        final type = selectedType();
                        if (type != null) {
                          startTime = type.startTime;
                          endTime = endFor(type);
                        }
                      });
                    }
                  },
                ),
                if (selection != dayOffValue) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: ValueKey('override-start-$selection'),
                          initialValue: startTime,
                          keyboardType: TextInputType.datetime,
                          decoration: InputDecoration(
                            labelText: S.of(context).m238,
                            hintText: '05:00',
                            prefixIcon: Icon(Icons.login_rounded),
                          ),
                          onChanged: (value) => startTime = value,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          key: ValueKey('override-end-$selection'),
                          initialValue: endTime,
                          keyboardType: TextInputType.datetime,
                          decoration: InputDecoration(
                            labelText: S.of(context).m239,
                            hintText: '16:00',
                            prefixIcon: Icon(Icons.logout_rounded),
                          ),
                          onChanged: (value) => endTime = value,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  S.of(context).m240,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(S.of(context).m62),
            ),
            FilledButton(
              onPressed: controller.actionLoading
                  ? null
                  : () async {
                      if (selection != dayOffValue &&
                          (parseClockMinutes(startTime) == null ||
                              parseClockMinutes(endTime) == null)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(S.of(context).m241)),
                        );
                        return;
                      }
                      final success = await controller.setShiftOverride(
                        worker,
                        workDate: workDate,
                        shiftTypeId: selection == dayOffValue
                            ? null
                            : selection,
                        startTime: selection == dayOffValue
                            ? null
                            : normalizeClockText(startTime),
                        endTime: selection == dayOffValue
                            ? null
                            : normalizeClockText(endTime),
                      );
                      if (success && context.mounted) {
                        Navigator.pop(context, true);
                      }
                    },
              child: Text(S.of(context).m105),
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      if (workDate.year != _month.year || workDate.month != _month.month) {
        setState(() => _month = DateTime(workDate.year, workDate.month));
      }
      await _reloadPayroll();
      await _reloadSelectedSchedule(worker);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(S.of(context).m242)));
    }
  }

  Future<void> _restoreShiftOverride(
    AppUser worker,
    ShiftScheduleDay day,
  ) async {
    final override = day.override;
    if (override == null) return;
    final success = await widget.controller.deleteShiftOverride(override.id);
    if (success) {
      await _reloadPayroll();
      await _reloadSelectedSchedule(worker);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? S.of(context).m243
              : widget.controller.error ?? S.of(context).m244,
        ),
      ),
    );
  }

  Future<void> _toggleNoShow(AppUser worker, ShiftScheduleDay day) async {
    final s = S.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AdminDialog(
        title: Text(day.isNoShow ? s.noShowUndo : s.noShowMark),
        content: Text(
          '${worker.displayName} · ${day.date}\n${s.noShowConfirm}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.m62),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.m105),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    if (await widget.controller.setWorkerNoShow(worker, day)) {
      await _reloadSelectedSchedule(worker);
      await _reloadPayroll();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.controller.error ?? s.m185)),
      );
    }
  }

  Future<void> _removeScheduledShift(
    AppUser worker,
    ShiftScheduleDay day,
  ) async {
    if (day.baseShift == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(S.of(context).m245),
        content: Text(S.of(context).m246(day.date, worker.displayName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.of(context).m62),
          ),
          FilledButton.icon(
            key: const ValueKey('confirm-delete-scheduled-shift'),
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.delete_outline_rounded),
            label: Text(S.of(context).m247),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final success = await widget.controller.setShiftOverride(
      worker,
      workDate: DateTime.parse(day.date),
      shiftTypeId: null,
    );
    if (success) {
      await _reloadPayroll();
      await _reloadSelectedSchedule(worker);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? S.of(context).m248(day.date)
              : widget.controller.error ?? S.of(context).m249,
        ),
      ),
    );
  }

  Future<void> _removeApprovedExtraShift(
    AppUser worker,
    ShiftScheduleDay day,
    ShiftRequest extra,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(S.of(context).m250),
        content: Text(
          S.of(context).m251(extra.shiftTypeName, day.date, worker.displayName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.of(context).m62),
          ),
          FilledButton.icon(
            key: const ValueKey('confirm-delete-extra-shift'),
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.delete_outline_rounded),
            label: Text(S.of(context).m247),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final success = await widget.controller.deleteShiftRequest(extra);
    if (success) {
      await _reloadPayroll();
      await _reloadSelectedSchedule(worker);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? S.of(context).m252
              : widget.controller.error ?? S.of(context).m253,
        ),
      ),
    );
  }

  Future<void> _showInterruptionDialog(
    BuildContext pageContext,
    AppController controller,
    AppUser worker, {
    ShiftRotationPlan? editing,
  }) async {
    final now = DateTime.now();
    var from = editing?.effectiveUntil == null
        ? DateTime(now.year, now.month, now.day)
        : DateTime.parse(editing!.effectiveUntil!);
    final resume = DateTime.tryParse(editing?.resumeOn ?? '');
    var through = resume == null
        ? DateTime(from.year, from.month, from.day + 6)
        : DateTime(resume.year, resume.month, resume.day - 1);
    var reason = editing?.stopReason ?? 'vacation';
    final canCancel =
        editing != null &&
        worker.workplaceId == editing.workplaceId &&
        worker.employmentStartedOn == editing.employmentStartedOn &&
        !controller.selectedShiftRotations.any(
          (p) =>
              p.effectiveFrom.compareTo(editing.effectiveFrom) > 0 &&
              (p.workplaceId != editing.workplaceId ||
                  p.employmentStartedOn != editing.employmentStartedOn),
        );
    final saved = await showDialog<bool>(
      context: pageContext,
      builder: (dialogContext) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => StatefulBuilder(
          builder: (context, update) => AdminDialog(
            title: Text(
              editing == null
                  ? S.of(context).rotationInterruption
                  : S.of(context).rotationEditInterruption,
            ),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      worker.displayName,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 12),
                    if (editing != null)
                      Row(
                        children: [
                          Icon(
                            reason == 'vacation'
                                ? Icons.beach_access_outlined
                                : Icons.event_busy_outlined,
                            size: 20,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              reason == 'vacation'
                                  ? S.of(context).rotationVacation
                                  : reason == 'sick_leave'
                                  ? S.of(context).sickLeave
                                  : S.of(context).rotationDismissal,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ],
                      )
                    else
                      DropdownButtonFormField<String>(
                        key: ValueKey('pause-$reason'),
                        initialValue: reason,
                        isExpanded: true,
                        items: [
                          DropdownMenuItem(
                            value: 'sick_leave',
                            child: Text(S.of(context).sickLeave),
                          ),
                          DropdownMenuItem(
                            value: 'vacation',
                            child: Text(S.of(context).rotationVacation),
                          ),
                          DropdownMenuItem(
                            value: 'dismissal',
                            child: Text(S.of(context).rotationDismissal),
                          ),
                        ],
                        onChanged: controller.actionLoading || editing != null
                            ? null
                            : (value) {
                                if (value != null) update(() => reason = value);
                              },
                      ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const ValueKey('rotation-pause-from'),
                      icon: const Icon(Icons.calendar_month_outlined),
                      label: Text(
                        S.of(context).rotationNotWorkingFrom(dateOnly(from)),
                      ),
                      onPressed: controller.actionLoading
                          ? null
                          : () async {
                              final selected = await showDatePicker(
                                context: context,
                                initialDate: from,
                                firstDate: editing == null
                                    ? DateTime(1900)
                                    : DateTime.parse(editing.effectiveFrom),
                                lastDate: DateTime(2200, 12, 31),
                              );
                              if (selected != null && context.mounted) {
                                update(() {
                                  from = selected;
                                  if (through.isBefore(from)) through = from;
                                });
                              }
                            },
                    ),
                    if (reason != 'dismissal') const SizedBox(height: 8),
                    if (reason != 'dismissal')
                      OutlinedButton.icon(
                        key: const ValueKey('rotation-pause-through'),
                        icon: const Icon(Icons.event_available_outlined),
                        label: Text(
                          '${S.of(context).absenceThrough}: ${dateOnly(through)}',
                        ),
                        onPressed: controller.actionLoading
                            ? null
                            : () async {
                                final selected = await showDatePicker(
                                  context: context,
                                  initialDate: through,
                                  firstDate: from,
                                  lastDate: DateTime(2200, 12, 31),
                                );
                                if (selected != null && context.mounted) {
                                  update(() => through = selected);
                                }
                              },
                      ),
                    const SizedBox(height: 12),
                    Text(
                      reason == 'vacation'
                          ? S.of(context).rotationVacationHint
                          : reason == 'sick_leave'
                          ? S.of(context).sickLeaveResumeHint
                          : S.of(context).rotationDismissalHint,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (editing != null) ...[
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        key: const ValueKey('rotation-interruption-cancel'),
                        icon: const Icon(Icons.undo_rounded),
                        label: Text(S.of(context).rotationCancelInterruption),
                        onPressed: !canCancel || controller.actionLoading
                            ? null
                            : () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (confirmContext) => AdminDialog(
                                    title: Text(
                                      S
                                          .of(confirmContext)
                                          .rotationCancelInterruption,
                                    ),
                                    content: Text(
                                      S
                                          .of(confirmContext)
                                          .rotationCancelInterruptionConfirm,
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(
                                          confirmContext,
                                          false,
                                        ),
                                        child: Text(S.of(confirmContext).m62),
                                      ),
                                      FilledButton(
                                        key: const ValueKey(
                                          'rotation-interruption-confirm',
                                        ),
                                        onPressed: () =>
                                            Navigator.pop(confirmContext, true),
                                        child: Text(
                                          S.of(confirmContext).filtersApply,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed != true || !context.mounted) {
                                  return;
                                }
                                final success = await controller
                                    .cancelShiftInterruption(editing);
                                if (success && context.mounted) {
                                  Navigator.pop(context, true);
                                }
                              },
                      ),
                      if (!canCancel)
                        Text(
                          S.of(context).rotationInterruptionNewJob,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                    if (controller.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          controller.error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: controller.actionLoading
                    ? null
                    : () => Navigator.pop(context, false),
                child: Text(S.of(context).m62),
              ),
              FilledButton(
                key: const ValueKey('rotation-pause-save'),
                onPressed: controller.actionLoading
                    ? null
                    : () async {
                        final success = editing != null
                            ? await controller.updateShiftInterruption(
                                editing,
                                from: from,
                                through: reason != 'dismissal' ? through : null,
                              )
                            : await controller.interruptShiftRotation(
                                worker,
                                from: from,
                                through: reason != 'dismissal' ? through : null,
                                reason: reason,
                              );
                        if (context.mounted && success) {
                          Navigator.pop(context, true);
                        }
                      },
                child: Text(S.of(context).m105),
              ),
            ],
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      await _selectWorker(worker.id);
      await _reloadPayroll();
    }
  }

  Future<void> _showRotationDialog(
    BuildContext pageContext,
    AppController controller,
    AppUser worker,
  ) async {
    final loaded = await controller.loadShiftRotations(worker);
    if (!pageContext.mounted) return;
    if (!loaded) {
      ScaffoldMessenger.of(pageContext).showSnackBar(
        SnackBar(content: Text(controller.error ?? S.of(pageContext).m626)),
      );
      return;
    }
    final types = controller.shiftTypes
        .where(
          (type) =>
              type.active &&
              !type.isExtra &&
              (type.workplaceId == null ||
                  type.workplaceId == worker.workplaceId),
        )
        .toList(growable: false);
    if (types.isEmpty) return;
    final now = DateTime.now();
    final employmentDate = DateTime.tryParse(worker.employmentStartedOn ?? '');
    final earliestDate = DateTime(1900);
    final latestDate = DateTime(2200, 12, 31);
    final today = DateTime(now.year, now.month, now.day);
    final currentPlan =
        controller.selectedShiftRotations
            .where((plan) => plan.appliesOn(dateOnly(today)))
            .firstOrNull ??
        controller.selectedShiftRotations.firstOrNull;
    // Editing a cycle starts a new version today, never silently rewrites its origin.
    var effectiveFrom = currentPlan == null ? employmentDate ?? today : today;
    var steps =
        currentPlan?.steps
            .where((step) => types.any((type) => type.id == step.id))
            .map((type) => type.id)
            .toList() ??
        <String>[types.first.id];
    if (steps.isEmpty) steps = [types.first.id];

    final saved = await showDialog<bool>(
      context: pageContext,
      builder: (dialogContext) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => StatefulBuilder(
          builder: (context, setDialogState) => AdminDialog(
            title: Text(S.of(context).m254(worker.displayName)),
            content: SizedBox(
              width: 560,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        OutlinedButton.icon(
                          key: const ValueKey('rotation-start-date'),
                          onPressed: () async {
                            final selected = await showDatePicker(
                              context: context,
                              initialDate: effectiveFrom,
                              firstDate: earliestDate,
                              lastDate: latestDate,
                            );
                            if (selected != null && context.mounted) {
                              setDialogState(() => effectiveFrom = selected);
                            }
                          },
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: Text(
                            S.of(context).m255(dateOnly(effectiveFrom)),
                          ),
                        ),
                        if (employmentDate != null)
                          FilledButton.tonalIcon(
                            key: const ValueKey(
                              'rotation-start-from-employment',
                            ),
                            onPressed: () => setDialogState(
                              () => effectiveFrom = employmentDate,
                            ),
                            icon: const Icon(Icons.event_available_outlined),
                            label: Text(S.of(context).m256),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      S.of(context).rotationDaysFromTypes,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      S.of(context).rotationReplaceHint,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    for (var index = 0; index < steps.length; index++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 82,
                              child: Text(S.of(context).m259(index + 1)),
                            ),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                key: ValueKey('$index-${steps[index]}'),
                                isExpanded: true,
                                initialValue: steps[index],
                                items: [
                                  for (final type in types)
                                    DropdownMenuItem(
                                      value: type.id,
                                      child: Text(
                                        '${type.name} · ${type.scheduleLabel}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setDialogState(() => steps[index] = value);
                                  }
                                },
                              ),
                            ),
                            IconButton(
                              tooltip: S.of(context).m108,
                              onPressed: index == 0
                                  ? null
                                  : () => setDialogState(() {
                                      final value = steps.removeAt(index);
                                      steps.insert(index - 1, value);
                                    }),
                              icon: const Icon(Icons.arrow_upward_rounded),
                            ),
                            IconButton(
                              tooltip: S.of(context).m109,
                              onPressed: index == steps.length - 1
                                  ? null
                                  : () => setDialogState(() {
                                      final value = steps.removeAt(index);
                                      steps.insert(index + 1, value);
                                    }),
                              icon: const Icon(Icons.arrow_downward_rounded),
                            ),
                            IconButton(
                              tooltip: S.of(context).m260,
                              onPressed: steps.length == 1
                                  ? null
                                  : () => setDialogState(
                                      () => steps.removeAt(index),
                                    ),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: steps.length >= 52
                            ? null
                            : () => setDialogState(
                                () => steps = [...steps, types.first.id],
                              ),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(S.of(context).m261),
                      ),
                    ),
                    if (controller.error case final error?) ...[
                      const SizedBox(height: 12),
                      Text(
                        error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(S.of(context).m62),
              ),
              FilledButton(
                key: const ValueKey('rotation-save'),
                onPressed: controller.actionLoading
                    ? null
                    : () async {
                        final success = await controller.saveShiftRotation(
                          worker,
                          effectiveFrom: effectiveFrom,
                          shiftTypeIds: steps,
                          workingWeekdays: const [1, 2, 3, 4, 5, 6, 7],
                          typeDaysOnly: true,
                        );
                        if (!context.mounted) return;
                        if (controller.currentUser == null) {
                          Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst);
                        } else if (success) {
                          Navigator.pop(context, true);
                        }
                      },
                child: Text(S.of(context).m262),
              ),
            ],
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      await _selectWorker(worker.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(S.of(context).m263)));
    }
  }
}

class _ShiftTypeTile extends StatelessWidget {
  const _ShiftTypeTile({
    required this.type,
    required this.onEdit,
    required this.onDelete,
  });

  final ShiftType type;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final subtitle = Text(
      S
          .of(context)
          .m264(
            type.scheduleLabel,
            type.breakMinutes,
            formatWorkedMinutes(type.paidDurationMinutes),
            type.workingWeekdays
                .asMap()
                .entries
                .map(
                  (entry) => type.useWeekdayPriority
                      ? '${entry.key + 1}. ${_weekdayShortLabel(entry.value)}'
                      : _weekdayShortLabel(entry.value),
                )
                .join(type.useWeekdayPriority ? ' → ' : ', '),
            type.workplaceName ?? S.of(context).m335,
          ),
    );
    final status = StatusPill(
      label: type.active
          ? (type.isExtra ? S.of(context).m265 : S.of(context).m266)
          : S.of(context).m267,
      color: type.active
          ? (type.isExtra ? const Color(0xFFD97706) : const Color(0xFF0F766E))
          : Colors.grey,
    );
    final actions = [
      IconButton(
        tooltip: S.of(context).m268,
        onPressed: onEdit,
        icon: const Icon(Icons.edit_outlined),
      ),
      IconButton(
        tooltip: S.of(context).m269,
        onPressed: onDelete,
        icon: const Icon(Icons.delete_outline_rounded),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                status,
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        type.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    ...actions,
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      type.scheduleLabel,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  S
                      .of(context)
                      .adminPaidTime(
                        formatWorkedMinutes(type.paidDurationMinutes),
                      ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (type.breakMinutes > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${S.of(context).m328}: ${type.breakMinutes} ${S.of(context).m330}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in type.workingWeekdays.asMap().entries)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: .07),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${type.useWeekdayPriority ? '${entry.key + 1} · ' : ''}${_weekdayShortLabel(entry.value)}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                  ],
                ),
                if (type.workplaceName != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    type.workplaceName!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          );
        }
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 6,
          ),
          leading: CircleAvatar(
            child: Icon(type.isExtra ? Icons.add_task_rounded : Icons.schedule),
          ),
          title: Text(type.name),
          subtitle: subtitle,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [status, const SizedBox(width: 8), ...actions],
          ),
        );
      },
    );
  }
}

class _RotationSummary extends StatelessWidget {
  const _RotationSummary({required this.plans, this.onEdit});
  final List<ShiftRotationPlan> plans;
  final ValueChanged<ShiftRotationPlan>? onEdit;
  @override
  Widget build(BuildContext context) {
    if (plans.isEmpty) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.event_busy_outlined),
        title: Text(S.of(context).m270),
      );
    }
    final today = dateOnly(DateTime.now());
    final current =
        plans.where((p) => p.effectiveFrom.compareTo(today) <= 0).firstOrNull ??
        plans.first;
    Widget summary(ShiftRotationPlan plan) => ListTile(
      key: ValueKey('rotation-history-${plan.id}'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        plan.effectiveUntil != null
            ? Icons.history_rounded
            : Icons.event_repeat_rounded,
      ),
      trailing:
          plan.effectiveUntil != null &&
              ['vacation', 'dismissal', 'sick_leave'].contains(plan.stopReason)
          ? IconButton(
              key: ValueKey('rotation-edit-interruption-${plan.id}'),
              tooltip: S.of(context).rotationEditInterruption,
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: onEdit == null ? null : () => onEdit!(plan),
            )
          : null,
      title: Text(
        plan.steps
            .asMap()
            .entries
            .map((e) => '${e.key + 1}. ${e.value.name}')
            .join(' → '),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (plan.workplaceName != null)
            Text(
              plan.workplaceName!,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          Text(
            plan.effectiveUntil == null
                ? S.of(context).rotationOpenFrom(plan.effectiveFrom)
                : S
                      .of(context)
                      .rotationPeriod(plan.effectiveFrom, plan.effectiveUntil!),
          ),
          if (plan.stopReason == 'vacation')
            Text(
              '${S.of(context).rotationVacation} · ${S.of(context).rotationNotWorkingFrom(plan.effectiveUntil!)}',
            ),
          if (plan.stopReason == 'sick_leave')
            Text(
              '${S.of(context).sickLeave} · ${S.of(context).rotationNotWorkingFrom(plan.effectiveUntil!)}',
            ),
          if (plan.stopReason == 'dismissal')
            Text(
              '${S.of(context).rotationDismissal} · ${S.of(context).rotationNotWorkingFrom(plan.effectiveUntil!)}',
            ),
          if (plan.resumeOn != null)
            Text(S.of(context).rotationResumes(plan.resumeOn!)),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        summary(current),
        if (plans.length > 1)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            initiallyExpanded: false,
            title: Text(S.of(context).rotationHistory),
            children: [
              for (final plan in plans)
                if (plan.id != current.id) summary(plan),
            ],
          ),
      ],
    );
  }
}

class _SchedulePreview extends StatelessWidget {
  const _SchedulePreview({
    required this.schedule,
    required this.onEdit,
    required this.onDelete,
    required this.onDeleteExtra,
    required this.onRestore,
    required this.onNoShow,
  });

  final ShiftSchedule? schedule;
  final ValueChanged<ShiftScheduleDay> onEdit;
  final ValueChanged<ShiftScheduleDay> onDelete;
  final void Function(ShiftScheduleDay, ShiftRequest) onDeleteExtra;
  final ValueChanged<ShiftScheduleDay> onRestore;
  final ValueChanged<ShiftScheduleDay> onNoShow;

  @override
  Widget build(BuildContext context) {
    final days = schedule?.items ?? const <ShiftScheduleDay>[];
    final assigned = days.where((day) => day.baseShift != null).length;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: ValueKey('schedule-preview-${schedule?.from ?? 'empty'}'),
        initiallyExpanded: false,
        leading: const Icon(Icons.calendar_view_month_outlined),
        title: Text(S.of(context).m272),
        subtitle: Text(
          days.isEmpty
              ? S.of(context).m273
              : S.of(context).m274(assigned, days.length - assigned),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        children: [
          if (days.isEmpty)
            ListTile(title: Text(S.of(context).m275))
          else
            for (final day in days) ...[
              AdminRecordTile(
                contentPadding: EdgeInsets.fromLTRB(20, 10, 20, 16),
                leading: Icon(
                  day.baseShift == null
                      ? Icons.weekend_outlined
                      : Icons.calendar_today_outlined,
                ),
                title: Text(day.date),
                subtitle: Text(
                  [
                    if (day.baseShift != null)
                      '${day.baseShift!.name} · ${day.scheduleLabel}'
                    else if (day.isNoShow)
                      S.of(context).noShow
                    else if (day.absenceReason == 'sick_leave')
                      S.of(context).sickLeave
                    else
                      S.of(context).m276,
                    if (day.override != null)
                      day.override!.isDayOff
                          ? S.of(context).m277
                          : S.of(context).m278,
                    for (final extra in day.approvedExtras)
                      S.of(context).m279(extra.shiftTypeName),
                    if (day.overtimeMinutes > 0)
                      S
                          .of(context)
                          .scheduleOvertime(
                            formatWorkedMinutes(day.overtimeMinutes),
                          ),
                  ].join('\n'),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (day.isNoShow ||
                        ((day.baseShift != null ||
                                day.approvedExtras.isNotEmpty) &&
                            day.date.compareTo(dateOnly(DateTime.now())) <= 0))
                      IconButton(
                        key: ValueKey('no-show-${day.date}'),
                        tooltip: day.isNoShow
                            ? S.of(context).noShowUndo
                            : S.of(context).noShowMark,
                        onPressed: () => onNoShow(day),
                        icon: Icon(
                          day.isNoShow
                              ? Icons.undo_rounded
                              : Icons.person_off_outlined,
                        ),
                      ),
                    if (day.approvedExtras.isNotEmpty)
                      PopupMenuButton<ShiftRequest>(
                        key: ValueKey('delete-extra-shift-${day.date}'),
                        tooltip: S.of(context).m280,
                        icon: const Icon(Icons.event_busy_outlined),
                        onSelected: (extra) => onDeleteExtra(day, extra),
                        itemBuilder: (context) => [
                          for (final extra in day.approvedExtras)
                            PopupMenuItem(
                              value: extra,
                              child: Text(
                                S.of(context).m281(extra.shiftTypeName),
                              ),
                            ),
                        ],
                      ),
                    IconButton(
                      tooltip: day.baseShift == null
                          ? S.of(context).m282
                          : S.of(context).m283,
                      onPressed: () => onEdit(day),
                      icon: const Icon(Icons.edit_calendar_outlined),
                    ),
                    if (day.baseShift != null)
                      IconButton(
                        key: ValueKey('delete-scheduled-shift-${day.date}'),
                        tooltip: S.of(context).m284,
                        onPressed: () => onDelete(day),
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    if (day.override != null)
                      IconButton(
                        tooltip: S.of(context).m285,
                        onPressed: () => onRestore(day),
                        icon: const Icon(Icons.restore_rounded),
                      ),
                  ],
                ),
              ),
              if (day != days.last) const Divider(height: 1),
            ],
        ],
      ),
    );
  }
}

class _PayrollTile extends StatelessWidget {
  const _PayrollTile({
    required this.row,
    required this.onPayrollPdf,
    required this.onShiftPdf,
  });

  final PayrollRow row;
  final VoidCallback onPayrollPdf;
  final VoidCallback onShiftPdf;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: ValueKey('payroll-row-${row.userId}'),
    leading: const CircleAvatar(child: Icon(Icons.payments_outlined)),
    title: Text(row.userName),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          row.isDriver
              ? S.of(context).m286(formatKc(row.fixedMonthlySalaryMinor))
              : row.agencyHourlyRateMinor == null
              ? S.of(context).m287(formatKc(row.hourlyRateMinor))
              : S
                    .of(context)
                    .m288(
                      formatKc(row.hourlyRateMinor),
                      formatKc(row.agencyHourlyRateMinor!),
                    ),
        ),
        if (MediaQuery.sizeOf(context).width < 720) ...[
          const SizedBox(height: 8),
          Text(
            S.of(context).m289(formatKc(row.workerTotalIncomeMinor)),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ],
    ),
    trailing: MediaQuery.sizeOf(context).width < 720
        ? null
        : Text(
            S.of(context).m289(formatKc(row.workerTotalIncomeMinor)),
            style: Theme.of(context).textTheme.titleSmall,
          ),
    childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
    children: [
      ResponsiveGrid(
        minItemWidth: 220,
        children: [
          if (!row.isDriver)
            MetricCard(
              icon: Icons.event_available_outlined,
              value: '${formatKc(row.plannedIncomeMinor)} Kč',
              label: S.of(context).m290,
              note: S
                  .of(context)
                  .m291(
                    row.plannedShiftCount,
                    formatWorkedMinutes(row.plannedMinutes),
                  ),
              iconColor: const Color(0xFFD97706),
            ),
          MetricCard(
            icon: row.isDriver
                ? Icons.directions_bus_outlined
                : Icons.verified_outlined,
            value: '${formatKc(row.workerGrossBeforeHousingMinor)} Kč',
            deduction: row.housingDeductionMinor > 0
                ? S.of(context).m201(formatKc(row.housingDeductionMinor))
                : null,
            deductions: [
              if (row.advanceDeductionMinor > 0)
                '${formatKc(row.advanceDeductionMinor)} Kč · ${S.of(context).advance}',
            ],
            label: S.of(context).m202(formatKc(row.workerTotalIncomeMinor)),
            note: row.isDriver
                ? S.of(context).m292
                : S
                      .of(context)
                      .m293(
                        row.accrued.totalShiftCount,
                        formatWorkedMinutes(row.accrued.totalMinutes),
                      ),
            iconColor: const Color(0xFF0F766E),
          ),
          if (!row.isDriver)
            MetricCard(
              icon: Icons.more_time_rounded,
              value: '${formatKc(row.overtime.workerGrossIncomeMinor)} Kč',
              label: S.of(context).m294,
              note: S
                  .of(context)
                  .m205(
                    row.overtime.assignmentCount,
                    formatWorkedMinutes(row.overtime.minutes),
                  ),
              iconColor: const Color(0xFF7C3AED),
            ),
          if (!row.isDriver && row.agencyTotalIncomeMinor != null)
            MetricCard(
              icon: Icons.admin_panel_settings_outlined,
              value: '${formatKc(row.agencyTotalIncomeMinor!)} Kč',
              label: S.of(context).m295,
              note: S
                  .of(context)
                  .m296(
                    formatKc(row.agencyActualIncomeMinor ?? 0),
                    formatKc(row.overtime.agencyGrossIncomeMinor ?? 0),
                  ),
              iconColor: const Color(0xFF6D28D9),
            ),
        ],
      ),
      DeferredOvertimeCard(items: row.deferredOvertime),
      const SizedBox(height: 14),
      Align(
        alignment: Alignment.centerRight,
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            AdminHeaderAction(
              key: ValueKey('payroll-user-pdf-${row.userId}'),
              onPressed: onPayrollPdf,
              icon: Icons.picture_as_pdf_outlined,
              label: S.of(context).m297,
            ),
            if (!row.isDriver)
              AdminHeaderAction(
                key: ValueKey('shift-user-pdf-${row.userId}'),
                onPressed: onShiftPdf,
                icon: Icons.calendar_month_outlined,
                label: S.of(context).m298,
              ),
          ],
        ),
      ),
    ],
  );
}

class _OvertimeAssignmentTile extends StatelessWidget {
  const _OvertimeAssignmentTile({
    required this.assignment,
    required this.controller,
    required this.onChanged,
  });

  final OvertimeAssignment assignment;
  final AppController controller;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    leading: CircleAvatar(
      backgroundColor: const Color(0xFF7C3AED).withValues(alpha: .14),
      foregroundColor: const Color(0xFF6D28D9),
      child: const Icon(Icons.more_time_rounded),
    ),
    title: Text('${assignment.userName} · ${assignment.workDate}'),
    subtitle: Text(
      '${formatWorkedMinutes(assignment.minutes)} · ${assignment.note ?? S.of(context).m299}'
      '\n${S.of(context).overtimePaymentLabel(paymentMonthLabel(context, assignment.effectivePaymentMonth))}'
      '${MediaQuery.sizeOf(context).width < 720 ? '\n${formatKc(assignment.workerIncomeMinor)} Kč' : ''}',
    ),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (MediaQuery.sizeOf(context).width >= 720)
          Text(
            '${formatKc(assignment.workerIncomeMinor)} Kč',
            style: Theme.of(context).textTheme.titleSmall,
          ),
        PopupMenuButton<String>(
          key: ValueKey('overtime-actions-${assignment.id}'),
          tooltip: S.of(context).m300,
          enabled: !controller.actionLoading && !assignment.isCancelled,
          onSelected: (value) async {
            if (value == 'edit') {
              final changed = await _showOvertimeDialog(
                context,
                controller,
                assignment: assignment,
              );
              if (changed && context.mounted) await onChanged();
              return;
            }
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AdminDialog(
                title: Text(S.of(context).m301),
                content: Text(S.of(context).m302),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: Text(S.of(context).m303),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: Text(S.of(context).m304),
                  ),
                ],
              ),
            );
            if (confirmed != true || !context.mounted) return;
            final changed = await controller.cancelOvertimeAssignment(
              assignment,
            );
            if (changed && context.mounted) await onChanged();
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'edit',
              child: ListTile(
                leading: Icon(Icons.edit_outlined),
                title: Text(S.of(context).m58),
              ),
            ),
            PopupMenuItem(
              value: 'cancel',
              child: ListTile(
                leading: Icon(Icons.cancel_outlined),
                title: Text(S.of(context).m304),
              ),
            ),
          ],
        ),
      ],
    ),
    childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
    children: [
      ResponsiveGrid(
        minItemWidth: 220,
        children: [
          MetricCard(
            icon: Icons.person_outline_rounded,
            value: '${formatKc(assignment.workerIncomeMinor)} Kč',
            label: S.of(context).m305,
            note: S
                .of(context)
                .m306(
                  formatKc(assignment.workerHourlyRateMinor),
                  formatWorkedMinutes(assignment.minutes),
                ),
            iconColor: const Color(0xFF0F766E),
          ),
          MetricCard(
            icon: Icons.admin_panel_settings_outlined,
            value: '${formatKc(assignment.agencyIncomeMinor)} Kč',
            label: S.of(context).m295,
            note: S
                .of(context)
                .m307(formatKc(assignment.agencyHourlyRateMinor)),
            iconColor: const Color(0xFF6D28D9),
          ),
        ],
      ),
    ],
  );
}

Future<bool> _showOvertimeDialog(
  BuildContext pageContext,
  AppController controller, {
  OvertimeAssignment? assignment,
}) async {
  final eligibleUsers = controller.users
      .where(
        (user) => user.active && !user.isAdmin && user.roles.contains('worker'),
      )
      .toList();
  if (eligibleUsers.isEmpty) {
    ScaffoldMessenger.of(
      pageContext,
    ).showSnackBar(SnackBar(content: Text(S.current.m308)));
    return false;
  }

  final saved = await showDialog<bool>(
    context: pageContext,
    barrierDismissible: false,
    builder: (_) => _OvertimeDialog(
      controller: controller,
      eligibleUsers: eligibleUsers,
      assignment: assignment,
    ),
  );
  return saved ?? false;
}

class _OvertimeDialog extends StatefulWidget {
  const _OvertimeDialog({
    required this.controller,
    required this.eligibleUsers,
    this.assignment,
  });

  final AppController controller;
  final List<AppUser> eligibleUsers;
  final OvertimeAssignment? assignment;

  @override
  State<_OvertimeDialog> createState() => _OvertimeDialogState();
}

class _OvertimeDialogState extends State<_OvertimeDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController minutes;
  late final TextEditingController note;
  String? selectedUserId;
  late DateTime workDate;
  late DateTime paymentMonth;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    minutes = TextEditingController(
      text: '${widget.assignment?.minutes ?? 60}',
    );
    note = TextEditingController(text: widget.assignment?.note);
    selectedUserId = widget.assignment?.userId;
    workDate =
        DateTime.tryParse(widget.assignment?.workDate ?? '') ?? DateTime.now();
    paymentMonth = DateTime.tryParse(
      '${widget.assignment?.effectivePaymentMonth ?? dateOnly(workDate).substring(0, 7)}-01',
    )!;
  }

  @override
  void dispose() {
    minutes.dispose();
    note.dispose();
    super.dispose();
  }

  void close(bool result) {
    FocusScope.of(context).unfocus(disposition: UnfocusDisposition.scope);
    Navigator.pop(context, result);
  }

  Iterable<AppUser> _searchUsers(TextEditingValue value) {
    final query = value.text.trim().toLowerCase();
    if (query.isEmpty || saving) return const [];
    final terms = query.split(RegExp(r'\s+'));
    return widget.eligibleUsers.where((user) {
      final details = [
        user.displayName,
        '@${user.login}',
        user.workplaceName ?? '',
        user.city ?? '',
      ].join(' ').toLowerCase();
      return terms.every(details.contains);
    }).toList()..sort((a, b) => a.displayName.compareTo(b.displayName));
  }

  Widget _userPicker(BuildContext context) {
    final s = S.of(context);
    final selected = widget.eligibleUsers
        .where((user) => user.id == selectedUserId)
        .firstOrNull;
    if (widget.assignment != null) {
      return TextFormField(
        initialValue: selected?.displayName ?? widget.assignment!.userName,
        readOnly: true,
        decoration: InputDecoration(
          labelText: s.m22,
          helperText: selected?.hourlyRateLabel,
          prefixIcon: const Icon(Icons.person_outline_rounded),
        ),
      );
    }
    return Autocomplete<AppUser>(
      displayStringForOption: (user) => '${user.displayName} (@${user.login})',
      optionsBuilder: _searchUsers,
      onSelected: (user) {
        if (!saving) setState(() => selectedUserId = user.id);
      },
      optionsViewBuilder: (context, onSelected, options) {
        final users = options.toList(growable: false);
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (MediaQuery.sizeOf(context).width - 72).clamp(
                  0.0,
                  500.0,
                ),
                maxHeight: 240,
              ),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  return ListTile(
                    key: ValueKey('overtime-worker-option-${user.id}'),
                    selected:
                        AutocompleteHighlightedOption.of(context) == index,
                    title: Text(
                      user.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      [
                        '@${user.login}',
                        user.workplaceName,
                        user.hourlyRateLabel,
                      ].whereType<String>().join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: saving ? null : () => onSelected(user),
                  );
                },
              ),
            ),
          ),
        );
      },
      fieldViewBuilder: (context, textController, focusNode, onSubmitted) {
        final query = textController.text.trim();
        return TextFormField(
          key: const ValueKey('overtime-worker-search'),
          controller: textController,
          focusNode: focusNode,
          enabled: !saving,
          onChanged: (_) => setState(() => selectedUserId = null),
          onFieldSubmitted: (_) => onSubmitted(),
          validator: (_) =>
              selectedUserId == null ? s.overtimeSelectWorker : null,
          decoration: InputDecoration(
            labelText: s.m22,
            hintText: s.m213,
            helperText: selected != null
                ? selected.hourlyRateLabel
                : query.isEmpty
                ? s.m231
                : _searchUsers(textController.value).isEmpty
                ? s.m39
                : null,
            helperMaxLines: 2,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: s.m230,
                    onPressed: saving
                        ? null
                        : () {
                            textController.clear();
                            setState(() => selectedUserId = null);
                            focusNode.requestFocus();
                          },
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        );
      },
    );
  }

  Future<void> pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: workDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 366)),
    );
    if (selected != null && mounted) {
      setState(() {
        final followedWorkMonth =
            paymentMonth.year == workDate.year &&
            paymentMonth.month == workDate.month;
        workDate = selected;
        final month = DateTime(selected.year, selected.month);
        if (followedWorkMonth || paymentMonth.isBefore(month)) {
          paymentMonth = month;
        }
      });
    }
  }

  Future<void> save() async {
    if (formKey.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus(disposition: UnfocusDisposition.scope);
    setState(() => saving = true);
    final parsedMinutes = int.parse(minutes.text.trim());
    final assignment = widget.assignment;
    final success = assignment == null
        ? await widget.controller.createOvertimeAssignment(
            OvertimeAssignmentInput(
              userId: selectedUserId!,
              workDate: workDate,
              paymentMonth: dateOnly(paymentMonth).substring(0, 7),
              minutes: parsedMinutes,
              note: note.text,
            ),
          )
        : await widget.controller.updateOvertimeAssignment(
            assignment,
            OvertimeAssignmentUpdate(
              workDate: workDate,
              paymentMonth: dateOnly(paymentMonth).substring(0, 7),
              minutes: parsedMinutes,
              note: note.text,
              clearNote: note.text.trim().isEmpty,
            ),
          );
    if (!mounted) return;
    if (success) {
      close(true);
    } else {
      setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AdminDialog(
    title: Text(
      widget.assignment == null ? S.of(context).m309 : S.of(context).m310,
    ),
    content: SizedBox(
      width: 500,
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _userPicker(context),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: saving ? null : pickDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(S.of(context).m235(dateOnly(workDate))),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('overtime-minutes'),
                controller: minutes,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: S.of(context).m311,
                  helperText: S.of(context).m312,
                  prefixIcon: Icon(Icons.more_time_rounded),
                ),
                validator: (value) {
                  final parsed = int.tryParse(value?.trim() ?? '');
                  return parsed == null || parsed < 1 || parsed > 720
                      ? S.of(context).m313
                      : null;
                },
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                key: const ValueKey('overtime-payment-month'),
                onPressed: saving
                    ? null
                    : () async {
                        final month = await showPaymentMonthPicker(
                          context,
                          initialMonth: paymentMonth,
                          firstMonth: workDate,
                        );
                        if (month != null && mounted) {
                          setState(() => paymentMonth = month);
                        }
                      },
                icon: const Icon(Icons.payments_outlined),
                label: Text(
                  '${S.of(context).overtimePaymentMonth}: ${paymentMonthLabel(context, dateOnly(paymentMonth).substring(0, 7))}',
                ),
              ),
              Text(
                S.of(context).overtimePaymentHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: note,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: S.of(context).m314,
                  prefixIcon: Icon(Icons.note_alt_outlined),
                ),
              ),
              if (!saving && widget.controller.error != null) ...[
                const SizedBox(height: 10),
                Text(
                  widget.controller.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => close(false),
        child: Text(S.of(context).m62),
      ),
      FilledButton(
        key: const ValueKey('overtime-save'),
        onPressed: saving ? null : save,
        child: Text(
          saving
              ? S.of(context).m171
              : widget.assignment == null
              ? S.of(context).m220
              : S.of(context).m105,
        ),
      ),
    ],
  );
}

Future<bool> _showShiftTypeDialog(
  BuildContext pageContext,
  AppController controller, {
  ShiftType? type,
}) async {
  final saved = await showDialog<bool>(
    context: pageContext,
    builder: (_) => _ShiftTypeDialog(controller: controller, type: type),
  );
  if (saved == true && pageContext.mounted) {
    ScaffoldMessenger.of(pageContext).showSnackBar(
      SnackBar(content: Text(type == null ? S.current.m315 : S.current.m316)),
    );
  }
  return saved == true;
}

class _ShiftTypeDialog extends StatefulWidget {
  const _ShiftTypeDialog({required this.controller, this.type});

  final AppController controller;
  final ShiftType? type;

  @override
  State<_ShiftTypeDialog> createState() => _ShiftTypeDialogState();
}

class _ShiftTypeDialogState extends State<_ShiftTypeDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController code;
  late final TextEditingController name;
  late final TextEditingController start;
  late final TextEditingController end;
  late final TextEditingController breakMinutes;
  late final TextEditingController agencyRate;
  late final TextEditingController agencyBonus;
  late List<int> workingWeekdays;
  late bool useWeekdayPriority;
  late String workplaceId;
  late bool isExtra;
  late bool active;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final type = widget.type;
    code = TextEditingController(text: type?.code);
    name = TextEditingController(text: type?.name);
    start = TextEditingController(text: type?.startTime ?? '06:00');
    end = TextEditingController(
      text:
          type?.endTime ??
          (type == null ? '14:00' : type.scheduleLabel.split(' — ').last),
    );
    breakMinutes = TextEditingController(text: '${type?.breakMinutes ?? 0}');
    agencyRate = TextEditingController(
      text: type?.agencyHourlyRateMinor == null
          ? ''
          : formatKcInput(type!.agencyHourlyRateMinor!),
    );
    agencyBonus = TextEditingController(
      text: formatKcInput(type?.agencyHourlyBonusMinor ?? 0),
    );
    workingWeekdays = [
      ...(type?.workingWeekdays ?? const [1, 2, 3, 4, 5, 6, 7]),
    ];
    useWeekdayPriority = type?.useWeekdayPriority ?? true;
    workplaceId = type?.workplaceId ?? '';
    isExtra = type?.isExtra ?? false;
    active = type?.active ?? true;
  }

  @override
  void dispose() {
    code.dispose();
    name.dispose();
    start.dispose();
    end.dispose();
    breakMinutes.dispose();
    agencyRate.dispose();
    agencyBonus.dispose();
    super.dispose();
  }

  void close(bool result) {
    FocusScope.of(context).unfocus(disposition: UnfocusDisposition.scope);
    Navigator.pop(context, result);
  }

  Future<void> save() async {
    if (formKey.currentState?.validate() != true) return;
    setState(() => saving = true);
    final input = ShiftTypeInput(
      code: code.text,
      name: name.text,
      startTime: start.text,
      endTime: end.text,
      breakMinutes: int.parse(breakMinutes.text.trim()),
      agencyHourlyRateMinor: agencyRate.text.trim().isEmpty
          ? null
          : parseKcMinor(agencyRate.text),
      agencyHourlyBonusMinor: parseKcMinor(agencyBonus.text) ?? 0,
      workingWeekdays: List.of(workingWeekdays),
      useWeekdayPriority: useWeekdayPriority,
      workplaceId: workplaceId.isEmpty ? null : workplaceId,
      isExtra: isExtra,
      active: active,
    );
    final type = widget.type;
    final success = type == null
        ? await widget.controller.createShiftType(input)
        : await widget.controller.updateShiftType(type, input);
    if (!mounted) return;
    if (success) {
      close(true);
    } else {
      setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AdminDialog(
    title: Text(widget.type == null ? S.of(context).m195 : S.of(context).m268),
    content: SizedBox(
      width: 520,
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const ValueKey('shift-type-name'),
                controller: name,
                decoration: InputDecoration(labelText: S.of(context).m173),
                validator: (value) =>
                    (value?.trim().length ?? 0) < 2 ? S.of(context).m317 : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: code,
                decoration: InputDecoration(labelText: S.of(context).m318),
                validator: (value) =>
                    RegExp(
                      r'^[a-z][a-z0-9_-]{0,63}$',
                    ).hasMatch(value?.trim().toLowerCase() ?? '')
                    ? null
                    : S.of(context).m319,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('shift-type-start'),
                      controller: start,
                      decoration: InputDecoration(
                        labelText: S.of(context).m320,
                      ),
                      validator: (value) =>
                          parseClockMinutes(value ?? '') == null
                          ? S.of(context).m321
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('shift-type-end'),
                      controller: end,
                      decoration: InputDecoration(
                        labelText: S.of(context).m322,
                      ),
                      validator: (value) =>
                          parseClockMinutes(value ?? '') == null
                          ? S.of(context).m321
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('shift-type-agency-rate'),
                controller: agencyRate,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: S.of(context).m323,
                  helperText: S.of(context).m324,
                  suffixText: S.of(context).m139,
                ),
                validator: (value) =>
                    value == null ||
                        value.trim().isEmpty ||
                        parseKcMinor(value) != null
                    ? null
                    : S.of(context).m325,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('shift-type-agency-bonus'),
                controller: agencyBonus,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: S.of(context).m326,
                  helperText: S.of(context).m327,
                  suffixText: S.of(context).m139,
                ),
                validator: (value) => parseKcMinor(value ?? '') == null
                    ? S.of(context).m325
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('shift-type-break-minutes'),
                controller: breakMinutes,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: S.of(context).m328,
                  hintText: '30',
                  helperText: S.of(context).m329,
                  prefixIcon: Icon(Icons.free_breakfast_outlined),
                  suffixText: S.of(context).m330,
                ),
                validator: (value) {
                  final parsed = int.tryParse(value?.trim() ?? '');
                  if (parsed == null || parsed < 0) {
                    return S.of(context).m331;
                  }
                  final startMinutes = parseClockMinutes(start.text);
                  final endMinutes = parseClockMinutes(end.text);
                  if (startMinutes == null || endMinutes == null) return null;
                  final rawDuration = (endMinutes - startMinutes) % (24 * 60);
                  final duration = rawDuration == 0 ? 24 * 60 : rawDuration;
                  if (parsed >= duration) {
                    return S.of(context).m332;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  S.of(context).m333,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var weekday = 1; weekday <= 7; weekday++)
                      FilterChip(
                        key: ValueKey('shift-type-weekday-$weekday'),
                        label: Text(_weekdayShortLabel(weekday)),
                        selected: workingWeekdays.contains(weekday),
                        onSelected: saving
                            ? null
                            : (selected) => setState(() {
                                if (selected) {
                                  workingWeekdays.add(weekday);
                                } else if (workingWeekdays.length > 1) {
                                  workingWeekdays.remove(weekday);
                                }
                              }),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile.adaptive(
                key: const ValueKey('shift-type-priority-enabled'),
                contentPadding: EdgeInsets.zero,
                title: Text(S.of(context).weekdayPriorities),
                subtitle: Text(S.of(context).weekdayPrioritiesHelp),
                value: useWeekdayPriority,
                onChanged: saving
                    ? null
                    : (value) => setState(() => useWeekdayPriority = value),
              ),
              if (useWeekdayPriority)
                for (var rank = 0; rank < workingWeekdays.length; rank++)
                  Row(
                    children: [
                      Expanded(
                        child: Text(_weekdayShortLabel(workingWeekdays[rank])),
                      ),
                      Text(
                        S
                            .of(context)
                            .priorityCalendarDay(_priorityOffset(rank) + 1),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(width: 16),
                      Tooltip(
                        message: S.of(context).dayPriority(rank + 1),
                        child: DropdownButton<int>(
                          key: ValueKey(
                            'shift-type-priority-${workingWeekdays[rank]}',
                          ),
                          value: rank,
                          items: [
                            for (
                              var position = 0;
                              position < workingWeekdays.length;
                              position++
                            )
                              DropdownMenuItem(
                                value: position,
                                child: Text('${position + 1}'),
                              ),
                          ],
                          onChanged: saving
                              ? null
                              : (position) {
                                  if (position == null || position == rank) {
                                    return;
                                  }
                                  setState(() {
                                    final weekday = workingWeekdays.removeAt(
                                      rank,
                                    );
                                    workingWeekdays.insert(position, weekday);
                                  });
                                },
                        ),
                      ),
                    ],
                  ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  useWeekdayPriority
                      ? S.of(context).weekdayPriorityCycleHelp
                      : S.of(context).m334,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: workplaceId,
                isExpanded: true,
                decoration: InputDecoration(labelText: S.of(context).m149),
                items: [
                  DropdownMenuItem(
                    value: '',
                    child: Text(
                      S.of(context).m335,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  for (final workplace in widget.controller.workplaces)
                    DropdownMenuItem(
                      value: workplace.id,
                      child: Text(
                        workplace.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: saving
                    ? null
                    : (value) => setState(() => workplaceId = value ?? ''),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(S.of(context).m336),
                subtitle: Text(S.of(context).m337),
                value: isExtra,
                onChanged: saving
                    ? null
                    : (value) => setState(() => isExtra = value),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(S.of(context).m338),
                value: active,
                onChanged: saving
                    ? null
                    : (value) => setState(() => active = value),
              ),
              if (widget.controller.error != null) ...[
                const SizedBox(height: 8),
                Text(
                  widget.controller.error!,
                  key: const ValueKey('shift-type-save-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => close(false),
        child: Text(S.of(context).m62),
      ),
      FilledButton(
        onPressed: saving ? null : save,
        child: Text(
          widget.type == null ? S.of(context).m37 : S.of(context).m105,
        ),
      ),
    ],
  );

  int _priorityOffset(int rank) {
    var offset = 0;
    for (var index = 1; index <= rank; index++) {
      offset += (workingWeekdays[index] - workingWeekdays[index - 1]) % 7;
    }
    return offset;
  }
}

String _monthLabel(DateTime date) {
  final months = [
    S.current.m339,
    S.current.m340,
    S.current.m341,
    S.current.m342,
    S.current.m343,
    S.current.m344,
    S.current.m345,
    S.current.m346,
    S.current.m347,
    S.current.m348,
    S.current.m349,
    S.current.m350,
  ];
  return '${months[date.month - 1]} ${date.year}';
}

String _weekdayShortLabel(int weekday) => switch (weekday) {
  1 => S.current.m351,
  2 => S.current.m352,
  3 => S.current.m353,
  4 => S.current.m354,
  5 => S.current.m355,
  6 => S.current.m356,
  7 => S.current.m357,
  _ => '—',
};
