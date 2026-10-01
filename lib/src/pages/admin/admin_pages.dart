import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../api/api_repository.dart';
import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../widgets/admin/admin_boarding_stop_dialog.dart';
import '../../widgets/admin/admin_components.dart';
import '../../widgets/admin/admin_mobile.dart';
import '../../widgets/admin/request_rejection_dialog.dart';
import '../../widgets/admin/transport_editor_widgets.dart';
import '../../widgets/employee/sick_leave_dialog.dart';
import '../../widgets/filters_dialog.dart';
import '../../widgets/page_widgets.dart';
import '../requests_page.dart';

class AdminOverviewPage extends StatelessWidget {
  const AdminOverviewPage({
    super.key,
    required this.controller,
    this.onRequests,
    this.mobileHeaderAction,
  });

  final AppController controller;
  final VoidCallback? onRequests;
  final Widget? mobileHeaderAction;

  @override
  Widget build(BuildContext context) {
    if (AdminMobileScope.maybeOf(context) != null) {
      return _MobileAdminOverview(
        controller: controller,
        mobileHeaderAction: mobileHeaderAction,
      );
    }
    final users = controller.users;
    final drivers = users
        .where((user) => user.kind == AccountKind.driver)
        .length;
    final workers = users
        .where((user) => user.kind == AccountKind.worker)
        .length;
    final pendingCount =
        controller.pendingShiftRequests.length +
        controller.pendingAdvanceRequests.length +
        controller.pendingOvertimeRequests.length +
        controller.sickLeaveRequests.where((r) => r.status == 'pending').length;

    return PageLayout(
      title: S.of(context).m1(controller.currentUser!.firstName),
      subtitle: S.of(context).m2,
      actions: [
        FilledButton.icon(
          onPressed: () => showUserDialog(context, controller),
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: Text(S.of(context).m3),
        ),
      ],
      children: [
        ResponsiveGrid(
          children: [
            MetricCard(
              icon: Icons.groups_rounded,
              value: '${users.where((user) => user.active).length}',
              label: S.of(context).m4,
              note: S.of(context).m5(users.length),
            ),
            MetricCard(
              icon: Icons.badge_outlined,
              value: '$workers',
              label: S.of(context).m6,
              iconColor: const Color(0xFF2563EB),
            ),
            MetricCard(
              icon: Icons.directions_bus_rounded,
              value: '$drivers',
              label: S.of(context).m7,
              iconColor: const Color(0xFF0F766E),
            ),
            MetricCard(
              icon: Icons.pending_actions_rounded,
              value: '$pendingCount',
              label: S.of(context).adminRequests,
              note: pendingCount == 0 ? S.of(context).m9 : S.of(context).m10,
              iconColor: const Color(0xFFD97706),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _RequestsShortcut(controller: controller, onTap: onRequests),
      ],
    );
  }
}

class _MobileAdminOverview extends StatelessWidget {
  const _MobileAdminOverview({
    required this.controller,
    this.mobileHeaderAction,
  });
  final AppController controller;
  final Widget? mobileHeaderAction;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scope = AdminMobileScope.maybeOf(context)!;
    final active = controller.users.where((user) => user.active).toList();
    final routes = controller.routes.where((route) => route.active).toList();
    return RefreshIndicator(
      onRefresh: controller.refreshAdminData,
      child: PageLayout(
        title: s.overview,
        titleTrailing: mobileHeaderAction,
        subtitle: MaterialLocalizations.of(
          context,
        ).formatFullDate(DateTime.now()),
        children: [
          Container(
            key: const ValueKey('admin-mobile-summary'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Text(
                  '${active.length}',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.m4, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(
                        '${active.where((u) => u.kind == AccountKind.worker).length} · ${s.m6}  /  ${active.where((u) => u.kind == AccountKind.driver).length} · ${s.m7}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.groups_2_outlined),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ResponsiveGrid(
            minItemWidth: 140,
            children: [
              AdminQuickAction(
                key: const ValueKey('admin-quick-create'),
                icon: Icons.person_add_alt_1_rounded,
                label: s.m3,
                onTap: controller.actionLoading
                    ? null
                    : () => showUserDialog(context, controller),
              ),
              AdminQuickAction(
                key: const ValueKey('admin-quick-shifts'),
                icon: Icons.event_repeat_outlined,
                label: s.shifts,
                onTap: () => scope.navigate(3),
              ),
              AdminQuickAction(
                key: const ValueKey('admin-quick-transport'),
                icon: Icons.directions_bus_outlined,
                label: s.transport,
                onTap: () => scope.navigate(5),
              ),
              AdminQuickAction(
                key: const ValueKey('admin-quick-map'),
                icon: Icons.map_outlined,
                label: s.map,
                onTap: () => scope.navigate(6),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _RequestsShortcut(
            controller: controller,
            onTap: () => scope.navigate(7),
          ),
          const SizedBox(height: 14),
          // Opens the routes page directly, like the requests shortcut.
          Card(
            child: AdminRecordTile(
              key: const ValueKey('admin-open-routes'),
              leading: const AdminIconBadge(icon: Icons.route_outlined),
              title: Text(s.routes),
              subtitle: Text(s.adminRoutesCount(routes.length)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => scope.navigate(4),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestsShortcut extends StatelessWidget {
  const _RequestsShortcut({required this.controller, this.onTap});
  final AppController controller;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Card(
    child: AdminRecordTile(
      key: const ValueKey('admin-open-requests'),
      leading: const AdminIconBadge(icon: Icons.inbox_outlined),
      title: Text(S.of(context).adminRequests),
      subtitle: Text(
        S
            .of(context)
            .adminPendingCount(
              controller.pendingShiftRequests.length +
                  controller.pendingAdvanceRequests.length +
                  controller.pendingOvertimeRequests.length +
                  controller.sickLeaveRequests
                      .where((r) => r.status == 'pending')
                      .length,
            ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}

class AdminRequestsPage extends StatelessWidget {
  const AdminRequestsPage({super.key, required this.controller});
  final AppController controller;
  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final shifts = controller.pendingShiftRequests;
    final advances = controller.pendingAdvanceRequests;
    final overtime = controller.pendingOvertimeRequests;
    final sickLeaves = controller.sickLeaveRequests
        .where((r) => r.status == 'pending')
        .toList();
    final reviewedShifts = controller.shiftRequests
        .where((r) => r.status != 'pending')
        .toList();
    final reviewedAdvances = controller.advanceRequests
        .where((r) => r.status != AdvanceRequestStatus.pending)
        .toList();
    return PageLayout(
      title: s.adminRequests,
      subtitle: s.adminPendingCount(
        shifts.length + advances.length + overtime.length + sickLeaves.length,
      ),
      actions: [
        IconButton(
          tooltip: s.requestsRefresh,
          onPressed: controller.requestsLoading
              ? null
              : controller.refreshRequests,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      children: [
        if (controller.requestsLoading) const LinearProgressIndicator(),
        if (controller.requestsError != null)
          Text(
            controller.requestsError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        Card(
          child: ExpansionTile(
            key: const ValueKey('admin-sick-leave-requests'),
            leading: const Icon(Icons.medical_services_outlined),
            title: Text('${s.sickLeave} · ${sickLeaves.length}'),
            children: [
              if (sickLeaves.isEmpty) ListTile(title: Text(s.requestsEmpty)),
              for (final r in sickLeaves)
                ListTile(
                  title: Text(r.userName),
                  subtitle: Text('${r.from} — ${r.through}'),
                  trailing: Icon(
                    r.hasPhoto ? Icons.image_outlined : Icons.chevron_right,
                  ),
                  onTap: () =>
                      showSickLeaveDialog(context, controller, request: r),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ExpansionTile(
            key: const ValueKey('admin-shift-requests'),
            initiallyExpanded: false,
            leading: const Icon(Icons.event_available_outlined),
            title: Text('${s.m8} · ${shifts.length}'),
            children: [
              if (shifts.isEmpty)
                AdminEmptyState(icon: Icons.task_alt_outlined, title: s.m13)
              else
                for (var i = 0; i < shifts.length; i++) ...[
                  _RequestTile(request: shifts[i], controller: controller),
                  if (i < shifts.length - 1) const Divider(),
                ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ExpansionTile(
            key: const ValueKey('admin-advance-requests'),
            initiallyExpanded: false,
            leading: const Icon(Icons.account_balance_wallet_outlined),
            title: Text('${s.advanceRequests} · ${advances.length}'),
            children: [
              if (advances.isEmpty)
                AdminEmptyState(
                  icon: Icons.task_alt_outlined,
                  title: s.advanceEmpty,
                )
              else
                for (var i = 0; i < advances.length; i++) ...[
                  _AdvanceRequestTile(
                    request: advances[i],
                    controller: controller,
                  ),
                  if (i < advances.length - 1) const Divider(),
                ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ExpansionTile(
            key: const ValueKey('admin-overtime-requests'),
            leading: const Icon(Icons.more_time_rounded),
            title: Text('${s.overtimeRequests} · ${overtime.length}'),
            children: [
              if (overtime.isEmpty)
                AdminEmptyState(
                  icon: Icons.task_alt_outlined,
                  title: s.requestsEmpty,
                )
              else
                for (final request in overtime)
                  _OvertimeRequestTile(
                    request: request,
                    controller: controller,
                  ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ExpansionTile(
            key: const ValueKey('admin-reviewed-requests'),
            leading: const Icon(Icons.history_rounded),
            title: Text(
              '${s.requestsReviewed} · ${reviewedShifts.length + reviewedAdvances.length + controller.overtimeRequests.where((r) => r.status != 'pending').length + controller.sickLeaveRequests.where((r) => r.status != 'pending').length}',
            ),
            childrenPadding: const EdgeInsets.all(12),
            children: [
              RequestHistoryList(
                sickLeaves: controller.sickLeaveRequests
                    .where((r) => r.status != 'pending')
                    .toList(),
                overtime: controller.overtimeRequests
                    .where((r) => r.status != 'pending')
                    .toList(),
                shifts: reviewedShifts,
                advances: reviewedAdvances,
                showUserNames: true,
                reviewController: controller,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OvertimeRequestTile extends StatelessWidget {
  const _OvertimeRequestTile({required this.request, required this.controller});
  final OvertimeRequest request;
  final AppController controller;

  Future<void> _review(BuildContext context, bool approved) async {
    final messenger = ScaffoldMessenger.of(context);
    final s = S.of(context);
    final bool completed;
    if (approved) {
      completed = await controller.reviewOvertimeRequest(
        request,
        approved: true,
      );
    } else {
      completed = await showRequestRejectionDialog(
        context,
        controller: controller,
        subject:
            '${request.userName} · ${request.workDate} · ${formatWorkedMinutes(request.minutes)}',
        onSubmit: (note) => controller.reviewOvertimeRequest(
          request,
          approved: false,
          reviewNote: note,
        ),
      );
    }
    if (!messenger.mounted || (!approved && !completed)) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          completed
              ? s.overtimeDecisionSaved
              : controller.error ?? s.requestReviewFailed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _MobileReviewTile(
    name: request.userName,
    detail: '${request.workDate} · +${formatWorkedMinutes(request.minutes)}',
    note:
        '${request.shiftName}: ${request.plannedStartTime}–${request.plannedEndTime} → ${request.actualEndTime}${request.requestNote == null ? '' : '\n${request.requestNote}'}',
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

  Future<void> _review(BuildContext context, bool approved) async {
    final messenger = ScaffoldMessenger.of(context);
    final s = S.of(context);
    final bool completed;
    if (approved) {
      completed = await controller.reviewShiftRequest(request, approved: true);
    } else {
      completed = await showRequestRejectionDialog(
        context,
        controller: controller,
        subject:
            '${request.userName ?? s.m22} · ${request.shiftTypeName} · ${request.workDate}',
        onSubmit: (note) => controller.reviewShiftRequest(
          request,
          approved: false,
          reviewNote: note,
        ),
      );
    }
    if (!messenger.mounted || (!approved && !completed)) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          completed
              ? (approved ? s.m20 : s.m21)
              : controller.error ?? s.requestReviewFailed,
        ),
      ),
    );
  }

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

class _AdvanceRequestTile extends StatelessWidget {
  const _AdvanceRequestTile({required this.request, required this.controller});

  final AdvanceRequest request;
  final AppController controller;

  Future<void> _review(BuildContext context, bool approved) async {
    final messenger = ScaffoldMessenger.of(context);
    final s = S.of(context);
    final bool completed;
    if (approved) {
      completed = await controller.reviewAdvanceRequest(
        request,
        approved: true,
      );
    } else {
      completed = await showRequestRejectionDialog(
        context,
        controller: controller,
        subject: '${request.userName} · ${formatKc(request.amountMinor)} Kč',
        onSubmit: (note) => controller.reviewAdvanceRequest(
          request,
          approved: false,
          reviewNote: note,
        ),
      );
    }
    if (!messenger.mounted || (!approved && !completed)) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          completed
              ? s.advanceDecisionSaved
              : controller.error ?? s.requestReviewFailed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (AdminMobileScope.maybeOf(context) != null) {
      return _MobileReviewTile(
        name: request.userName,
        detail: '${formatKc(request.amountMinor)} Kč',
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
                Text('${formatKc(request.amountMinor)} Kč'),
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
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _exportUsers() async {
    final bytes = await widget.controller.exportUsersXlsx();
    if (!mounted) return;
    if (bytes == null) {
      _showMessage(widget.controller.error ?? S.of(context).m25);
      return;
    }
    final saved = await FilePicker.saveFile(
      dialogTitle: S.of(context).m26,
      fileName: 'bc-profession-users.xlsx',
      mimeType: xlsxContentType,
      bytes: bytes,
    );
    if (!mounted || saved == null) return;
    _showMessage(S.of(context).m27);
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
      _showMessage(S.of(context).m28);
      return;
    }
    final file = files.single;
    if (file.extension?.toLowerCase() != 'xlsx') {
      _showMessage(S.of(context).m29);
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (bytes.isEmpty || bytes.length > maxFileBytes) {
      _showMessage(S.of(context).m30);
      return;
    }
    final summary = await widget.controller.importUsersXlsx(bytes);
    if (!mounted) return;
    if (summary == null) {
      _showMessage(widget.controller.error ?? S.of(context).m31);
      return;
    }
    _showMessage(S.of(context).m32(summary.created, summary.updated));
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final normalized = query.trim().toLowerCase();
    final mobile = AdminMobileScope.maybeOf(context) != null;
    final users = widget.controller.users
        .where((user) {
          if (_roleFilter != null && user.kind != _roleFilter) {
            return false;
          }
          if (_inactiveOnly && user.active) return false;
          return normalized.isEmpty ||
              user.displayName.toLowerCase().contains(normalized) ||
              user.login.toLowerCase().contains(normalized) ||
              (user.email ?? '').toLowerCase().contains(normalized) ||
              (user.workplaceName ?? '').toLowerCase().contains(normalized) ||
              (user.phone ?? '').toLowerCase().contains(normalized) ||
              (user.city ?? '').toLowerCase().contains(normalized);
        })
        .toList(growable: false);

    return PageLayout(
      title: S.of(context).m33,
      subtitle: S.of(context).m34(widget.controller.users.length),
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
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('admin-users-search'),
                controller: _search,
                onChanged: (value) => setState(() => query = value),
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
                            setState(() => query = '');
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
        const SizedBox(height: 18),
        if (users.isEmpty)
          const _EmptyUsers()
        else if (mobile)
          for (final user in users) ...[
            _MobileUserCard(user: user, controller: widget.controller),
            const SizedBox(height: 12),
          ]
        else
          LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth < 850
                ? ResponsiveGrid(
                    minItemWidth: 850,
                    spacing: 12,
                    children: [
                      for (final user in users)
                        _UserCard(user: user, controller: widget.controller),
                    ],
                  )
                : _UsersTable(users: users, controller: widget.controller),
          ),
      ],
    );
  }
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
            : () => showUserDialog(context, controller, user: user),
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
              await showUserDialog(context, controller, user: user);
            } else if (value == 'boarding-stop') {
              await showAdminBoardingStopDialog(context, controller, user);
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
            if (user.active && user.roles.contains('worker'))
              PopupMenuItem(
                value: 'boarding-stop',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.pin_drop_outlined),
                  title: Text(S.of(context).boardingStopTitle),
                ),
              ),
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

Future<void> _confirmDelete(
  BuildContext context,
  AppController controller,
  AppUser user,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AdminDialog(
      title: Text(S.of(context).m60),
      content: Text(S.of(context).m61(user.displayName)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(S.of(context).m62),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(S.of(context).m59),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final success = await controller.deleteUser(user);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        success ? S.of(context).m63 : controller.error ?? S.of(context).m64,
      ),
    ),
  );
}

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
      if (AdminMobileScope.maybeOf(context) != null)
        AdminSectionTabs(
          keyPrefix: 'admin-directory-section',
          labels: [S.of(context).m67, S.of(context).m71],
          selected: _section,
          onSelected: (value) => setState(() => _section = value),
        ),
      LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 850;
          final cards = [
            Expanded(
              child: _DirectoryCard(
                title: S.of(context).m67,
                icon: Icons.admin_panel_settings_outlined,
                addLabel: S.of(context).m68,
                onAdd: () => _showRoleDialog(context, controller),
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
                        subtitle: Text(
                          [
                            workplace.city,
                            workplace.address,
                          ].whereType<String>().join(' · '),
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
    required this.addLabel,
    required this.onAdd,
    required this.children,
  });

  final String title;
  final IconData icon;
  final String addLabel;
  final VoidCallback onAdd;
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
              trailing: TextButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded),
                label: Text(addLabel),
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

class AdminRoutesPage extends StatefulWidget {
  const AdminRoutesPage({super.key, required this.controller});
  final AppController controller;
  @override
  State<AdminRoutesPage> createState() => _AdminRoutesPageState();
}

class _AdminRoutesPageState extends State<AdminRoutesPage> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final s = S.of(context);
    final compact = MediaQuery.sizeOf(context).width < 720;
    final routes =
        controller.routes
            .where(
              (route) =>
                  [
                    route.code,
                    route.name,
                    route.workplaceName,
                    ...route.allStops.map((stop) => stop.placeLabel),
                  ].whereType<String>().any(
                    (value) => value.toLowerCase().contains(_query),
                  ),
            )
            .toList()
          ..sort((a, b) => a.code.compareTo(b.code));
    return PageLayout(
      title: s.m75,
      subtitle: s.m76,
      actions: [
        AdminHeaderAction(
          key: const ValueKey('admin-route-create'),
          onPressed: controller.actionLoading
              ? null
              : () => showRouteDialog(context, controller),
          icon: Icons.add_road_rounded,
          label: s.m77,
        ),
      ],
      children: [
        TextField(
          key: const ValueKey('admin-route-search'),
          onChanged: (value) =>
              setState(() => _query = value.trim().toLowerCase()),
          decoration: InputDecoration(
            hintText: s.adminRouteSearch,
            prefixIcon: const Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            s.adminResultsCount(routes.length),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: 16),
        if (routes.isEmpty)
          Card(
            child: AdminEmptyState(
              icon: Icons.route_outlined,
              title: controller.routes.isEmpty ? s.m78 : s.m39,
              subtitle: controller.routes.isEmpty ? s.m79 : null,
            ),
          )
        else
          ResponsiveGrid(
            minItemWidth: 420,
            equalHeights: false,
            children: [
              for (final route in routes)
                Card(
                  key: ValueKey('admin-route-${route.id}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AdminRecordTile(
                        leading: const AdminIconBadge(
                          icon: Icons.route_outlined,
                        ),
                        title: Text(route.name),
                        subtitle: Text(route.workplaceName ?? s.m507),
                        // Edit and delete stay on the title line on phones too.
                        stackTrailingOnCompact: false,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: s.m81,
                              onPressed: controller.actionLoading
                                  ? null
                                  : () => showRouteDialog(
                                      context,
                                      controller,
                                      route: route,
                                    ),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: s.adminRouteDelete,
                              onPressed: controller.actionLoading
                                  ? null
                                  : () => _deleteRoute(
                                      context,
                                      controller,
                                      route,
                                    ),
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final direction in route.effectiveDirections)
                              StatusPill(
                                label:
                                    '${direction.direction == 'inbound' ? s.transportInbound : s.transportOutbound} · ${direction.plannedDepartureTime}',
                                icon: Icons.schedule_outlined,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            if (route.shiftTypeName != null)
                              StatusPill(
                                label: route.shiftTypeName!,
                                icon: Icons.schedule_outlined,
                                color: Theme.of(context).colorScheme.secondary,
                              ),
                            StatusPill(
                              label: route.active ? s.m55 : s.m56,
                              color: route.active
                                  ? Theme.of(context).colorScheme.tertiary
                                  : Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                      const Divider(),
                      for (final direction in route.effectiveDirections)
                        ExpansionTile(
                          key: ValueKey(
                            'admin-route-stops-${route.id}-${direction.direction}',
                          ),
                          title: Text(
                            '${direction.direction == 'inbound' ? s.transportInbound : s.transportOutbound} · ${s.adminStopsCount(direction.stops.length)}',
                          ),
                          leading: const Icon(Icons.alt_route_rounded),
                          children: [
                            if (direction.stops.isEmpty)
                              AdminEmptyState(
                                icon: Icons.location_off_outlined,
                                title: s.m82,
                              )
                            else
                              for (final stop in direction.stops)
                                Builder(
                                  builder: (context) {
                                    final arrival = StatusPill(
                                      key: ValueKey(
                                        'admin-route-stop-arrival-${stop.id}',
                                      ),
                                      label:
                                          stop.arrivalTime ??
                                          arrivalTimeFromOffset(
                                            direction.plannedDepartureTime,
                                            stop.plannedOffsetMinutes,
                                          ),
                                      icon: Icons.schedule_outlined,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    );
                                    // Phones show the arrival time under the
                                    // stop name; wider layouts keep it aside.
                                    return AdminRecordTile(
                                      leading: CircleAvatar(
                                        radius: 16,
                                        child: Text(
                                          '${direction.stops.indexOf(stop) + 1}',
                                        ),
                                      ),
                                      title: Text(stop.placeLabel),
                                      subtitle: compact
                                          ? Align(
                                              alignment: Alignment.centerLeft,
                                              child: arrival,
                                            )
                                          : null,
                                      trailing: compact ? null : arrival,
                                    );
                                  },
                                ),
                          ],
                        ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

Future<void> _deleteRoute(
  BuildContext pageContext,
  AppController controller,
  TransportRoute route,
) async {
  final confirmed = await showDialog<bool>(
    context: pageContext,
    builder: (dialogContext) => AdminDialog(
      title: Text(S.of(dialogContext).adminRouteDelete),
      content: Text(S.of(dialogContext).adminRouteDeleteConfirm(route.name)),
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
  if (confirmed != true || !pageContext.mounted) return;
  final deleted = await controller.deleteRoute(route);
  if (!pageContext.mounted) return;
  ScaffoldMessenger.of(pageContext).showSnackBar(
    SnackBar(
      content: Text(
        deleted
            ? S.of(pageContext).adminRouteDeleted
            : controller.error ?? S.of(pageContext).m64,
      ),
    ),
  );
}

Future<TransportRoute?> showRouteDialog(
  BuildContext context,
  AppController controller, {
  TransportRoute? route,
}) async {
  return showDialog<TransportRoute>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _RouteDialog(controller: controller, route: route),
  );
}

class _RouteDialog extends StatefulWidget {
  const _RouteDialog({required this.controller, this.route});

  final AppController controller;
  final TransportRoute? route;

  @override
  State<_RouteDialog> createState() => _RouteDialogState();
}

class _RouteDialogState extends State<_RouteDialog> {
  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.route?.name);
  late String? shiftTypeId = widget.route?.shiftTypeId;
  late String? workplaceId =
      widget.route?.workplaceId ?? widget.controller.workplaces.firstOrNull?.id;
  late bool active = widget.route?.active ?? true;
  late final variants = [
    for (final direction in ['inbound', 'outbound'])
      _RouteDirectionDraft(
        direction,
        widget.route?.effectiveDirections
            .where((item) => item.direction == direction)
            .firstOrNull,
        newRoute: widget.route == null,
      ),
  ];
  final _retiredStops = <_RouteStopDraft>[];
  bool saving = false;
  String? localError;

  bool get editing => widget.route != null;

  @override
  void dispose() {
    name.dispose();
    for (final variant in variants) {
      variant.departure.dispose();
      for (final stop in variant.stops) {
        stop.dispose();
      }
    }
    for (final stop in _retiredStops) {
      stop.dispose();
    }
    super.dispose();
  }

  void _addStop(_RouteDirectionDraft variant) {
    setState(
      () => variant.stops.add(
        _RouteStopDraft(arrivalTime: variant.departure.text.trim()),
      ),
    );
  }

  void _removeStop(_RouteDirectionDraft variant, int index) {
    setState(() => _retiredStops.add(variant.stops.removeAt(index)));
  }

  void _moveStop(_RouteDirectionDraft variant, int index, int delta) {
    final stops = variant.stops;
    final target = index + delta;
    if (target < 0 || target >= stops.length) return;
    setState(() {
      final stop = stops.removeAt(index);
      stops.insert(target, stop);
    });
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;
    if (workplaceId == null) {
      setState(() => localError = S.of(context).m85);
      return;
    }
    final enabled = variants.where((v) => v.enabled).toList();
    if (enabled.isEmpty || enabled.any((v) => v.stops.isEmpty)) {
      setState(() => localError = S.of(context).m86);
      return;
    }
    final directions = enabled
        .map(
          (v) => RouteDirectionInput(
            direction: v.direction,
            plannedDepartureTime: v.departure.text.trim(),
            stops: [
              for (final stop in v.stops)
                RouteStopInput(
                  id: stop.id,
                  name: stop.name.text,
                  address: stop.address.text,
                  city: stop.city.text,
                  plannedOffsetMinutes:
                      (parseClockMinutes(stop.arrivalTime.text)! -
                          parseClockMinutes(v.departure.text)! +
                          1440) %
                      1440,
                ),
            ],
          ),
        )
        .toList();
    final input = TransportRouteInput(
      code: widget.route?.code ?? '',
      name: name.text,
      workplaceId: workplaceId,
      direction: directions.first.direction,
      plannedDepartureTime: directions.first.plannedDepartureTime,
      directions: directions,
      shiftTypeId: shiftTypeId,
      active: active,
      stops: directions.first.stops,
    );
    setState(() {
      saving = true;
      localError = null;
    });
    final existingIds = widget.controller.routes.map((item) => item.id).toSet();
    final success = editing
        ? await widget.controller.updateRoute(widget.route!, input)
        : await widget.controller.createRoute(input);
    if (!mounted) return;
    setState(() => saving = false);
    if (!success) {
      setState(() => localError = widget.controller.error ?? S.of(context).m87);
      return;
    }
    final saved = widget.controller.routes
        .where(
          (item) => editing
              ? item.id == widget.route!.id
              : !existingIds.contains(item.id),
        )
        .firstOrNull;
    Navigator.pop(context, saved);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(editing ? S.of(context).m88 : S.of(context).m89)),
    );
  }

  @override
  Widget build(BuildContext context) => AdminDialog(
    title: Text(editing ? S.of(context).m81 : S.of(context).m77),
    content: SizedBox(
      width: 680,
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: name,
                decoration: InputDecoration(labelText: S.of(context).m93),
                validator: _required,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: workplaceId,
                decoration: InputDecoration(
                  labelText: S.of(context).m94,
                  prefixIcon: Icon(Icons.factory_outlined),
                ),
                items: [
                  for (final workplace in widget.controller.workplaces)
                    DropdownMenuItem(
                      value: workplace.id,
                      child: Text(workplace.name),
                    ),
                ],
                onChanged: saving
                    ? null
                    : (value) => setState(() {
                        workplaceId = value;
                        shiftTypeId = null;
                      }),
                validator: (value) => value == null ? S.of(context).m95 : null,
              ),
              const SizedBox(height: 14),
              TransportSearchField(
                label: S.of(context).m411,
                hint: S.of(context).adminShiftSearch,
                icon: Icons.schedule_outlined,
                value: shiftTypeId ?? '',
                choices: [
                  TransportChoice(
                    id: '',
                    title: S.of(context).routeAllShifts,
                    icon: Icons.all_inclusive,
                  ),
                  for (final type in widget.controller.shiftTypes)
                    if (type.active &&
                        (type.workplaceId == null ||
                            type.workplaceId == workplaceId))
                      TransportChoice(
                        id: type.id,
                        title: type.name,
                        subtitle: type.scheduleLabel,
                        icon: Icons.schedule_outlined,
                      ),
                ],
                onChanged: saving
                    ? null
                    : (value) => setState(
                        () => shiftTypeId = value.isEmpty ? null : value,
                      ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(S.of(context).m101),
                value: active,
                onChanged: saving
                    ? null
                    : (value) => setState(() => active = value),
              ),
              const Divider(height: 28),
              for (final variant in variants) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    variant.direction == 'inbound'
                        ? S.of(context).transportInbound
                        : S.of(context).transportOutbound,
                  ),
                  value: variant.enabled,
                  onChanged: saving
                      ? null
                      : (value) => setState(() => variant.enabled = value),
                ),
                if (variant.enabled) ...[
                  TextFormField(
                    controller: variant.departure,
                    enabled: !saving,
                    keyboardType: TextInputType.datetime,
                    decoration: InputDecoration(
                      labelText: S.of(context).m96,
                      prefixIcon: const Icon(Icons.schedule_outlined),
                    ),
                    validator: (value) => parseClockMinutes(value ?? '') == null
                        ? S.of(context).m97
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          S.of(context).m102,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: saving ? null : () => _addStop(variant),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(S.of(context).m103),
                      ),
                    ],
                  ),
                  Text(
                    S.of(context).m104,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  for (
                    var index = 0;
                    index < variant.stops.length;
                    index++
                  ) ...[
                    _RouteStopEditor(
                      key: ValueKey(variant.stops[index]),
                      stop: variant.stops[index],
                      number: index + 1,
                      first: index == 0,
                      last: index == variant.stops.length - 1,
                      disabled: saving,
                      onMoveUp: () => _moveStop(variant, index, -1),
                      onMoveDown: () => _moveStop(variant, index, 1),
                      onRemove: () => _removeStop(variant, index),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
                const Divider(height: 24),
              ],
              if (localError != null) ...[
                const SizedBox(height: 8),
                Text(
                  localError!,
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
        onPressed: saving ? null : () => Navigator.pop(context),
        child: Text(S.of(context).m62),
      ),
      FilledButton(
        onPressed: saving ? null : _save,
        child: saving
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(editing ? S.of(context).m105 : S.of(context).m106),
      ),
    ],
  );
}

class _RouteDirectionDraft {
  _RouteDirectionDraft(
    this.direction,
    RouteDirection? current, {
    required bool newRoute,
  }) : enabled = newRoute || current != null,
       departure = TextEditingController(
         text:
             current?.plannedDepartureTime ??
             (direction == 'inbound' ? '05:00' : '14:00'),
       ),
       stops = [
         for (final stop in current?.stops ?? <RouteStop>[])
           _RouteStopDraft(
             id: stop.id,
             name: stop.name,
             address: stop.address,
             city: stop.city,
             arrivalTime:
                 stop.arrivalTime ??
                 arrivalTimeFromOffset(
                   current!.plannedDepartureTime,
                   stop.plannedOffsetMinutes,
                 ),
           ),
       ];
  final String direction;
  bool enabled;
  final TextEditingController departure;
  final List<_RouteStopDraft> stops;
}

class _RouteStopDraft {
  _RouteStopDraft({
    this.id,
    String name = '',
    String address = '',
    String? city,
    String arrivalTime = '05:00',
  }) : name = TextEditingController(text: name),
       address = TextEditingController(text: address),
       city = TextEditingController(text: city),
       arrivalTime = TextEditingController(text: arrivalTime);

  final String? id;
  final TextEditingController name;
  final TextEditingController address;
  final TextEditingController city;
  final TextEditingController arrivalTime;

  void dispose() {
    name.dispose();
    address.dispose();
    city.dispose();
    arrivalTime.dispose();
  }
}

class _RouteStopEditor extends StatelessWidget {
  const _RouteStopEditor({
    super.key,
    required this.stop,
    required this.number,
    required this.first,
    required this.last,
    required this.disabled,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRemove,
  });

  final _RouteStopDraft stop;
  final int number;
  final bool first;
  final bool last;
  final bool disabled;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(14),
    child: Column(
      children: [
        AdminRecordTile(
          contentPadding: EdgeInsets.zero,
          title: Text(S.of(context).m107),
          leading: CircleAvatar(radius: 15, child: Text('$number')),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: S.of(context).m108,
                onPressed: disabled || first ? null : onMoveUp,
                icon: const Icon(Icons.keyboard_arrow_up_rounded),
              ),
              IconButton(
                tooltip: S.of(context).m109,
                onPressed: disabled || last ? null : onMoveDown,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
              ),
              IconButton(
                tooltip: S.of(context).m110,
                onPressed: disabled ? null : onRemove,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: stop.name,
          enabled: !disabled,
          decoration: InputDecoration(labelText: S.of(context).m93),
          validator: _required,
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: stop.address,
          enabled: !disabled,
          decoration: InputDecoration(labelText: S.of(context).m111),
          validator: _required,
        ),
        const SizedBox(height: 10),
        AdminFormGrid(
          children: [
            TextFormField(
              controller: stop.city,
              enabled: !disabled,
              decoration: InputDecoration(labelText: S.of(context).m46),
            ),
            TextFormField(
              controller: stop.arrivalTime,
              enabled: !disabled,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                labelText: S.of(context).m112,
                hintText: '05:18',
              ),
              validator: (value) => parseClockMinutes(value ?? '') == null
                  ? S.of(context).m97
                  : null,
            ),
          ],
        ),
      ],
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
  String? workerRouteId;
  String? workerRouteStopId;
  UserRouteStopAssignment? routeStopAssignment;
  bool routeStopLoading = false;
  String? routeStopError;
  late DateTime? employmentStartedOn = _parseIsoDate(
    widget.user?.employmentStartedOn,
  );
  late bool active = widget.user?.active ?? true;
  late bool isHome = widget.user?.isHome ?? false;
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

  List<TransportRoute> get workerRoutes => widget.controller.routes
      .where(
        (route) =>
            route.active &&
            workplaceId != null &&
            route.workplaceId == workplaceId,
      )
      .toList(growable: false);

  List<RouteStop> get workerRouteStops =>
      workerRoutes
          .where((route) => route.id == workerRouteId)
          .firstOrNull
          ?.allStops ??
      const [];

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
      final assignments = await widget.controller.getUserRouteStops(user.id);
      if (!mounted) return;
      final today = _isoDate(DateTime.now())!;
      final current = assignments
          .where(
            (assignment) =>
                assignment.isActive &&
                (assignment.validFrom.isEmpty ||
                    assignment.validFrom.compareTo(today) <= 0) &&
                (assignment.validUntil == null ||
                    assignment.validUntil!.compareTo(today) >= 0),
          )
          .firstOrNull;
      setState(() {
        routeStopAssignment = current;
        workerRouteId = current?.routeId;
        workerRouteStopId = current?.routeStopId;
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
    if (hasDriverRole) {
      workplaceId = null;
      workerRouteId = null;
      workerRouteStopId = null;
    } else {
      if (!hasWorkerRole) {
        workerRouteId = null;
        workerRouteStopId = null;
      }
    }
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
    final int? hourlyRateMinor = hasDriverRole
        ? 0
        : parseKcMinor(hourlyRate.text);
    final int? agencyHourlyRateMinor = hasDriverRole
        ? 0
        : parseKcMinor(agencyHourlyRate.text);
    final int? fixedMonthlySalaryMinor = hasDriverRole
        ? parseKcMinor(fixedMonthlySalary.text)
        : 0;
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
        : widget.controller.users
              .where((user) => user.login == login.text.trim().toLowerCase())
              .lastOrNull;
    var routeStopSaved = true;
    if (userSaved &&
        savedUser != null &&
        (canAssignWorkerStop || routeStopAssignment != null)) {
      final selectedStopId = workerRouteStopId;
      if (selectedStopId == routeStopAssignment?.routeStopId) {
        routeStopSaved = true;
      } else if (selectedStopId == null) {
        routeStopSaved = routeStopAssignment == null
            ? true
            : await widget.controller.deleteUserRouteStop(
                savedUser.id,
                routeStopAssignment!.id,
              );
      } else {
        routeStopSaved = await widget.controller.setUserRouteStop(
          savedUser.id,
          routeStopId: selectedStopId,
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
    final isDriver = hasDriverRole;
    final isWorker = canAssignWorkerStop;
    final selectedWorkerRouteId = workerRoutes
        .where((item) => item.id == workerRouteId)
        .firstOrNull
        ?.id;
    final selectedWorkerStopId = workerRouteStops
        .where((item) => item.id == workerRouteStopId)
        .firstOrNull
        ?.id;
    final mobile = MediaQuery.sizeOf(context).width < 720;
    final header = Row(
      children: [
        Expanded(
          child: Text(
            editing ? S.of(context).m117 : S.of(context).m3,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        IconButton(
          tooltip: S.of(context).m90,
          onPressed: saving ? null : closeDialog,
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    );
    final footerActions = <Widget>[
      TextButton(
        onPressed: saving ? null : closeDialog,
        child: Text(S.of(context).m62),
      ),
      FilledButton(
        onPressed: saving || routeStopLoading ? null : save,
        child: saving
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(editing ? S.of(context).m105 : S.of(context).m3),
      ),
    ];
    final footer = mobile
        ? IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: footerActions.first),
                const SizedBox(width: 8),
                Expanded(child: footerActions.last),
              ],
            ),
          )
        : Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 10,
            children: footerActions,
          );
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mobile)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
                child: header,
              ),
            Flexible(
              child: Scrollbar(
                controller: scrollController,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  key: const ValueKey('user-dialog-scroll'),
                  controller: scrollController,
                  primary: false,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: mobile
                      ? const EdgeInsets.fromLTRB(20, 12, 20, 16)
                      : const EdgeInsets.all(24),
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!mobile) ...[header, const SizedBox(height: 24)],
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: firstName,
                                decoration: InputDecoration(
                                  labelText: S.of(context).m118,
                                ),
                                validator: _required,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: lastName,
                                decoration: InputDecoration(
                                  labelText: S.of(context).m119,
                                ),
                                validator: _required,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: login,
                          autocorrect: false,
                          decoration: InputDecoration(
                            labelText: S.of(context).m120,
                            hintText: 'ivan.novak',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (!RegExp(
                              r'^[a-zA-Z0-9][a-zA-Z0-9._-]{1,62}[a-zA-Z0-9]$',
                            ).hasMatch(text)) {
                              return S.of(context).m121;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: S.of(context).m122,
                            prefixIcon: Icon(Icons.alternate_email_rounded),
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isNotEmpty && !text.contains('@')) {
                              return S.of(context).m123;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const ValueKey('user-temporary-password'),
                          controller: password,
                          obscureText: obscure,
                          autocorrect: false,
                          enableSuggestions: false,
                          decoration: InputDecoration(
                            labelText: editing
                                ? S.of(context).m124
                                : S.of(context).m125,
                            helperText:
                                editing &&
                                    widget.user?.temporaryPassword == null
                                ? S.of(context).m126
                                : S.of(context).m127,
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: obscure
                                  ? S.of(context).m128
                                  : S.of(context).m129,
                              onPressed: () =>
                                  setState(() => obscure = !obscure),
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
                            return text.runes.length < 6
                                ? S.of(context).m130
                                : null;
                          },
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          key: const ValueKey('user-primary-role'),
                          isExpanded: true,
                          initialValue: role,
                          decoration: InputDecoration(
                            labelText: S.of(context).m44,
                            helperText: S.of(context).m131,
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          items: [
                            for (final item in widget.controller.roles.where(
                              (item) =>
                                  widget.controller.currentUser?.isSuperAdmin ==
                                      true ||
                                  !isAdministratorRole(item.slug),
                            ))
                              DropdownMenuItem(
                                value: item.slug,
                                child: Text(
                                  isAdministratorRole(item.slug)
                                      ? _roleName(item.slug)
                                      : item.name,
                                ),
                              ),
                          ],
                          onChanged: (value) => setState(() {
                            FocusManager.instance.primaryFocus?.unfocus();
                            role = value;
                            normalizeAssignmentsForRoles();
                          }),
                          validator: (value) =>
                              value == null ? S.of(context).m132 : null,
                        ),
                        const SizedBox(height: 14),
                        if (isDriver)
                          TextFormField(
                            key: const ValueKey('user-fixed-monthly-salary'),
                            controller: fixedMonthlySalary,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: S.of(context).m133,
                              hintText: '35000',
                              helperText: S.of(context).m134,
                              prefixIcon: Icon(Icons.payments_outlined),
                              suffixText: S.of(context).m135,
                            ),
                            validator: (value) =>
                                parseKcMinor(value ?? '') == null
                                ? S.of(context).m136
                                : null,
                          )
                        else ...[
                          TextFormField(
                            controller: hourlyRate,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: S.of(context).m137,
                              hintText: '170',
                              helperText: S.of(context).m138,
                              prefixIcon: Icon(Icons.payments_outlined),
                              suffixText: S.of(context).m139,
                            ),
                            validator: (value) =>
                                parseKcMinor(value ?? '') == null
                                ? S.of(context).m136
                                : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: agencyHourlyRate,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: S.of(context).m140,
                              hintText: '220',
                              helperText: S.of(context).m141,
                              prefixIcon: Icon(
                                Icons.admin_panel_settings_outlined,
                              ),
                              suffixText: S.of(context).m139,
                            ),
                            validator: (value) =>
                                parseKcMinor(value ?? '') == null
                                ? S.of(context).m136
                                : null,
                          ),
                        ],
                        const SizedBox(height: 14),
                        SwitchListTile(
                          key: const ValueKey('user-is-home'),
                          contentPadding: EdgeInsets.zero,
                          title: Text(S.of(context).m142),
                          subtitle: Text(S.of(context).m143),
                          secondary: const Icon(Icons.home_work_outlined),
                          value: isHome,
                          onChanged: saving
                              ? null
                              : (value) => setState(() => isHome = value),
                        ),
                        if (isHome) ...[
                          const SizedBox(height: 8),
                          TextFormField(
                            key: const ValueKey('user-home-monthly-fee'),
                            controller: homeMonthlyFee,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: S.of(context).m144,
                              hintText: '5000',
                              helperText: S.of(context).m145,
                              prefixIcon: Icon(Icons.house_outlined),
                              suffixText: S.of(context).m135,
                            ),
                            validator: (value) =>
                                parseKcMinor(value ?? '') == null
                                ? S.of(context).m136
                                : null,
                          ),
                        ],
                        const SizedBox(height: 14),
                        if (!isDriver) ...[
                          DropdownButtonFormField<String?>(
                            key: const ValueKey('user-workplace'),
                            isExpanded: true,
                            initialValue: workplaceId,
                            decoration: InputDecoration(
                              labelText: S.of(context).m149,
                              prefixIcon: Icon(Icons.factory_outlined),
                            ),
                            items: [
                              DropdownMenuItem(
                                value: null,
                                child: Text(S.of(context).m150),
                              ),
                              for (final item in widget.controller.workplaces)
                                DropdownMenuItem(
                                  value: item.id,
                                  child: Text(item.name),
                                ),
                            ],
                            onChanged: (value) => setState(() {
                              workplaceId = value;
                              workerRouteId = null;
                              workerRouteStopId = null;
                            }),
                          ),
                          if (isWorker) ...[
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String?>(
                              key: ValueKey(
                                'user-worker-route-$workplaceId-$routeStopLoading',
                              ),
                              isExpanded: true,
                              initialValue: selectedWorkerRouteId,
                              decoration: InputDecoration(
                                labelText: S.of(context).m151,
                                helperText: S.of(context).m152,
                                prefixIcon: Icon(Icons.route_outlined),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: null,
                                  child: Text(S.of(context).m150),
                                ),
                                for (final item in workerRoutes)
                                  DropdownMenuItem(
                                    value: item.id,
                                    child: Text(item.label),
                                  ),
                              ],
                              onChanged: saving || routeStopLoading
                                  ? null
                                  : (value) => setState(() {
                                      workerRouteId = value;
                                      workerRouteStopId = null;
                                    }),
                            ),
                            if (workerRouteId != null) ...[
                              const SizedBox(height: 14),
                              DropdownButtonFormField<String?>(
                                key: ValueKey(
                                  'user-worker-stop-$workerRouteId',
                                ),
                                isExpanded: true,
                                initialValue: selectedWorkerStopId,
                                decoration: InputDecoration(
                                  labelText: S.of(context).m153,
                                  helperText: S.of(context).m154,
                                  prefixIcon: Icon(Icons.place_outlined),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: null,
                                    child: Text(S.of(context).m150),
                                  ),
                                  for (final stop in workerRouteStops)
                                    DropdownMenuItem(
                                      value: stop.id,
                                      child: Text(
                                        '${stop.order}. ${stop.placeLabel}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: saving || routeStopLoading
                                    ? null
                                    : (value) => setState(
                                        () => workerRouteStopId = value,
                                      ),
                              ),
                            ],
                            if (routeStopLoading) ...[
                              const SizedBox(height: 10),
                              const LinearProgressIndicator(),
                            ],
                            if (routeStopError != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                routeStopError!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ],
                          ],
                        ],
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: saving
                              ? null
                              : () async {
                                  final selected = await showDatePicker(
                                    context: context,
                                    initialDate:
                                        employmentStartedOn ?? DateTime.now(),
                                    firstDate: DateTime(2000),
                                    lastDate: DateTime(
                                      DateTime.now().year + 10,
                                      12,
                                      31,
                                    ),
                                  );
                                  if (selected != null) {
                                    setState(
                                      () => employmentStartedOn = selected,
                                    );
                                  }
                                },
                          icon: const Icon(Icons.event_available_outlined),
                          label: Text(
                            employmentStartedOn == null
                                ? S.of(context).m155
                                : S
                                      .of(context)
                                      .m156(_displayDate(employmentStartedOn!)),
                          ),
                        ),
                        if (employmentStartedOn != null)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: saving
                                  ? null
                                  : () => setState(
                                      () => employmentStartedOn = null,
                                    ),
                              child: Text(S.of(context).m157),
                            ),
                          ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: phone,
                                keyboardType: TextInputType.phone,
                                decoration: InputDecoration(
                                  labelText: S.of(context).m158,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: city,
                                decoration: InputDecoration(
                                  labelText: S.of(context).m46,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: address,
                          decoration: InputDecoration(
                            labelText: S.of(context).m159,
                          ),
                        ),
                        if (editing) ...[
                          const SizedBox(height: 12),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(S.of(context).m160),
                            value: active,
                            onChanged: (value) =>
                                setState(() => active = value),
                          ),
                        ],
                        if (widget.controller.error != null &&
                            saving == false) ...[
                          const SizedBox(height: 12),
                          Text(
                            widget.controller.error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        if (!mobile) footer,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (mobile) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: footer,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> _showRoleDialog(
  BuildContext context,
  AppController controller,
) async => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _RoleDialog(controller: controller),
);

Future<void> _deleteRole(
  BuildContext pageContext,
  AppController controller,
  RoleDefinition role,
) async {
  final confirmed = await showDialog<bool>(
    context: pageContext,
    builder: (dialogContext) => AdminDialog(
      title: Text(S.current.m161),
      content: Text(S.current.m162(role.name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(S.current.m62),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(dialogContext).colorScheme.error,
          ),
          child: Text(S.current.m59),
        ),
      ],
    ),
  );
  if (confirmed != true || !pageContext.mounted) return;
  final deleted = await controller.deleteRole(role);
  if (!pageContext.mounted) return;
  ScaffoldMessenger.of(pageContext).showSnackBar(
    SnackBar(
      content: Text(
        deleted ? S.current.m163 : controller.error ?? S.current.m164,
      ),
    ),
  );
}

Future<void> _deleteWorkplace(
  BuildContext pageContext,
  AppController controller,
  Workplace workplace,
) async {
  final confirmed = await showDialog<bool>(
    context: pageContext,
    builder: (dialogContext) => AdminDialog(
      title: Text(S.current.m165),
      content: Text(S.current.m166(workplace.name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(S.current.m62),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(dialogContext).colorScheme.error,
          ),
          child: Text(S.current.m59),
        ),
      ],
    ),
  );
  if (confirmed != true || !pageContext.mounted) return;
  final deleted = await controller.deleteWorkplace(workplace);
  if (!pageContext.mounted) return;
  ScaffoldMessenger.of(pageContext).showSnackBar(
    SnackBar(
      content: Text(
        deleted ? S.current.m167 : controller.error ?? S.current.m168,
      ),
    ),
  );
}

class _RoleDialog extends StatefulWidget {
  const _RoleDialog({required this.controller});

  final AppController controller;

  @override
  State<_RoleDialog> createState() => _RoleDialogState();
}

class _RoleDialogState extends State<_RoleDialog> {
  final formKey = GlobalKey<FormState>();
  final field = TextEditingController();
  bool saving = false;

  @override
  void dispose() {
    field.dispose();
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
    final success = await widget.controller.createRole(field.text.trim());
    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
    } else {
      setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AdminDialog(
    title: Text(S.of(context).m68),
    content: Form(
      key: formKey,
      child: TextFormField(
        key: const ValueKey('new-role-name'),
        controller: field,
        autofocus: true,
        decoration: InputDecoration(
          labelText: S.of(context).m169,
          errorText: saving ? null : widget.controller.error,
        ),
        validator: (value) =>
            (value ?? '').trim().length < 2 ? S.of(context).m170 : null,
        onFieldSubmitted: saving ? null : (_) => save(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : close,
        child: Text(S.of(context).m62),
      ),
      FilledButton(
        key: const ValueKey('new-role-save'),
        onPressed: saving ? null : save,
        child: Text(saving ? S.of(context).m171 : S.of(context).m103),
      ),
    ],
  );
}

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
              autofocus: true,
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

String? _isoDate(DateTime? value) => value == null
    ? null
    : '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String _displayDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year}';

String _roleName(String slug) => switch (slug) {
  'super_admin' => S.current.chiefAdministrator,
  'admin' => S.current.m176,
  'driver' => S.current.m177,
  'worker' => S.current.m178,
  _ => slug,
};

Color _roleColor(AccountKind kind) => switch (kind) {
  AccountKind.admin => const Color(0xFF6D28D9),
  AccountKind.driver => const Color(0xFF0F766E),
  AccountKind.worker => const Color(0xFF2563EB),
};
