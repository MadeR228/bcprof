import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../api/api_repository.dart';
import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/request_feed.dart';
import '../../models/transport_models.dart';
import '../../models/user_list.dart';
import '../../widgets/admin/admin_boarding_stop_dialog.dart';
import '../../widgets/admin/admin_components.dart';
import '../../widgets/admin/admin_mobile.dart';
import '../../widgets/admin/option_picker.dart';
import '../../widgets/admin/request_rejection_dialog.dart';
import '../../widgets/admin/stop_widgets.dart';
import '../../widgets/admin/user_details_dialog.dart';
import '../../widgets/admin/workplace_picker.dart';
import '../../widgets/app_date_picker.dart';
import '../../widgets/debounce.dart';
import '../../widgets/employee/sick_leave_dialog.dart';
import '../../widgets/filters_dialog.dart';
import '../../widgets/page_widgets.dart';
import '../../widgets/pager.dart';
import '../requests_page.dart';

class AdminRequestsPage extends StatefulWidget {
  const AdminRequestsPage({super.key, required this.controller});
  final AppController controller;

  @override
  State<AdminRequestsPage> createState() => _AdminRequestsPageState();
}

class _AdminRequestsPageState extends State<AdminRequestsPage> {
  /// Which of the two lists is open: what waits, or what has been decided.
  bool _reviewed = false;

  @override
  void initState() {
    super.initState();
    // The page always opens on what waits, whatever an earlier visit left.
    if (widget.controller.requestsQuery != RequestQuery.waiting) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open(false);
      });
    }
  }

  void _open(bool reviewed) {
    setState(() => _reviewed = reviewed);
    widget.controller.loadRequests(
      query: reviewed
          ? const RequestQuery(status: 'reviewed')
          : RequestQuery.waiting,
    );
  }

  /// A request that waits, with the buttons that decide it.
  Widget _waitingCard(BuildContext context, RequestEntry entry) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final controller = widget.controller;
    final asked = DateTime.tryParse(entry.askedAt ?? '')?.toLocal();
    final (icon, label) = switch (entry.kind) {
      RequestKind.sickLeave => (Icons.medical_services_outlined, s.sickLeave),
      RequestKind.shift => (Icons.event_available_outlined, s.m483),
      RequestKind.advance => (Icons.account_balance_wallet_outlined, s.advance),
      RequestKind.overtime => (Icons.more_time_rounded, s.overtimeRequests),
    };
    return Card(
      key: ValueKey('request-waiting-${entry.key}'),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Icon(icon, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  // The day it was asked stands at the far end, or below the
                  // kind on a screen too narrow for both.
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(
                        label,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      if (asked != null)
                        Text(
                          MaterialLocalizations.of(
                            context,
                          ).formatShortDate(asked),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          switch (entry.kind) {
            RequestKind.shift => _RequestTile(
              request: entry.shift!,
              controller: controller,
            ),
            RequestKind.advance => _AdvanceRequestTile(
              request: entry.advance!,
              controller: controller,
            ),
            RequestKind.overtime => _OvertimeRequestTile(
              request: entry.overtime!,
              controller: controller,
            ),
            // Decided in its own dialog, where the document can be seen.
            RequestKind.sickLeave => ListTile(
              key: ValueKey('request-open-${entry.key}'),
              title: Text(entry.sickLeave!.userName),
              subtitle: Text(
                '${entry.sickLeave!.from} — ${entry.sickLeave!.through}',
              ),
              trailing: Icon(
                entry.sickLeave!.hasPhoto
                    ? Icons.image_outlined
                    : Icons.chevron_right,
              ),
              onTap: () => showSickLeaveDialog(
                context,
                controller,
                request: entry.sickLeave,
              ),
            ),
          },
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final s = S.of(context);
      final controller = widget.controller;
      final waiting = controller.requestCounts.pending;
      return PageLayout(
        title: s.adminRequests,
        subtitle: s.adminPendingCount(waiting),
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
          AdminUnderlineTabs(
            keyPrefix: 'admin-requests-tab',
            labels: [s.requestsTabWaiting, s.requestsTabReviewed],
            counts: [waiting, null],
            selected: _reviewed ? 1 : 0,
            onSelected: (index) => _open(index == 1),
          ),
          const SizedBox(height: 14),
          // Each list keeps its own search and filters.
          RequestFeedView(
            key: ValueKey(_reviewed),
            controller: controller,
            scope: _reviewed ? RequestScope.reviewed : RequestScope.waiting,
            waitingBuilder: _reviewed ? null : _waitingCard,
          ),
        ],
      );
    },
  );
}

