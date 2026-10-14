import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';
import '../widgets/app_dialog.dart';
import '../widgets/theme/surface_theme.dart';
import 'notification_messages.dart';
import 'notifications_controller.dart';

class NotificationsBell extends StatelessWidget {
  const NotificationsBell({
    super.key,
    required this.controller,
    required this.onPressed,
  });
  final NotificationsController controller;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => IconButton(
      key: const ValueKey('notifications-bell'),
      tooltip: S.of(context).notificationsTitle,
      onPressed: onPressed,
      icon: Badge(
        key: const ValueKey('notifications-unread-badge'),
        isLabelVisible: controller.unreadCount > 0,
        backgroundColor: Theme.of(context).colorScheme.error,
        child: const Icon(Icons.notifications_outlined),
      ),
    ),
  );
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, required this.controller});
  final NotificationsController controller;
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  bool _marking = false;
  bool _confirmingClear = false;

  Future<void> _clearInbox() async {
    final controller = widget.controller;
    final throughId = controller.latestId;
    final userId = controller.userId;
    if (throughId == null || userId == null || _confirmingClear) return;
    setState(() => _confirmingClear = true);
    final s = S.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: Text(s.notificationsClearAll),
        icon: Icons.delete_sweep_outlined,
        content: Text(s.notificationsClearConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(s.m62),
          ),
          FilledButton(
            key: const ValueKey('notifications-clear-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(s.notificationsClearAll),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() => _confirmingClear = false);
    if (confirmed != true || controller.userId != userId) return;
    final cleared = await controller.clearInbox(throughId);
    if (mounted && !cleared && controller.userId == userId) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.of(context).notificationsClearFailed)),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_sessionChanged);
    // The home-page bell also listens to this controller. Do not rebuild that
    // sibling while the notification route is being mounted.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.refresh();
    });
  }

  void _sessionChanged() {
    if (!widget.controller.signedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: compactSurfaceTheme(Theme.of(context)),
    child: Builder(
      builder: (context) {
        final s = S.of(context);
        final colors = Theme.of(context).colorScheme;
        final controller = widget.controller;
        return ListenableBuilder(
          listenable: controller,
          builder: (context, _) => Scaffold(
            appBar: AppBar(
              // Same size as the other pages opened from home, such as
              // the shift history.
              title: Text(
                s.notificationsTitle,
                style: const TextStyle(fontSize: 18),
              ),
              actions: [
                if (controller.items.isNotEmpty)
                  IconButton(
                    key: const ValueKey('notifications-clear'),
                    tooltip: s.notificationsClearAll,
                    onPressed:
                        controller.loading ||
                            controller.clearing ||
                            _marking ||
                            _confirmingClear
                        ? null
                        : _clearInbox,
                    icon: const Icon(Icons.delete_sweep_outlined),
                  ),
                const SizedBox(width: 8),
              ],
            ),
            body: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: RefreshIndicator(
                    onRefresh: controller.refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        if (controller.unreadCount > 0)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              icon: const Icon(Icons.done_all),
                              label: Text(s.notificationsReadAll),
                              onPressed:
                                  _marking ||
                                      controller.loading ||
                                      controller.clearing
                                  ? null
                                  : () async {
                                      setState(() => _marking = true);
                                      await controller.markAllRead();
                                      if (mounted) {
                                        setState(() => _marking = false);
                                      }
                                    },
                            ),
                          ),
                        if (controller.failed)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.cloud_off_outlined,
                              color: colors.error,
                            ),
                            title: Text(s.notificationsFailed),
                            trailing: IconButton(
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).refreshIndicatorSemanticLabel,
                              onPressed: controller.loading
                                  ? null
                                  : controller.refresh,
                              icon: const Icon(Icons.refresh),
                            ),
                          ),
                        if (controller.loading || controller.clearing)
                          const LinearProgressIndicator(minHeight: 2),
                        if (controller.items.isEmpty &&
                            !controller.loading &&
                            !controller.failed)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 56,
                              horizontal: 16,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.notifications_none_rounded,
                                  size: 48,
                                  color: colors.primary,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  s.notificationsEmpty,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  s.notificationsEmptyHint,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 12),
                        for (final item in controller.items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Material(
                              color: item.unread
                                  ? colors.primaryContainer.withValues(
                                      alpha: .35,
                                    )
                                  : colors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(16),
                              clipBehavior: Clip.antiAlias,
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: colors.surface,
                                  foregroundColor: colors.primary,
                                  child: Icon(_eventIcon(item.kind), size: 22),
                                ),
                                title: Text(
                                  notificationTitle(s, item.kind),
                                  style: TextStyle(
                                    fontWeight: item.unread
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (notificationMessage(
                                        s,
                                        item,
                                      ).isNotEmpty)
                                        Text(
                                          notificationMessage(s, item),
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      if (item.subject?.isNotEmpty ?? false)
                                        Text(item.subject!),
                                      Text(
                                        '${MaterialLocalizations.of(context).formatMediumDate(item.createdAt.toLocal())} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(item.createdAt.toLocal()))}',
                                      ),
                                    ],
                                  ),
                                ),
                                trailing: item.unread
                                    ? Tooltip(
                                        message: s.notificationsUnread,
                                        child: Icon(
                                          Icons.circle,
                                          size: 8,
                                          color: colors.primary,
                                        ),
                                      )
                                    : null,
                                onTap: controller.clearing
                                    ? null
                                    : () async {
                                        final userId = controller.userId;
                                        await controller.markRead(item);
                                        if (userId == null ||
                                            controller.userId != userId ||
                                            !context.mounted) {
                                          return;
                                        }
                                        if (item.kind == 'admin_announcement' &&
                                            context.mounted) {
                                          await showDialog<void>(
                                            context: context,
                                            builder: (dialogContext) => AppDialog(
                                              title: Text(
                                                s.announcementNotificationTitle,
                                              ),
                                              icon: Icons.campaign_outlined,
                                              content: SingleChildScrollView(
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    if (item
                                                            .subject
                                                            ?.isNotEmpty ??
                                                        false)
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets.only(
                                                              bottom: 12,
                                                            ),
                                                        child: Text(
                                                          item.subject!,
                                                          style:
                                                              Theme.of(context)
                                                                  .textTheme
                                                                  .labelLarge,
                                                        ),
                                                      ),
                                                    SelectableText(
                                                      item.message ??
                                                          s.notificationBody,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                        dialogContext,
                                                      ),
                                                  child: Text(
                                                    MaterialLocalizations.of(
                                                      context,
                                                    ).closeButtonLabel,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                          return;
                                        }
                                        if (context.mounted) {
                                          Navigator.of(context).pop(item.kind);
                                        }
                                      },
                              ),
                            ),
                          ),
                        if (controller.nextBefore != null)
                          TextButton(
                            onPressed: controller.loading
                                ? null
                                : () => controller.refresh(more: true),
                            child: Text(s.notificationsMore),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

IconData _eventIcon(String kind) {
  if (kind == 'admin_announcement') return Icons.campaign_outlined;
  if (kind.startsWith('advance_') ||
      kind.startsWith('salary_') ||
      kind.contains('pay')) {
    return Icons.account_balance_wallet_outlined;
  }
  if (kind.startsWith('trip_') ||
      kind == 'transport_changed' ||
      kind == 'stop_changed') {
    return Icons.directions_bus_outlined;
  }
  if (kind.startsWith('extra_') ||
      kind.startsWith('overtime_') ||
      kind == 'schedule_changed') {
    return Icons.event_note_outlined;
  }
  if (kind.startsWith('account_') ||
      kind == 'password_changed' ||
      kind == 'role_changed') {
    return Icons.person_outline;
  }
  return Icons.notifications_outlined;
}
