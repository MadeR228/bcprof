import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../localization/app_localizations.dart';
import '../models/models.dart';
import '../widgets/app_dialog.dart';
import '../widgets/employee/overtime_request_dialog.dart';
import '../widgets/employee/sick_leave_dialog.dart';
import '../widgets/filters_dialog.dart';
import '../widgets/page_widgets.dart';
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
          final user = controller.currentUser;
          final dockInset =
              (MediaQuery.paddingOf(context).bottom -
                      MediaQuery.viewPaddingOf(context).bottom)
                  .clamp(0.0, double.infinity);
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: RefreshIndicator(
              onRefresh: controller.refreshRequests,
              child: PageLayout(
                title: s.myRequests,
                consistentStyle: true,
                actions: [
                  IconButton(
                    key: const ValueKey('requests-refresh'),
                    tooltip: s.requestsRefresh,
                    onPressed: controller.requestsLoading
                        ? null
                        : controller.refreshRequests,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
                children: [
                  if (controller.requestsLoading)
                    const LinearProgressIndicator(),
                  if (controller.requestsError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        controller.requestsError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  RequestHistoryList(
                    sickLeaves: controller.sickLeaveRequests,
                    photoController: controller,
                    overtime: controller.overtimeRequests
                        .where((r) => r.userId == user?.id)
                        .toList(),
                    shifts: controller.shiftRequests
                        .where(
                          (request) => request.userId != null
                              ? request.userId == user?.id
                              : request.userName == user?.displayName,
                        )
                        .toList(),
                    advances: controller.advanceRequests
                        .where((request) => request.userId == user?.id)
                        .toList(),
                  ),
                  const SizedBox(height: 88),
                ],
              ),
            ),
            floatingActionButton: Padding(
              padding: EdgeInsets.only(bottom: dockInset),
              child: FloatingActionButton.extended(
                key: const ValueKey('requests-new'),
                heroTag: null,
                tooltip: s.newRequest,
                onPressed: controller.actionLoading
                    ? null
                    : () => _chooseRequest(context, controller),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: Text(s.newRequest),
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
  final extraTypes = controller.shiftTypes
      .where((type) => type.isExtra && type.active)
      .toList();
  final extraAvailable =
      controller.currentUser?.workplaceId != null && extraTypes.isNotEmpty;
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
      await showExtraShiftRequestDialog(context, controller, extraTypes);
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

/// The same status and comment presentation for employees and administrators.
class RequestHistoryList extends StatefulWidget {
  const RequestHistoryList({
    this.sickLeaves = const [],
    this.photoController,
    super.key,
    required this.shifts,
    required this.advances,
    this.overtime = const [],
    this.showUserNames = false,
    this.reviewController,
  });

  final List<ShiftRequest> shifts;
  final List<AdvanceRequest> advances;
  final List<OvertimeRequest> overtime;
  final List<SickLeaveRequest> sickLeaves;
  final AppController? photoController;
  final bool showUserNames;
  final AppController? reviewController;

  @override
  State<RequestHistoryList> createState() => _RequestHistoryListState();
}

class _RequestHistoryListState extends State<RequestHistoryList> {
  String _type = 'all';
  String _status = 'all';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _showFilters() async {
    var type = _type;
    var status = _status;
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final s = S.of(context);
          return FiltersDialog(
            id: 'requests',
            onReset: () => update(() {
              type = 'all';
              status = 'all';
            }),
            onApply: () => Navigator.pop(context, (type, status)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.requestTypeFilter,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                for (final entry in [
                  ('all', s.m599),
                  ('advance', s.advanceRequests),
                  ('shift', s.m8),
                  ('overtime', s.overtimeRequests),
                  ('sick_leave', s.sickLeave),
                ])
                  FilterChoiceTile(
                    key: ValueKey('requests-type-${entry.$1}'),
                    label: Text(entry.$2),
                    selected: type == entry.$1,
                    onTap: () => update(() => type = entry.$1),
                  ),
                const SizedBox(height: 12),
                Text(
                  s.requestStatusFilter,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                for (final entry in [
                  ('all', s.m599),
                  if (widget.reviewController == null)
                    ('pending', s.requestStatusPending),
                  ('approved', s.requestStatusApproved),
                  ('rejected', s.requestStatusRejected),
                ])
                  FilterChoiceTile(
                    key: ValueKey('requests-status-${entry.$1}'),
                    label: Text(entry.$2),
                    selected: status == entry.$1,
                    onTap: () => update(() => status = entry.$1),
                  ),
              ],
            ),
          );
        },
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _type = result.$1;
        _status = result.$2;
      });
    }
  }

  Future<void> _edit(_HistoryItem item) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _RequestDecisionDialog(
        controller: widget.reviewController!,
        item: item,
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.of(context).requestDecisionSaved)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final items =
        [
          for (final r in widget.sickLeaves)
            _HistoryItem(
              key: 'sick_leave-${r.id}',
              type: 'sick_leave',
              title: s.sickLeave,
              detail: '${r.from} — ${r.through}',
              status: r.status,
              userName: r.userName,
              createdAt: r.requestedAt,
              reviewedAt: r.reviewedAt,
              note: r.requestNote,
              reviewNote: r.reviewNote,
              sickLeave: r,
            ),
          for (final request in widget.overtime)
            _HistoryItem(
              key: 'overtime-${request.id}',
              type: 'overtime',
              title:
                  '${s.overtimeRequests} · ${formatWorkedMinutes(request.minutes)}',
              detail:
                  '${request.shiftName}: ${request.plannedStartTime}–${request.plannedEndTime} → ${request.actualEndTime}',
              status: request.status,
              userName: request.userName,
              workDate: request.workDate,
              createdAt: request.requestedAt,
              reviewedAt: request.reviewedAt,
              note: request.requestNote,
              reviewNote: request.reviewNote,
            ),
          for (final request in widget.advances)
            _HistoryItem(
              key: 'advance-${request.id}',
              type: 'advance',
              title: '${s.advance} · ${formatKc(request.amountMinor)} Kč',
              status: request.status.name,
              userName: request.userName,
              createdAt: request.requestedAt,
              reviewedAt: request.reviewedAt,
              note: request.requestNote,
              reviewNote: request.reviewNote,
            ),
          for (final request in widget.shifts)
            _HistoryItem(
              key: 'shift-${request.id}',
              type: 'shift',
              title: request.shiftTypeName,
              status: request.status,
              userName: request.userName,
              workDate: request.workDate,
              createdAt: request.createdAt,
              reviewedAt: request.reviewedAt,
              note: request.requestNote,
              reviewNote: request.reviewNote,
            ),
        ]..sort((a, b) {
          final order = b.timestamp.compareTo(a.timestamp);
          return order != 0 ? order : a.key.compareTo(b.key);
        });
    final filtered = items
        .where(
          (item) =>
              (_type == 'all' || item.type == _type) &&
              (_status == 'all' || item.status == _status) &&
              [
                    if (widget.showUserNames) item.userName,
                    item.title,
                    item.detail,
                    item.workDate,
                    item.note,
                    item.reviewNote,
                  ]
                  .whereType<String>()
                  .join(' ')
                  .toLowerCase()
                  .contains(_search.text.trim().toLowerCase()),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('requests-search'),
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: s.requestSearch,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).deleteButtonTooltip,
                          onPressed: () => setState(() => _search.clear()),
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            FiltersButton(
              id: 'requests',
              activeCount:
                  (_status == 'all' ? 0 : 1) + (_type == 'all' ? 0 : 1),
              onPressed: _showFilters,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 36,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Text(s.requestsEmpty, textAlign: TextAlign.center),
              ],
            ),
          ),
        for (final item in filtered) ...[
          _RequestHistoryCard(
            item: item,
            photoController: widget.photoController ?? widget.reviewController,
            showUserName: widget.showUserNames,
            onEdit:
                widget.reviewController == null ||
                    item.status == 'pending' ||
                    item.type == 'sick_leave'
                ? null
                : () => _edit(item),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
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
  final String key, type, title, status;
  final SickLeaveRequest? sickLeave;
  final String? detail;
  final String? userName, createdAt, reviewedAt, workDate, note, reviewNote;
  DateTime get timestamp =>
      DateTime.tryParse(reviewedAt ?? createdAt ?? workDate ?? '') ??
      DateTime(1970);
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