/// Approves a request at once, or asks why before it is rejected, and says
/// how that went. [subject] names the request in the question, [decide]
/// sends the decision, and [saved] is what is said once it is taken.
Future<void> _reviewRequest(
  BuildContext context,
  AppController controller, {
  required bool approved,
  required String subject,
  required Future<bool> Function({required bool approved, String? reviewNote})
  decide,
  required String saved,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = S.of(context).requestReviewFailed;
  final bool completed;
  if (approved) {
    completed = await decide(approved: true);
  } else {
    completed = await showRequestRejectionDialog(
      context,
      controller: controller,
      subject: subject,
      onSubmit: (note) => decide(approved: false, reviewNote: note),
    );
  }
  if (!messenger.mounted || (!approved && !completed)) return;
  messenger.showSnackBar(
    SnackBar(content: Text(completed ? saved : controller.error ?? failed)),
  );
}

class _OvertimeRequestTile extends StatelessWidget {
  const _OvertimeRequestTile({required this.request, required this.controller});
  final OvertimeRequest request;
  final AppController controller;

  Future<void> _review(BuildContext context, bool approved) => _reviewRequest(
    context,
    controller,
    approved: approved,
    subject:
        '${request.userName} · ${request.workDate} · ${formatWorkedMinutes(request.minutes)}',
    decide: ({required approved, reviewNote}) =>
        controller.reviewOvertimeRequest(
          request,
          approved: approved,
          reviewNote: reviewNote,
        ),
    saved: S.of(context).overtimeDecisionSaved,
  );

  @override
  Widget build(BuildContext context) => _MobileReviewTile(
    name: request.userName,
    detail: '${request.workDate} · +${formatWorkedMinutes(request.minutes)}',
    note:
        '${request.shiftName}: ${request.plannedStartTime}–${request.plannedEndTime} → ${request.actualStartTime ?? request.plannedStartTime}–${request.actualEndTime}${request.requestNote == null ? '' : '\n${request.requestNote}'}',
    approveTooltip: S.of(context).approve,
    rejectTooltip: S.of(context).reject,
    onApprove: controller.actionLoading ? null : () => _review(context, true),
    onReject: controller.actionLoading ? null : () => _review(context, false),
  );
}

class _RequestTile extends StatelessWidget {
  const _RequestTile({required this.request, required this.controller});

  final ShiftRequest request;
  final AppController controller;

  Future<void> _review(BuildContext context, bool approved) => _reviewRequest(
    context,
    controller,
    approved: approved,
    subject:
        '${request.userName ?? S.of(context).m22} · ${request.shiftTypeName} · ${request.workDate}',
    decide: ({required approved, reviewNote}) => controller.reviewShiftRequest(
      request,
      approved: approved,
      reviewNote: reviewNote,
    ),
    saved: approved ? S.of(context).m20 : S.of(context).m21,
  );

  @override
  Widget build(BuildContext context) {
    if (AdminMobileScope.maybeOf(context) != null) {
      return _MobileReviewTile(
        name: request.userName ?? S.of(context).m22,
        detail: request.shiftTypeName,
        note: [
          request.workDate,
          request.requestNote,
        ].whereType<String>().where((v) => v.isNotEmpty).join(' · '),
        approveTooltip: S.of(context).m24,
        rejectTooltip: S.of(context).m23,
        onApprove: controller.actionLoading
            ? null
            : () => _review(context, true),
        onReject: controller.actionLoading
            ? null
            : () => _review(context, false),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          CircleAvatar(
            child: Text(
              request.userInitials ??
                  (request.userName?.isNotEmpty == true
                      ? request.userName![0]
                      : '?'),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.userName ?? S.of(context).m22,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 3),
                Text(request.shiftTypeName),
                Text(
                  request.workDate,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (request.requestNote?.isNotEmpty == true)
                  Text(
                    request.requestNote!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              IconButton.filledTonal(
                tooltip: S.of(context).m23,
                onPressed: controller.actionLoading
                    ? null
                    : () => _review(context, false),
                icon: const Icon(Icons.close_rounded),
              ),
              IconButton.filled(
                key: const ValueKey('request-approve'),
                style: _approveButtonStyle(context),
                tooltip: S.of(context).m24,
                onPressed: controller.actionLoading
                    ? null
                    : () => _review(context, true),
                icon: const Icon(Icons.check_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The amount of an advance and the salary it is taken from.
String _advanceDetail(S s, AdvanceRequest request) => [
  '${formatKc(request.amountMinor)} Kč',
  if (request.salaryMonth case final month?)
    s.advanceSalaryMonth(salaryMonthLabel(month)),
].join(' · ');

class _AdvanceRequestTile extends StatelessWidget {
  const _AdvanceRequestTile({required this.request, required this.controller});

  final AdvanceRequest request;
  final AppController controller;

  Future<void> _review(BuildContext context, bool approved) => _reviewRequest(
    context,
    controller,
    approved: approved,
    subject: '${request.userName} · ${formatKc(request.amountMinor)} Kč',
    decide: ({required approved, reviewNote}) =>
        controller.reviewAdvanceRequest(
          request,
          approved: approved,
          reviewNote: reviewNote,
        ),
    saved: S.of(context).advanceDecisionSaved,
  );

  @override
  Widget build(BuildContext context) {
    if (AdminMobileScope.maybeOf(context) != null) {
      return _MobileReviewTile(
        name: request.userName,
        detail: _advanceDetail(S.of(context), request),
        note: request.requestNote,
        approveTooltip: S.of(context).approve,
        rejectTooltip: S.of(context).reject,
        onApprove: controller.actionLoading
            ? null
            : () => _review(context, true),
        onReject: controller.actionLoading
            ? null
            : () => _review(context, false),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          CircleAvatar(
            child: Text(
              request.userName.isEmpty
                  ? '?'
                  : request.userName[0].toUpperCase(),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.userName,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 3),
                Text(_advanceDetail(S.of(context), request)),
                if (request.requestNote?.isNotEmpty == true)
                  Text(
                    request.requestNote!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              IconButton.filledTonal(
                tooltip: S.of(context).reject,
                onPressed: controller.actionLoading
                    ? null
                    : () => _review(context, false),
                icon: const Icon(Icons.close_rounded),
              ),
              IconButton.filled(
                key: const ValueKey('request-approve'),
                style: _approveButtonStyle(context),
                tooltip: S.of(context).approve,
                onPressed: controller.actionLoading
                    ? null
                    : () => _review(context, true),
                icon: const Icon(Icons.check_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The app-wide icon button theme tints every icon with onSurfaceVariant,
/// which would hide the check mark on the filled approve button; pair the
/// brand fill with its contrasting foreground explicitly.
ButtonStyle _approveButtonStyle(BuildContext context) {
  final colors = Theme.of(context).colorScheme;
  return IconButton.styleFrom(
    backgroundColor: colors.primary,
    foregroundColor: colors.onPrimary,
    disabledBackgroundColor: colors.onSurface.withValues(alpha: .12),
    disabledForegroundColor: colors.onSurface.withValues(alpha: .38),
  );
}

class _MobileReviewTile extends StatelessWidget {
  const _MobileReviewTile({
    required this.name,
    required this.detail,
    this.note,
    required this.approveTooltip,
    required this.rejectTooltip,
    this.onApprove,
    this.onReject,
  });
  final String name, detail, approveTooltip, rejectTooltip;
  final String? note;
  final VoidCallback? onApprove, onReject;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                child: Text(name.isEmpty ? '?' : name.characters.first),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (note?.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text(note!, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final reject = Tooltip(
                message: rejectTooltip,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  onPressed: onReject,
                  child: Text(S.of(context).reject),
                ),
              );
              final approve = Tooltip(
                message: approveTooltip,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  onPressed: onApprove,
                  child: Text(S.of(context).approve),
                ),
              );
              if (constraints.maxWidth <
                  MediaQuery.textScalerOf(context).scale(300)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [approve, const SizedBox(height: 8), reject],
                );
              }
              return Row(
                children: [
                  Expanded(child: reject),
                  const SizedBox(width: 10),
                  Expanded(child: approve),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  String query = '';
  final _search = TextEditingController();
  AccountKind? _roleFilter;
  bool _inactiveOnly = false;
  late final _debounce = Debounce(widget.controller.searchDelay);
  final _top = GlobalKey();

  /// The server narrows the list, so it is asked again whenever the search
  /// or a filter changes, starting from the first page of what it finds.
  UserListQuery get _listQuery => UserListQuery(
    search: query,
    kind: _roleFilter,
    active: _inactiveOnly ? false : null,
  );

  @override
  void initState() {
    super.initState();
    // The page always opens unfiltered, whatever an earlier visit left.
    if (widget.controller.usersQuery != const UserListQuery()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reload();
      });
    }
  }

  void _reload() => widget.controller.loadUsers(query: _listQuery);

  Future<void> _openPage(int page) async {
    await widget.controller.loadUsers(page: page);
    await showListTop(_top);
  }

  void _setSearch(String value) {
    setState(() => query = value);
    _debounce.run(_reload);
  }

  Future<void> _showFilters() async {
    FocusScope.of(context).unfocus();
    var role = _roleFilter;
    var inactive = _inactiveOnly;
    final result = await showDialog<(AccountKind?, bool)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => FiltersDialog(
          id: 'admin-users',
          child: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  S.of(context).m44,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final entry in <(AccountKind?, String, IconData)>[
                      (null, S.of(context).m599, Icons.people_outline),
                      (
                        AccountKind.worker,
                        S.of(context).m586,
                        Icons.badge_outlined,
                      ),
                      (
                        AccountKind.driver,
                        S.of(context).m585,
                        Icons.directions_bus_outlined,
                      ),
                      (
                        AccountKind.admin,
                        S.of(context).m588,
                        Icons.admin_panel_settings_outlined,
                      ),
                    ])
                      FilterChoiceTile(
                        key: ValueKey(
                          'admin-users-role-${entry.$1?.name ?? 'all'}',
                        ),
                        icon: Icon(entry.$3),
                        label: Text(entry.$2),
                        selected: role == entry.$1,
                        onTap: () => update(() => role = entry.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(height: 1),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  key: const ValueKey('admin-users-inactive'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(S.of(context).adminInactive),
                  value: inactive,
                  onChanged: (value) => update(() => inactive = value),
                ),
              ],
            ),
          ),
          onReset: () => update(() {
            role = null;
            inactive = false;
          }),
          onApply: () => Navigator.pop(dialogContext, (role, inactive)),
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _roleFilter = result.$1;
        _inactiveOnly = result.$2;
      });
      _reload();
    }
  }

  @override
  void dispose() {
    _debounce.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _exportUsers() async {
    final bytes = await widget.controller.exportUsersXlsx();
    if (!mounted) return;
    if (bytes == null) {
      showMessage(context, widget.controller.error ?? S.of(context).m25);
      return;
    }
    final saved = await FilePicker.saveFile(
      dialogTitle: S.of(context).m26,
      fileName: 'bc-profession-users.xlsx',
      mimeType: xlsxContentType,
      bytes: bytes,
    );
    if (!mounted || saved == null) return;
    showMessage(context, S.of(context).m27);
  }

  Future<void> _importUsers() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
      // ignore: deprecated_member_use
      withData: true,
    );
    if (!mounted || files.isEmpty) return;
    if (files.length != 1) {
      showMessage(context, S.of(context).m28);
      return;
    }
    final file = files.single;
    if (file.extension?.toLowerCase() != 'xlsx') {
      showMessage(context, S.of(context).m29);
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (bytes.isEmpty || bytes.length > maxFileBytes) {
      showMessage(context, S.of(context).m30);
      return;
    }
    final summary = await widget.controller.importUsersXlsx(bytes);
    if (!mounted) return;
    if (summary == null) {
      showMessage(context, widget.controller.error ?? S.of(context).m31);
      return;
    }
    showMessage(context, S.of(context).m32(summary.created, summary.updated));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) => _page(context),
  );

  Widget _page(BuildContext context) {
    final mobile = AdminMobileScope.maybeOf(context) != null;
    final controller = widget.controller;
    // The page on screen; the pager asks the server for another one.
    final users = controller.users;

    return PageLayout(
      title: S.of(context).m33,
      subtitle: S.of(context).m34(controller.userCounts.total),
      actions: [
        if (mobile) ...[
          AdminHeaderAction(
            key: const ValueKey('admin-users-create'),
            onPressed: widget.controller.actionLoading
                ? null
                : () => showUserDialog(context, widget.controller),
            icon: Icons.person_add_alt_1_rounded,
            label: S.of(context).m37,
          ),
          PopupMenuButton<String>(
            key: const ValueKey('admin-users-files'),
            tooltip: S.of(context).adminFiles,
            icon: const Icon(Icons.import_export_rounded),
            onSelected: (value) =>
                value == 'import' ? _importUsers() : _exportUsers(),
            itemBuilder: (context) => [
              PopupMenuItem(
                key: const ValueKey('users-import-xlsx'),
                value: 'import',
                enabled: !widget.controller.actionLoading,
                child: Text(S.of(context).m35),
              ),
              PopupMenuItem(
                key: const ValueKey('users-export-xlsx'),
                value: 'export',
                enabled: !widget.controller.actionLoading,
                child: Text(S.of(context).m36),
              ),
            ],
          ),
        ] else ...[
          OutlinedButton.icon(
            key: const ValueKey('users-import-xlsx'),
            onPressed: widget.controller.actionLoading ? null : _importUsers,
            icon: const Icon(Icons.file_upload_outlined),
            label: Text(S.of(context).m35),
          ),
          OutlinedButton.icon(
            key: const ValueKey('users-export-xlsx'),
            onPressed: widget.controller.actionLoading ? null : _exportUsers,
            icon: const Icon(Icons.file_download_outlined),
            label: Text(S.of(context).m36),
          ),
          FilledButton.icon(
            onPressed: () => showUserDialog(context, widget.controller),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text(S.of(context).m37),
          ),
        ],
      ],
      children: [
        Row(
          key: _top,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('admin-users-search'),
                controller: _search,
                onChanged: _setSearch,
                decoration: InputDecoration(
                  hintText: S.of(context).m38,
                  prefixIcon: Icon(Icons.search_rounded),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          key: const ValueKey('admin-users-search-clear'),
                          tooltip: S.of(context).adminClearSearch,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _search.clear();
                            _setSearch('');
                          },
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            FiltersButton(
              id: 'admin-users',
              activeCount:
                  (_roleFilter == null ? 0 : 1) + (_inactiveOnly ? 1 : 0),
              onPressed: _showFilters,
            ),
          ],
        ),
        // A thin bar while the server narrows the list; the rows shown so
        // far stay in place until its answer arrives.
        SizedBox(
          height: 18,
          child: controller.usersLoading && users.isNotEmpty
              ? const Center(
                  child: LinearProgressIndicator(
                    key: ValueKey('admin-users-loading'),
                    minHeight: 2,
                  ),
                )
              : null,
        ),
        if (users.isEmpty && controller.usersLoading)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (users.isEmpty && controller.usersError != null)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(20),
              leading: const Icon(Icons.cloud_off_outlined),
              title: Text(controller.usersError!),
              trailing: IconButton(
                key: const ValueKey('admin-users-retry'),
                tooltip: S.of(context).m606,
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ),
          )
        else if (users.isEmpty)
          const _EmptyUsers()
        else
          // The page being replaced is dimmed and cannot be acted on.
          IgnorePointer(
            ignoring: controller.usersLoading,
            child: AnimatedOpacity(
              opacity: controller.usersLoading ? .55 : 1,
              duration: const Duration(milliseconds: 150),
              child: mobile
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final user in users) ...[
                          _MobileUserCard(
                            user: user,
                            controller: widget.controller,
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) =>
                          constraints.maxWidth < 850
                          ? ResponsiveGrid(
                              minItemWidth: 850,
                              spacing: 12,
                              children: [
                                for (final user in users)
                                  _UserCard(
                                    user: user,
                                    controller: widget.controller,
                                  ),
                              ],
                            )
                          : _UsersTable(
                              users: users,
                              controller: widget.controller,
                            ),
                    ),
            ),
          ),
        if (users.isNotEmpty && controller.usersError != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    controller.usersError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('admin-users-retry'),
                  tooltip: S.of(context).m606,
                  onPressed: _reload,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
          ),
        if (controller.usersTotal > 0) ...[
          const SizedBox(height: 14),
          Pager(
            id: 'admin-users',
            page: controller.usersPage,
            pages: controller.usersPages,
            total: controller.usersTotal,
            loading: controller.usersLoading,
            onPage: _openPage,
          ),
        ],
      ],
    );
  }
}

/// Opens the account editor. A list row has neither contacts nor the
/// temporary password, so the complete profile is read first.
Future<void> showUserEditor(
  BuildContext context,
  AppController controller,
  AppUser row,
) async {
  final profile = await controller.loadUserProfile(row.id);
  if (!context.mounted) return;
  if (profile == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(controller.error ?? S.of(context).m626)),
    );
    return;
  }
  await showUserDialog(context, controller, user: profile);
}

class _EmptyUsers extends StatelessWidget {
  const _EmptyUsers();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(
            Icons.person_search_rounded,
            size: 42,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(S.of(context).m39),
        ],
      ),
    ),
  );
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user, required this.controller});

  final AppUser user;
  final AppController controller;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          CircleAvatar(child: Text(user.initials)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 3),
                Text(
                  '@${user.login}${user.email == null ? '' : ' · ${user.email}'}',
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final role in user.roles)
                      StatusPill(
                        label: _roleName(role),
                        color: _roleColor(accountKindFor([role])),
                      ),
                    if (user.workplaceName != null)
                      StatusPill(
                        label: user.workplaceName!,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    StatusPill(
                      label: user.kind == AccountKind.driver
                          ? user.fixedMonthlySalaryLabel
                          : user.hourlyRateLabel,
                      color: const Color(0xFF0F766E),
                      icon: Icons.payments_outlined,
                    ),
                    StatusPill(
                      label: user.isHome
                          ? S
                                .of(context)
                                .m41(formatKc(user.homeMonthlyFeeMinor))
                          : S.of(context).m42,
                      color: user.isHome
                          ? const Color(0xFF6D28D9)
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      icon: user.isHome
                          ? Icons.home_work_outlined
                          : Icons.home_outlined,
                    ),
                    if (user.employmentStartedOn != null)
                      StatusPill(
                        label: S.of(context).m43(user.employmentStartedOn!),
                        color: const Color(0xFF2563EB),
                        icon: Icons.event_available_outlined,
                      ),
                  ],
                ),
              ],
            ),
          ),
          _UserMenu(user: user, controller: controller),
        ],
      ),
    ),
  );
}

