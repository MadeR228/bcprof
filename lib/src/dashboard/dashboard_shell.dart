import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../localization/app_localizations.dart';
import '../models/models.dart';
import '../models/transport_models.dart';
import '../notifications/notifications_page.dart';
import '../pages/admin/admin_announcements_page.dart';
import '../pages/admin/admin_overview_page.dart';
import '../pages/admin/admin_pages.dart';
import '../pages/admin/admin_shift_pages.dart';
import '../pages/admin/admin_tracking_page.dart';
import '../pages/admin/admin_transport_page.dart';
import '../pages/operational_pages.dart';
import '../pages/requests_page.dart';
import '../pages/settings.dart';
import '../pages/team_directory_page.dart';
import '../widgets/admin/admin_mobile.dart';
import '../widgets/bc_logo.dart';
import '../widgets/employee/employee_mobile.dart';
import '../widgets/floating_mobile_navigation.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int index = 0;
  AccountKind? _visibleExperienceKind;
  bool _notificationsOpen = false;
  bool _announcementsOpen = false;
  bool _workerRequestsVisible = false;
  DriverAssignment? _driverPeopleTrip;
  List<TransportPassenger>? _driverTripPassengers;
  bool? _sidebarExpanded;
  late final void Function(String) _notificationTapHandler;

  @override
  void initState() {
    super.initState();
    _notificationTapHandler = (userId) {
      widget.controller.notifications.device.pendingTapUserId = null;
      if (mounted && widget.controller.currentUser?.id == userId) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openNotifications();
        });
      }
    };
    final device = widget.controller.notifications.device;
    device.onTap = _notificationTapHandler;
    if (device.pendingTapUserId != null) {
      _notificationTapHandler(device.pendingTapUserId!);
    }
  }

  @override
  void dispose() {
    final device = widget.controller.notifications.device;
    if (device.onTap == _notificationTapHandler) device.onTap = null;
    super.dispose();
  }

  Future<void> _openNotifications() async {
    if (_notificationsOpen) return;
    _notificationsOpen = true;
    final kind = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) =>
            NotificationsPage(controller: widget.controller.notifications),
      ),
    );
    _notificationsOpen = false;
    if (!mounted || kind == null || widget.controller.currentUser == null) {
      return;
    }
    final experience = widget.controller.activeExperienceKind;
    final isRequest =
        kind.startsWith('advance_') ||
        kind.startsWith('extra_') ||
        kind.startsWith('sick_leave_') ||
        kind.startsWith('overtime_request_');
    final isTransport =
        kind.startsWith('trip_') ||
        kind == 'transport_changed' ||
        kind == 'stop_changed';
    final isAccount =
        kind.startsWith('account_') ||
        kind == 'password_changed' ||
        kind == 'role_changed';
    if (experience == AccountKind.worker && isRequest) {
      await _openWorkerRequests();
      return;
    }
    // A page is found by what it is, not by its number: the menu has gained
    // and lost pages, and a number written here goes on pointing at whatever
    // took its place - requests once opened the settings.
    final destinations = _destinations(experience, S.of(context));
    int page(IconData icon) {
      final found = destinations.indexWhere((item) => item.icon == icon);
      return found < 0 ? 0 : found;
    }

    setState(() {
      index = switch (experience) {
        AccountKind.admin =>
          isRequest
              ? page(Icons.inbox_outlined)
              : isTransport
              ? page(Icons.directions_bus_outlined)
              : isAccount
              ? page(Icons.groups_outlined)
              : kind == 'workplace_changed'
              ? page(Icons.tune_outlined)
              : page(Icons.event_repeat_outlined),
        AccountKind.driver =>
          isRequest
              ? page(Icons.inbox_outlined)
              : isAccount
              ? page(Icons.settings_outlined)
              : 0,
        AccountKind.worker =>
          isTransport
              ? page(Icons.directions_bus_outlined)
              : isAccount
              ? page(Icons.settings_outlined)
              : 0,
      };
    });
    widget.controller.refreshLiveData();
  }

  Future<void> _openWorkerRequests() async {
    if (_workerRequestsVisible && index == 0) return;
    setState(() {
      index = 0;
      _workerRequestsVisible = true;
    });
    await widget.controller.refreshRequests();
  }

  void _selectEmployeeDestination(int value) {
    setState(() {
      index = value;
      _workerRequestsVisible = false;
      if (widget.controller.activeExperienceKind == AccountKind.driver &&
          value == 1) {
        _driverPeopleTrip = null;
        _driverTripPassengers = null;
      }
    });
  }

  void _showDriverPassengers(
    DriverAssignment trip,
    List<TransportPassenger> passengers,
  ) {
    setState(() {
      _driverPeopleTrip = trip;
      _driverTripPassengers = passengers;
      index = 1;
    });
  }

  Widget get _mobileNotifications => NotificationsBell(
    controller: widget.controller.notifications,
    onPressed: _openNotifications,
  );

  Future<void> _openAnnouncements() async {
    if (_announcementsOpen ||
        widget.controller.activeExperienceKind != AccountKind.admin) {
      return;
    }
    _announcementsOpen = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => AdminAnnouncementsPage(controller: widget.controller),
        ),
      );
    } finally {
      _announcementsOpen = false;
    }
  }

  Widget get _announcementsButton => IconButton(
    key: const ValueKey('announcements-compose'),
    tooltip: S.of(context).announcementCompose,
    onPressed: _openAnnouncements,
    icon: const Icon(Icons.campaign_outlined),
  );

  void _selectAdminDestination(int value) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => index = value);
  }

  // Counted by the server: the requests themselves are read a page at a time.
  int get _pendingRequestCount => widget.controller.requestCounts.pending;

  Widget _adminNavigationIcon(
    int destination,
    IconData icon, {
    bool selected = false,
  }) => FloatingNavigationIcon(
    icon: icon,
    selected: selected,
    showBadge: destination == 0 && _pendingRequestCount > 0,
  );

  List<_Destination> _destinations(AccountKind kind, S l10n) => switch (kind) {
    AccountKind.admin => [
      _Destination(l10n.overview, Icons.dashboard_outlined, Icons.dashboard),
      _Destination(l10n.employees, Icons.groups_outlined, Icons.groups),
      _Destination(l10n.directories, Icons.tune_outlined, Icons.tune),
      _Destination(
        l10n.shifts,
        Icons.event_repeat_outlined,
        Icons.event_repeat,
      ),
      _Destination(
        l10n.transport,
        Icons.directions_bus_outlined,
        Icons.directions_bus,
      ),
      _Destination(l10n.map, Icons.map_outlined, Icons.map),
      _Destination(
        l10n.adminRequests,
        Icons.inbox_outlined,
        Icons.inbox_rounded,
      ),
      _Destination(l10n.settings, Icons.settings_outlined, Icons.settings),
    ],
    AccountKind.driver => [
      _Destination(l10n.route, Icons.route_outlined, Icons.route),
      _Destination(l10n.people, Icons.people_outline, Icons.people),
      _Destination(l10n.requestsNav, Icons.inbox_outlined, Icons.inbox_rounded),
      _Destination(l10n.settings, Icons.settings_outlined, Icons.settings),
    ],
    AccountKind.worker => [
      _Destination(l10n.home, Icons.home_outlined, Icons.home),
      _Destination(
        l10n.commute,
        Icons.directions_bus_outlined,
        Icons.directions_bus,
      ),
      _Destination(l10n.team, Icons.people_outline, Icons.people),
      _Destination(l10n.settings, Icons.settings_outlined, Icons.settings),
    ],
  };

  List<Widget> _pages(AccountKind kind) => switch (kind) {
    AccountKind.admin => [
      AdminOverviewPage(
        controller: widget.controller,
        mobileHeaderAction: Row(
          mainAxisSize: MainAxisSize.min,
          children: [_announcementsButton, _mobileNotifications],
        ),
        onNavigate: _selectAdminDestination,
      ),
      AdminUsersPage(controller: widget.controller),
      AdminDirectoriesPage(controller: widget.controller),
      AdminShiftsPage(controller: widget.controller),
      AdminTransportPage(controller: widget.controller),
      AdminTrackingPage(controller: widget.controller),
      AdminRequestsPage(controller: widget.controller),
      SettingsPage(controller: widget.controller),
    ],
    AccountKind.driver => [
      DriverRoutePage(
        controller: widget.controller,
        mobileHeaderAction: _mobileNotifications,
        onShowPassengers: _showDriverPassengers,
      ),
      TeamDirectoryPage(
        controller: widget.controller,
        driverView: true,
        selectedTrip: _driverPeopleTrip,
        tripPassengers: _driverTripPassengers,
      ),
      MyRequestsPage(controller: widget.controller),
      SettingsPage(controller: widget.controller),
    ],
    AccountKind.worker => [
      IndexedStack(
        index: _workerRequestsVisible ? 1 : 0,
        children: [
          WorkerHomePage(
            user: widget.controller.currentUser!,
            controller: widget.controller,
            mobileHeaderAction: _mobileNotifications,
            onRequests: _openWorkerRequests,
          ),
          MyRequestsPage(
            controller: widget.controller,
            onBack: () => setState(() => _workerRequestsVisible = false),
          ),
        ],
      ),
      TransportPage(controller: widget.controller),
      TeamDirectoryPage(controller: widget.controller),
      SettingsPage(controller: widget.controller),
    ],
  };

  NavigationBar _mobileAdminNavigation(
    BuildContext context,
    List<_Destination> destinations,
  ) {
    const primary = [0, 1, 3, -1];
    return NavigationBar(
      labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
      selectedIndex: primary.contains(index) ? primary.indexOf(index) : 3,
      onDestinationSelected: (value) async {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        if (primary[value] != -1) {
          _selectAdminDestination(primary[value]);
          return;
        }
        final l10n = S.of(context);
        final pending = _pendingRequestCount;
        AdminMoreEntry entry(int i, String hint) => AdminMoreEntry(
          index: i,
          icon: destinations[i].icon,
          label: destinations[i].label,
          hint: hint,
        );
        // No title or close button: the sheet is dismissed by dragging it
        // down or tapping outside.
        final chosen = await showModalBottomSheet<int>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          builder: (sheetContext) => SafeArea(
            key: const ValueKey('admin-more-menu'),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * .85,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: AdminMoreMenu(
                  requests: entry(
                    6,
                    pending > 0
                        ? l10n.adminMoreRequestsPending
                        : l10n.adminMoreRequestsNone,
                  ),
                  pendingRequests: pending,
                  sections: [
                    entry(2, l10n.adminMoreDirectoriesHint),
                    entry(4, l10n.adminMoreTransportHint),
                    entry(5, l10n.adminMoreMapHint),
                    entry(7, l10n.adminMoreSettingsHint),
                  ],
                  selectedIndex: index,
                  onSelected: (i) => Navigator.pop(sheetContext, i),
                ),
              ),
            ),
          ),
        );
        if (chosen != null && mounted) _selectAdminDestination(chosen);
      },
      destinations: [
        for (final i in primary)
          if (i == -1)
            NavigationDestination(
              key: const ValueKey('admin-nav-more'),
              icon: const FloatingNavigationIcon(icon: Icons.more_horiz),
              selectedIcon: const FloatingNavigationIcon(
                icon: Icons.more_horiz,
                selected: true,
              ),
              label: S.of(context).m628,
            )
          else
            NavigationDestination(
              key: ValueKey('admin-nav-$i'),
              icon: _adminNavigationIcon(i, destinations[i].icon),
              selectedIcon: _adminNavigationIcon(
                i,
                destinations[i].selectedIcon,
                selected: true,
              ),
              label: destinations[i].label,
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.controller.activeExperienceKind;
    if (_visibleExperienceKind != kind) {
      _visibleExperienceKind = kind;
      index = 0;
      _workerRequestsVisible = false;
    }
    if (widget.controller.experienceLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final l10n = S.of(context);
    final destinations = _destinations(kind, l10n);
    final pages = _pages(kind);

    final layout = LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 720;
        final railDestinations = kind == AccountKind.worker
            ? [
                ...destinations.take(3),
                _Destination(
                  l10n.requestsNav,
                  Icons.inbox_outlined,
                  Icons.inbox_rounded,
                ),
                destinations[3],
              ]
            : destinations;
        final railIndex = kind == AccountKind.worker
            ? (index == 0 && _workerRequestsVisible
                  ? 3
                  : index == 3
                  ? 4
                  : index)
            : index;
        final extended = _sidebarExpanded ?? constraints.maxWidth >= 1180;
        if (compact) {
          final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
          if (kind != AccountKind.admin) {
            return EmployeeMobileChrome(
              navigate: _selectEmployeeDestination,
              child: Builder(
                builder: (context) => Scaffold(
                  extendBody: true,
                  body: SafeArea(
                    bottom: false,
                    child: IndexedStack(index: index, children: pages),
                  ),
                  bottomNavigationBar: keyboardVisible
                      ? null
                      : FloatingMobileNavigation(
                          child: NavigationBar(
                            labelBehavior:
                                NavigationDestinationLabelBehavior.alwaysHide,
                            selectedIndex: index,
                            onDestinationSelected: _selectEmployeeDestination,
                            destinations: [
                              for (final destination in destinations)
                                NavigationDestination(
                                  icon: FloatingNavigationIcon(
                                    icon: destination.icon,
                                  ),
                                  selectedIcon: FloatingNavigationIcon(
                                    icon: destination.selectedIcon,
                                    selected: true,
                                  ),
                                  label: destination.label,
                                ),
                            ],
                          ),
                        ),
                ),
              ),
            );
          }
          return AdminMobileChrome(
            navigate: _selectAdminDestination,
            child: Builder(
              builder: (context) => Scaffold(
                extendBody: true,
                body: SafeArea(
                  bottom: false,
                  child: IndexedStack(index: index, children: pages),
                ),
                bottomNavigationBar: keyboardVisible
                    ? null
                    : FloatingMobileNavigation(
                        child: _mobileAdminNavigation(context, destinations),
                      ),
              ),
            ),
          );
        }

        return Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SafeArea(
                right: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                  child: _DashboardSidebar(
                    extended: extended,
                    destinations: railDestinations,
                    selectedIndex: railIndex,
                    pendingRequestCount: kind == AccountKind.admin
                        ? _pendingRequestCount
                        : 0,
                    onSelected: (value) {
                      if (kind == AccountKind.worker && value == 3) {
                        _openWorkerRequests();
                      } else if (kind == AccountKind.admin) {
                        _selectAdminDestination(value);
                      } else {
                        _selectEmployeeDestination(
                          kind == AccountKind.worker && value == 4 ? 3 : value,
                        );
                      }
                    },
                    onToggle: () =>
                        setState(() => _sidebarExpanded = !extended),
                    accountMenu: _AccountMenu(controller: widget.controller),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                        child: Row(
                          key: const ValueKey('dashboard-top-actions'),
                          children: [
                            Icon(
                              Icons.today_outlined,
                              size: 16,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                MaterialLocalizations.of(
                                  context,
                                ).formatFullDate(DateTime.now()),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .outlineVariant
                                      .withValues(alpha: .5),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (kind == AccountKind.admin && index == 0)
                                    _announcementsButton,
                                  NotificationsBell(
                                    controller: widget.controller.notifications,
                                    onPressed: _openNotifications,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: IndexedStack(index: index, children: pages),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
    return PopScope(
      canPop:
          kind != AccountKind.worker || !_workerRequestsVisible || index != 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && mounted) setState(() => _workerRequestsVisible = false);
      },
      child: kind == AccountKind.admin
          ? Theme(data: adminPanelTheme(Theme.of(context)), child: layout)
          : layout,
    );
  }
}

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final user = controller.currentUser!;
    final l10n = S.of(context);
    final theme = Theme.of(context);
    final avatar = controller.avatarBytes;
    final role =
        controller.activeExperienceKind == AccountKind.admin &&
            user.isSuperAdmin
        ? l10n.chiefAdministrator
        : _roleLabel(controller.activeExperienceKind, l10n);
    return PopupMenuButton<String>(
      key: const ValueKey('dashboard-account-menu'),
      tooltip: l10n.accountMenu,
      position: PopupMenuPosition.over,
      constraints: const BoxConstraints(minWidth: 288, maxWidth: 320),
      menuPadding: const EdgeInsets.all(8),
      elevation: 10,
      color: theme.colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black.withValues(alpha: .18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
      ),
      onSelected: (value) async {
        if (value == 'logout') {
          await controller.logout();
          return;
        }
        if (!value.startsWith('experience:')) return;
        final rawKind = value.substring('experience:'.length);
        final kind = AccountKind.values
            .where((item) => item.name == rawKind)
            .firstOrNull;
        if (kind != null) {
          await controller.setActiveExperienceKind(kind);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          padding: EdgeInsets.zero,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: .45),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 23,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      foregroundColor: theme.colorScheme.onPrimaryContainer,
                      backgroundImage: avatar == null
                          ? null
                          : MemoryImage(avatar),
                      child: avatar == null
                          ? Text(user.initials.isEmpty ? 'BC' : user.initials)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface.withValues(
                                alpha: .75,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              role,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (controller.availableExperienceKinds.length > 1) ...[
          PopupMenuItem(
            enabled: false,
            height: 36,
            child: Text(l10n.m421, style: theme.textTheme.labelSmall),
          ),
          for (final kind in controller.availableExperienceKinds)
            PopupMenuItem(
              value: 'experience:${kind.name}',
              height: 52,
              child: _AccountMenuAction(
                icon: switch (kind) {
                  AccountKind.admin => Icons.admin_panel_settings_outlined,
                  AccountKind.driver => Icons.directions_bus_outlined,
                  AccountKind.worker => Icons.badge_outlined,
                },
                label: _roleLabel(kind, l10n),
                selected: controller.activeExperienceKind == kind,
              ),
            ),
        ],
        const PopupMenuDivider(height: 16),
        PopupMenuItem(
          value: 'logout',
          height: 52,
          child: _AccountMenuAction(
            icon: Icons.logout_rounded,
            label: l10n.logout,
            color: theme.colorScheme.error,
          ),
        ),
      ],
      child: Padding(
        // Always laid out whole: the folded panel covers all but the
        // picture.
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.primaryContainer,
              foregroundColor: theme.colorScheme.onPrimaryContainer,
              backgroundImage: avatar == null ? null : MemoryImage(avatar),
              child: avatar == null
                  ? Text(
                      user.initials.isEmpty ? 'BC' : user.initials,
                      style: theme.textTheme.labelMedium,
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    user.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    role,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.unfold_more_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}

class _AccountMenuAction extends StatelessWidget {
  const _AccountMenuAction({
    required this.icon,
    required this.label,
    this.color,
    this.selected = false,
  });
  final IconData icon;
  final String label;
  final Color? color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground =
        color ??
        (selected ? theme.colorScheme.primary : theme.colorScheme.onSurface);
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: foreground.withValues(alpha: .07),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: foreground),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(color: foreground),
          ),
        ),
        if (selected) Icon(Icons.check_rounded, size: 18, color: foreground),
      ],
    );
  }
}

class _DashboardSidebar extends StatelessWidget {
  const _DashboardSidebar({
    required this.extended,
    required this.destinations,
    required this.selectedIndex,
    required this.pendingRequestCount,
    required this.onSelected,
    required this.onToggle,
    required this.accountMenu,
  });

  final bool extended;
  final List<_Destination> destinations;
  final int selectedIndex, pendingRequestCount;
  final ValueChanged<int> onSelected;
  final VoidCallback onToggle;
  final Widget accountMenu;

  // The panel itself moves between its two widths, and everything in it
  // moves with it: the icons slide to their places while the words beside
  // them are uncovered, instead of one layout replacing the other at once.
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: extended ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 320),
    curve: Curves.easeInOutCubic,
    builder: (context, open, _) => _panel(context, open),
  );

  /// The panel [open] of the way from folded (0) to full width (1).
  Widget _panel(BuildContext context, double open) {
    final colors = Theme.of(context).colorScheme;
    final s = S.of(context);
    double between(double folded, double full) =>
        folded + (full - folded) * open;
    return SizedBox(
      width: between(76, 240),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: colors.outlineVariant.withValues(alpha: .45)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(between(21, 18), 20, 0, 18),
              child: _Uncovered(
                shown: between(34, 204),
                width: 204,
                child: const Align(
                  alignment: Alignment.centerLeft,
                  child: BcLogo(size: 34),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                key: const ValueKey('web-navigation'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                children: [
                  for (var i = 0; i < destinations.length; i++)
                    _SidebarDestination(
                      key: ValueKey('web-nav-$i'),
                      destination: destinations[i],
                      selected: selectedIndex == i,
                      extended: extended,
                      open: open,
                      // The count of waiting requests stands by the
                      // page of requests, wherever it is in the list.
                      badgeCount: destinations[i].icon == Icons.inbox_outlined
                          ? pendingRequestCount
                          : 0,
                      onTap: () => onSelected(i),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Tooltip(
                    message: extended ? '' : s.expandSidebar,
                    child: Semantics(
                      button: true,
                      label: extended ? null : s.expandSidebar,
                      child: InkWell(
                        key: const ValueKey('sidebar-toggle'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: onToggle,
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: between(18, 12),
                            top: 10,
                            bottom: 10,
                          ),
                          child: Row(
                            children: [
                              // The arrows turn to point the way the
                              // panel goes next.
                              Transform.rotate(
                                angle: 3.141592653589793 * (1 - open),
                                child: Icon(
                                  Icons.keyboard_double_arrow_left_rounded,
                                  size: 20,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              _Uncovered(
                                shown: between(0, 176),
                                width: 176,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: Text(
                                    s.collapseSidebar,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Divider(
                    height: 16,
                    color: colors.outlineVariant.withValues(alpha: .5),
                  ),
                  Padding(
                    padding: EdgeInsets.only(left: between(6, 0)),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _Uncovered(
                        shown: between(44, 220),
                        width: 220,
                        child: accountMenu,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows the left [shown] pixels of a [child] that is laid out [width]
/// wide: what stands further right is covered until there is room for it,
/// so nothing in it moves or wraps while the room grows.
class _Uncovered extends StatelessWidget {
  const _Uncovered({
    required this.shown,
    required this.width,
    required this.child,
  });

  final double shown, width;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: shown,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: SizedBox(width: width, child: child),
    ),
  );
}

class _SidebarDestination extends StatelessWidget {
  const _SidebarDestination({
    super.key,
    required this.destination,
    required this.extended,
    required this.open,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });
  final _Destination destination;
  final bool extended, selected;

  /// How far the panel is from folded (0) to full width (1).
  final double open;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = selected ? colors.primary : colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Tooltip(
        message: destination.label,
        excludeFromSemantics: true,
        child: Semantics(
          selected: selected,
          button: true,
          label: extended ? null : destination.label,
          child: Material(
            color: selected
                ? colors.primaryContainer.withValues(alpha: .65)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                // The icon stands in the middle of the folded panel and
                // slides to the edge as the panel opens.
                padding: EdgeInsets.only(
                  left: 17 - 5 * open,
                  top: 13,
                  bottom: 13,
                ),
                child: Row(
                  children: [
                    Badge(
                      isLabelVisible: !extended && badgeCount > 0,
                      child: Icon(
                        selected ? destination.selectedIcon : destination.icon,
                        color: color,
                        size: 22,
                      ),
                    ),
                    _Uncovered(
                      shown: 174 * open,
                      width: 174,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                destination.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: color,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (extended && badgeCount > 0) ...[
                              const SizedBox(width: 6),
                              Badge.count(count: badgeCount),
                            ],
                          ],
                        ),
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
}

String _roleLabel(AccountKind kind, S l10n) => switch (kind) {
  AccountKind.admin => l10n.administrator,
  AccountKind.driver => l10n.driver,
  AccountKind.worker => l10n.employee,
};
