import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../api/api_repository.dart';
import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/announcement_models.dart';
import '../../models/extra_shift.dart';
import '../../models/models.dart';
import '../../widgets/admin/account_matcher.dart';
import '../../widgets/admin/admin_components.dart';
import '../../widgets/admin/admin_mobile.dart';
import '../../widgets/admin/option_picker.dart';
import '../../widgets/admin/shift_day_choice.dart';
import '../../widgets/admin/worker_search_options.dart';
import '../../widgets/admin/workplace_picker.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/debounce.dart';
import '../../widgets/keyboard_action.dart';
import '../../widgets/overtime_times.dart';
import '../../widgets/page_widgets.dart';
import '../../widgets/payment_timing.dart';
import '../../widgets/theme/surface_theme.dart';
import '../../widgets/app_date_picker.dart';

part 'admin_shift_changes.dart';
part 'admin_worker_schedule.dart';

class AdminShiftsPage extends StatefulWidget {
  const AdminShiftsPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<AdminShiftsPage> createState() => _AdminShiftsPageState();
}

class _AdminShiftsPageState extends State<AdminShiftsPage> {
  int _section = 0;
  String _typeQuery = '';

  /// What every part of the page shows: a whole month, or chosen dates.
  bool _byMonth = true;
  late DateTime _from;
  late DateTime _to;

  /// The month salary changes and the payday belong to: the one the period
  /// starts in.
  DateTime get _month => DateTime(_from.year, _from.month);

  /// Whether the period lies within one month, whose salaries can be
  /// changed.
  bool get _singleMonth => _from.year == _to.year && _from.month == _to.month;

  /// The month's name, or the first and the last day.
  String get _periodLabel => _byMonth
      ? _monthLabel(_month)
      : '${DateFormat('dd.MM.yyyy').format(_from)} — '
            '${DateFormat('dd.MM.yyyy').format(_to)}';
  final _payrollSearchController = TextEditingController();
  final _overtimeSearchController = TextEditingController();
  String _payrollQuery = '';
  String _overtimeQuery = '';
  String? _salaryWorkplaceId;
  String? _workerId;
  // The text last searched for, so the options panel can emphasise it.
  String _workerQueryText = '';
  // How many workers that search matches; the panel lists the first ones.
  int _workerMatches = 0;
  ShiftSchedule? _preview;

  /// In a browser the schedule of the chosen worker is a page of its own,
  /// opened from «Предпросмотр графика»; on a phone it is the tab «График».
  bool _scheduleOpen = false;

