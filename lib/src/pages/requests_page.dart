import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../localization/app_localizations.dart';
import '../models/models.dart';
import '../models/request_feed.dart';
import '../widgets/app_dialog.dart';
import '../widgets/debounce.dart';
import '../widgets/driver/driver_handover_feed.dart';
import '../widgets/employee/overtime_request_dialog.dart';
import '../widgets/employee/sick_leave_dialog.dart';
import '../widgets/filters_dialog.dart';
import '../widgets/page_widgets.dart';
import '../widgets/pager.dart';
import '../widgets/theme/surface_theme.dart';
import 'operational_pages.dart';

class MyRequestsPage extends StatelessWidget {
  const MyRequestsPage({super.key, required this.controller, this.onBack});

  final AppController controller;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Theme(
    data: compactSurfaceTheme(Theme.of(context)),
    child: ScaffoldMessenger(
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final s = S.of(context);
          // A driver asks for one thing here: that a colleague takes a trip
          // of his. Advances and the requests of the workers are not his.
          final driver = controller.activeExperienceKind == AccountKind.driver;
          final refresh = driver
              ? controller.loadHandoverRequests
              : controller.refreshRequests;
          final dockInset =
              (MediaQuery.paddingOf(context).bottom -
                      MediaQuery.viewPaddingOf(context).bottom)
                  .clamp(0.0, double.infinity);
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: RefreshIndicator(
              onRefresh: refresh,
              child: PageLayout(
                title: s.myRequests,
                consistentStyle: true,
                actions: [
                  IconButton(
                    key: const ValueKey('requests-refresh'),
                    tooltip: s.requestsRefresh,
                    onPressed:
                        (driver
                            ? controller.handoverLoading
                            : controller.requestsLoading)
                        ? null
                        : refresh,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
                children: [
                  // Ten requests at a time, newest first; the server keeps
                  // the others until their page is opened.
                  if (driver)
                    DriverHandoverFeed(controller: controller)
                  else
                    RequestFeedView(controller: controller),
                  const SizedBox(height: 88),
                ],
              ),
            ),
            floatingActionButton: Padding(
              padding: EdgeInsets.only(bottom: dockInset),
              child: FloatingActionButton.extended(
                key: const ValueKey('requests-new'),
                heroTag: null,
                tooltip: driver ? s.driverHandoverAction : s.newRequest,
                onPressed: controller.actionLoading
                    ? null
                    : () => driver
                          ? showDriverHandoverRequest(context, controller)
                          : _chooseRequest(context, controller),
                icon: Icon(
                  driver ? Icons.swap_horiz_rounded : Icons.add_rounded,
                  size: 20,
                ),
                label: Text(driver ? s.driverHandoverAction : s.newRequest),
              ),
            ),
          );
        },
      ),
    ),
  );
}