class _MobileUserCard extends StatelessWidget {
  const _MobileUserCard({required this.user, required this.controller});
  final AppUser user;
  final AppController controller;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = S.of(context);
    final work = user.workplaceName;
    return Card(
      child: InkWell(
        key: ValueKey('admin-user-card-${user.id}'),
        onTap:
            controller.actionLoading ||
                (user.isAdmin && controller.currentUser?.isSuperAdmin != true)
            ? null
            : () => showUserEditor(context, controller, user),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(radius: 19, child: Text(user.initials)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.displayName,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '@${user.login}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _UserMenu(user: user, controller: controller),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                key: ValueKey('admin-user-assignment-${user.id}'),
                children: [
                  Flexible(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final role in user.roles)
                          StatusPill(
                            label: _roleName(role),
                            color: theme.colorScheme.primary,
                          ),
                      ],
                    ),
                  ),
                  if (work != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MobileAccountFact(
                        icon: user.kind == AccountKind.driver
                            ? Icons.route_outlined
                            : Icons.business_outlined,
                        label: work,
                      ),
                    ),
                  ],
                ],
              ),
              if (!user.active)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: StatusPill(
                    label: s.m56,
                    color: theme.colorScheme.error,
                    icon: Icons.block_rounded,
                  ),
                ),
              const SizedBox(height: 8),
              Divider(
                height: 1,
                color: theme.colorScheme.outlineVariant.withValues(alpha: .45),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 14,
                runSpacing: 10,
                children: [
                  if (user.kind == AccountKind.worker ||
                      user.kind == AccountKind.driver)
                    _MobileAccountFact(
                      icon: Icons.payments_outlined,
                      label: user.kind == AccountKind.driver
                          ? user.fixedMonthlySalaryLabel
                          : user.hourlyRateLabel,
                    ),
                  if (user.isHome)
                    _MobileAccountFact(
                      icon: Icons.home_outlined,
                      label: s.m41(formatKc(user.homeMonthlyFeeMinor)),
                    ),
                  if (user.city?.isNotEmpty == true)
                    _MobileAccountFact(
                      icon: Icons.location_on_outlined,
                      label: user.city!,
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

class _MobileAccountFact extends StatelessWidget {
  const _MobileAccountFact({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        icon,
        size: 16,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(label, style: Theme.of(context).textTheme.bodySmall),
      ),
    ],
  );
}

class _UsersTable extends StatefulWidget {
  const _UsersTable({required this.users, required this.controller});

  final List<AppUser> users;
  final AppController controller;

  @override
  State<_UsersTable> createState() => _UsersTableState();
}

class _UsersTableState extends State<_UsersTable> {
  final _horizontal = ScrollController();
  List<AppUser> get users => widget.users;
  AppController get controller => widget.controller;
  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Scrollbar(
      key: const ValueKey('employees-horizontal-scrollbar'),
      controller: _horizontal,
      interactive: true,
      thumbVisibility: true,
      trackVisibility: true,
      scrollbarOrientation: ScrollbarOrientation.bottom,
      notificationPredicate: (notification) =>
          notification.metrics.axis == Axis.horizontal,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: SingleChildScrollView(
          key: const ValueKey('employees-horizontal-scroll'),
          controller: _horizontal,
          padding: const EdgeInsets.only(bottom: 16),
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: [
              DataColumn(label: SizedBox.shrink()),
              DataColumn(label: Text(S.of(context).m22)),
              DataColumn(label: Text(S.of(context).m44)),
              DataColumn(label: Text(S.of(context).m149)),
              DataColumn(label: Text(S.of(context).m46)),
              DataColumn(label: Text(S.of(context).m47)),
              DataColumn(label: Text(S.of(context).m48)),
              DataColumn(label: Text(S.of(context).m49)),
              DataColumn(label: Text(S.of(context).m50)),
              DataColumn(label: Text(S.of(context).m51)),
            ],
            rows: [
              for (final user in users)
                DataRow(
                  cells: [
                    DataCell(_UserMenu(user: user, controller: controller)),
                    DataCell(
                      Row(
                        children: [
                          CircleAvatar(radius: 18, child: Text(user.initials)),
                          const SizedBox(width: 12),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.displayName),
                              Text(
                                '@${user.login}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    DataCell(
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final role in user.roles)
                            StatusPill(
                              label: _roleName(role),
                              color: _roleColor(accountKindFor([role])),
                            ),
                        ],
                      ),
                    ),
                    DataCell(Text(user.workplaceName ?? '—')),
                    DataCell(Text(user.city ?? '—')),
                    DataCell(
                      Text(
                        user.kind == AccountKind.driver
                            ? S.of(context).m52(user.fixedMonthlySalaryLabel)
                            : user.hourlyRateLabel,
                      ),
                    ),
                    DataCell(
                      Text(
                        user.kind == AccountKind.driver
                            ? '—'
                            : user.agencyHourlyRateLabel ?? '—',
                      ),
                    ),
                    DataCell(
                      Text(
                        user.isHome
                            ? S
                                  .of(context)
                                  .m53(formatKc(user.homeMonthlyFeeMinor))
                            : S.of(context).m54,
                      ),
                    ),
                    DataCell(Text(user.employmentStartedOn ?? '—')),
                    DataCell(
                      StatusPill(
                        label: user.active
                            ? S.of(context).m55
                            : S.of(context).m56,
                        color: user.active
                            ? const Color(0xFF0F766E)
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                        icon: user.active
                            ? Icons.check_circle_outline_rounded
                            : Icons.block_rounded,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _UserMenu extends StatelessWidget {
  const _UserMenu({required this.user, required this.controller});

  final AppUser user;
  final AppController controller;

  @override
  Widget build(BuildContext context) =>
      user.isAdmin && controller.currentUser?.isSuperAdmin != true
      ? const SizedBox.shrink()
      : PopupMenuButton<String>(
          key: ValueKey('user-menu-${user.id}'),
          tooltip: S.of(context).m57,
          onSelected: (value) async {
            if (value == 'edit') {
              await showUserEditor(context, controller, user);
            } else if (value == 'details') {
              await showUserDetailsDialog(
                context,
                controller,
                user,
                roleLabel: user.roles.map(_roleName).join(', '),
              );
            } else if (value == 'boarding-stop') {
              await showAdminBoardingStopDialog(
                context,
                controller,
                userId: user.id,
                userName: user.displayName,
              );
            } else if (value == 'delete') {
              await _confirmDelete(context, controller, user);
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'edit',
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.edit_outlined),
                title: Text(S.of(context).m58),
              ),
            ),
            // Administrators have neither a salary by hours nor shifts.
            if (!user.isAdmin)
              PopupMenuItem(
                key: ValueKey('user-details-${user.id}'),
                value: 'details',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.info_outline_rounded),
                  title: Text(S.of(context).userDetails),
                ),
              ),
            // Users popup menu item stops not needed now, maybe later. already implemented in modal window "edit workers".
            // if (user.active && user.roles.contains('worker'))
            //   PopupMenuItem(
            //     value: 'boarding-stop',
            //     child: ListTile(
            //       contentPadding: EdgeInsets.zero,
            //       leading: const Icon(Icons.pin_drop_outlined),
            //       title: Text(S.of(context).boardingStopTitle),
            //     ),
            //   ),
            if (user.id != controller.currentUser?.id)
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    S.of(context).m59,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
          ],
        );
}

/// Asks before something is deleted for good, deletes it and says how that
/// went; [failed] is said when the server gave no reason of its own.
Future<void> _confirmAndDelete(
  BuildContext context,
  AppController controller, {
  required String title,
  required String text,
  required Future<bool> Function() delete,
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
          child: Text(S.of(dialogContext).m62),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(dialogContext).colorScheme.error,
          ),
          child: Text(S.of(dialogContext).m59),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final deleted = await delete();
  if (!context.mounted) return;
  showMessage(context, deleted ? done : controller.error ?? failed);
}

Future<void> _confirmDelete(
  BuildContext context,
  AppController controller,
  AppUser user,
) => _confirmAndDelete(
  context,
  controller,
  title: S.of(context).m60,
  text: S.of(context).m61(user.displayName),
  delete: () => controller.deleteUser(user),
  done: S.of(context).m63,
  failed: S.of(context).m64,
);

class AdminDirectoriesPage extends StatefulWidget {
  const AdminDirectoriesPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<AdminDirectoriesPage> createState() => _AdminDirectoriesPageState();
}

class _AdminDirectoriesPageState extends State<AdminDirectoriesPage> {
  String _query = '';
  int _section = 0;
  AppController get controller => widget.controller;

  @override
  Widget build(BuildContext context) => PageLayout(
    title: S.of(context).m65,
    subtitle: S.of(context).m66,
    children: [
      TextField(
        key: const ValueKey('admin-directory-search'),
        onChanged: (value) =>
            setState(() => _query = value.trim().toLowerCase()),
        decoration: InputDecoration(
          hintText: S.of(context).adminDirectorySearch,
          prefixIcon: const Icon(Icons.search_rounded),
        ),
      ),
      const SizedBox(height: 16),
      if (AdminMobileScope.maybeOf(context) != null) ...[
        AdminUnderlineTabs(
          keyPrefix: 'admin-directory-section',
          labels: [S.of(context).m67, S.of(context).m71],
          selected: _section,
          onSelected: (value) => setState(() => _section = value),
        ),
        const SizedBox(height: 10),
      ],
      LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 850;
          final phone = MediaQuery.sizeOf(context).width < 720;
          final cards = [
            Expanded(
              child: _DirectoryCard(
                title: S.of(context).m67,
                icon: Icons.admin_panel_settings_outlined,
                children: [
                  for (final role in controller.roles)
                    if ('${role.name} ${role.slug} ${_roleName(role.slug)}'
                        .toLowerCase()
                        .contains(_query))
                      AdminRecordTile(
                        leading: CircleAvatar(
                          child: Icon(
                            accountKindFor([role.slug]) == AccountKind.driver
                                ? Icons.directions_bus_outlined
                                : accountKindFor([role.slug]) ==
                                      AccountKind.admin
                                ? Icons.shield_outlined
                                : Icons.badge_outlined,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          isAdministratorRole(role.slug)
                              ? _roleName(role.slug)
                              : role.name,
                        ),
                        subtitle: Text(role.slug),
                        trailing: role.isSystem
                            ? Tooltip(
                                message: S.of(context).m69,
                                child: Icon(Icons.lock_outline_rounded),
                              )
                            : IconButton(
                                key: ValueKey('delete-role-${role.id}'),
                                tooltip: S.of(context).m70,
                                onPressed: controller.actionLoading
                                    ? null
                                    : () => _deleteRole(
                                        context,
                                        controller,
                                        role,
                                      ),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                      ),
                ],
              ),
            ),
            Expanded(
              child: _DirectoryCard(
                title: S.of(context).m71,
                icon: Icons.factory_outlined,
                addLabel: S.of(context).m72,
                onAdd: () => _showWorkplaceDialog(context, controller),
                children: [
                  for (final workplace in controller.workplaces)
                    if ('${workplace.name} ${workplace.city} ${workplace.address}'
                        .toLowerCase()
                        .contains(_query))
                      AdminRecordTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.business_outlined, size: 20),
                        ),
                        title: Text(workplace.name),
                        // On a phone the city and the address stand one
                        // under the other, and the actions beside the name.
                        stackTrailingOnCompact: false,
                        trailingOnTop: phone,
                        subtitle: Text(
                          [
                            workplace.city,
                            workplace.address,
                          ].whereType<String>().join(phone ? '\n' : ' · '),
                        ),
                        onTap: controller.actionLoading
                            ? null
                            : () => _showWorkplaceDialog(
                                context,
                                controller,
                                workplace: workplace,
                              ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              key: ValueKey('edit-workplace-${workplace.id}'),
                              tooltip: S.of(context).workplaceEdit,
                              onPressed: controller.actionLoading
                                  ? null
                                  : () => _showWorkplaceDialog(
                                      context,
                                      controller,
                                      workplace: workplace,
                                    ),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              key: ValueKey('delete-workplace-${workplace.id}'),
                              tooltip: S.of(context).m73,
                              onPressed: controller.actionLoading
                                  ? null
                                  : () => _deleteWorkplace(
                                      context,
                                      controller,
                                      workplace,
                                    ),
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ];
          if (AdminMobileScope.maybeOf(context) != null) {
            return SizedBox(
              width: double.infinity,
              child: cards[_section].child,
            );
          }
          if (stacked) {
            return Column(
              children: [
                SizedBox(width: double.infinity, child: cards[0].child),
                const SizedBox(height: 16),
                SizedBox(width: double.infinity, child: cards[1].child),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [cards[0], const SizedBox(width: 16), cards[1]],
          );
        },
      ),
    ],
  );
}

class _DirectoryCard extends StatelessWidget {
  const _DirectoryCard({
    required this.title,
    required this.icon,
    required this.children,
    this.addLabel,
    this.onAdd,
  });

  final String title;
  final IconData icon;

  /// What the button that adds an entry says and does; a directory nothing
  /// is added to from here has neither.
  final String? addLabel;
  final VoidCallback? onAdd;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
            child: SectionHeader(
              title: title,
              allowStacking: false,
              crossAxisAlignment: CrossAxisAlignment.center,
              trailing: addLabel == null
                  ? null
                  : TextButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(addLabel!),
                    ),
            ),
          ),
          const Divider(),
          if (children.isEmpty)
            AdminEmptyState(icon: icon, title: S.of(context).m74)
          else
            ...children,
        ],
      ),
    ),
  );
}

Future<void> showUserDialog(
  BuildContext context,
  AppController controller, {
  AppUser? user,
}) async {
  if (user?.isAdmin == true && controller.currentUser?.isSuperAdmin != true) {
    return;
  }
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _UserDialog(controller: controller, user: user),
  );
}

class _UserDialog extends StatefulWidget {
  const _UserDialog({required this.controller, this.user});

  final AppController controller;
  final AppUser? user;

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<_UserDialog> {
  final formKey = GlobalKey<FormState>();
  final scrollController = ScrollController();
  late final firstName = TextEditingController(text: widget.user?.firstName);
  late final lastName = TextEditingController(text: widget.user?.lastName);
  late final login = TextEditingController(text: widget.user?.login);
  late final email = TextEditingController(text: widget.user?.email);
  late final password = TextEditingController(
    text: widget.user?.temporaryPassword,
  );
  late final hourlyRate = TextEditingController(
    text: formatKcInput(widget.user?.hourlyRateMinor ?? 17000),
  );
  late final agencyHourlyRate = TextEditingController(
    text: formatKcInput(widget.user?.agencyHourlyRateMinor ?? 0),
  );
  late final fixedMonthlySalary = TextEditingController(
    text: formatKcInput(widget.user?.fixedMonthlySalaryMinor ?? 0),
  );
  late final homeMonthlyFee = TextEditingController(
    text: formatKcInput(widget.user?.homeMonthlyFeeMinor ?? 0),
  );
  late final phone = TextEditingController(text: widget.user?.phone);
  late final city = TextEditingController(text: widget.user?.city);
  late final address = TextEditingController(text: widget.user?.address);
  late String? role = _initialPrimaryRole();
  late String? workplaceId = widget.user?.workplaceId;
  // The stop the worker has now, the one chosen here instead, and whether
  // the stop was taken away.
  UserStopAssignment? stopAssignment;
  TransportStop? workerStop;
  bool workerStopCleared = false;
  bool routeStopLoading = false;
  String? routeStopError;
  late DateTime? employmentStartedOn = _parseIsoDate(
    widget.user?.employmentStartedOn,
  );
  late bool active = widget.user?.active ?? true;
  late bool isHome = widget.user?.isHome ?? false;

  /// A worker paid a fixed amount a month instead of by the hour.
  late bool fixedPay = (widget.user?.fixedMonthlySalaryMinor ?? 0) > 0;
  bool obscure = true;
  bool saving = false;

  bool get editing => widget.user != null;

  String? _initialPrimaryRole() {
    final assigned = widget.user?.roles ?? const <String>[];
    for (final preferred in const [
      'super_admin',
      'admin',
      'driver',
      'worker',
    ]) {
      if (assigned.contains(preferred) &&
          widget.controller.roles.any((item) => item.slug == preferred)) {
        return preferred;
      }
    }
    for (final slug in assigned) {
      if (widget.controller.roles.any((item) => item.slug == slug)) return slug;
    }
    return widget.controller.roles
            .where((item) => item.slug == 'worker')
            .firstOrNull
            ?.slug ??
        widget.controller.roles.firstOrNull?.slug;
  }

  List<String> get selectedRoleSlugs => [?role];

  bool get hasDriverRole => selectedRoleSlugs.contains('driver');

  bool get hasWorkerRole => selectedRoleSlugs.contains('worker');

  bool get canAssignWorkerStop => hasWorkerRole && !hasDriverRole;

  @override
  void initState() {
    super.initState();
    if (editing && canAssignWorkerStop) {
      _loadRouteStopAssignment();
    }
  }

  Future<void> _loadRouteStopAssignment() async {
    final user = widget.user;
    if (user == null) return;
    setState(() {
      routeStopLoading = true;
      routeStopError = null;
    });
    try {
      final assignments = await widget.controller.getUserStops(user.id);
      if (!mounted) return;
      setState(() {
        stopAssignment = assignments
            .where((assignment) => assignment.isCurrent)
            .firstOrNull;
      });
    } on RepositoryException catch (exception) {
      if (!mounted) return;
      setState(() => routeStopError = exception.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => routeStopError = S.of(context).m113);
    } finally {
      if (mounted) setState(() => routeStopLoading = false);
    }
  }

  void normalizeAssignmentsForRoles() {
    if (hasDriverRole) workplaceId = null;
    if (!canAssignWorkerStop) workerStop = null;
  }

  @override
  void dispose() {
    scrollController.dispose();
    firstName.dispose();
    lastName.dispose();
    login.dispose();
    email.dispose();
    password.dispose();
    hourlyRate.dispose();
    agencyHourlyRate.dispose();
    fixedMonthlySalary.dispose();
    homeMonthlyFee.dispose();
    phone.dispose();
    city.dispose();
    address.dispose();
    super.dispose();
  }

  void closeDialog() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.pop(context);
  }

  Future<void> save() async {
    if (routeStopLoading || !formKey.currentState!.validate() || role == null) {
      return;
    }
    // A worker paid by the month has no hourly rate; the agency still bills
    // by the hour.
    final workerFixed = !hasDriverRole && canAssignWorkerStop && fixedPay;
    final int? hourlyRateMinor = hasDriverRole || workerFixed
        ? 0
        : parseKcMinor(hourlyRate.text);
    final int? agencyHourlyRateMinor = hasDriverRole
        ? 0
        : parseKcMinor(agencyHourlyRate.text);
    final int? fixedMonthlySalaryMinor = hasDriverRole || workerFixed
        ? parseKcMinor(fixedMonthlySalary.text)
        : 0;
    if (workerFixed && (fixedMonthlySalaryMinor ?? 0) <= 0) return;
    final homeMonthlyFeeMinor = isHome ? parseKcMinor(homeMonthlyFee.text) : 0;
    if (hourlyRateMinor == null ||
        agencyHourlyRateMinor == null ||
        fixedMonthlySalaryMinor == null ||
        homeMonthlyFeeMinor == null) {
      return;
    }
    final primaryRole = widget.controller.roles
        .where((item) => item.slug == role)
        .firstOrNull;
    if (primaryRole == null) return;
    final roleSlugs = <String>[role!];
    final roleIds = <String>[primaryRole.id];
    setState(() => saving = true);
    final userSaved = editing
        ? await widget.controller.updateUser(
            widget.user!,
            UpdateUserInput(
              login: login.text,
              email: email.text,
              firstName: firstName.text,
              lastName: lastName.text,
              roleSlug: role!,
              roleId: primaryRole.id,
              roleSlugs: roleSlugs,
              roleIds: roleIds,
              active: active,
              hourlyRateMinor: hourlyRateMinor,
              agencyHourlyRateMinor: agencyHourlyRateMinor,
              fixedMonthlySalaryMinor: fixedMonthlySalaryMinor,
              isHome: isHome,
              homeMonthlyFeeMinor: homeMonthlyFeeMinor,
              phone: phone.text,
              city: city.text,
              address: address.text,
              workplaceId: workplaceId,
              employmentStartedOn: _isoDate(employmentStartedOn),
              password: password.text == (widget.user?.temporaryPassword ?? '')
                  ? null
                  : password.text,
            ),
          )
        : await widget.controller.createUser(
            CreateUserInput(
              login: login.text,
              email: email.text,
              password: password.text,
              firstName: firstName.text,
              lastName: lastName.text,
              roleSlug: role!,
              roleId: primaryRole.id,
              roleSlugs: roleSlugs,
              roleIds: roleIds,
              hourlyRateMinor: hourlyRateMinor,
              agencyHourlyRateMinor: agencyHourlyRateMinor,
              fixedMonthlySalaryMinor: fixedMonthlySalaryMinor,
              isHome: isHome,
              homeMonthlyFeeMinor: homeMonthlyFeeMinor,
              phone: phone.text,
              city: city.text,
              address: address.text,
              workplaceId: workplaceId,
              employmentStartedOn: _isoDate(employmentStartedOn),
            ),
          );
    final savedUser = editing
        ? widget.user
        : widget.controller.knownUserByLogin(login.text.trim().toLowerCase());
    var routeStopSaved = true;
    if (userSaved && savedUser != null) {
      final chosen = workerStop;
      final current = stopAssignment;
      if (canAssignWorkerStop &&
          chosen != null &&
          chosen.id != current?.stopId) {
        // From today on; the days before keep the stop they had.
        routeStopSaved = await widget.controller.setUserStop(
          savedUser.id,
          stopId: chosen.id,
        );
      } else if (current != null &&
          (workerStopCleared || !canAssignWorkerStop)) {
        routeStopSaved = await widget.controller.endUserStop(
          savedUser.id,
          current.id,
        );
      }
    }
    if (!mounted) return;
    setState(() => saving = false);
    if (userSaved && routeStopSaved) {
      closeDialog();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(editing ? S.of(context).m114 : S.of(context).m115),
        ),
      );
    } else if (userSaved && !editing) {
      closeDialog();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(S.of(context).m116)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final base = Theme.of(context);
    final colors = base.colorScheme;
    final dark = base.brightness == Brightness.dark;
    final mobile = MediaQuery.sizeOf(context).width < 720;
    final isDriver = hasDriverRole;
    final isWorker = canAssignWorkerStop;
    // A driver and an administrator have no workplace, no stop and no first
    // working day to set: the form has no «Работа» for them.
    final hasWork = !isDriver && !isAdministratorRole(role ?? '');
    final shownStopName = workerStopCleared
        ? null
        : workerStop?.name ?? stopAssignment?.stopName;
    final shownStopAddress = workerStopCleared
        ? null
        : workerStop?.addressLabel ?? stopAssignment?.addressLabel;
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );
    // Every field of the form: 48 high, its label above it.
    final theme = base.copyWith(
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: colors.surface,
        isDense: true,
        constraints: const BoxConstraints(minHeight: 48),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: outline(colors.outlineVariant),
        enabledBorder: outline(colors.outlineVariant),
        disabledBorder: outline(colors.outlineVariant.withValues(alpha: .6)),
        focusedBorder: outline(colors.primary, 2),
        errorBorder: outline(colors.error),
        focusedErrorBorder: outline(colors.error, 2),
        helperMaxLines: 3,
        errorMaxLines: 3,
      ),
    );
    // One line box for every field, so that rows of plain and of bold text
    // are the same height.
    const fieldText = TextStyle(fontSize: 15, height: 20 / 15);
    const amountText = TextStyle(
      fontSize: 15,
      height: 20 / 15,
      fontWeight: FontWeight.w600,
    );

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w600,
          letterSpacing: .5,
          color: colors.onSurfaceVariant,
        ),
      ),
    );
    Widget labeled(String label, Widget field, {bool enabled = true}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            height: 16 / 13,
            fontWeight: FontWeight.w500,
            color: colors.onSurfaceVariant.withValues(alpha: enabled ? 1 : .7),
          ),
        ),
        const SizedBox(height: 6),
        field,
      ],
    );
    Widget pair(Widget left, [Widget? right]) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 12),
        Expanded(child: right ?? const SizedBox.shrink()),
      ],
    );
    const rowGap = SizedBox(height: 12);
    const sectionGap = SizedBox(height: 22);
    Widget icon(IconData data, {Color? color}) =>
        Icon(data, size: 18, color: color ?? colors.onSurfaceVariant);
    Widget amount(
      TextEditingController controller, {
      Key? key,
      required String hint,
      required String unit,
      bool enabled = true,
    }) => TextFormField(
      key: key,
      controller: controller,
      enabled: enabled,
      style: amountText,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        hintText: enabled ? hint : null,
        fillColor: enabled ? null : colors.surfaceContainerLow,
        suffixText: unit,
        suffixStyle: TextStyle(fontSize: 14, color: colors.onSurfaceVariant),
      ),
      validator: (value) =>
          enabled && parseKcMinor(value ?? '') == null ? s.m136 : null,
    );
    // A field-high row that is switched on or off.
    Widget toggle({
      required IconData symbol,
      required String text,
      required bool value,
      required ValueChanged<bool>? onChanged,
      required Key switchKey,
      Color? tone,
    }) => Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.only(left: 14, right: 2),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          icon(symbol, color: tone),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: fieldText)),
          // The row is the size to touch: the switch is drawn at its own
          // size and adds nothing to the height of the row.
          SizedBox(
            height: 32,
            child: FittedBox(
              child: Switch(key: switchKey, value: value, onChanged: onChanged),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
    // A field that opens something: a calendar, a list of stops.
    Widget opener({
      required Key key,
      required IconData symbol,
      required Widget child,
      required VoidCallback? onTap,
      Widget? trailing,
      Color? tone,
    }) => Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: key,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: EdgeInsets.only(
              left: 14,
              right: trailing == null ? 14 : 2,
            ),
            child: Row(
              children: [
                icon(symbol, color: tone),
                const SizedBox(width: 10),
                Expanded(child: child),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
    Widget clear(String tooltip, VoidCallback? onPressed, {Key? key}) =>
        IconButton(
          key: key,
          tooltip: tooltip,
          onPressed: onPressed,
          iconSize: 18,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          color: colors.onSurfaceVariant,
          icon: const Icon(Icons.close_rounded),
        );

    final firstNameField = labeled(
      s.m118,
      TextFormField(
        key: const ValueKey('user-first-name'),
        controller: firstName,
        style: fieldText,
        validator: _required,
      ),
    );
    final lastNameField = labeled(
      s.m119,
      TextFormField(
        key: const ValueKey('user-last-name'),
        controller: lastName,
        style: fieldText,
        validator: _required,
      ),
    );
    final phoneField = labeled(
      s.m158,
      TextFormField(
        key: const ValueKey('user-phone'),
        controller: phone,
        style: fieldText,
        keyboardType: TextInputType.phone,
        decoration: const InputDecoration(hintText: '+420 000 000 000'),
      ),
    );
    final cityField = labeled(
      s.m46,
      TextFormField(
        key: const ValueKey('user-city'),
        controller: city,
        style: fieldText,
      ),
    );
    final addressField = labeled(
      s.m159,
      TextFormField(
        key: const ValueKey('user-address'),
        controller: address,
        style: fieldText,
      ),
    );
    final loginField = labeled(
      s.m120,
      TextFormField(
        key: const ValueKey('user-login'),
        controller: login,
        style: fieldText,
        autocorrect: false,
        decoration: InputDecoration(
          hintText: 'ivan.novak',
          prefixIcon: icon(Icons.person_outline_rounded),
        ),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (!RegExp(
            r'^[a-zA-Z0-9][a-zA-Z0-9._-]{1,62}[a-zA-Z0-9]$',
          ).hasMatch(text)) {
            return s.m121;
          }
          return null;
        },
      ),
    );
    final passwordField = labeled(
      editing ? s.m124 : s.m125,
      TextFormField(
        key: const ValueKey('user-temporary-password'),
        controller: password,
        style: fieldText,
        obscureText: obscure,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          prefixIcon: icon(Icons.lock_outline_rounded),
          suffixIcon: IconButton(
            tooltip: obscure ? s.m128 : s.m129,
            onPressed: () => setState(() => obscure = !obscure),
            iconSize: 20,
            icon: Icon(
              obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ),
        validator: (value) {
          final text = value ?? '';
          if (editing &&
              widget.user?.temporaryPassword == null &&
              text.isEmpty) {
            return null;
          }
          return text.runes.length < 6 ? s.m130 : null;
        },
      ),
    );
    final emailField = labeled(
      s.m122,
      TextFormField(
        key: const ValueKey('user-email'),
        controller: email,
        style: fieldText,
        keyboardType: TextInputType.emailAddress,
        decoration: InputDecoration(
          prefixIcon: icon(Icons.alternate_email_rounded),
        ),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (text.isNotEmpty && !text.contains('@')) return s.m123;
          return null;
        },
      ),
    );
    final accessToggle = toggle(
      symbol: Icons.check_circle_outline_rounded,
      tone: colors.tertiary,
      text: s.m160,
      value: active,
      onChanged: saving ? null : (value) => setState(() => active = value),
      switchKey: const ValueKey('user-active'),
    );
    // Beside the fields of a wide window it is labelled like them; on a phone
    // it stands under the heading «Доступ» of its own, without a label
    // repeating it.
    final accessField = labeled(s.userAccess, accessToggle);
    // Chosen from the list of roles, as it has always been.
    Widget rolePicker({required bool withLabel}) {
      final picker = FormField<String>(
        initialValue: role,
        validator: (value) => value == null ? s.m132 : null,
        builder: (field) => OptionPicker(
          key: const ValueKey('user-primary-role'),
          keyPrefix: 'user-role',
          label: s.m44,
          showLabel: false,
          errorText: field.errorText,
          icon: Icons.badge_outlined,
          value: role,
          enabled: !saving,
          options: [
            for (final item in widget.controller.roles.where(
              (item) =>
                  widget.controller.currentUser?.isSuperAdmin == true ||
                  !isAdministratorRole(item.slug),
            ))
              PickerOption(
                id: item.slug,
                title: isAdministratorRole(item.slug)
                    ? _roleName(item.slug)
                    : item.name,
                icon: isAdministratorRole(item.slug)
                    ? Icons.admin_panel_settings_outlined
                    : item.slug == 'driver'
                    ? Icons.directions_bus_outlined
                    : Icons.badge_outlined,
              ),
          ],
          onChanged: (value) {
            field.didChange(value);
            setState(() {
              role = value;
              normalizeAssignmentsForRoles();
            });
          },
        ),
      );
      return withLabel ? labeled(s.m44, picker) : picker;
    }

    final salaryField = labeled(
      s.m133,
      amount(
        fixedMonthlySalary,
        key: const ValueKey('user-fixed-monthly-salary'),
        hint: '35000',
        unit: s.m135,
      ),
    );
    final rateField = labeled(
      s.m137,
      amount(
        hourlyRate,
        key: const ValueKey('user-hourly-rate'),
        hint: '170',
        unit: s.m139,
      ),
    );
    final agencyField = labeled(
      s.m140,
      amount(
        agencyHourlyRate,
        key: const ValueKey('user-agency-hourly-rate'),
        hint: '220',
        unit: s.m139,
      ),
    );
    // A worker is paid by the hour or by the month; a driver always by the
    // month.
    final payModeField = labeled(
      s.userPayMode,
      SegmentedButton<bool>(
        key: const ValueKey('user-pay-mode'),
        style: SegmentedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        segments: [
          ButtonSegment(value: false, label: Text(s.userPayHourly)),
          ButtonSegment(value: true, label: Text(s.userPayFixed)),
        ],
        selected: {fixedPay},
        onSelectionChanged: saving
            ? null
            : (value) => setState(() => fixedPay = value.single),
      ),
    );
    final fixedPayHint = Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        s.userFixedPayHint,
        style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
      ),
    );
    final workerFixed = isWorker && fixedPay;
    final housingField = labeled(
      s.userHousing,
      toggle(
        symbol: Icons.home_work_outlined,
        tone: isHome ? colors.primary : null,
        text: s.userHousingProvided,
        value: isHome,
        onChanged: saving ? null : (value) => setState(() => isHome = value),
        switchKey: const ValueKey('user-is-home'),
      ),
    );
    final housingFeeField = labeled(
      s.m144,
      enabled: isHome,
      amount(
        homeMonthlyFee,
        key: const ValueKey('user-home-monthly-fee'),
        hint: '5000',
        unit: s.m135,
        enabled: isHome,
      ),
    );
    final workplaceField = labeled(
      s.m149,
      WorkplacePicker(
        key: const ValueKey('user-workplace'),
        workplaces: widget.controller.workplaces,
        value: workplaceId ?? '',
        label: s.m149,
        showLabel: false,
        allTitle: s.m150,
        allSubtitle: '',
        allIcon: Icons.remove_circle_outline_rounded,
        enabled: !saving,
        onChanged: (value) => setState(() {
          // The stop stays: it does not depend on the workplace.
          workplaceId = value.isEmpty ? null : value;
        }),
      ),
    );
    final firstDay = employmentStartedOn;
    final firstDayField = labeled(
      s.userFirstDay,
      opener(
        key: const ValueKey('user-first-day'),
        symbol: Icons.calendar_month_outlined,
        onTap: saving
            ? null
            : () async {
                final selected = await showAppDatePicker(
                  context: context,
                  initialDate: employmentStartedOn ?? DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(DateTime.now().year + 10, 12, 31),
                );
                if (selected != null) {
                  setState(() => employmentStartedOn = selected);
                }
              },
        trailing: firstDay == null
            ? null
            : clear(
                s.m157,
                saving
                    ? null
                    : () => setState(() => employmentStartedOn = null),
                key: const ValueKey('user-first-day-clear'),
              ),
        child: Text(
          firstDay == null
              ? s.userFirstDayNone
              : MaterialLocalizations.of(context).formatMediumDate(firstDay),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: fieldText.copyWith(
            color: firstDay == null ? colors.onSurfaceVariant : null,
          ),
        ),
      ),
    );
    final stopField = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        labeled(
          s.m153,
          opener(
            key: const ValueKey('user-worker-stop'),
            symbol: Icons.place_outlined,
            tone: shownStopName == null ? null : colors.primary,
            onTap: saving || routeStopLoading
                ? null
                : () async {
                    final stop = await showStopPicker(
                      context,
                      widget.controller,
                      selectedId: workerStop?.id ?? stopAssignment?.stopId,
                    );
                    if (stop == null || !mounted) return;
                    setState(() {
                      workerStop = stop;
                      workerStopCleared = false;
                    });
                  },
            trailing: shownStopName == null
                ? Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: icon(Icons.search_rounded),
                  )
                : clear(
                    s.boardingStopRemove,
                    saving
                        ? null
                        : () => setState(() {
                            workerStop = null;
                            workerStopCleared = true;
                          }),
                    key: const ValueKey('user-worker-stop-clear'),
                  ),
            // The name, and its address after it on the same line.
            child: Text.rich(
              TextSpan(
                text: shownStopName ?? s.boardingStopNone,
                style: fieldText.copyWith(
                  color: shownStopName == null ? colors.onSurfaceVariant : null,
                ),
                children: [
                  if (shownStopAddress?.isNotEmpty ?? false)
                    TextSpan(
                      text: '  $shownStopAddress',
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        if (routeStopLoading) ...[
          const SizedBox(height: 10),
          const LinearProgressIndicator(),
        ],
        if (routeStopError != null) ...[
          const SizedBox(height: 8),
          Text(routeStopError!, style: TextStyle(color: colors.error)),
        ],
      ],
    );
    final errorText = widget.controller.error != null && !saving
        ? Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              widget.controller.error!,
              style: TextStyle(color: colors.error),
            ),
          )
        : null;

    final List<Widget> form;
    if (mobile) {
      // One column, as on the phone artboard.
      form = [
        heading(s.userSectionPersonal),
        pair(firstNameField, lastNameField),
        rowGap,
        pair(phoneField, cityField),
        rowGap,
        addressField,
        sectionGap,
        heading(s.userSectionLogin),
        loginField,
        rowGap,
        passwordField,
        rowGap,
        emailField,
        sectionGap,
        heading(s.m44),
        rolePicker(withLabel: false),
        sectionGap,
        heading(s.userSectionPay),
        if (isDriver)
          salaryField
        else ...[
          if (isWorker) ...[payModeField, rowGap],
          workerFixed ? salaryField : rateField,
          rowGap,
          agencyField,
          if (workerFixed) fixedPayHint,
        ],
        rowGap,
        // The card of the phone: the title, what it means, the switch.
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          decoration: BoxDecoration(
            border: Border.all(color: colors.outlineVariant),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: icon(Icons.home_work_outlined),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.m142,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.m143,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: const ValueKey('user-is-home'),
                value: isHome,
                onChanged: saving
                    ? null
                    : (value) => setState(() => isHome = value),
              ),
            ],
          ),
        ),
        if (isHome) ...[rowGap, housingFeeField],
        if (hasWork) ...[
          sectionGap,
          heading(s.userSectionWork),
          workplaceField,
          rowGap,
          firstDayField,
          if (isWorker) ...[rowGap, stopField],
        ],
        if (editing) ...[sectionGap, heading(s.userAccess), accessToggle],
        ?errorText,
      ];
    } else {
      // Two columns on one grid: the rows of one stand beside the rows of
      // the other. An edited account has no heading over its first rows.
      final left = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!editing) heading(s.userSectionPersonal),
          pair(firstNameField, lastNameField),
          rowGap,
          pair(phoneField, cityField),
          rowGap,
          addressField,
          if (hasWork) ...[
            sectionGap,
            heading(s.userSectionLogin),
            pair(loginField, passwordField),
            rowGap,
            if (editing) pair(emailField, accessField) else emailField,
          ],
        ],
      );
      final right = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!editing) heading(s.userSectionRolePay),
          rolePicker(withLabel: true),
          rowGap,
          if (isDriver)
            salaryField
          else ...[
            if (isWorker) ...[payModeField, rowGap],
            pair(workerFixed ? salaryField : rateField, agencyField),
            if (workerFixed) fixedPayHint,
          ],
          rowGap,
          pair(housingField, housingFeeField),
          if (hasWork) ...[
            sectionGap,
            heading(s.userSectionWork),
            pair(workplaceField, firstDayField),
            if (isWorker) ...[rowGap, stopField],
          ],
        ],
      );
      form = [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: 32),
            Expanded(child: right),
          ],
        ),
        // Without «Работа» the sign-in takes its place, across the window.
        if (!hasWork) ...[
          sectionGap,
          heading(s.userSectionLogin),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: loginField),
              const SizedBox(width: 12),
              Expanded(child: passwordField),
              const SizedBox(width: 12),
              Expanded(child: emailField),
              if (editing) ...[
                const SizedBox(width: 12),
                Expanded(child: accessField),
              ],
            ],
          ),
        ],
        ?errorText,
      ];
    }

    final user = widget.user;
    final header = Row(
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: editing
                ? colors.primaryContainer
                : dark
                ? colors.primaryContainer
                : const Color(0xFFEDE9FE),
            borderRadius: BorderRadius.circular(editing ? 22 : 14),
          ),
          child: user != null
              ? Text(
                  user.initials,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colors.onPrimaryContainer,
                  ),
                )
              : Icon(
                  Icons.person_add_alt_1_outlined,
                  size: 22,
                  color: dark
                      ? colors.onPrimaryContainer
                      : const Color(0xFF4C1D95),
                ),
        ),
        SizedBox(width: mobile ? 12 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                editing ? s.m117 : s.m3,
                style: TextStyle(
                  fontSize: mobile ? 19 : 20,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: colors.onSurface,
                ),
              ),
              if (user != null) ...[
                const SizedBox(height: 2),
                Text(
                  '${user.displayName} · @${user.login}',
                  key: const ValueKey('user-dialog-subtitle'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        IconButton(
          tooltip: s.m90,
          onPressed: saving ? null : closeDialog,
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          iconSize: 20,
          color: colors.onSurfaceVariant,
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    );
    final cancel = TextButton(
      key: const ValueKey('user-dialog-cancel'),
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      onPressed: saving ? null : closeDialog,
      child: Text(s.m62),
    );
    final submit = FilledButton(
      key: const ValueKey('user-dialog-save'),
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
      onPressed: saving || routeStopLoading ? null : save,
      child: saving
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(editing ? s.m105 : s.m3),
    );
    return Theme(
      data: theme,
      child: Dialog(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: dark
              ? BorderSide(color: colors.outlineVariant)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: ConstrainedBox(
          key: const ValueKey('user-dialog'),
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: mobile
                    ? const EdgeInsets.fromLTRB(20, 16, 10, 12)
                    : const EdgeInsets.fromLTRB(24, 20, 16, 16),
                child: header,
              ),
              Flexible(
                child: Scrollbar(
                  controller: scrollController,
                  child: SingleChildScrollView(
                    key: const ValueKey('user-dialog-scroll'),
                    controller: scrollController,
                    primary: false,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: mobile
                        ? const EdgeInsets.fromLTRB(20, 4, 20, 20)
                        : const EdgeInsets.fromLTRB(24, 4, 24, 24),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: form,
                      ),
                    ),
                  ),
                ),
              ),
              Divider(height: 1, color: colors.outlineVariant),
              Padding(
                padding: mobile
                    ? const EdgeInsets.fromLTRB(20, 14, 20, 16)
                    : const EdgeInsets.fromLTRB(24, 14, 24, 18),
                // On a phone the buttons are as wide as the window, one
                // under the other; in a browser they end at the right edge.
                child: mobile
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [submit, const SizedBox(height: 4), cancel],
                      )
                    : OverflowBar(
                        alignment: MainAxisAlignment.end,
                        spacing: 8,
                        overflowSpacing: 4,
                        overflowAlignment: OverflowBarAlignment.end,
                        children: [cancel, submit],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _deleteRole(
  BuildContext pageContext,
  AppController controller,
  RoleDefinition role,
) => _confirmAndDelete(
  pageContext,
  controller,
  title: S.current.m161,
  text: S.current.m162(role.name),
  delete: () => controller.deleteRole(role),
  done: S.current.m163,
  failed: S.current.m164,
);

Future<void> _deleteWorkplace(
  BuildContext pageContext,
  AppController controller,
  Workplace workplace,
) => _confirmAndDelete(
  pageContext,
  controller,
  title: S.current.m165,
  text: S.current.m166(workplace.name),
  delete: () => controller.deleteWorkplace(workplace),
  done: S.current.m167,
  failed: S.current.m168,
);

Future<void> _showWorkplaceDialog(
  BuildContext context,
  AppController controller, {
  Workplace? workplace,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        _WorkplaceDialog(controller: controller, workplace: workplace),
  );
  if (saved == true && workplace != null && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(S.of(context).workplaceUpdated)));
  }
}

class _WorkplaceDialog extends StatefulWidget {
  const _WorkplaceDialog({required this.controller, this.workplace});

  final AppController controller;
  final Workplace? workplace;

  @override
  State<_WorkplaceDialog> createState() => _WorkplaceDialogState();
}

class _WorkplaceDialogState extends State<_WorkplaceDialog> {
  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.workplace?.name ?? '');
  late final city = TextEditingController(text: widget.workplace?.city ?? '');
  late final address = TextEditingController(
    text: widget.workplace?.address ?? '',
  );
  bool saving = false;

  @override
  void dispose() {
    name.dispose();
    city.dispose();
    address.dispose();
    super.dispose();
  }

  void close() {
    FocusScope.of(context).unfocus(disposition: UnfocusDisposition.scope);
    Navigator.pop(context);
  }

  Future<void> save() async {
    if (formKey.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus(disposition: UnfocusDisposition.scope);
    setState(() => saving = true);
    final success = widget.workplace == null
        ? await widget.controller.createWorkplace(
            name: name.text.trim(),
            city: city.text.trim(),
            address: address.text.trim(),
          )
        : await widget.controller.updateWorkplace(
            widget.workplace!,
            name: name.text.trim(),
            city: city.text.trim(),
            address: address.text.trim(),
          );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AdminDialog(
    title: Text(
      widget.workplace == null
          ? S.of(context).m172
          : S.of(context).workplaceEdit,
    ),
    content: SizedBox(
      width: 440,
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const ValueKey('new-workplace-name'),
              controller: name,
              decoration: InputDecoration(labelText: S.of(context).m173),
              validator: _directoryRequired,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('new-workplace-city'),
              controller: city,
              decoration: InputDecoration(labelText: S.of(context).m174),
              validator: _directoryRequired,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('new-workplace-address'),
              controller: address,
              decoration: InputDecoration(labelText: S.of(context).m111),
              validator: _directoryRequired,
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
    actions: [
      TextButton(
        onPressed: saving ? null : close,
        child: Text(S.of(context).m62),
      ),
      FilledButton(
        key: const ValueKey('new-workplace-save'),
        onPressed: saving ? null : save,
        child: Text(
          saving
              ? S.of(context).m171
              : widget.workplace == null
              ? S.of(context).m103
              : S.of(context).m105,
        ),
      ),
    ],
  );
}

String? _directoryRequired(String? value) =>
    (value ?? '').trim().length < 2 ? S.current.m170 : null;

String? _required(String? value) =>
    (value ?? '').trim().isEmpty ? S.current.m175 : null;

DateTime? _parseIsoDate(String? value) {
  if (value == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    return null;
  }
  final parsed = DateTime.tryParse(value);
  return parsed != null && _isoDate(parsed) == value ? parsed : null;
}

String? _isoDate(DateTime? value) => value == null ? null : dateOnly(value);

String _roleName(String slug) => knownRoleName(S.current, slug) ?? slug;

Color _roleColor(AccountKind kind) => switch (kind) {
  AccountKind.admin => const Color(0xFF6D28D9),
  AccountKind.driver => const Color(0xFF0F766E),
  AccountKind.worker => const Color(0xFF2563EB),
};