  /// The day of the schedule whose details and actions are shown.
  String? _scheduleDay;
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
      final worker = _worker;
      if (worker != null) await _reloadSelectedSchedule(worker);
    });
  }

  /// The chosen worker as the app last saw the account, or nobody once
  /// shifts can no longer be planned for it.
  AppUser? get _worker {
    final user = widget.controller.knownUser(_workerId);
    return user != null &&
            user.active &&
            !user.isAdmin &&
            user.roles.contains('worker')
        ? user
        : null;
  }

  /// The staff is not held in memory: the server finds the workers a typed
  /// text refers to, by name, login, workplace, city, phone or address.
  Future<Iterable<AppUser>> _searchWorkers(TextEditingValue value) async {
    final query = value.text.trim();
    _workerQueryText = value.text;
    // Nobody is listed until the first character is typed.
    if (query.isEmpty) return const [];
    final found = await widget.controller.findUsers(
      query,
      role: 'worker',
      admins: false,
    );
    _workerMatches = found.total;
    return found.items;
  }

  // The people a report search refers to, found by the server.
  late final _payrollPeople = AccountMatcher(
    widget.controller,
    onChanged: _refreshFilters,
  );
  late final _overtimePeople = AccountMatcher(
    widget.controller,
    onChanged: _refreshFilters,
  );

  void _refreshFilters() {
    if (mounted) setState(() {});
  }

  void _setPayrollQuery(String value) {
    setState(() => _payrollQuery = value);
    _payrollPeople.search(value);
  }

  void _setOvertimeQuery(String value) {
    setState(() => _overtimeQuery = value);
    _overtimePeople.search(value);
  }

  List<PayrollRow> _filteredPayrollRows(PayrollReport report) {
    final query = _payrollQuery.trim().toLowerCase();
    if (query.isEmpty) return const [];
    return report.items
        .where(
          (row) =>
              row.userName.toLowerCase().contains(query) ||
              _payrollPeople.ids.contains(row.userId),
        )
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _requestDecisionsRevision = widget.controller.requestDecisionsRevision;
    widget.controller.addListener(_onRequestDecisionChanged);
    final now = DateTime.now();
    _from = DateTime(now.year, now.month);
    _to = DateTime(now.year, now.month + 1, 0);
    // Nobody is preselected: the administrator picks the worker to plan.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _reloadPayroll();
      if (!mounted) return;
      await widget.controller.loadCommonDaysOff(from: _from, to: _to);
      // Replaces the report's loading state even without a listening parent.
      if (mounted) setState(() {});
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
    _payrollPeople.dispose();
    _overtimePeople.dispose();
    _payrollSearchController.dispose();
    _overtimeSearchController.dispose();
    super.dispose();
  }

  Future<void> _reloadPayroll() async {
    final from = _from, to = _to;
    await widget.controller.loadPayrollReport(from: from, to: to);
    await widget.controller.loadOvertimeAssignments(from: from, to: to);
    await widget.controller.loadSalaryDeductions(
      dateOnly(_month).substring(0, 7),
    );
  }

  /// Takes money off the salary [row], or with [addition] adds money to it.
  Future<void> _deductSalary(PayrollRow row, {bool addition = false}) async {
    final month = dateOnly(_month).substring(0, 7);
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _SalaryDeductionDialog(
        controller: widget.controller,
        row: row,
        month: month,
        addition: addition,
      ),
    );
    if (saved != true || !mounted) return;
    await _reloadPayroll();
    if (!mounted) return;
    final s = S.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(addition ? s.additionSaved : s.deductionSaved)),
    );
  }

  Future<void> _cancelSalaryDeduction(SalaryDeduction deduction) async {
    final confirmed = await confirmSalaryDeductionCancel(context, deduction);
    if (!confirmed || !mounted) return;
    final success = await widget.controller.cancelSalaryDeduction(deduction);
    if (success) await _reloadPayroll();
    if (!mounted) return;
    final s = S.of(context);
    showMessage(
      context,
      success
          ? (deduction.isAddition ? s.additionCancelled : s.deductionCancelled)
          : widget.controller.error ??
                (deduction.isAddition
                    ? s.additionCancelFailed
                    : s.deductionCancelFailed),
    );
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
    final selected = await showAppDatePicker(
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
    final worker = _worker;
    if (worker != null) await _reloadSelectedSchedule(worker);
  }

  /// Shows [from]..[to]: every part of the page reads that period.
  Future<void> _showPeriod(DateTime from, DateTime to, {bool? byMonth}) async {
    setState(() {
      _from = from;
      _to = to;
      if (byMonth != null) _byMonth = byMonth;
    });
    await widget.controller.loadCommonDaysOff(from: from, to: to);
    await _reloadPayroll();
    final worker = _worker;
    if (worker != null) await _reloadSelectedSchedule(worker);
  }

  /// Shows the whole month of [day].
  Future<void> _showMonth(DateTime day, {bool? byMonth}) => _showPeriod(
    DateTime(day.year, day.month),
    DateTime(day.year, day.month + 1, 0),
    byMonth: byMonth,
  );

  /// Turns to the month before or after, or moves chosen dates by their own
  /// length.
  Future<void> _stepPeriod(int direction) {
    if (_byMonth) {
      return _showMonth(DateTime(_from.year, _from.month + direction));
    }
    final days = _dayCount(_from, _to) * direction;
    return _showPeriod(
      DateTime(_from.year, _from.month, _from.day + days),
      DateTime(_to.year, _to.month, _to.day + days),
    );
  }

  /// A whole month, or the same days as chosen dates.
  Future<void> _setPeriodMode(bool byMonth) async {
    if (byMonth == _byMonth) return;
    if (byMonth) return _showMonth(_from, byMonth: true);
    setState(() => _byMonth = false);
  }

  /// Chooses the month the way months are chosen in the whole app, or the
  /// dates from its calendar.
  Future<void> _pickPeriod() async {
    if (_byMonth) {
      final month = await showPaymentMonthPicker(
        context,
        initialMonth: _month,
        firstMonth: DateTime(2000),
        title: S.of(context).datePickerPickMonth,
      );
      if (month != null && mounted) await _showMonth(month);
      return;
    }
    final range = await showAppDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2200, 12, 31),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (range == null || !mounted) return;
    final from = DateUtils.dateOnly(range.start);
    final to = DateUtils.dateOnly(range.end);
    if (_dayCount(from, to) > 366) {
      showMessage(context, S.of(context).periodTooLong);
      return;
    }
    await _showPeriod(from, to);
  }

  Future<void> _downloadPayroll(PayrollFileFormat format) async {
    final from = _from;
    final to = _to;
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

  Future<void> _downloadUserPayrollPdf(PayrollRow row) => saveUserPayrollPdf(
    context,
    widget.controller,
    userId: row.userId,
    month: _month,
  );

  /// The field a worker is found in by name, login, workplace or city: in
  /// the rotation card, and in the window the schedule page chooses one in.
  Widget _workerSearchField(
    BuildContext context, {
    required bool mobile,
    required ValueChanged<AppUser> onChosen,
    bool clearsWorker = true,
  }) {
    final controller = widget.controller;
    final selectedWorker = _worker;
    return Autocomplete<AppUser>(
      key: ValueKey('worker-search-${_workerId ?? ''}'),
      // Empty until a worker is chosen: nobody is preselected and no
      // earlier search is kept.
      initialValue: TextEditingValue(text: selectedWorker?.displayName ?? ''),
      // Opens upward when the field sits low on the screen.
      optionsViewOpenDirection: OptionsViewOpenDirection.mostSpace,
      displayStringForOption: (worker) => worker.displayName,
      optionsBuilder: _searchWorkers,
      optionsViewBuilder: (context, onSelected, options) {
        final field = _workerQueryText;
        return WorkerSearchOptions(
          users: options.toList(growable: false),
          total: _workerMatches,
          // Reopened with the chosen name shown: that name is not a search
          // to emphasise.
          query: field == selectedWorker?.displayName ? '' : field,
          selectedUserId: _workerId,
          optionKeyPrefix: 'rotation-worker-option',
          maxWidth: mobile ? MediaQuery.sizeOf(context).width - 72 : 360,
          detailsOf: (worker) => [
            '@${worker.login}',
            worker.workplaceName,
            worker.city,
          ].whereType<String>().join(' · '),
          onSelected: onSelected,
        );
      },
      onSelected: controller.actionLoading ? null : onChosen,
      fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) =>
          TextFormField(
            key: const ValueKey('rotation-worker-search'),
            controller: textController,
            focusNode: focusNode,
            enabled: !controller.actionLoading,
            onFieldSubmitted: (_) => onFieldSubmitted(),
            // Refreshes the "nobody found" hint.
            onChanged: (_) => setState(() {}),
            // Typing replaces the shown name.
            onTap: () => textController.selection = TextSelection(
              baseOffset: 0,
              extentOffset: textController.text.length,
            ),
            decoration: InputDecoration(
              labelText: S.of(context).m212,
              hintText: S.of(context).m213,
              prefixIcon: const Icon(Icons.search_rounded),
              // Shown while there is text: it empties the field itself, as
              // a window does not rebuild with the page.
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: textController,
                builder: (context, value, _) => value.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        key: const ValueKey('rotation-worker-clear'),
                        tooltip: S.of(context).adminClearSearch,
                        onPressed: controller.actionLoading
                            ? null
                            : () {
                                textController.clear();
                                focusNode.requestFocus();
                                // In the card the chosen worker is let go;
                                // in the window of the schedule page the
                                // worker stays until another is chosen.
                                if (clearsWorker) {
                                  setState(() {
                                    _workerId = null;
                                    _preview = null;
                                  });
                                }
                              },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
    );
  }

  /// The day of the month shown whose details are open: the one pressed,
  /// else today in this month, else the month's first day.
  String get _chosenScheduleDay {
    final month = _month;
    final first = dateOnly(month);
    final last = dateOnly(DateTime(month.year, month.month + 1, 0));
    final picked = _scheduleDay;
    if (picked != null &&
        picked.compareTo(first) >= 0 &&
        picked.compareTo(last) <= 0) {
      return picked;
    }
    final today = dateOnly(DateTime.now());
    return today.compareTo(first) >= 0 && today.compareTo(last) <= 0
        ? today
        : first;
  }

  /// The schedule of the chosen worker: a page in a browser, the tab
  /// «График» on a phone.
  Widget _scheduleView(
    BuildContext context,
    AppUser? worker,
    List<ShiftType> regularTypes, {
    required bool compact,
  }) {
    final controller = widget.controller;
    return _WorkerSchedule(
      worker: worker,
      schedule: _preview,
      plans: worker == null ? const [] : controller.selectedShiftRotations,
      month: _month,
      selectedDate: _chosenScheduleDay,
      compact: compact,
      busy: controller.actionLoading,
      canPlan: regularTypes.isNotEmpty,
      onBack: compact ? null : () => setState(() => _scheduleOpen = false),
      onPickWorker: _pickWorker,
      onStep: (direction) => _showMonth(
        DateTime(_month.year, _month.month + direction),
        byMonth: true,
      ),
      onPickMonth: () async {
        final month = await showPaymentMonthPicker(
          context,
          initialMonth: _month,
          firstMonth: DateTime(2000),
          title: S.of(context).datePickerPickMonth,
        );
        if (month != null && mounted) await _showMonth(month, byMonth: true);
      },
      onCycle: () => _showRotationDialog(context, controller, worker!),
      onDay: () =>
          _showShiftOverrideDialog(context, controller, worker!, regularTypes),
      onAbsence: () => _showInterruptionDialog(context, controller, worker!),
      onPdf: () => _downloadShiftSchedulePdf(worker!),
      onEditInterruption: (plan) => _showInterruptionDialog(
        context,
        controller,
        worker!,
        editing: plan,
      ),
      onSelectDay: (date) => setState(() => _scheduleDay = date),
      onEdit: (day) => _showShiftOverrideDialog(
        context,
        controller,
        worker!,
        regularTypes,
        initialDay: day,
      ),
      onDelete: (day) => _removeScheduledShift(worker!, day),
      onDeleteExtra: (day, extra) =>
          _removeApprovedExtraShift(worker!, day, extra),
      onRestore: (day) => _restoreShiftOverride(worker!, day),
      onNoShow: (day) => _toggleNoShow(worker!, day),
      onExtraBreak: (day) => _editExtraBreak(worker!, day),
      onOvertime: (day) async {
        // Overtime the day already has is changed, not assigned again.
        final existing = day.overtimeMinutes > 0
            ? await _overtimeOf(worker!, day.date)
            : null;
        if (!mounted) return;
        final saved = existing != null
            ? await _showOvertimeDialog(
                this.context,
                controller,
                assignment: existing,
              )
            : await showOvertimeAssignDialog(
                this.context,
                controller,
                worker: worker!,
                workDate: DateTime.parse(day.date),
              );
        if (saved && mounted) await _reloadOvertimeAndSchedule();
      },
    );
  }

  /// The overtime assigned to [worker] on [date]: from the list the page
  /// holds, else read for that day alone. Null when there is none.
  Future<OvertimeAssignment?> _overtimeOf(AppUser worker, String date) async {
    bool ofDay(OvertimeAssignment item) =>
        item.userId == worker.id && item.workDate == date && !item.isCancelled;
    final held = widget.controller.overtimeAssignments.where(ofDay).firstOrNull;
    if (held != null) return held;
    final token = widget.controller.token;
    if (token == null) return null;
    try {
      final day = DateTime.parse(date);
      final found = await widget.controller.repository.getOvertimeAssignments(
        token,
        from: day,
        to: day,
        userId: worker.id,
      );
      return found.where(ofDay).firstOrNull;
    } on RepositoryException {
      return null;
    }
  }

  /// The window «Выбрать сотрудника» of the schedule page: the same search.
  Future<void> _pickWorker() async {
    final s = S.of(context);
    final chosen = await showDialog<AppUser>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(s.workerSchedulePick),
        content: SizedBox(
          width: 420,
          child: _workerSearchField(
            dialogContext,
            mobile: AdminMobileScope.maybeOf(context) != null,
            onChosen: (worker) => Navigator.pop(dialogContext, worker),
            clearsWorker: false,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.m62),
          ),
        ],
      ),
    );
    if (chosen != null && mounted) await _selectWorker(chosen.id);
  }

  Future<void> _selectWorker(String userId) async {
    setState(() {
      _workerId = userId;
      _scheduleDay = null;
    });
    final user = _worker;
    if (user == null) return;
    await widget.controller.loadShiftRotations(user);
    await _reloadSelectedSchedule(user);
  }

  Future<void> _reloadSelectedSchedule(AppUser user) async {
    // The schedule is a calendar of the month the period starts in.
    final month = _month;
    final schedule = await widget.controller.loadUserSchedule(
      user,
      from: month,
      days: DateTime(month.year, month.month + 1, 0).day,
    );
    if (mounted) setState(() => _preview = schedule);
  }

  Future<void> _downloadShiftSchedulePdf(AppUser worker) =>
      saveShiftSchedulePdf(
        context,
        widget.controller,
        worker: worker,
        month: _month,
      );

  /// Adds a common day off, or with [day] changes it.
  Future<void> _editDayOff([CommonDayOff? day]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) =>
          _CommonDayOffDialog(controller: widget.controller, editing: day),
    );
    if (saved != true || !mounted) return;
    await _reloadOvertimeAndSchedule();
    if (!mounted) return;
    showMessage(context, S.of(context).commonDayOffSaved);
  }

  /// Takes a common day off back, once asked: the shifts come back.
  Future<void> _deleteDayOff(CommonDayOff day) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(S.of(context).commonDayOffDeleteTitle),
        content: Text(S.of(context).commonDayOffDeleteText(day.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.of(context).m62),
          ),
          FilledButton(
            key: const ValueKey('common-day-off-delete-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(S.of(context).m59),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await widget.controller.deleteCommonDayOff(day);
    if (deleted) await _reloadOvertimeAndSchedule();
    if (!mounted) return;
    showMessage(
      context,
      deleted
          ? S.of(context).commonDayOffDeleted
          : widget.controller.error ?? S.of(context).commonDayOffDeleteFailed,
    );
  }

  /// Overtime for everybody of one shift on one day.
  Future<void> _assignShiftDayOvertime() async {
    final result = await showDialog<ShiftDayOvertimeResult>(
      context: context,
      builder: (_) => _ShiftDayOvertimeDialog(controller: widget.controller),
    );
    if (result == null || !mounted) return;
    await _reloadOvertimeAndSchedule();
    if (!mounted) return;
    showMessage(context, S.of(context).shiftDayAssigned(result.count));
  }

  /// One amount off, or onto, the salaries of a group.
  Future<void> _changeGroupSalary() async {
    final result = await showDialog<SalaryGroupResult>(
      context: context,
      builder: (_) => _GroupSalaryDialog(
        controller: widget.controller,
        month: dateOnly(_month).substring(0, 7),
      ),
    );
    if (result == null || !mounted) return;
    await _reloadPayroll();
    if (!mounted) return;
    showMessage(
      context,
      result.skipped > 0
          ? S.of(context).salaryGroupSavedSkipped(result.count, result.skipped)
          : S.of(context).salaryGroupSaved(result.count),
    );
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
      final worker = _worker;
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
    final selectedWorker = _worker;
    // Counted by the server; the page holds no list of the staff.
    final workerCount = controller.userCounts.assignableWorkers;
    final regularTypeCount = controller.shiftTypes
        .where((type) => !type.isExtra)
        .length;
    // A day can only be replaced by an active shift of the worker's own
    // workplace or a global one, never by a shift made for another workplace.
    final regularTypes = controller.shiftTypes
        .where(
          (type) =>
              type.active &&
              !type.isExtra &&
              (selectedWorker == null ||
                  type.workplaceId == null ||
                  type.workplaceId == selectedWorker.workplaceId),
        )
        .toList(growable: false);
    // In a browser the schedule is a page of its own, in place of this one.
    if (!mobile && _scheduleOpen) {
      return CustomScrollView(
        key: const ValueKey('schedule-page'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: _scheduleView(
                    context,
                    selectedWorker,
                    regularTypes,
                    compact: false,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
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
    final filteredOvertime = controller.overtimeAssignments
        .where(
          (assignment) =>
              overtimeQuery.isNotEmpty &&
              (assignment.userName.toLowerCase().contains(overtimeQuery) ||
                  _overtimePeople.ids.contains(assignment.userId)),
        )
        .toList();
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
    final totalDeducted =
        report?.items.fold<int>(
          0,
          (total, row) => total + row.salaryDeductionMinor,
        ) ??
        0;
    final totalAdded =
        report?.items.fold<int>(
          0,
          (total, row) => total + row.salaryAdditionMinor,
        ) ??
        0;
    final totalGross =
        totalActual + totalHousing + totalAdvances + totalDeducted - totalAdded;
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
          note: S.of(context).m197(regularTypeCount),
        ),
        MetricCard(
          icon: Icons.event_repeat_rounded,
          value: '$workerCount',
          label: S.of(context).m198,
          note: S.of(context).m199,
          iconColor: const Color(0xFF2563EB),
        ),
        MetricCard(
          icon: Icons.account_balance_wallet_outlined,
          value: '${formatKc(totalPlanned)} Kč',
          label: S.of(context).m200,
          note: _periodLabel,
          iconColor: const Color(0xFFD97706),
        ),
        MetricCard(
          icon: Icons.verified_outlined,
          value: '${formatKc(totalGross)} Kč',
          deduction: totalHousing > 0
              ? S.of(context).m201(formatKc(totalHousing))
              : null,
          deductions: [
            if (totalDeducted > 0)
              '${formatKc(totalDeducted)} Kč ${S.of(context).deductionShort}',
            if (totalAdvances > 0)
              '${formatKc(totalAdvances)} Kč · ${S.of(context).advance}',
          ],
          additions: [
            if (totalAdded > 0)
              '${formatKc(totalAdded)} Kč ${S.of(context).additionShort}',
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
              .m205(controller.overtimeAssignments.length, _periodLabel),
          iconColor: const Color(0xFF7C3AED),
        ),
      ],
    );
    final periodBar = _PeriodBar(
      byMonth: _byMonth,
      label: capitalized(_periodLabel),
      compact: mobile,
      onMode: controller.actionLoading ? null : _setPeriodMode,
      onToday: controller.actionLoading
          ? null
          : () => _showMonth(DateTime.now()),
      onStep: controller.actionLoading ? null : _stepPeriod,
      onPick: controller.actionLoading ? null : _pickPeriod,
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
          AdminUnderlineTabs(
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
          const SizedBox(height: 10),
          // The tab «График» turns its own months.
          if (_section == 2 || _section == 3) ...[
            periodBar,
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
          else ...[
            payrollSummary,
            const SizedBox(height: 20),
            periodBar,
          ],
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
          if (mobile)
            _scheduleView(context, selectedWorker, regularTypes, compact: true)
          else ...[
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
                  if (workerCount == 0)
                    Text(S.of(context).m211)
                  else
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: mobile ? double.infinity : 320,
                          child: _workerSearchField(
                            context,
                            mobile: mobile,
                            onChosen: (worker) => _selectWorker(worker.id),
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
          // «Предпросмотр графика» opens the page of the schedule.
          if (selectedWorker != null) ...[
            const SizedBox(height: 20),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                key: const ValueKey('schedule-preview-open'),
                contentPadding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
                leading: const Icon(Icons.calendar_view_month_outlined),
                title: Text(S.of(context).m272),
                subtitle: Text(() {
                  final days = _preview?.items;
                  if (days == null) return S.of(context).m273;
                  final working = days
                      .where(
                        (day) =>
                            day.baseShift != null ||
                            day.approvedExtras.isNotEmpty,
                      )
                      .length;
                  return S
                      .of(context)
                      .workerScheduleSummary(working, days.length - working);
                }()),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      S.of(context).workerScheduleOpen,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
                onTap: () => setState(() => _scheduleOpen = true),
              ),
            ),
          ],
          ],
          const SizedBox(height: 32),
          SectionHeader(
            title: S.of(context).commonDaysOff,
            subtitle: S.of(context).commonDaysOffHint,
            trailing: AdminHeaderAction(
              key: const ValueKey('common-day-off-add'),
              onPressed: controller.actionLoading ? null : () => _editDayOff(),
              icon: Icons.add_rounded,
              label: S.of(context).commonDayOffAdd,
            ),
          ),
          const SizedBox(height: 12),
          _CommonDaysOffCard(
            days: controller.commonDaysOff,
            period: _periodLabel,
            onEdit: controller.actionLoading ? null : _editDayOff,
            onDelete: controller.actionLoading ? null : _deleteDayOff,
          ),
          const SizedBox(height: 32),
        ],
        if (!mobile || _section == 2) ...[
          SectionHeader(
            title: S.of(context).m218,
            subtitle: S.of(context).m219,
            trailing: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _TonalHeaderAction(
                  key: const ValueKey('overtime-shift-day'),
                  onPressed: controller.actionLoading || regularTypes.isEmpty
                      ? null
                      : _assignShiftDayOvertime,
                  label: S.of(context).shiftDayOvertime,
                  icon: Icons.groups_outlined,
                ),
                AdminHeaderAction(
                  key: const ValueKey('overtime-create'),
                  onPressed: controller.actionLoading
                      ? null
                      : () async {
                          final saved = await _showOvertimeDialog(
                            context,
                            controller,
                          );
                          if (saved && mounted) {
                            await _reloadOvertimeAndSchedule();
                          }
                        },
                  label: S.of(context).m220,
                  icon: Icons.add_rounded,
                ),
              ],
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: TextFormField(
              key: const ValueKey('overtime-user-search'),
              controller: _overtimeSearchController,
              onChanged: _setOvertimeQuery,
              decoration: InputDecoration(
                labelText: S.of(context).announcementSearch,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _overtimeQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: S.of(context).m230,
                        onPressed: () {
                          _overtimeSearchController.clear();
                          _setOvertimeQuery('');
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
            trailing: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                if (_singleMonth && salaryDeductionMonthOpen(_month))
                  _TonalHeaderAction(
                    key: const ValueKey('salary-group'),
                    onPressed: controller.actionLoading
                        ? null
                        : _changeGroupSalary,
                    label: S.of(context).salaryGroupAction,
                    icon: Icons.group_outlined,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // The salary of a month is changed, and paid, a month at a time.
          if (!_singleMonth)
            Card(
              key: const ValueKey('payroll-month-only'),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                leading: const Icon(Icons.info_outline_rounded),
                title: Text(S.of(context).periodMonthOnlyActions),
              ),
            )
          else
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
                  WorkplacePicker(
                    key: const ValueKey('salary-payment-workplace'),
                    workplaces: controller.workplaces,
                    value: _salaryWorkplaceId ?? '',
                    label: S.of(context).salaryPaymentScope,
                    allTitle: S.of(context).salaryPaymentGlobal,
                    allSubtitle: S.of(context).salaryPaymentGlobalHint,
                    enabled: !controller.actionLoading,
                    onChanged: (value) => setState(
                      () => _salaryWorkplaceId = value.isEmpty ? null : value,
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
                          onChanged: _setPayrollQuery,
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
                                      _setPayrollQuery('');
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
                            deductions: [
                              for (final item in controller.salaryDeductions)
                                if (item.userId ==
                                        filteredPayrollRows[index].userId &&
                                    item.month ==
                                        dateOnly(_month).substring(0, 7))
                                  item,
                            ],
                            monthLabel: _monthName(_month),
                            onDeduct:
                                _singleMonth && salaryDeductionMonthOpen(_month)
                                ? () =>
                                      _deductSalary(filteredPayrollRows[index])
                                : null,
                            onAdd:
                                _singleMonth && salaryDeductionMonthOpen(_month)
                                ? () => _deductSalary(
                                    filteredPayrollRows[index],
                                    addition: true,
                                  )
                                : null,
                            onCancelDeduction: _cancelSalaryDeduction,
                            onPayrollPdf: () => _downloadUserPayrollPdf(
                              filteredPayrollRows[index],
                            ),
                            onShiftPdf: () async {
                              final user = await controller.userById(
                                filteredPayrollRows[index].userId,
                              );
                              if (user != null && mounted) {
                                await _downloadShiftSchedulePdf(user);
                              }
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
    final saved = await showDialog<({DateTime date, bool extra})>(
      context: pageContext,
      builder: (context) => _ShiftDayDialog(
        controller: controller,
        worker: worker,
        types: regularTypes,
        initialDay: initialDay,
        month: _month,
      ),
    );
    if (saved != null && mounted) {
      final workDate = DateUtils.dateOnly(saved.date);
      if (workDate.isBefore(_from) || workDate.isAfter(_to)) {
        await _showMonth(workDate);
      } else {
        await _reloadPayroll();
        await _reloadSelectedSchedule(worker);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved.extra
                ? S.of(context).adminExtraShiftAssigned
                : S.of(context).m242,
          ),
        ),
      );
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

  /// A lunch added to the shift of one day, on top of the shift type's.
  Future<void> _editExtraBreak(AppUser worker, ShiftScheduleDay day) async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (_) => _ExtraBreakDialog(
        controller: widget.controller,
        worker: worker,
        day: day,
      ),
    );
    if (minutes == null || !mounted) return;
    await _reloadPayroll();
    await _reloadSelectedSchedule(worker);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          minutes == 0
              ? S.of(context).extraBreakRemoved
              : S.of(context).extraBreakSaved,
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

  /// Asks before a shift is taken out of the schedule of [worker], takes it
  /// out, reads the pay and the schedule again, and says how that went.
  Future<void> _removeShift(
    AppUser worker, {
    required String title,
    required String text,
    required Key confirmKey,
    required Future<bool> Function() remove,
    required String done,
    required String failed,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.of(context).m62),
          ),
          FilledButton.icon(
            key: confirmKey,
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.delete_outline_rounded),
            label: Text(S.of(context).m247),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final success = await remove();
    if (success) {
      await _reloadPayroll();
      await _reloadSelectedSchedule(worker);
    }
    if (!mounted) return;
    showMessage(context, success ? done : widget.controller.error ?? failed);
  }

  Future<void> _removeScheduledShift(
    AppUser worker,
    ShiftScheduleDay day,
  ) async {
    if (day.baseShift == null) return;
    await _removeShift(
      worker,
      title: S.of(context).m245,
      text: S.of(context).m246(day.date, worker.displayName),
      confirmKey: const ValueKey('confirm-delete-scheduled-shift'),
      remove: () => widget.controller.setShiftOverride(
        worker,
        workDate: DateTime.parse(day.date),
        shiftTypeId: null,
      ),
      done: S.of(context).m248(day.date),
      failed: S.of(context).m249,
    );
  }

  Future<void> _removeApprovedExtraShift(
    AppUser worker,
    ShiftScheduleDay day,
    ShiftRequest extra,
  ) => _removeShift(
    worker,
    title: S.of(context).m250,
    text: S.of(context).m251(extra.shiftTypeName, day.date, worker.displayName),
    confirmKey: const ValueKey('confirm-delete-extra-shift'),
    remove: () => widget.controller.deleteShiftRequest(extra),
    done: S.of(context).m252,
    failed: S.of(context).m253,
  );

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
                              final selected = await showAppDatePicker(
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
                                final selected = await showAppDatePicker(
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
    final today = DateTime(now.year, now.month, now.day);
    final currentPlan =
        controller.selectedShiftRotations
            .where((plan) => plan.appliesOn(dateOnly(today)))
            .firstOrNull ??
        controller.selectedShiftRotations.firstOrNull;
    // Editing a cycle starts a new version today, never silently rewrites its origin.
    final effectiveFrom = currentPlan == null ? employmentDate ?? today : today;
    var steps =
        currentPlan?.steps
            .where((step) => types.any((type) => type.id == step.id))
            .map((type) => type.id)
            .toList() ??
        <String>[types.first.id];
    if (steps.isEmpty) steps = [types.first.id];

    final saved = await showDialog<bool>(
      context: pageContext,
      builder: (_) => _RotationDialog(
        controller: controller,
        worker: worker,
        types: types,
        employmentDate: employmentDate,
        initialFrom: effectiveFrom,
        initialSteps: steps,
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

/// The weekly cycle of the shifts of one worker: the day it starts on and
/// the shift of each of its weeks, in their order. Pops with true once the
/// cycle was saved.
class _RotationDialog extends StatefulWidget {
  const _RotationDialog({
    required this.controller,
    required this.worker,
    required this.types,
    required this.initialFrom,
    required this.initialSteps,
    this.employmentDate,
  });

  final AppController controller;
  final AppUser worker;

  /// The shift types a week can be given: the active regular ones of the
  /// worker's workplace and of no workplace.
  final List<ShiftType> types;
  final DateTime initialFrom;

  /// The shift type of each week, by its id.
  final List<String> initialSteps;

  /// The first working day of the worker, when it is known.
  final DateTime? employmentDate;

  @override
  State<_RotationDialog> createState() => _RotationDialogState();
}

class _RotationDialogState extends State<_RotationDialog> {
  static const _mostWeeks = 52;

  // The colours of the shift card a worker sees.
  static const _heroFill = Color(0xFF4C1D95);
  static const _heroSoft = Color(0xFFDDD6FE);
  static const _tint = Color(0xFFEDE9FE);

  late DateTime effectiveFrom = widget.initialFrom;
  late List<String> steps = [...widget.initialSteps];

  /// The week whose list of shifts is open.
  int? _openWeek;

  ShiftType _type(String id) => widget.types.firstWhere(
    (type) => type.id == id,
    orElse: () => widget.types.first,
  );

  Future<void> _pickDate() async {
    final selected = await showAppDatePicker(
      context: context,
      initialDate: effectiveFrom,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
    );
    if (selected != null && mounted) setState(() => effectiveFrom = selected);
  }

  Future<void> _save() async {
    final controller = widget.controller;
    final success = await controller.saveShiftRotation(
      widget.worker,
      effectiveFrom: effectiveFrom,
      shiftTypeIds: steps,
      workingWeekdays: const [1, 2, 3, 4, 5, 6, 7],
      typeDaysOnly: true,
    );
    if (!mounted) return;
    if (controller.currentUser == null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else if (success) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: compactSurfaceTheme(Theme.of(context)),
    // The error of a refused save and the busy state come from the controller.
    child: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => _dialog(context),
    ),
  );

  Widget _dialog(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final mobile = MediaQuery.sizeOf(context).width < 720;
    final locale = Localizations.localeOf(context).languageCode;
    final busy = widget.controller.actionLoading;
    final tint = dark ? colors.primaryContainer : _tint;
    final ink = dark ? colors.onPrimaryContainer : _heroFill;
    final gap = SizedBox(height: mobile ? 14 : 16);
    final label = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: .5,
      color: colors.onSurfaceVariant,
    );
    final employment = widget.employmentDate;
    final workplace = widget.worker.workplaceName;

    final quickStyle = OutlinedButton.styleFrom(
      foregroundColor: colors.onSurface,
      backgroundColor: colors.surface,
      side: BorderSide(color: colors.outlineVariant),
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    );
    final todayButton = OutlinedButton(
      key: const ValueKey('rotation-start-today'),
      style: quickStyle,
      onPressed: busy
          ? null
          : () => setState(
              () => effectiveFrom = DateUtils.dateOnly(DateTime.now()),
            ),
      child: Text(s.m497),
    );
    final employmentButton = employment == null
        ? null
        : OutlinedButton(
            key: const ValueKey('rotation-start-from-employment'),
            style: quickStyle,
            onPressed: busy
                ? null
                : () => setState(() => effectiveFrom = employment),
            child: Text(
              s.rotationFromFirstDay(
                DateFormat('d MMMM', locale).format(employment),
              ),
              textAlign: TextAlign.center,
            ),
          );

    Widget option(ShiftType type, bool selected) => Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? tint : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  type.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: selected ? ink : colors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${type.scheduleLabel} · ${_weekdaysLabel(type.workingWeekdays)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: selected ? ink : colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (selected) ...[
            const SizedBox(width: 12),
            Icon(Icons.check_rounded, size: 20, color: ink),
          ],
        ],
      ),
    );

    Widget week(int index) {
      final type = _type(steps[index]);
      final open = _openWeek == index;
      final name = Text(
        type.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: colors.onSurface,
        ),
      );
      final hours = Text(
        type.scheduleLabel,
        style: TextStyle(
          fontSize: mobile ? 13 : 14,
          color: colors.onSurfaceVariant,
        ),
      );
      Widget control(
        String id,
        String tooltip,
        IconData icon,
        VoidCallback? onPressed,
      ) => IconButton(
        key: ValueKey('rotation-week-$id-$index'),
        tooltip: tooltip,
        onPressed: busy ? null : onPressed,
        iconSize: 20,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 44, height: 44),
        color: colors.onSurfaceVariant,
        style: IconButton.styleFrom(
          // 44 is the size to touch as well as the size to see.
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: Icon(icon),
      );
      Widget pill(int weekday) {
        final working = type.workingWeekdays.contains(weekday);
        final box = Container(
          constraints: const BoxConstraints(minWidth: 36, minHeight: 24),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: working ? tint : null,
            border: working ? null : Border.all(color: colors.outlineVariant),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            _weekdayShortLabel(weekday),
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: 12,
              fontWeight: working ? FontWeight.w600 : FontWeight.w400,
              color: working ? ink : colors.onSurfaceVariant,
            ),
          ),
        );
        // On a phone the seven days share the width of the card.
        return mobile ? Expanded(child: box) : box;
      }

      return Container(
        key: ValueKey('rotation-week-$index'),
        padding: mobile
            ? const EdgeInsets.fromLTRB(12, 4, 4, 12)
            : const EdgeInsets.fromLTRB(14, 4, 6, 12),
        decoration: BoxDecoration(
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.m259(index + 1),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: dark ? colors.primary : _heroFill,
                    ),
                  ),
                ),
                control(
                  'up',
                  s.m108,
                  Icons.arrow_upward_rounded,
                  index == 0
                      ? null
                      : () => setState(
                          () => steps.insert(index - 1, steps.removeAt(index)),
                        ),
                ),
                control(
                  'down',
                  s.m109,
                  Icons.arrow_downward_rounded,
                  index == steps.length - 1
                      ? null
                      : () => setState(
                          () => steps.insert(index + 1, steps.removeAt(index)),
                        ),
                ),
                control(
                  'remove',
                  s.m260,
                  Icons.close_rounded,
                  steps.length == 1
                      ? null
                      : () => setState(() => steps.removeAt(index)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              // The list opens under the field, as wide as it.
              child: LayoutBuilder(
                builder: (context, box) => PopupMenuButton<String>(
                  key: ValueKey('rotation-week-shift-$index'),
                  enabled: !busy,
                  tooltip: '',
                  padding: EdgeInsets.zero,
                  position: PopupMenuPosition.under,
                  offset: const Offset(0, 6),
                  menuPadding: const EdgeInsets.all(6),
                  constraints: BoxConstraints.tightFor(width: box.maxWidth),
                  color: colors.surface,
                  surfaceTintColor: Colors.transparent,
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  onOpened: () => setState(() => _openWeek = index),
                  onCanceled: () => setState(() => _openWeek = null),
                  onSelected: (value) => setState(() {
                    steps[index] = value;
                    _openWeek = null;
                  }),
                  itemBuilder: (context) => [
                    for (final item in widget.types)
                      PopupMenuItem<String>(
                        key: ValueKey('rotation-week-option-$index-${item.id}'),
                        value: item.id,
                        height: 60,
                        padding: EdgeInsets.zero,
                        child: option(item, item.id == steps[index]),
                      ),
                  ],
                  child: Semantics(
                    button: true,
                    label: s.rotationWeekShift(index + 1),
                    child: Container(
                      constraints: BoxConstraints(minHeight: mobile ? 56 : 52),
                      padding: EdgeInsets.symmetric(
                        horizontal: open ? 13 : 14,
                        vertical: open ? 5 : 6,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        border: Border.all(
                          color: open ? colors.primary : colors.outlineVariant,
                          width: open ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            // On a phone the hours stand under the name.
                            child: mobile
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      name,
                                      const SizedBox(height: 1),
                                      hours,
                                    ],
                                  )
                                : name,
                          ),
                          if (!mobile) ...[const SizedBox(width: 12), hours],
                          const SizedBox(width: 12),
                          Icon(
                            open
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 18,
                            color: open
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              // The working days of the shift type of this week.
              child: Semantics(
                label: _weekdaysLabel(type.workingWeekdays),
                child: ExcludeSemantics(
                  child: Row(
                    key: ValueKey('rotation-week-days-$index'),
                    children: [
                      for (var weekday = 1; weekday <= 7; weekday++) ...[
                        if (weekday > 1) const SizedBox(width: 4),
                        pill(weekday),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget figure(String id, String name, String value) => _HeroFigure(
      valueKey: ValueKey('rotation-result-$id'),
      name: name,
      value: value,
      nameStyle: label.copyWith(color: _heroSoft),
    );

    final textButton = TextButton.styleFrom(
      minimumSize: const Size(0, 44),
      padding: EdgeInsets.symmetric(horizontal: mobile ? 14 : 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    );
    final cancel = TextButton(
      key: const ValueKey('rotation-cancel'),
      style: textButton,
      onPressed: () => Navigator.pop(context, false),
      child: Text(s.m62),
    );
    final save = FilledButton(
      key: const ValueKey('rotation-save'),
      style: FilledButton.styleFrom(
        minimumSize: Size(0, mobile ? 48 : 44),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mobile ? 14 : 12),
        ),
        textStyle: TextStyle(
          fontSize: mobile ? 16 : 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      onPressed: busy ? null : _save,
      child: Text(s.m262),
    );
    final canAdd = !busy && steps.length < _mostWeeks;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: dark ? BorderSide(color: colors.outlineVariant) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        key: const ValueKey('rotation-dialog'),
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(mobile ? 20 : 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.repeat_rounded, size: 22, color: ink),
                  ),
                  SizedBox(width: mobile ? 12 : 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.rotationTitle,
                          style: TextStyle(
                            fontSize: mobile ? 19 : 20,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            widget.worker.displayName,
                            if (workplace != null && workplace.isNotEmpty)
                              workplace,
                          ].join(' · '),
                          key: const ValueKey('rotation-subtitle'),
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              gap,
              Text(s.rotationStartLabel.toUpperCase(), style: label),
              const SizedBox(height: 8),
              Material(
                color: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const ValueKey('rotation-start-date'),
                  onTap: busy ? null : _pickDate,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_month_outlined,
                            size: 20,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              capitalized(
                                DateFormat(
                                  mobile ? 'EE, d MMMM y' : 'EEEE, d MMMM y',
                                  locale,
                                ).format(effectiveFrom),
                              ),
                              key: const ValueKey('rotation-start-label'),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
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
              ),
              // Quick choices of the start: on a phone only the first working
              // day; beside "today" it takes the rest of the row.
              if (mobile) ...[
                if (employmentButton != null) ...[
                  const SizedBox(height: 8),
                  employmentButton,
                ],
              ] else ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    todayButton,
                    if (employmentButton != null) ...[
                      const SizedBox(width: 8),
                      Expanded(child: employmentButton),
                    ],
                  ],
                ),
              ],
              gap,
              Text(s.rotationWeeksLabel.toUpperCase(), style: label),
              const SizedBox(height: 2),
              Text(
                s.rotationWeeksHint,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: colors.onSurfaceVariant,
                ),
              ),
              for (var index = 0; index < steps.length; index++) ...[
                const SizedBox(height: 8),
                week(index),
              ],
              const SizedBox(height: 8),
              CustomPaint(
                painter: _DashedBorderPainter(
                  color: colors.primary.withValues(alpha: canAdd ? .5 : .25),
                  radius: 14,
                ),
                child: TextButton.icon(
                  key: const ValueKey('rotation-add-week'),
                  style: TextButton.styleFrom(
                    foregroundColor: colors.primary,
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: canAdd
                      ? () => setState(
                          () => steps = [...steps, widget.types.first.id],
                        )
                      : null,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(s.m261),
                ),
              ),
              gap,
              Container(
                key: const ValueKey('rotation-summary'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: _heroFill,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: figure(
                            'length',
                            s.rotationLengthLabel,
                            s.rotationWeeks(steps.length),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: figure(
                            'start',
                            s.rotationStartsLabel,
                            DateFormat('d MMMM', locale).format(effectiveFrom),
                          ),
                        ),
                      ],
                    ),
                    // On a phone the order of the weeks is spelled out too.
                    if (mobile) ...[
                      const SizedBox(height: 10),
                      Text(
                        [
                          for (final id in steps) _type(id).name,
                          if (steps.length > 1)
                            s.rotationOrderAgain(_type(steps.first).name),
                        ].join(' → '),
                        key: const ValueKey('rotation-order'),
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: _heroSoft,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.controller.error case final error?) ...[
                const SizedBox(height: 12),
                Text(
                  error,
                  key: const ValueKey('rotation-error'),
                  style: TextStyle(fontSize: 13, color: colors.error),
                ),
              ],
              SizedBox(height: mobile ? 16 : 20),
              if (mobile) ...[
                save,
                const SizedBox(height: 4),
                cancel,
              ] else
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: 8,
                  overflowSpacing: 4,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: [cancel, save],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rounded outline drawn in dashes: a place where something is added.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.5),
          Radius.circular(radius),
        ),
      );
    for (final metric in outline.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 7) {
        final end = at + 4 > metric.length ? metric.length : at + 4;
        canvas.drawPath(metric.extractPath(at, end), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

/// Assigns one day of a worker: a day off, a shift of the worker's workplace
/// or an extra shift that repeats the regular one.
class _ShiftDayDialog extends StatefulWidget {
  const _ShiftDayDialog({
    required this.controller,
    required this.worker,
    required this.types,
    required this.month,
    this.initialDay,
  });

  final AppController controller;
  final AppUser worker;
  final List<ShiftType> types;
  final DateTime month;
  final ShiftScheduleDay? initialDay;

  @override
  State<_ShiftDayDialog> createState() => _ShiftDayDialogState();
}

class _ShiftDayDialogState extends State<_ShiftDayDialog> {
  static const _dayOff = '__day_off__';
  static const _extra = '__extra__';

  late DateTime _workDate;
  late String _selection;
  var _startTime = '06:00';
  var _endTime = '14:00';
  final _note = TextEditingController();

  /// Null while the worker's schedule around the date is being read.
  ExtraShiftResolution? _extraShift;
  var _extraFailed = false;
  var _searchingDayOff = false;
  var _extraLoad = 0;

  ShiftType? get _selectedType =>
      widget.types.where((type) => type.id == _selection).firstOrNull;

  String _endFor(ShiftType type) {
    if (type.endTime case final end?) return normalizeClockText(end);
    final start = parseClockMinutes(type.startTime) ?? 0;
    final end = (start + type.durationMinutes) % (24 * 60);
    return '${(end ~/ 60).toString().padLeft(2, '0')}:${(end % 60).toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    final day = widget.initialDay;
    _workDate = day == null
        ? DateTime(widget.month.year, widget.month.month, 1)
        : DateTime.parse(day.date);
    final current = day?.baseShift?.id;
    _selection = widget.types.any((type) => type.id == current)
        ? current!
        : day != null || widget.types.isEmpty
        ? _dayOff
        : widget.types.first.id;
    final initialType = day?.baseShift ?? _selectedType;
    if (initialType != null) {
      _startTime = initialType.startTime;
      _endTime = _endFor(initialType);
    }
    _loadExtraShift();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _loadExtraShift() async {
    final load = ++_extraLoad;
    setState(() {
      _extraShift = null;
      _extraFailed = false;
    });
    ExtraShiftResolution? resolved;
    try {
      resolved = await widget.controller.previewExtraShift(
        _workDate,
        worker: widget.worker,
      );
    } catch (_) {
      resolved = null;
    }
    if (!mounted || load != _extraLoad) return;
    setState(() {
      _extraShift = resolved;
      _extraFailed = resolved == null;
      if (_selection == _extra && resolved?.shift == null) _selection = _dayOff;
    });
  }

  Future<void> _pickDate() async {
    final selected = await showAppDatePicker(
      context: context,
      initialDate: _workDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _workDate = selected;
      if (_selection == _extra) _selection = _dayOff;
    });
    await _loadExtraShift();
  }

  /// Selects the extra shift. From a working day it first moves, like the
  /// worker's own request, to the nearest day off within two weeks.
  Future<void> _chooseExtra() async {
    if (_extraShift?.shift != null) {
      setState(() => _selection = _extra);
      return;
    }
    final s = S.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final load = ++_extraLoad;
    setState(() => _searchingDayOff = true);
    var date = _workDate;
    ExtraShiftResolution? resolved = _extraShift;
    try {
      for (
        var step = 0;
        step < 14 && resolved?.problem == ExtraShiftProblem.onWorkday;
        step++
      ) {
        date = date.add(const Duration(days: 1));
        resolved = await widget.controller.previewExtraShift(
          date,
          worker: widget.worker,
        );
      }
    } catch (_) {
      resolved = null;
    }
    if (!mounted || load != _extraLoad) return;
    final found = resolved;
    if (found?.shift == null) {
      setState(() => _searchingDayOff = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            found == null
                ? s.extraShiftScheduleFailed
                : s.adminExtraShiftOnWorkday,
          ),
        ),
      );
      return;
    }
    setState(() {
      _searchingDayOff = false;
      _workDate = date;
      _extraShift = found;
      _selection = _extra;
    });
  }

  /// Why an extra shift cannot be given, or null when it can.
  String? _extraProblem(S s) {
    if (_extraFailed) return s.extraShiftScheduleFailed;
    final resolved = _extraShift;
    if (resolved == null) return s.adminExtraShiftChecking;
    return switch (resolved.problem) {
      // Choosing it from a working day moves to the nearest day off.
      null || ExtraShiftProblem.onWorkday => null,
      ExtraShiftProblem.unavailable => s.adminExtraShiftUnavailable,
      ExtraShiftProblem.exists => s.adminExtraShiftExists,
      ExtraShiftProblem.noSchedule => s.adminExtraShiftNoSchedule,
    };
  }

  String _typeDetails(S s, ShiftType type) {
    final label = type.scheduleLabel;
    if (type.workingWeekdays.contains(_workDate.weekday)) return label;
    return '$label · ${s.adminShiftUsually(_weekdaysLabel(type.workingWeekdays))}';
  }

  Future<void> _save() async {
    final s = S.of(context);
    final controller = widget.controller;
    final bool success;
    if (_selection == _extra) {
      success = await controller.assignExtraShift(
        widget.worker,
        workDate: _workDate,
        note: _note.text,
      );
    } else {
      final dayOff = _selection == _dayOff;
      if (!dayOff &&
          (parseClockMinutes(_startTime) == null ||
              parseClockMinutes(_endTime) == null)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(s.m241)));
        return;
      }
      success = await controller.setShiftOverride(
        widget.worker,
        workDate: _workDate,
        shiftTypeId: dayOff ? null : _selection,
        startTime: dayOff ? null : normalizeClockText(_startTime),
        endTime: dayOff ? null : normalizeClockText(_endTime),
      );
    }
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, (date: _workDate, extra: _selection == _extra));
    } else if (controller.error case final error?) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final extraProblem = _extraProblem(s);
    return AdminDialog(
      title: Text(s.m234(widget.worker.displayName)),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              key: const ValueKey('shift-day-date'),
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                '${s.m235(dateOnly(_workDate))} · ${_weekdayShortLabel(_workDate.weekday)}',
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.m236,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            ShiftDayChoice(
              key: const ValueKey('shift-day-choice-off'),
              icon: Icons.nightlight_outlined,
              title: s.m276,
              subtitle: s.adminDayOffHint,
              selected: _selection == _dayOff,
              onTap: () => setState(() => _selection = _dayOff),
            ),
            for (final type in widget.types) ...[
              const SizedBox(height: 8),
              ShiftDayChoice(
                key: ValueKey('shift-day-choice-${type.id}'),
                icon: Icons.schedule_rounded,
                title: type.name,
                tag: type.workplaceName ?? s.adminShiftGlobal,
                subtitle: _typeDetails(s, type),
                selected: _selection == type.id,
                onTap: () => setState(() {
                  _selection = type.id;
                  _startTime = type.startTime;
                  _endTime = _endFor(type);
                }),
              ),
            ],
            const SizedBox(height: 8),
            ShiftDayChoice(
              key: const ValueKey('shift-day-choice-extra'),
              title: s.m483,
              // Only says why the extra shift cannot be given.
              subtitle: extraProblem,
              extra: true,
              selected: _selection == _extra,
              onTap: extraProblem != null || _searchingDayOff
                  ? null
                  : _chooseExtra,
            ),
            if (_searchingDayOff) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
            if (_selection == _extra) ...[
              if (_extraShift?.shift case final shift?) ...[
                const SizedBox(height: 14),
                // The shift and time the extra shift repeats.
                DecoratedBox(
                  key: const ValueKey('shift-day-extra-preview'),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${shift.name} · ${shift.scheduleLabel}',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                              if (_extraShift?.sourceDate
                                  case final source?) ...[
                                const SizedBox(height: 2),
                                Text(
                                  s.adminExtraShiftAsRegular(source),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('shift-day-extra-note'),
                controller: _note,
                maxLength: 1000,
                minLines: 1,
                maxLines: 3,
                keyboardType: multilineKeyboardType,
                textInputAction: multilineInputAction,
                decoration: InputDecoration(
                  labelText: s.adminExtraShiftNote,
                  counterText: '',
                ),
              ),
            ] else if (_selection != _dayOff) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: ValueKey('override-start-$_selection'),
                      initialValue: _startTime,
                      keyboardType: TextInputType.datetime,
                      decoration: InputDecoration(
                        labelText: s.m238,
                        hintText: '05:00',
                        prefixIcon: const Icon(Icons.login_rounded),
                      ),
                      onChanged: (value) => _startTime = value,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: ValueKey('override-end-$_selection'),
                      initialValue: _endTime,
                      keyboardType: TextInputType.datetime,
                      decoration: InputDecoration(
                        labelText: s.m239,
                        hintText: '16:00',
                        prefixIcon: const Icon(Icons.logout_rounded),
                      ),
                      onChanged: (value) => _endTime = value,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Text(s.m240, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.m62)),
        ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) => FilledButton(
            key: const ValueKey('shift-day-save'),
            onPressed: widget.controller.actionLoading ? null : _save,
            child: Text(s.m105),
          ),
        ),
      ],
    );
  }
}

/// "Пн–Пт" for consecutive weekdays, otherwise the days listed one by one.
String _weekdaysLabel(List<int> weekdays) {
  if (weekdays.isEmpty) return '—';
  var consecutive = weekdays.length > 1;
  for (var i = 1; i < weekdays.length; i++) {
    if (weekdays[i] != weekdays[i - 1] % 7 + 1) consecutive = false;
  }
  return consecutive
      ? '${_weekdayShortLabel(weekdays.first)}–${_weekdayShortLabel(weekdays.last)}'
      : weekdays.map(_weekdayShortLabel).join(', ');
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

/// A lunch added to the shift of one worker on one day, on top of the break
/// of the shift type. Pops with the minutes that were saved: 0 when the
/// lunch was taken back.
class _ExtraBreakDialog extends StatefulWidget {
  const _ExtraBreakDialog({
    required this.controller,
    required this.worker,
    required this.day,
  });

  final AppController controller;
  final AppUser worker;
  final ShiftScheduleDay day;

  @override
  State<_ExtraBreakDialog> createState() => _ExtraBreakDialogState();
}

class _ExtraBreakDialogState extends State<_ExtraBreakDialog> {
  static const _quick = [15, 30, 45, 60];
  static const _step = 5;
  static const _longest = 240;

  // The colours of the shift card a worker sees: the result of the lunch is
  // shown the way it will read there.
  static const _heroFill = Color(0xFF4C1D95);
  static const _heroSoft = Color(0xFFDDD6FE);

  late int minutes;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final current = widget.day.extraBreakMinutes;
    minutes = current > 0 ? current : 30;
  }

  void _set(int value) => setState(() {
    minutes = value.clamp(_step, _longest);
    error = null;
  });

  /// Sets the lunch to [value] minutes; 0 takes it back.
  Future<void> _save(int value) async {
    setState(() {
      saving = true;
      error = null;
    });
    final saved = await widget.controller.setShiftExtraBreak(
      widget.worker,
      widget.day,
      value,
    );
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, value);
    } else {
      setState(() {
        saving = false;
        error = widget.controller.error ?? S.of(context).extraBreakSaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: compactSurfaceTheme(Theme.of(context)),
    child: Builder(builder: _dialog),
  );

  Widget _dialog(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final mobile = MediaQuery.sizeOf(context).width < 720;
    final day = widget.day;
    final shift = day.workedShift;
    final existing = day.extraBreakMinutes > 0;
    // A lunch is not paid, so it has to leave some paid time of the shift.
    final tooLong = shift != null && minutes >= shift.paidDurationMinutes;
    final message = error ?? (tooLong ? s.extraBreakTooLong : null);
    final gap = SizedBox(height: mobile ? 14 : 16);
    final date = DateFormat(
      'E, d MMMM',
      Localizations.localeOf(context).languageCode,
    ).format(DateTime.parse(day.date));
    final label = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: .5,
      color: colors.onSurfaceVariant,
    );

    Widget chip(String text, {required bool tinted}) => Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: tinted ? 4 : 3),
      decoration: BoxDecoration(
        color: tinted ? colors.primaryContainer : colors.surface,
        border: tinted ? null : Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: tinted ? colors.onPrimaryContainer : colors.onSurface,
        ),
      ),
    );

    Widget stepButton({
      required String id,
      required String tooltip,
      required IconData icon,
      required VoidCallback? onPressed,
    }) {
      final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.outlineVariant),
      );
      return Tooltip(
        message: tooltip,
        child: Material(
          color: colors.surface,
          shape: shape,
          child: InkWell(
            key: ValueKey('extra-break-$id'),
            customBorder: shape,
            onTap: onPressed,
            child: SizedBox.square(
              dimension: 48,
              child: Icon(
                icon,
                size: 20,
                color: onPressed == null
                    ? colors.onSurface.withValues(alpha: .38)
                    : colors.onSurface,
              ),
            ),
          ),
        ),
      );
    }

    Widget preset(int value) => _PresetTile(
      tapKey: ValueKey('extra-break-quick-$value'),
      value: value,
      selected: minutes == value,
      onTap: saving ? null : () => _set(value),
    );

    Widget figure(String id, String name, String value) => _HeroFigure(
      valueKey: ValueKey('extra-break-result-$id'),
      name: name,
      value: value,
      nameStyle: label.copyWith(color: _heroSoft),
      // Short values: nothing here has to be made smaller.
      shrinks: false,
    );

    final chips = shift == null
        ? const <Widget>[]
        : [
            if (shift.breakMinutes > 0)
              chip(s.extraBreakShiftBreak(shift.breakMinutes), tinted: false),
            if (day.overtimeMinutes > 0)
              chip(
                s.scheduleOvertime(formatWorkedMinutes(day.overtimeMinutes)),
                tinted: true,
              ),
          ];
    final shiftName = shift == null
        ? null
        : Text(
            shift.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.onSurfaceVariant,
            ),
          );
    final shiftTimes = shift == null
        ? null
        : Text(
            day.scheduleLabel ?? shift.scheduleLabel,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -.3,
              color: colors.onSurface,
            ),
          );
    // What the whole day is paid for without the added lunch: the shift and
    // all of its overtime, whichever month the overtime is paid with.
    final paidBefore = shift == null
        ? 0
        : shift.paidDurationMinutes + day.overtimeMinutes;

    final textButton = TextButton.styleFrom(
      minimumSize: const Size(0, 44),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    );
    final remove = TextButton.icon(
      key: const ValueKey('extra-break-remove'),
      style: textButton.copyWith(
        foregroundColor: WidgetStatePropertyAll(colors.error),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 12),
        ),
      ),
      onPressed: saving ? null : () => _save(0),
      icon: const Icon(Icons.delete_outline_rounded, size: 18),
      label: Text(s.extraBreakRemove),
    );
    final cancel = TextButton(
      key: const ValueKey('extra-break-cancel'),
      style: textButton.copyWith(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 16),
        ),
      ),
      onPressed: saving ? null : () => Navigator.pop(context),
      child: Text(s.m62),
    );
    final save = FilledButton(
      key: const ValueKey('extra-break-save'),
      style: FilledButton.styleFrom(
        minimumSize: Size(0, mobile ? 48 : 44),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mobile ? 14 : 12),
        ),
        textStyle: TextStyle(
          fontSize: mobile ? 16 : 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      onPressed: saving || tooLong ? null : () => _save(minutes),
      child: Text(saving ? s.m171 : s.m105),
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: dark ? BorderSide(color: colors.outlineVariant) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        key: const ValueKey('extra-break-dialog'),
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(mobile ? 20 : 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.restaurant_outlined,
                      size: 22,
                      color: dark ? colors.onPrimaryContainer : colors.primary,
                    ),
                  ),
                  SizedBox(width: mobile ? 12 : 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.extraBreakTitle,
                          style: TextStyle(
                            fontSize: mobile ? 19 : 20,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.worker.displayName} · $date',
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (shift != null) ...[
                gap,
                Container(
                  key: const ValueKey('extra-break-shift'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: mobile
                      // On a phone the hours come first, the marks below.
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.end,
                              spacing: 8,
                              children: [
                                shiftTimes!,
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: shiftName!,
                                ),
                              ],
                            ),
                            if (chips.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(spacing: 6, runSpacing: 6, children: chips),
                            ],
                          ],
                        )
                      : LayoutBuilder(
                          builder: (context, box) => Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    shiftName!,
                                    const SizedBox(height: 2),
                                    shiftTimes!,
                                  ],
                                ),
                              ),
                              if (chips.isNotEmpty) ...[
                                const SizedBox(width: 12),
                                // Not flexible: the marks end at the edge.
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: box.maxWidth * .56,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      for (final item in chips) ...[
                                        if (item != chips.first)
                                          const SizedBox(height: 6),
                                        item,
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                ),
              ],
              gap,
              Text(s.extraBreakLength.toUpperCase(), style: label),
              const SizedBox(height: 10),
              Row(
                children: [
                  stepButton(
                    id: 'less',
                    tooltip: s.extraBreakLess,
                    icon: Icons.remove_rounded,
                    onPressed: saving || minutes <= _step
                        ? null
                        : () => _set(minutes - _step),
                  ),
                  Expanded(
                    // Made smaller, not cut, where large text leaves no room.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$minutes',
                            key: const ValueKey('extra-break-minutes'),
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1,
                              height: 1,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            s.m330,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  stepButton(
                    id: 'more',
                    tooltip: s.extraBreakMore,
                    icon: Icons.add_rounded,
                    onPressed: saving || minutes >= _longest
                        ? null
                        : () => _set(minutes + _step),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (final value in _quick) ...[
                    if (value != _quick.first) const SizedBox(width: 8),
                    Expanded(child: preset(value)),
                  ],
                ],
              ),
              if (message != null) ...[
                const SizedBox(height: 10),
                Text(
                  message,
                  key: const ValueKey('extra-break-error'),
                  style: TextStyle(fontSize: 13, color: colors.error),
                ),
              ],
              if (shift != null) ...[
                gap,
                Container(
                  key: const ValueKey('extra-break-preview'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: _heroFill,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: figure(
                              'lunch',
                              s.extraBreakResultLunch,
                              lunchCountLabel(
                                shiftBreakMinutes: shift.breakMinutes,
                                extraBreakMinutes: minutes,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: figure(
                              'paid',
                              s.extraBreakResultPaid,
                              formatWorkedMinutes(
                                (paidBefore - minutes).clamp(0, paidBefore),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.extraBreakWas(
                          formatWorkedMinutes(paidBefore),
                          minutes,
                        ),
                        style: const TextStyle(fontSize: 12, color: _heroSoft),
                      ),
                    ],
                  ),
                ),
              ],
              gap,
              Text(
                s.extraBreakHint,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: colors.onSurfaceVariant,
                ),
              ),
              SizedBox(height: mobile ? 16 : 20),
              if (mobile) ...[
                save,
                const SizedBox(height: 4),
                // Removing at the left edge, leaving at the right one; one
                // under the other when both do not fit.
                OverflowBar(
                  alignment: existing
                      ? MainAxisAlignment.spaceBetween
                      : MainAxisAlignment.end,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: [if (existing) remove, cancel],
                ),
              ] else
                OverflowBar(
                  alignment: existing
                      ? MainAxisAlignment.spaceBetween
                      : MainAxisAlignment.end,
                  overflowAlignment: OverflowBarAlignment.end,
                  overflowSpacing: 4,
                  children: [
                    if (existing) remove,
                    OverflowBar(
                      spacing: 8,
                      overflowSpacing: 4,
                      overflowAlignment: OverflowBarAlignment.end,
                      children: [cancel, save],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Takes an amount off the salary of one employee, or with [addition] adds
/// one to it, with the reason the employee is shown too. Pops with true once
/// it was saved.
class _SalaryDeductionDialog extends StatefulWidget {
  const _SalaryDeductionDialog({
    required this.controller,
    required this.row,
    required this.month,
    this.addition = false,
  });

  final AppController controller;

  /// Adds the amount to the salary instead of taking it off.
  final bool addition;

  /// The salary of [month] as the report on screen has it.
  final PayrollRow row;

  /// The month on screen, `YYYY-MM`.
  final String month;

  @override
  State<_SalaryDeductionDialog> createState() => _SalaryDeductionDialogState();
}

class _SalaryDeductionDialogState extends State<_SalaryDeductionDialog> {
  static const _largestKc = 1000000;
  static const _longestComment = 300;
  static const _quick = [100, 300, 500, 1000];

  // The colours of the pay card an employee sees.
  static const _heroFill = Color(0xFF4C1D95);
  static const _heroSoft = Color(0xFFDDD6FE);

  final _amount = TextEditingController();
  final _comment = TextEditingController();

  /// The salaries the amount can be taken from, the older first.
  late List<String> months = [widget.month];
  late String month = widget.month;

  /// What the employee is paid for [month] now; null while it is not known.
  late int? payable = widget.row.workerTotalIncomeMinor;
  bool saving = false;
  String? error;

  int get _amountMinor => (int.tryParse(_amount.text) ?? 0) * 100;

  @override
  void initState() {
    super.initState();
    _loadMonths();
  }

  @override
  void dispose() {
    _amount.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _loadMonths() async {
    final open = await widget.controller.salaryDeductionMonths(
      widget.row.userId,
    );
    if (!mounted || open.isEmpty) return;
    setState(() => months = open);
    // The month on screen was paid meanwhile: the amount goes to the next.
    if (!open.contains(month)) await _setMonth(open.last);
  }

  Future<void> _setMonth(String value) async {
    if (value == month) return;
    setState(() {
      month = value;
      payable = value == widget.month
          ? widget.row.workerTotalIncomeMinor
          : null;
      error = null;
    });
    if (value == widget.month) return;
    final amount = await widget.controller.salaryPayable(
      widget.row.userId,
      value,
    );
    if (mounted && month == value) setState(() => payable = amount);
  }

  /// The same month choice as the payment month of overtime, within the
  /// salaries that are still open.
  Future<void> _pickMonth() async {
    final picked = await showPaymentMonthPicker(
      context,
      initialMonth: DateTime.parse('$month-01'),
      firstMonth: DateTime.parse('${months.first}-01'),
      lastMonth: DateTime.parse('${months.last}-01'),
      title: widget.addition
          ? S.of(context).additionMonth
          : S.of(context).deductionMonth,
    );
    if (picked == null || !mounted) return;
    final value = dateOnly(picked).substring(0, 7);
    if (months.contains(value)) await _setMonth(value);
  }

  Future<void> _submit() async {
    final s = S.of(context);
    final amountMinor = _amountMinor;
    final comment = _comment.text.trim();
    final problem = amountMinor < 100 || amountMinor > _largestKc * 100
        ? s.deductionInvalidAmount
        : comment.isEmpty || comment.length > _longestComment
        ? s.deductionInvalidComment
        : null;
    if (problem != null) {
      setState(() => error = problem);
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    final saved = await widget.controller.createSalaryDeduction(
      SalaryDeductionInput(
        userId: widget.row.userId,
        month: month,
        amountMinor: amountMinor,
        comment: comment,
        isAddition: widget.addition,
      ),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        saving = false;
        error =
            widget.controller.error ??
            (widget.addition
                ? S.of(context).additionSaveFailed
                : S.of(context).deductionSaveFailed);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: compactSurfaceTheme(Theme.of(context)),
    child: Builder(builder: _dialog),
  );

  Widget _dialog(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final mobile = MediaQuery.sizeOf(context).width < 720;
    final addition = widget.addition;
    final amountMinor = _amountMinor;
    final before = payable;
    // The accent of the dialog: red to take money off, teal to add it.
    final accent = addition ? salaryAdditionColor(context) : colors.error;
    final gap = SizedBox(height: mobile ? 14 : 16);
    final label = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: .5,
      color: colors.onSurfaceVariant,
    );
    final message =
        error ??
        (!addition && before != null && amountMinor > before
            ? s.deductionExceeds
            : null);

    Widget figure(String id, String name, String value) => _HeroFigure(
      valueKey: ValueKey('deduction-result-$id'),
      name: name,
      value: value,
      nameStyle: label.copyWith(color: _heroSoft),
    );

    Widget preset(int value) => _PresetTile(
      tapKey: ValueKey('deduction-quick-$value'),
      value: value,
      selected: amountMinor == value * 100,
      onTap: saving
          ? null
          : () => setState(() {
              _amount.text = '$value';
              error = null;
            }),
    );

    final textButton = TextButton.styleFrom(
      minimumSize: const Size(0, 44),
      padding: EdgeInsets.symmetric(horizontal: mobile ? 14 : 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    );
    final cancel = TextButton(
      key: const ValueKey('deduction-cancel'),
      style: textButton,
      onPressed: saving ? null : () => Navigator.pop(context),
      child: Text(s.m62),
    );
    final submit = FilledButton(
      key: const ValueKey('deduction-submit'),
      style: FilledButton.styleFrom(
        backgroundColor: addition ? const Color(0xFF0F766E) : colors.error,
        foregroundColor: addition ? Colors.white : colors.onError,
        minimumSize: Size(0, mobile ? 48 : 44),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mobile ? 14 : 12),
        ),
        textStyle: TextStyle(
          fontSize: mobile ? 16 : 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      onPressed: saving ? null : _submit,
      child: Text(
        saving
            ? s.m171
            : amountMinor > 0
            ? (addition ? s.additionSubmit : s.deductionSubmit)(
                formatKc(amountMinor),
              )
            : addition
            ? s.additionSubmitEmpty
            : s.deductionSubmitEmpty,
      ),
    );

    final monthShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: colors.outlineVariant),
    );
    final monthField = Material(
      color: colors.surface,
      shape: monthShape,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              Icon(
                Icons.calendar_month_outlined,
                size: 20,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _salaryMonthLabel(month),
                  key: const ValueKey('deduction-month-label'),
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
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: dark ? BorderSide(color: colors.outlineVariant) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        key: const ValueKey('deduction-dialog'),
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(mobile ? 20 : 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: addition
                          ? accent.withValues(alpha: dark ? .18 : .12)
                          : colors.errorContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      addition
                          ? Icons.add_circle_outline_rounded
                          : Icons.remove_circle_outline_rounded,
                      size: 22,
                      color: addition
                          ? accent
                          : dark
                          ? colors.onErrorContainer
                          : colors.error,
                    ),
                  ),
                  SizedBox(width: mobile ? 12 : 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          addition ? s.additionTitle : s.deductionTitle,
                          style: TextStyle(
                            fontSize: mobile ? 19 : 20,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          before == null
                              ? widget.row.userName
                              : s.deductionSubtitle(
                                  widget.row.userName,
                                  formatKc(before),
                                ),
                          key: const ValueKey('deduction-subtitle'),
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              gap,
              Text(s.deductionAmount.toUpperCase(), style: label),
              const SizedBox(height: 8),
              Container(
                height: mobile ? 60 : 64,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border.all(color: colors.primary, width: 2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('deduction-amount'),
                        controller: _amount,
                        enabled: !saving,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(7),
                        ],
                        onChanged: (_) => setState(() => error = null),
                        style: TextStyle(
                          fontSize: mobile ? 30 : 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5,
                          height: 1.1,
                          color: colors.onSurface,
                        ),
                        decoration: InputDecoration(
                          filled: false,
                          isCollapsed: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          hintText: '0',
                          hintStyle: TextStyle(
                            fontSize: mobile ? 30 : 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.5,
                            height: 1.1,
                            color: colors.onSurface.withValues(alpha: .28),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Kč',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              // The usual amounts are a tap away where typing is slow.
              if (mobile) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final value in _quick) ...[
                      if (value != _quick.first) const SizedBox(width: 8),
                      Expanded(child: preset(value)),
                    ],
                  ],
                ),
              ],
              gap,
              Text(
                (addition ? s.additionMonth : s.deductionMonth).toUpperCase(),
                style: label,
              ),
              const SizedBox(height: 8),
              InkWell(
                key: const ValueKey('deduction-month'),
                customBorder: monthShape,
                onTap: saving ? null : _pickMonth,
                child: monthField,
              ),
              gap,
              Text(s.deductionComment.toUpperCase(), style: label),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('deduction-comment'),
                controller: _comment,
                enabled: !saving,
                minLines: mobile ? 2 : 3,
                maxLines: mobile ? 2 : 3,
                keyboardType: multilineKeyboardType,
                textInputAction: multilineInputAction,
                maxLength: _longestComment,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() => error = null),
                // The count stands under the field, beside who sees the text.
                buildCounter:
                    (
                      context, {
                      required currentLength,
                      required isFocused,
                      required maxLength,
                    }) => null,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: colors.onSurface,
                ),
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  // The employee reads the comment beside the amount.
                  Icon(
                    Icons.visibility_outlined,
                    size: 14,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      s.deductionCommentShown,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_comment.text.characters.length} / $_longestComment',
                    key: const ValueKey('deduction-comment-count'),
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              if (message != null) ...[
                const SizedBox(height: 10),
                Text(
                  message,
                  key: const ValueKey('deduction-error'),
                  style: TextStyle(fontSize: 13, color: colors.error),
                ),
              ],
              if (before != null) ...[
                gap,
                Container(
                  key: const ValueKey('deduction-preview'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: _heroFill,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: figure(
                              'was',
                              s.deductionWas,
                              '${formatKc(before)} Kč',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: figure(
                              'becomes',
                              s.deductionBecomes,
                              '${_signedKc(addition ? before + amountMinor : before - amountMinor)} Kč',
                            ),
                          ),
                        ],
                      ),
                      if (amountMinor > 0) ...[
                        const SizedBox(height: 10),
                        Text(
                          (addition
                              ? s.additionEmployeeSees
                              : s.deductionEmployeeSees)(formatKc(amountMinor)),
                          style: const TextStyle(
                            fontSize: 12,
                            color: _heroSoft,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              gap,
              Text(
                s.deductionHint,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: colors.onSurfaceVariant,
                ),
              ),
              SizedBox(height: mobile ? 16 : 20),
              if (mobile) ...[
                submit,
                const SizedBox(height: 4),
                Align(alignment: Alignment.centerRight, child: cancel),
              ] else
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: 8,
                  overflowSpacing: 4,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: [cancel, submit],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An amount that may be below zero, with a real minus sign.
String _signedKc(int minor) =>
    minor < 0 ? '−${formatKc(-minor)}' : formatKc(minor);

/// A salary month (`YYYY-MM`) as a field names it: "Октябрь 2026".
String _salaryMonthLabel(String month) {
  final label = _monthLabel(DateTime.parse('$month-01'));
  return capitalized(label);
}

class _PayrollTile extends StatelessWidget {
  const _PayrollTile({
    required this.row,
    required this.onPayrollPdf,
    required this.onShiftPdf,
    this.deductions = const [],
    this.monthLabel = '',
    this.onDeduct,
    this.onAdd,
    this.onCancelDeduction,
  });

  final PayrollRow row;
  final VoidCallback onPayrollPdf;
  final VoidCallback onShiftPdf;

  /// What was taken off this salary in the month on screen, the latest
  /// first, with what was taken back.
  final List<SalaryDeduction> deductions;

  /// The month on screen as the list of deductions names it.
  final String monthLabel;

  /// Opens the dialog that takes money off this salary; null in a month
  /// whose salary can no longer be changed.
  final VoidCallback? onDeduct;

  /// Opens the dialog that adds money to this salary; null like [onDeduct].
  final VoidCallback? onAdd;
  final ValueChanged<SalaryDeduction>? onCancelDeduction;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: ValueKey('payroll-row-${row.userId}'),
    leading: const CircleAvatar(child: Icon(Icons.payments_outlined)),
    title: Text(row.userName),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          [
            if (row.isDriver)
              S.of(context).m286(formatKc(row.fixedMonthlySalaryMinor))
            else if (row.fixedPay case final fixed?)
              S
                  .of(context)
                  .payrollFixedPay(
                    formatKc(fixed.monthlyMinor),
                    fixed.paidDays,
                    fixed.periodDays,
                  )
            else if (row.agencyHourlyRateMinor == null)
              S.of(context).m287(formatKc(row.hourlyRateMinor))
            else
              S
                  .of(context)
                  .m288(
                    formatKc(row.hourlyRateMinor),
                    formatKc(row.agencyHourlyRateMinor!),
                  ),
            // The hours of paid common days off are paid as the shifts
            // they took.
            if (row.paidDayOffMinutes > 0)
              S
                  .of(context)
                  .payrollPaidDaysOff(
                    formatWorkedMinutes(row.plannedMinutes),
                    formatWorkedMinutes(row.paidDayOffMinutes),
                  ),
          ].join(' · '),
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
              // Under the housing: what an administrator took off.
              if (row.salaryDeductionMinor > 0)
                '${formatKc(row.salaryDeductionMinor)} Kč ${S.of(context).deductionShort}',
              if (row.advanceDeductionMinor > 0)
                '${formatKc(row.advanceDeductionMinor)} Kč · ${S.of(context).advance}',
            ],
            additions: [
              if (row.salaryAdditionMinor > 0)
                '${formatKc(row.salaryAdditionMinor)} Kč ${S.of(context).additionShort}',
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
      if (deductions.isNotEmpty) ...[
        const SizedBox(height: 18),
        _SalaryDeductionList(
          deductions: deductions,
          monthLabel: monthLabel,
          onCancel: onCancelDeduction,
        ),
      ],
      const SizedBox(height: 14),
      // Changing the pay stands apart from the exports, at the other edge;
      // one under the other, at the right edge, where both do not fit.
      OverflowBar(
        alignment: onDeduct == null && onAdd == null
            ? MainAxisAlignment.end
            : MainAxisAlignment.spaceBetween,
        overflowAlignment: OverflowBarAlignment.end,
        overflowSpacing: 10,
        children: [
          if (onDeduct != null || onAdd != null)
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (onDeduct != null)
                  _SalaryChangeButton(
                    key: ValueKey('payroll-deduct-${row.userId}'),
                    onPressed: onDeduct!,
                    color: Theme.of(context).colorScheme.error,
                    icon: Icons.remove_circle_outline_rounded,
                    label: S.of(context).deductionAction,
                  ),
                if (onAdd != null)
                  _SalaryChangeButton(
                    key: ValueKey('payroll-add-${row.userId}'),
                    onPressed: onAdd!,
                    color: salaryAdditionColor(context),
                    icon: Icons.add_circle_outline_rounded,
                    label: S.of(context).additionAction,
                  ),
              ],
            ),
          Wrap(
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
        ],
      ),
    ],
  );
}

/// Opens the dialog that changes a salary: red to take money off, teal to
/// add it.
class _SalaryChangeButton extends StatelessWidget {
  const _SalaryChangeButton({
    super.key,
    required this.onPressed,
    required this.color,
    required this.icon,
    required this.label,
  });

  final VoidCallback onPressed;
  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color.withValues(alpha: .4)),
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    icon: Icon(icon, size: 18),
    label: Text(label),
  );
}

/// What was taken off one salary in a month, or added to it: the amount, the
/// reason, who did it and when. One that was taken back stays, struck out,
/// so the pay of the month can be explained.
class _SalaryDeductionList extends StatelessWidget {
  const _SalaryDeductionList({
    required this.deductions,
    required this.monthLabel,
    required this.onCancel,
  });

  final List<SalaryDeduction> deductions;
  final String monthLabel;
  final ValueChanged<SalaryDeduction>? onCancel;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).languageCode;
    String when(DateTime? date) =>
        date == null ? '' : DateFormat('d MMMM, HH:mm', locale).format(date);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          (deductions.any((item) => item.isAddition)
                  ? s.adjustmentsFor(monthLabel)
                  : s.deductionsFor(monthLabel))
              .toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: .5,
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: colors.outlineVariant),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              for (final item in deductions) ...[
                if (item != deductions.first)
                  Divider(height: 1, color: colors.outlineVariant),
                Padding(
                  key: ValueKey('deduction-row-${item.id}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: item.isCancelled
                              ? colors.surfaceContainer
                              : item.isAddition
                              ? salaryAdditionColor(
                                  context,
                                ).withValues(alpha: .12)
                              : colors.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          item.isAddition
                              ? Icons.add_circle_outline_rounded
                              : Icons.remove_circle_outline_rounded,
                          size: 18,
                          color: item.isCancelled
                              ? colors.onSurfaceVariant
                              : item.isAddition
                              ? salaryAdditionColor(context)
                              : colors.error,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.end,
                              spacing: 10,
                              children: [
                                Text(
                                  '${item.isAddition ? '+' : '−'}${formatKc(item.amountMinor)} Kč',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: item.isCancelled
                                        ? colors.onSurfaceVariant
                                        : item.isAddition
                                        ? salaryAdditionColor(context)
                                        : colors.error,
                                    decoration: item.isCancelled
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                Text(
                                  item.comment,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: item.isCancelled
                                        ? colors.onSurfaceVariant
                                        : colors.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.isCancelled
                                  ? item.cancelledByName == null
                                        ? s.deductionCancelledAt(
                                            when(item.cancelledDateTime),
                                          )
                                        : s.deductionCancelledBy(
                                            item.cancelledByName!,
                                            when(item.cancelledDateTime),
                                          )
                                  : item.createdByName == null
                                  ? s.deductionCreatedAt(
                                      when(item.createdDateTime),
                                    )
                                  : s.deductionCreatedBy(
                                      item.createdByName!,
                                      when(item.createdDateTime),
                                    ),
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.isCancelled) ...[
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            s.m616,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ] else if (item.cancellable && onCancel != null) ...[
                        const SizedBox(width: 4),
                        TextButton(
                          key: ValueKey('deduction-cancel-${item.id}'),
                          style: TextButton.styleFrom(
                            foregroundColor: colors.error,
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () => onCancel!(item),
                          child: Text(s.m304),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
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

  /// Where the overtime lies when some of it was worked before the shift:
  /// " (2 ч до смены + 1 ч после)". Overtime after the shift needs no word.
  String _earlyPart(BuildContext context) {
    final before = assignment.beforeMinutes;
    if (before <= 0) return '';
    final s = S.of(context);
    final after = assignment.minutes - before;
    final parts = [
      s.overtimeBreakdownBefore(overtimeDurationLabel(s, before)),
      if (after > 0) s.overtimeBreakdownAfter(overtimeDurationLabel(s, after)),
    ];
    return ' (${parts.join(' + ')})';
  }

  @override
  Widget build(BuildContext context) => ExpansionTile(
    leading: CircleAvatar(
      backgroundColor: const Color(0xFF7C3AED).withValues(alpha: .14),
      foregroundColor: const Color(0xFF6D28D9),
      child: const Icon(Icons.more_time_rounded),
    ),
    title: Text('${assignment.userName} · ${assignment.workDate}'),
    subtitle: Text(
      '${formatWorkedMinutes(assignment.minutes)}${_earlyPart(context)} · ${assignment.note ?? S.of(context).m299}'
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

/// One figure of the dark card that sums a dialog up: its name in small
/// capitals over its value.
class _HeroFigure extends StatelessWidget {
  const _HeroFigure({
    required this.valueKey,
    required this.name,
    required this.value,
    required this.nameStyle,
    this.shrinks = true,
  });

  final Key valueKey;
  final String name;
  final String value;

  /// The style of the name, in the soft colour of the card already.
  final TextStyle nameStyle;

  /// Whether a value too long for its place is made smaller, not cut.
  final bool shrinks;

  @override
  Widget build(BuildContext context) {
    final figure = Text(
      value,
      key: valueKey,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name.toUpperCase(), style: nameStyle),
        const SizedBox(height: 3),
        if (shrinks)
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: figure,
          )
        else
          figure,
      ],
    );
  }
}

/// One of the ready values a dialog offers: a tile that is filled while its
/// value is the chosen one.
class _PresetTile extends StatelessWidget {
  const _PresetTile({
    required this.tapKey,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final Key tapKey;
  final int value;
  final bool selected;

  /// Null while the dialog is saving.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? colors.primary
            : dark
            ? colors.surfaceContainerHighest
            : colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: tapKey,
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text(
                '$value',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: selected ? colors.onPrimary : colors.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Closes a dialog with [result], the keyboard first: a field that keeps
/// the focus would bring it back over the page.
void _closeDialog(BuildContext context, bool result) {
  FocusScope.of(context).unfocus(disposition: UnfocusDisposition.scope);
  Navigator.pop(context, result);
}

/// Opens the dialog that assigns overtime to [worker], on [workDate] unless
/// another day is chosen there. True when it was saved.
Future<bool> showOvertimeAssignDialog(
  BuildContext context,
  AppController controller, {
  required AppUser worker,
  DateTime? workDate,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _OvertimeDialog(
      controller: controller,
      worker: worker,
      initialDate: workDate,
    ),
  );
  return saved ?? false;
}

/// Opens the dialog that takes money off the salary [row] of [month]
/// (`YYYY-MM`), or with [addition] adds money to it. True when it was saved.
Future<bool> showSalaryDeductionDialog(
  BuildContext context,
  AppController controller, {
  required PayrollRow row,
  required String month,
  bool addition = false,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _SalaryDeductionDialog(
      controller: controller,
      row: row,
      month: month,
      addition: addition,
    ),
  );
  return saved ?? false;
}

/// Asks whether a deduction or an addition is to be taken back. [confirmLabel] and
/// [confirmKey] are those of the button that agrees, where a caller names
/// it in its own way.
Future<bool> confirmSalaryDeductionCancel(
  BuildContext context,
  SalaryDeduction deduction, {
  String? confirmLabel,
  Key confirmKey = const ValueKey('deduction-cancel-confirm'),
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AdminDialog(
      title: Text(
        deduction.isAddition
            ? S.of(dialogContext).additionCancelTitle
            : S.of(dialogContext).deductionCancelTitle,
      ),
      content: Text(
        (deduction.isAddition
            ? S.of(dialogContext).additionCancelText
            : S.of(dialogContext).deductionCancelText)(
          formatKc(deduction.amountMinor),
          // Ends a sentence, so not the form that ends in "г.".
          _monthLabel(DateTime.parse('${deduction.month}-01')),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(S.of(dialogContext).m62),
        ),
        FilledButton(
          key: confirmKey,
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(dialogContext).colorScheme.error,
            foregroundColor: Theme.of(dialogContext).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmLabel ?? S.of(dialogContext).m304),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Downloads the payroll of one employee for [month] as a PDF and offers to
/// save it. The file is named after the [login]; a line of the report does
/// not carry one, and it is looked up then.
Future<void> saveUserPayrollPdf(
  BuildContext context,
  AppController controller, {
  required String userId,
  String? login,
  required DateTime month,
}) async {
  final from = month;
  final to = DateTime(month.year, month.month + 1, 0);
  final bytes = await controller.downloadPayroll(
    format: PayrollFileFormat.pdf,
    from: from,
    to: to,
    userId: userId,
  );
  if (!context.mounted) return;
  if (bytes == null) {
    showMessage(context, controller.error ?? S.of(context).m182);
    return;
  }
  final fileLogin =
      login ?? (await controller.userById(userId))?.login ?? userId;
  if (!context.mounted) return;
  final saved = await FilePicker.saveFile(
    dialogTitle: S.of(context).m183,
    fileName: 'payroll-$fileLogin-${dateOnly(from)}-${dateOnly(to)}.pdf',
    mimeType: pdfContentType,
    bytes: bytes,
  );
  if (!context.mounted || saved == null) return;
  showMessage(context, S.of(context).m184);
}

/// Downloads the schedule of [worker] for [month] as a PDF and offers to
/// save it.
Future<void> saveShiftSchedulePdf(
  BuildContext context,
  AppController controller, {
  required AppUser worker,
  required DateTime month,
}) async {
  final bytes = await controller.downloadShiftSchedulePdf(
    user: worker,
    month: month,
  );
  if (!context.mounted) return;
  if (bytes == null) {
    showMessage(context, controller.error ?? S.of(context).m185);
    return;
  }
  final saved = await FilePicker.saveFile(
    dialogTitle: 'Uložit rozpis směn',
    fileName:
        'rozpis-smen-${worker.login}-${dateOnly(month).substring(0, 7)}.pdf',
    mimeType: pdfContentType,
    bytes: bytes,
  );
  if (!context.mounted || saved == null) return;
  showMessage(context, S.of(context).m186);
}

/// Whether money can still be taken off the salary of [month]: of this
/// month, or of the last one. Which of the two is still open for one
/// employee, the dialog that takes it asks the server.
bool salaryDeductionMonthOpen(DateTime month) {
  final now = DateTime.now();
  final months = (now.year - month.year) * 12 + now.month - month.month;
  return months == 0 || months == 1;
}

/// The month of [date] as the salary pages name it: «Октябрь 2026».
String adminMonthLabel(DateTime date) =>
    _salaryMonthLabel(dateOnly(date).substring(0, 7));

/// The month of [date] on its own: «Октябрь».
String adminMonthName(DateTime date) => _monthName(date);

Future<bool> _showOvertimeDialog(
  BuildContext pageContext,
  AppController controller, {
  OvertimeAssignment? assignment,
}) async {
  if (controller.userCounts.assignableWorkers == 0) {
    ScaffoldMessenger.of(
      pageContext,
    ).showSnackBar(SnackBar(content: Text(S.current.m308)));
    return false;
  }

  final saved = await showDialog<bool>(
    context: pageContext,
    barrierDismissible: false,
    builder: (_) =>
        _OvertimeDialog(controller: controller, assignment: assignment),
  );
  return saved ?? false;
}

class _OvertimeDialog extends StatefulWidget {
  const _OvertimeDialog({
    required this.controller,
    this.assignment,
    this.worker,
    this.initialDate,
  });

  final AppController controller;
  final OvertimeAssignment? assignment;

  /// The worker the overtime is for, when the dialog is opened for one
  /// person: nobody else can be chosen then.
  final AppUser? worker;

  /// The day a new entry starts on; today when not given.
  final DateTime? initialDate;

  @override
  State<_OvertimeDialog> createState() => _OvertimeDialogState();
}

/// Overtime is assigned the way a worker asks for it: by the hours the shift
/// of the day was really worked. A day without a shift has no hours to go
/// by, and takes the overtime in minutes.
class _OvertimeDialogState extends State<_OvertimeDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController minutes;
  late final TextEditingController note;

  /// What an hour of this overtime is paid, as typed; empty for the rate of
  /// the shift, else the employee's own.
  late final TextEditingController rate;

  /// The rate was typed: another shift no longer puts its own in.
  bool _rateTyped = false;
  String? selectedUserId;
  late DateTime workDate;
  late DateTime paymentMonth;
  bool saving = false;

  /// The shift the chosen worker has on [workDate]; null while it is not
  /// known or the day has none.
  ShiftType? shift;
  OvertimeTimes times = const OvertimeTimes();
  bool loadingShift = false;
  String? shiftError;
  int _shiftGeneration = 0;

  /// The overtime that was named - all of it and its part before the shift:
  /// what an edited entry holds, then what the administrator chose. Another
  /// day or worker keeps it, around the shift found there.
  ({int minutes, int before})? _named;

  @override
  void initState() {
    super.initState();
    final assignment = widget.assignment;
    minutes = TextEditingController(text: '${assignment?.minutes ?? 60}');
    note = TextEditingController(text: assignment?.note);
    // An edited entry shows the rate it is paid by, and keeps it.
    rate = TextEditingController(
      text: assignment == null
          ? ''
          : formatKcInput(assignment.workerHourlyRateMinor),
    );
    _rateTyped = assignment != null;
    selectedUserId = assignment?.userId ?? widget.worker?.id;
    workDate =
        DateTime.tryParse(assignment?.workDate ?? '') ??
        widget.initialDate ??
        DateTime.now();
    paymentMonth = DateTime.tryParse(
      '${assignment?.effectivePaymentMonth ?? dateOnly(workDate).substring(0, 7)}-01',
    )!;
    if (assignment != null) {
      _named = (minutes: assignment.minutes, before: assignment.beforeMinutes);
    }
    // An edited entry shows its worker's rate, read if not seen yet.
    final userId = selectedUserId;
    if (userId != null && widget.controller.knownUser(userId) == null) {
      widget.controller.userById(userId).then((_) {
        if (mounted) setState(() {});
      });
    }
    if (userId != null) {
      loadingShift = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadShift());
    }
  }

  /// Reads the shift of the chosen worker on the chosen day.
  Future<void> _loadShift() async {
    final generation = ++_shiftGeneration;
    final userId = selectedUserId;
    if (!mounted) return;
    setState(() {
      shift = null;
      times = const OvertimeTimes();
      shiftError = null;
      loadingShift = userId != null;
    });
    if (userId == null) return;
    try {
      final schedule = await widget.controller.repository.getShiftSchedule(
        widget.controller.token!,
        from: workDate,
        days: 1,
        userId: userId,
      );
      if (!mounted || generation != _shiftGeneration) return;
      final found = schedule.items.firstOrNull?.baseShift;
      final named = _named;
      setState(() {
        shift = found;
        loadingShift = false;
        // The rate of the shift is offered, as in the overtime of a shift.
        if (!_rateTyped) {
          final shiftRate = _shiftRateOf(found);
          rate.text = shiftRate == null ? '' : formatKcInput(shiftRate);
        }
        if (found != null && named != null) {
          times = OvertimeTimes.around(
            found,
            minutes: named.minutes,
            beforeMinutes: named.before,
          );
        }
      });
    } catch (_) {
      if (!mounted || generation != _shiftGeneration) return;
      setState(() {
        loadingShift = false;
        shiftError = S.of(context).overtimeScheduleFailed;
      });
    }
  }

  void _setTimes(OvertimeTimes value) {
    final current = shift;
    if (current == null) return;
    final total = value.minutes(current);
    setState(() {
      times = value;
      _named = total == null
          ? null
          : (minutes: total, before: value.before(current));
    });
  }

  @override
  void dispose() {
    minutes.dispose();
    note.dispose();
    rate.dispose();
    super.dispose();
  }

  /// The overtime rate of [type], as the shift types of the page know it.
  int? _shiftRateOf(ShiftType? type) {
    if (type == null) return null;
    return type.overtimeHourlyRateMinor ??
        widget.controller.shiftTypes
            .where((item) => item.id == type.id)
            .firstOrNull
            ?.overtimeHourlyRateMinor;
  }

  /// The rate as typed; null when the field is empty or not a sum.
  int? get _typedRate =>
      rate.text.trim().isEmpty ? null : parseKcMinor(rate.text);

  // The text last searched for, so the options panel can emphasise it.
  String _workerQuery = '';
  // How many workers that text matches; null while the server is asked.
  int? _workerMatches;

  /// The server finds the active workers every typed word occurs in.
  Future<Iterable<AppUser>> _searchUsers(TextEditingValue value) async {
    final query = value.text.trim();
    _workerQuery = value.text;
    if (query.isEmpty || saving) return const [];
    final found = await widget.controller.findUsers(
      // A login may be typed the way it is shown, with its "@".
      query.replaceAll('@', ' '),
      role: 'worker',
      admins: false,
    );
    if (mounted && _workerQuery == value.text) {
      setState(() => _workerMatches = found.total);
    }
    return found.items;
  }

  Widget _userPicker(BuildContext context) {
    final s = S.of(context);
    // Chosen from a search answer, or already seen when an entry is edited.
    final selected =
        widget.controller.knownUser(selectedUserId) ?? widget.worker;
    if (widget.assignment != null || widget.worker != null) {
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
      optionsViewOpenDirection: OptionsViewOpenDirection.mostSpace,
      displayStringForOption: (user) => '${user.displayName} (@${user.login})',
      optionsBuilder: _searchUsers,
      onSelected: (user) {
        if (saving) return;
        selectedUserId = user.id;
        _loadShift();
      },
      optionsViewBuilder: (context, onSelected, options) => WorkerSearchOptions(
        users: options.toList(growable: false),
        total: _workerMatches,
        query: _workerQuery,
        selectedUserId: selectedUserId,
        optionKeyPrefix: 'overtime-worker-option',
        maxWidth: (MediaQuery.sizeOf(context).width - 72).clamp(0.0, 440.0),
        maxHeight: 260,
        enabled: !saving,
        detailsOf: (user) => [
          '@${user.login}',
          user.workplaceName,
          user.hourlyRateLabel,
        ].whereType<String>().join(' · '),
        onSelected: onSelected,
      ),
      fieldViewBuilder: (context, textController, focusNode, onSubmitted) {
        final query = textController.text.trim();
        return TextFormField(
          key: const ValueKey('overtime-worker-search'),
          controller: textController,
          focusNode: focusNode,
          enabled: !saving,
          onChanged: (_) {
            _workerMatches = null;
            // Typing again lets go of the worker, and of the shift with it.
            selectedUserId = null;
            _loadShift();
          },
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
                : _workerMatches == 0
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
                            selectedUserId = null;
                            _loadShift();
                            focusNode.requestFocus();
                          },
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        );
      },
    );
  }

  /// The rate of this overtime, the way the overtime of a whole shift names
  /// it: the shift's offered, changed here for these hours alone.
  Widget _rateField(BuildContext context) {
    final s = S.of(context);
    final current = shift;
    final shiftRate = _shiftRateOf(current);
    final worker = widget.controller.knownUser(selectedUserId) ?? widget.worker;
    // Paid by the month: no rate of their own to fall back on.
    final fixed = (worker?.fixedMonthlySalaryMinor ?? 0) > 0;
    return TextFormField(
      key: const ValueKey('overtime-rate'),
      controller: rate,
      enabled: !saving,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() => _rateTyped = true),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isNotEmpty && parseKcMinor(text) == null) {
          return s.overtimeRateInvalid;
        }
        if (text.isEmpty && shiftRate == null && fixed) {
          return s.overtimeRateRequired;
        }
        return null;
      },
      decoration: InputDecoration(
        labelText: s.shiftTypeOvertimeRate,
        suffixText: s.m139,
        helperText: current != null && shiftRate != null
            ? s.shiftDayRateHint(current.name, formatKc(shiftRate))
            : fixed
            ? s.overtimeRateRequired
            : s.overtimeRateEmptyHint,
        helperMaxLines: 3,
        suffixIcon: shiftRate == null || _typedRate == shiftRate
            ? null
            : IconButton(
                key: const ValueKey('overtime-rate-reset'),
                tooltip: s.shiftDayRateReset,
                onPressed: saving
                    ? null
                    : () => setState(() => rate.text = formatKcInput(shiftRate)),
                icon: const Icon(Icons.restart_alt_rounded),
              ),
      ),
    );
  }

  Future<void> pickDate() async {
    final selected = await showAppDatePicker(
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
      // Another day has another shift.
      await _loadShift();
    }
  }

  Future<void> save() async {
    if (formKey.currentState?.validate() != true) return;
    final current = shift;
    if (loadingShift ||
        shiftError != null ||
        (current != null && !times.isValidFor(current))) {
      return;
    }
    FocusScope.of(context).unfocus(disposition: UnfocusDisposition.scope);
    setState(() => saving = true);
    // By the hours of the shift, or in minutes on a day without one.
    final parsedMinutes = current == null
        ? int.parse(minutes.text.trim())
        : null;
    final actualStartTime = current == null ? null : times.startClock;
    final actualEndTime = current == null ? null : times.endClock(current);
    final assignment = widget.assignment;
    final typedRate = _typedRate;
    final success = assignment == null
        ? await widget.controller.createOvertimeAssignment(
            OvertimeAssignmentInput(
              userId: selectedUserId!,
              workDate: workDate,
              paymentMonth: dateOnly(paymentMonth).substring(0, 7),
              minutes: parsedMinutes,
              actualStartTime: actualStartTime,
              actualEndTime: actualEndTime,
              note: note.text,
              // The rate of the shift itself is not named again.
              hourlyRateMinor: typedRate == _shiftRateOf(current)
                  ? null
                  : typedRate,
            ),
          )
        : await widget.controller.updateOvertimeAssignment(
            assignment,
            OvertimeAssignmentUpdate(
              workDate: workDate,
              paymentMonth: dateOnly(paymentMonth).substring(0, 7),
              minutes: parsedMinutes,
              actualStartTime: actualStartTime,
              actualEndTime: actualEndTime,
              note: note.text,
              clearNote: note.text.trim().isEmpty,
              // Only a changed rate is sent; an emptied one goes back to the
              // shift's, else the employee's own.
              rate: typedRate == assignment.workerHourlyRateMinor
                  ? null
                  : (rate: typedRate),
            ),
          );
    if (!mounted) return;
    if (success) {
      _closeDialog(context, true);
    } else {
      setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final current = shift;
    // The hours have to name overtime before it can be saved.
    final ready =
        !loadingShift &&
        shiftError == null &&
        (current == null || times.isValidFor(current));
    return AppDialog(
      icon: Icons.more_time_rounded,
      key: const ValueKey('overtime-dialog'),
      title: Text(widget.assignment == null ? s.m309 : s.m310),
      content: SizedBox(
        width: 440,
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 4),
              _userPicker(context),
              const SizedBox(height: 14),
              OvertimeShiftDateField(
                key: const ValueKey('overtime-date'),
                date: workDate,
                shift: current,
                onTap: saving ? null : pickDate,
              ),
              const SizedBox(height: 14),
              if (loadingShift)
                const LinearProgressIndicator()
              else if (selectedUserId == null)
                Text(
                  s.overtimeAssignPickWorker,
                  key: const ValueKey('overtime-pick-worker'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    color: colors.onSurfaceVariant,
                  ),
                )
              else if (shiftError != null)
                Text(shiftError!, style: TextStyle(color: colors.error))
              else if (current == null) ...[
                Text(
                  s.overtimeAssignNoShift,
                  key: const ValueKey('overtime-no-shift'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const ValueKey('overtime-minutes'),
                  controller: minutes,
                  enabled: !saving,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: s.m311,
                    helperText: s.m312,
                    prefixIcon: const Icon(Icons.more_time_rounded),
                  ),
                  validator: (value) {
                    final parsed = int.tryParse(value?.trim() ?? '');
                    return parsed == null || parsed < 1 || parsed > 720
                        ? s.m313
                        : null;
                  },
                ),
              ] else
                OvertimeTimesEditor(
                  shift: current,
                  times: times,
                  enabled: !saving,
                  totalLabel: s.overtimeAssignTotal,
                  emptyHint: s.overtimeAssignEmptyHint,
                  onChanged: _setTimes,
                ),
              if (selectedUserId != null &&
                  !loadingShift &&
                  shiftError == null) ...[
                const SizedBox(height: 14),
                _rateField(context),
              ],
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
                  '${s.overtimePaymentMonth}: ${paymentMonthLabel(context, dateOnly(paymentMonth).substring(0, 7))}',
                ),
              ),
              Text(s.overtimePaymentHint, style: theme.textTheme.bodySmall),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('overtime-note'),
                controller: note,
                enabled: !saving,
                minLines: 2,
                maxLines: 4,
                keyboardType: multilineKeyboardType,
                textInputAction: multilineInputAction,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: s.m314,
                  alignLabelWithHint: true,
                ),
              ),
              if (!saving && widget.controller.error != null) ...[
                const SizedBox(height: 10),
                Text(
                  widget.controller.error!,
                  style: TextStyle(color: colors.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => _closeDialog(context, false),
          child: Text(s.m62),
        ),
        FilledButton(
          key: const ValueKey('overtime-save'),
          onPressed: saving || !ready ? null : save,
          child: Text(
            saving
                ? s.m171
                : widget.assignment == null
                ? s.m220
                : s.m105,
          ),
        ),
      ],
    );
  }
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
  late final TextEditingController overtimeRate;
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
    overtimeRate = TextEditingController(
      text: type?.overtimeHourlyRateMinor == null
          ? ''
          : formatKcInput(type!.overtimeHourlyRateMinor!),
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
    overtimeRate.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (formKey.currentState?.validate() != true) return;
    setState(() => saving = true);
    final input = ShiftTypeInput(
      overtimeHourlyRateMinor: overtimeRate.text.trim().isEmpty
          ? null
          : parseKcMinor(overtimeRate.text),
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
      _closeDialog(context, true);
    } else {
      setState(() => saving = false);
    }
  }

  /// Paid time of the shift as typed, or null while a field is invalid.
  String? _paidLabel(S s) {
    final startMinutes = parseClockMinutes(start.text);
    final endMinutes = parseClockMinutes(end.text);
    final pause = int.tryParse(breakMinutes.text.trim());
    if (startMinutes == null || endMinutes == null || pause == null) {
      return null;
    }
    final rawDuration = (endMinutes - startMinutes) % (24 * 60);
    final paid = (rawDuration == 0 ? 24 * 60 : rawDuration) - pause;
    if (pause < 0 || paid <= 0) return null;
    return s.m612(paid ~/ 60, paid % 60);
  }

  Widget _section(BuildContext context, String title, {Widget? trailing}) {
    final theme = Theme.of(context);
    final label = Text(
      title.toUpperCase(),
      style: theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
        letterSpacing: .5,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: trailing == null
          ? Align(alignment: Alignment.centerLeft, child: label)
          : Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [label, trailing],
            ),
    );
  }

  /// A bordered row with a title, a details line and a switch.
  Widget _switchRow(
    BuildContext context, {
    Key? key,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: value ? colors.primary.withValues(alpha: .08) : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: value ? colors.primary : colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: saving ? null : () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch.adaptive(
                key: key,
                value: value,
                onChanged: saving ? null : onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _weekdayButton(BuildContext context, int weekday) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final rank = workingWeekdays.indexOf(weekday);
    final selected = rank >= 0;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        key: ValueKey('shift-type-weekday-$weekday'),
        color: selected ? colors.primary : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          // In priority order a day tapped again moves to the end.
          onTap: saving
              ? null
              : () => setState(() {
                  if (!selected) {
                    workingWeekdays.add(weekday);
                  } else if (workingWeekdays.length > 1) {
                    workingWeekdays.remove(weekday);
                  }
                }),
          child: SizedBox(
            height: useWeekdayPriority ? 56 : 44,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _weekdayShortLabel(weekday),
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    color: selected
                        ? colors.onPrimary
                        : colors.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
                if (useWeekdayPriority && selected) ...[
                  const SizedBox(height: 3),
                  Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.onPrimary,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      '${rank + 1}',
                      key: ValueKey('shift-type-priority-$weekday'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                        height: 1,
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

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final type = widget.type;
    final paid = _paidLabel(s);
    return AppDialog(
      icon: Icons.schedule_rounded,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(type == null ? s.m195 : s.m268),
          if (type != null)
            Text(
              '${type.name} · ${type.scheduleLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 4),
                TextFormField(
                  key: const ValueKey('shift-type-name'),
                  controller: name,
                  decoration: InputDecoration(labelText: s.m173),
                  validator: (value) =>
                      (value?.trim().length ?? 0) < 2 ? s.m317 : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: code,
                  decoration: InputDecoration(labelText: s.m318),
                  validator: (value) =>
                      RegExp(
                        r'^[a-z][a-z0-9_-]{0,63}$',
                      ).hasMatch(value?.trim().toLowerCase() ?? '')
                      ? null
                      : s.m319,
                ),
                _section(context, s.shiftTypeSectionTime),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const ValueKey('shift-type-start'),
                        controller: start,
                        keyboardType: TextInputType.datetime,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: s.shiftTypeStart,
                          hintText: '06:00',
                        ),
                        validator: (value) =>
                            parseClockMinutes(value ?? '') == null
                            ? s.m321
                            : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: const ValueKey('shift-type-end'),
                        controller: end,
                        keyboardType: TextInputType.datetime,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: s.shiftTypeEnd,
                          hintText: '14:00',
                        ),
                        validator: (value) =>
                            parseClockMinutes(value ?? '') == null
                            ? s.m321
                            : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: const ValueKey('shift-type-break-minutes'),
                        controller: breakMinutes,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: s.shiftTypeBreak,
                          hintText: '30',
                          errorMaxLines: 3,
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value?.trim() ?? '');
                          if (parsed == null || parsed < 0) return s.m331;
                          final startMinutes = parseClockMinutes(start.text);
                          final endMinutes = parseClockMinutes(end.text);
                          if (startMinutes == null || endMinutes == null) {
                            return null;
                          }
                          final rawDuration =
                              (endMinutes - startMinutes) % (24 * 60);
                          final duration = rawDuration == 0
                              ? 24 * 60
                              : rawDuration;
                          return parsed >= duration ? s.m332 : null;
                        },
                      ),
                    ),
                  ],
                ),
                if (paid != null) ...[
                  const SizedBox(height: 10),
                  DecoratedBox(
                    key: const ValueKey('shift-type-paid-summary'),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 18,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.shiftTypePaidSummary(paid),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                _section(context, s.m333),
                Row(
                  children: [
                    for (var weekday = 1; weekday <= 7; weekday++) ...[
                      if (weekday > 1) const SizedBox(width: 6),
                      Expanded(child: _weekdayButton(context, weekday)),
                    ],
                  ],
                ),
                if (!useWeekdayPriority) ...[
                  const SizedBox(height: 8),
                  Text(
                    s.m334,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                _switchRow(
                  context,
                  key: const ValueKey('shift-type-priority-enabled'),
                  title: s.weekdayPriorities,
                  subtitle: useWeekdayPriority
                      ? s.shiftTypePriorityOn
                      : s.shiftTypePriorityOff,
                  value: useWeekdayPriority,
                  onChanged: (value) =>
                      setState(() => useWeekdayPriority = value),
                ),
                _section(
                  context,
                  s.shiftTypeSectionPay,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      s.shiftTypeAdminOnly,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const ValueKey('shift-type-agency-rate'),
                        controller: agencyRate,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: s.shiftTypeAgencyRate,
                          hintText: s.shiftTypeAgencyRateHint,
                          suffixText: s.m139,
                          errorMaxLines: 3,
                        ),
                        validator: (value) =>
                            value == null ||
                                value.trim().isEmpty ||
                                parseKcMinor(value) != null
                            ? null
                            : s.m325,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: const ValueKey('shift-type-agency-bonus'),
                        controller: agencyBonus,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: s.shiftTypeAgencyBonus,
                          suffixText: s.m139,
                          errorMaxLines: 3,
                        ),
                        validator: (value) =>
                            parseKcMinor(value ?? '') == null ? s.m325 : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  s.shiftTypePayHelp,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const ValueKey('shift-type-overtime-rate'),
                  controller: overtimeRate,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: s.shiftTypeOvertimeRate,
                    suffixText: s.m139,
                    errorMaxLines: 3,
                  ),
                  validator: (value) =>
                      value == null ||
                          value.trim().isEmpty ||
                          parseKcMinor(value) != null
                      ? null
                      : s.m325,
                ),
                const SizedBox(height: 8),
                Text(
                  s.shiftTypeOvertimeRateHelp,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                _section(context, s.shiftTypeSectionWhere),
                WorkplacePicker(
                  workplaces: widget.controller.workplaces,
                  value: workplaceId,
                  label: s.m149,
                  allTitle: s.m335,
                  allSubtitle: s.shiftTypeAllWorkplacesHint,
                  enabled: !saving,
                  onChanged: (value) => setState(() => workplaceId = value),
                ),
                const SizedBox(height: 10),
                _switchRow(
                  context,
                  key: const ValueKey('shift-type-active'),
                  title: s.m338,
                  subtitle: s.shiftTypeActiveHelp,
                  value: active,
                  onChanged: (value) => setState(() => active = value),
                ),
                if (widget.controller.error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    widget.controller.error!,
                    key: const ValueKey('shift-type-save-error'),
                    style: TextStyle(color: colors.error),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => _closeDialog(context, false),
          child: Text(s.m62),
        ),
        FilledButton(
          onPressed: saving ? null : save,
          child: Text(type == null ? s.m37 : s.m105),
        ),
      ],
    );
  }
}

String _monthLabel(DateTime date) => '${_monthName(date)} ${date.year}';

/// How many days [from]..[to] holds, both counted; a change of the clock
/// in between changes nothing.
int _dayCount(DateTime from, DateTime to) =>
    DateTime.utc(
      to.year,
      to.month,
      to.day,
    ).difference(DateTime.utc(from.year, from.month, from.day)).inDays +
    1;

String _monthName(DateTime date) {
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
  return months[date.month - 1];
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