Future<void> _chooseRequest(
  BuildContext context,
  AppController controller,
) async {
  final userId = controller.currentUser?.id;
  final worker = controller.activeExperienceKind == AccountKind.worker;
  // An extra shift repeats the worker's own regular shift, so it only needs
  // a workplace; no separate extra shift types exist.
  final extraAvailable = controller.currentUser?.workplaceId != null;
  FocusScope.of(context).unfocus();
  final choice = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (sheetContext) {
      final s = S.of(sheetContext);
      return Theme(
        data: compactSurfaceTheme(Theme.of(sheetContext)),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              key: const ValueKey('new-request-menu'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 4),
                _RequestAction(
                  id: 'advance',
                  icon: Icons.account_balance_wallet_outlined,
                  title: s.requestAdvance,
                  subtitle: s.newAdvanceHint,
                ),
                if (worker) ...[
                  const SizedBox(height: 8),
                  _RequestAction(
                    id: 'sick_leave',
                    icon: Icons.medical_services_outlined,
                    title: s.sickLeaveRequest,
                    subtitle: s.sickLeaveHint,
                  ),
                  const SizedBox(height: 8),
                  _RequestAction(
                    id: 'shift',
                    icon: Icons.event_available_outlined,
                    title: s.m483,
                    subtitle: extraAvailable
                        ? s.newShiftHint
                        : s.newShiftUnavailable,
                    enabled: extraAvailable,
                  ),
                  const SizedBox(height: 8),
                  _RequestAction(
                    id: 'overtime',
                    icon: Icons.more_time_rounded,
                    title: s.requestOvertime,
                    subtitle: s.newOvertimeHint,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
  if (!context.mounted ||
      choice == null ||
      controller.currentUser?.id != userId ||
      controller.actionLoading) {
    return;
  }
  switch (choice) {
    case 'sick_leave':
      await showSickLeaveDialog(context, controller);
    case 'advance':
      await showAdvanceRequestDialog(context, controller);
    case 'shift':
      await showExtraShiftRequestDialog(context, controller);
    case 'overtime':
      await showOvertimeRequestDialog(context, controller);
  }
}

class _RequestAction extends StatelessWidget {
  const _RequestAction({
    required this.id,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.enabled = true,
  });
  final String id, title, subtitle;
  final IconData icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('requests-new-$id'),
        onTap: enabled ? () => Navigator.pop(context, id) : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: enabled
                      ? colors.primaryContainer
                      : colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: enabled ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: enabled ? null : colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (enabled) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Which requests a list of them shows, and so which statuses it offers.
enum RequestScope {
  /// Everything an employee has asked for.
  own,

  /// What waits for an administrator's decision.
  waiting,

  /// What an administrator has decided.
  reviewed,
}

/// One page of requests as the server answered it, with the search, the
/// filters and the pager that ask the server for another one. Employees and
/// administrators see the same cards with the same statuses and comments.
class RequestFeedView extends StatefulWidget {
  const RequestFeedView({
    super.key,
    required this.controller,
    this.scope = RequestScope.own,
    this.waitingBuilder,
  });

  final AppController controller;
  final RequestScope scope;

  /// Draws a request that waits for a decision together with the buttons
  /// that decide it. Without it every request is the same plain card.
  final Widget Function(BuildContext context, RequestEntry entry)?
  waitingBuilder;

  @override
  State<RequestFeedView> createState() => _RequestFeedViewState();
}

class _RequestFeedViewState extends State<RequestFeedView> {
  late final _search = TextEditingController(text: _query.search);
  late final _debounce = Debounce(widget.controller.searchDelay);
  final _top = GlobalKey();

  AppController get _controller => widget.controller;
  RequestQuery get _query => _controller.requestsQuery;

  /// An administrator sees whose request each one is.
  bool get _everybody => widget.scope != RequestScope.own;

  /// The status the scope shows while no narrower one is chosen.
  String? get _scopeStatus => switch (widget.scope) {
    RequestScope.own => null,
    RequestScope.waiting => 'pending',
    RequestScope.reviewed => 'reviewed',
  };

  @override
  void dispose() {
    _debounce.cancel();
    _search.dispose();
    super.dispose();
  }

  /// The server looks for the words; the page starts again from the first.
  void _setSearch(String text) {
    setState(() {});
    _debounce.run(
      () => _controller.loadRequests(query: _query.copyWith(search: text)),
    );
  }

  Future<void> _openPage(int page) async {
    await _controller.loadRequests(page: page);
    // The new page is read from its top, not from where the pager stood.
    final top = _top.currentContext;
    if (mounted && top != null && top.mounted) {
      await Scrollable.ensureVisible(
        top,
        duration: const Duration(milliseconds: 200),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    }
  }

  Future<void> _showFilters() async {
    var kind = _query.kind;
    var status = _query.status;
    final result = await showDialog<(RequestKind?, String?)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final s = S.of(context);
          return FiltersDialog(
            id: 'requests',
            onReset: () => update(() {
              kind = null;
              status = _scopeStatus;
            }),
            onApply: () => Navigator.pop(context, (kind, status)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.requestTypeFilter,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                for (final entry in <(RequestKind?, String)>[
                  (null, s.m599),
                  (RequestKind.advance, s.advanceRequests),
                  (RequestKind.shift, s.m8),
                  (RequestKind.overtime, s.overtimeRequests),
                  (RequestKind.sickLeave, s.sickLeave),
                ])
                  FilterChoiceTile(
                    key: ValueKey('requests-type-${entry.$1?.wire ?? 'all'}'),
                    label: Text(entry.$2),
                    selected: kind == entry.$1,
                    onTap: () => update(() => kind = entry.$1),
                  ),
                // What waits has one status only.
                if (widget.scope != RequestScope.waiting) ...[
                  const SizedBox(height: 12),
                  Text(
                    s.requestStatusFilter,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  for (final entry in <(String?, String, String)>[
                    (_scopeStatus, 'all', s.m599),
                    if (widget.scope == RequestScope.own)
                      ('pending', 'pending', s.requestStatusPending),
                    ('approved', 'approved', s.requestStatusApproved),
                    ('rejected', 'rejected', s.requestStatusRejected),
                  ])
                    FilterChoiceTile(
                      key: ValueKey('requests-status-${entry.$2}'),
                      label: Text(entry.$3),
                      selected: status == entry.$1,
                      onTap: () => update(() => status = entry.$1),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
    if (result == null || !mounted) return;
    await _controller.loadRequests(
      query: _query.copyWith(kind: () => result.$1, status: () => result.$2),
    );
  }

  Future<void> _edit(_HistoryItem item) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) =>
          _RequestDecisionDialog(controller: _controller, item: item),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.of(context).requestDecisionSaved)),
      );
    }
  }

  Widget _card(BuildContext context, RequestEntry entry) {
    final waiting = widget.waitingBuilder;
    if (waiting != null && entry.status == 'pending') {
      return waiting(context, entry);
    }
    final item = _HistoryItem.of(S.of(context), entry);
    return _RequestHistoryCard(
      item: item,
      photoController: _controller,
      showUserName: _everybody,
      // A decision can be changed; a sick leave is decided in its own
      // dialog, with its document.
      onEdit:
          widget.scope != RequestScope.reviewed ||
              item.status == 'pending' ||
              item.type == 'sick_leave'
          ? null
          : () => _edit(item),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final s = S.of(context);
      final theme = Theme.of(context);
      final controller = _controller;
      final entries = controller.requests;
      final loading = controller.requestsLoading;
      final error = controller.requestsError;
      final narrowed =
          _query.kind != null ||
          _query.status != _scopeStatus ||
          _query.search.trim().isNotEmpty;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            key: _top,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('requests-search'),
                  controller: _search,
                  onChanged: _setSearch,
                  decoration: InputDecoration(
                    hintText: s.requestSearch,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            key: const ValueKey('requests-search-clear'),
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).deleteButtonTooltip,
                            onPressed: () {
                              _search.clear();
                              _setSearch('');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FiltersButton(
                id: 'requests',
                activeCount:
                    (_query.status == _scopeStatus ? 0 : 1) +
                    (_query.kind == null ? 0 : 1),
                onPressed: _showFilters,
              ),
            ],
          ),
          // A thin bar while the server answers; the page on screen stays
          // in place until then.
          SizedBox(
            height: 12,
            child: loading
                ? const Center(
                    child: LinearProgressIndicator(
                      key: ValueKey('requests-loading'),
                      minHeight: 2,
                    ),
                  )
                : null,
          ),
          if (error != null && !loading)
            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_off_outlined),
                title: Text(error),
                trailing: IconButton(
                  key: const ValueKey('requests-retry'),
                  tooltip: s.m606,
                  onPressed: controller.loadRequests,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ),
            ),
          if (entries.isEmpty && loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (entries.isEmpty && error == null)
            Padding(
              key: const ValueKey('requests-empty'),
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Icon(
                    narrowed || widget.scope != RequestScope.waiting
                        ? Icons.inbox_outlined
                        : Icons.task_alt_outlined,
                    size: 36,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    narrowed
                        ? s.requestsEmpty
                        : widget.scope == RequestScope.waiting
                        ? s.m13
                        : s.requestsNone,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          // The page being replaced is dimmed and cannot be acted on.
          IgnorePointer(
            ignoring: loading,
            child: AnimatedOpacity(
              opacity: loading ? .55 : 1,
              duration: const Duration(milliseconds: 150),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final entry in entries) ...[
                    _card(context, entry),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
          if (controller.requestsTotal > 0) ...[
            const SizedBox(height: 6),
            Pager(
              id: 'requests',
              page: controller.requestsPage,
              pages: controller.requestsPages,
              total: controller.requestsTotal,
              loading: loading,
              onPage: _openPage,
            ),
          ],
        ],
      );
    },
  );
}

class _RequestDecisionDialog extends StatefulWidget {
  const _RequestDecisionDialog({required this.controller, required this.item});
  final AppController controller;
  final _HistoryItem item;
  @override
  State<_RequestDecisionDialog> createState() => _RequestDecisionDialogState();
}

class _RequestDecisionDialogState extends State<_RequestDecisionDialog> {
  late String _decision = widget.item.status;
  late final _note = TextEditingController(text: widget.item.reviewNote);
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final item = widget.item;
    final saved = await widget.controller.updateRequestDecision(
      type: item.type,
      id: item.key.substring(item.type.length + 1),
      expectedStatus: item.status,
      expectedReviewedAt: item.reviewedAt,
      decision: _decision,
      reviewNote: _decision == 'pending' ? null : _note.text,
    );
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? S.of(context).requestReviewFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return PopScope(
      canPop: !_saving,
      child: AppDialog(
        key: const ValueKey('request-decision-dialog'),
        icon: Icons.edit_note_rounded,
        title: Text(s.requestDecisionEdit),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.item.userName ?? '',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                widget.item.title,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              IgnorePointer(
                ignoring: _saving,
                child: Column(
                  children: [
                    for (final entry in [
                      (
                        'approved',
                        s.requestStatusApproved,
                        Icons.check_circle_outline,
                      ),
                      (
                        'rejected',
                        s.requestStatusRejected,
                        Icons.cancel_outlined,
                      ),
                      ('pending', s.requestDecisionUndo, Icons.undo_rounded),
                    ])
                      FilterChoiceTile(
                        key: ValueKey('request-decision-${entry.$1}'),
                        icon: Icon(entry.$3, size: 20),
                        label: Text(entry.$2),
                        selected: _decision == entry.$1,
                        onTap: () => setState(() => _decision = entry.$1),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (_decision == 'pending')
                Text(
                  s.requestDecisionUndoHint,
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else
                TextField(
                  key: const ValueKey('request-decision-note'),
                  controller: _note,
                  enabled: !_saving,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: s.requestReviewComment,
                    alignLabelWithHint: true,
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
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
            key: const ValueKey('request-decision-save'),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(s.m105),
          ),
        ],
      ),
    );
  }
}

class _HistoryItem {
  const _HistoryItem({
    this.sickLeave,
    required this.key,
    required this.type,
    required this.title,
    required this.status,
    this.userName,
    this.createdAt,
    this.reviewedAt,
    this.workDate,
    this.note,
    this.reviewNote,
    this.detail,
  });

  /// What the card of [entry] says, whatever kind of request it is.
  factory _HistoryItem.of(S s, RequestEntry entry) {
    final (title, detail) = switch (entry.kind) {
      RequestKind.sickLeave => (
        s.sickLeave,
        '${entry.sickLeave!.from} — ${entry.sickLeave!.through}',
      ),
      RequestKind.overtime => (
        '${s.overtimeRequests} · ${formatWorkedMinutes(entry.overtime!.minutes)}',
        '${entry.overtime!.shiftName}: ${entry.overtime!.plannedStartTime}–${entry.overtime!.plannedEndTime} → ${entry.overtime!.actualStartTime ?? entry.overtime!.plannedStartTime}–${entry.overtime!.actualEndTime}',
      ),
      RequestKind.advance => (
        '${s.advance} · ${formatKc(entry.advance!.amountMinor)} Kč',
        // The salary the advance is taken from.
        entry.advance!.salaryMonth == null
            ? null
            : s.advanceSalaryMonth(
                salaryMonthLabel(entry.advance!.salaryMonth!),
              ),
      ),
      RequestKind.shift => (entry.shift!.shiftTypeName, null),
    };
    return _HistoryItem(
      key: entry.key,
      type: entry.kind.wire,
      title: title,
      detail: detail,
      status: entry.status,
      userName: entry.userName,
      workDate: entry.workDate,
      createdAt: entry.askedAt,
      reviewedAt: entry.reviewedAt,
      note: entry.requestNote,
      reviewNote: entry.reviewNote,
      sickLeave: entry.sickLeave,
    );
  }

  final String key, type, title, status;
  final SickLeaveRequest? sickLeave;
  final String? detail;
  final String? userName, createdAt, reviewedAt, workDate, note, reviewNote;
}

class _RequestHistoryCard extends StatelessWidget {
  const _RequestHistoryCard({
    this.photoController,
    required this.item,
    required this.showUserName,
    this.onEdit,
  });
  final _HistoryItem item;
  final AppController? photoController;
  final bool showUserName;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (label, color, icon) = switch (item.status) {
      'approved' => (
        s.requestStatusApproved,
        const Color(0xFF0F766E),
        Icons.check_circle_outline,
      ),
      'rejected' => (
        s.requestStatusRejected,
        scheme.error,
        Icons.cancel_outlined,
      ),
      _ => (
        s.requestStatusPending,
        const Color(0xFFD97706),
        Icons.schedule_rounded,
      ),
    };
    String dateLabel(String value) {
      final date = DateTime.tryParse(value)?.toLocal();
      return date == null
          ? value
          : MaterialLocalizations.of(context).formatMediumDate(date);
    }

    return Card(
      key: ValueKey('request-card-${item.key}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: Icon(
                    item.type == 'sick_leave'
                        ? Icons.medical_services_outlined
                        : item.type == 'advance'
                        ? Icons.account_balance_wallet_outlined
                        : item.type == 'overtime'
                        ? Icons.more_time_rounded
                        : Icons.event_available_outlined,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title, style: theme.textTheme.titleSmall),
                      if (showUserName && item.userName != null)
                        Text(item.userName!, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(icon, color: color, size: 16),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              label,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: color,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (onEdit != null)
                  IconButton(
                    key: ValueKey('request-edit-${item.key}'),
                    tooltip: s.requestDecisionEdit,
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (item.workDate != null)
              Text(
                s.requestShiftDate(dateLabel(item.workDate!)),
                style: theme.textTheme.bodySmall,
              ),
            if (item.detail != null)
              Text(item.detail!, style: theme.textTheme.bodySmall),
            if (item.sickLeave?.hasPhoto == true && photoController != null)
              SickLeavePhotoButton(
                controller: photoController!,
                request: item.sickLeave!,
              ),
            if (item.createdAt != null)
              Text(
                s.requestCreatedOn(dateLabel(item.createdAt!)),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            if (item.reviewedAt != null)
              Text(
                s.requestReviewedOn(dateLabel(item.reviewedAt!)),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            if (item.note?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 8),
              Text(item.note!, style: theme.textTheme.bodyMedium),
            ],
            if (item.reviewNote?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: item.status == 'rejected'
                      ? scheme.errorContainer.withValues(alpha: .45)
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.status == 'rejected'
                          ? s.requestRejectionReason
                          : s.requestReviewComment,
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(item.reviewNote!, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
