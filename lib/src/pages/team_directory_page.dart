import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_controller.dart';
import '../localization/app_localizations.dart';
import '../models/directory_models.dart';
import '../models/transport_models.dart';
import '../widgets/debounce.dart';
import '../widgets/filters_dialog.dart';
import '../widgets/page_widgets.dart';
import '../widgets/pager.dart';
import '../widgets/when_visible.dart';

String _roleLabel(BuildContext context, DirectoryRole role) =>
    switch (role.code) {
      'super_admin' => S.of(context).chiefAdministrator,
      'admin' => S.of(context).m176,
      'driver' => S.of(context).m177,
      'worker' => S.of(context).m178,
      _ => role.name.isEmpty ? role.code : role.name,
    };

/// The account directory is supplied by `/api/directory`; it intentionally
/// contains contacts and operational grouping only, never credentials or pay.
class TeamDirectoryPage extends StatefulWidget {
  const TeamDirectoryPage({
    super.key,
    required this.controller,
    this.driverView = false,
    this.selectedTrip,
    this.tripPassengers,
  });

  final AppController controller;
  final bool driverView;
  final DriverAssignment? selectedTrip;
  final List<TransportPassenger>? tripPassengers;

  @override
  State<TeamDirectoryPage> createState() => _TeamDirectoryPageState();
}

class _TeamDirectoryPageState extends State<TeamDirectoryPage> {
  // Everybody, unless a driver came here for the passengers of one trip.
  late String filter = widget.selectedTrip != null ? 'trip' : 'all';
  final _searchController = TextEditingController();
  final _top = GlobalKey();
  String _query = '';
  late final _debounce = Debounce(widget.controller.searchDelay);
  // False until the server has answered for the chosen category, so people
  // read for another one are never shown as its answer. A search keeps the
  // people on screen while its answer is on the way.
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  @override
  void didUpdateWidget(covariant TeamDirectoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final tripChanged = oldWidget.selectedTrip?.id != widget.selectedTrip?.id;
    if (tripChanged) {
      filter = widget.selectedTrip == null ? 'all' : 'trip';
      _ready = false;
    }
    if (tripChanged ||
        (filter == 'trip' &&
            !listEquals(
              _passengerIds(oldWidget.tripPassengers),
              _passengerIds(widget.tripPassengers),
            ))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refresh();
      });
    }
  }

  @override
  void dispose() {
    _debounce.cancel();
    _searchController.dispose();
    super.dispose();
  }

  static List<String> _passengerIds(List<TransportPassenger>? passengers) => [
    for (final passenger in passengers ?? const <TransportPassenger>[])
      passenger.userId,
  ];

  /// The chosen category and the typed search as the server applies them.
  /// It narrows the list itself, so a page holds only people who are shown.
  DirectoryListQuery get _listQuery {
    final search = _query.trim();
    // A role can be typed by its translated name, which only the app knows.
    final matchRoles = [
      if (search.isNotEmpty)
        for (final code in const ['super_admin', 'admin', 'driver', 'worker'])
          if (_roleLabel(
            context,
            DirectoryRole(id: code, code: code, name: code),
          ).toLowerCase().contains(search.toLowerCase()))
            code,
    ];
    return DirectoryListQuery(
      search: search,
      matchRoles: matchRoles,
      userIds: filter == 'trip' ? _passengerIds(widget.tripPassengers) : null,
      passengerOnMyRoute: filter == 'passengers',
      role: switch (filter) {
        'workers' => 'worker',
        'drivers' => 'driver',
        // The chief administrator is one of them.
        'admins' => 'admin',
        _ => null,
      },
      sameShift: filter == 'shift',
      sameWorkplace: filter == 'workplace',
    );
  }

  /// Reads the list for the current category and search: its first page
  /// when either has changed, the page on screen otherwise.
  Future<void> _refresh() async {
    final controller = widget.controller;
    final loaded = await controller.loadDirectory(query: _listQuery);
    // An answer overtaken by a newer request leaves the page waiting for it.
    if (mounted &&
        !_ready &&
        (loaded ||
            controller.directoryError != null ||
            controller.token == null)) {
      setState(() => _ready = true);
    }
  }

  Future<void> _openPage(int page) async {
    await widget.controller.loadDirectory(page: page);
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

  void _setQuery(String value) {
    setState(() => _query = value);
    _debounce.run(_refresh);
  }

  void _setFilter(String value) {
    if (value == filter) return;
    setState(() {
      filter = value;
      _ready = false;
    });
    _refresh();
  }

  Future<void> _showFilters(List<ButtonSegment<String>> segments) async {
    FocusScope.of(context).unfocus();
    var selected = filter;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => FiltersDialog(
          id: 'team',
          onReset: () => update(() => selected = 'all'),
          onApply: () => Navigator.pop(dialogContext, selected),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final segment in segments)
                FilterChoiceTile(
                  key: ValueKey('team-filter-${segment.value}'),
                  icon: segment.icon,
                  label: segment.label!,
                  selected: selected == segment.value,
                  onTap: () => update(() => selected = segment.value),
                ),
            ],
          ),
        ),
      ),
    );
    if (result != null && mounted) _setFilter(result);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) => _page(context),
  );

  Widget _page(BuildContext context) {
    final s = S.of(context);
    final controller = widget.controller;
    final selectedTrip = widget.selectedTrip;
    // The page of the list on screen; another one is asked for by the pager.
    final people = _ready
        ? controller.directoryPeople
        : const <DirectoryPerson>[];
    final refreshing = controller.directoryLoading;
    // Everybody comes first: it is what the page opens with. Then the
    // reader's own circle, then the roles.
    final segments = [
      if (widget.driverView && selectedTrip != null)
        ButtonSegment(
          value: 'trip',
          label: Text(s.driverTripPassengers),
          icon: const Icon(Icons.directions_bus_outlined),
        ),
      ButtonSegment(
        value: 'all',
        label: Text(s.m599),
        icon: const Icon(Icons.people_outline),
      ),
      if (widget.driverView)
        ButtonSegment(
          value: 'passengers',
          label: Text(s.m598),
          icon: const Icon(Icons.groups_rounded),
        )
      else ...[
        ButtonSegment(
          value: 'shift',
          label: Text(s.m600),
          icon: const Icon(Icons.schedule_rounded),
        ),
        ButtonSegment(
          value: 'workplace',
          label: Text(s.m601),
          icon: const Icon(Icons.factory_outlined),
        ),
      ],
      ButtonSegment(
        value: 'workers',
        label: Text(s.m586),
        icon: const Icon(Icons.engineering_outlined),
      ),
      ButtonSegment(
        value: 'drivers',
        label: Text(s.m585),
        icon: const Icon(Icons.directions_bus_rounded),
      ),
      ButtonSegment(
        value: 'admins',
        label: Text(s.m588),
        icon: const Icon(Icons.admin_panel_settings_outlined),
      ),
    ];
    Widget card(DirectoryPerson person) => _DirectoryPersonCard(
      // A card belongs to its person: another person in the same place
      // starts with no photo requested.
      key: ValueKey('team-card-${person.id}'),
      person: person,
      controller: controller,
      driverView: widget.driverView,
      tripDirection: selectedTrip?.transportDirection,
      tripPassenger: filter == 'trip'
          ? widget.tripPassengers
                ?.where((item) => item.userId == person.id)
                .firstOrNull
          : null,
    );
    return PageLayout(
      title: widget.driverView ? s.m592 : s.m593,
      subtitle: widget.driverView ? s.m590 : s.m591,
      actions: [
        IconButton(
          tooltip: s.m594,
          onPressed: refreshing ? null : _refresh,
          icon: refreshing
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
        ),
      ],
      children: [
        if (widget.driverView && selectedTrip != null) ...[
          Card.filled(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.directions_bus_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedTrip.routeName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          s.driverTripPassengerSubtitle(
                            selectedTrip.serviceDate,
                            widget.tripPassengers?.length ?? 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _setFilter('all'),
                    child: Text(s.driverAllPeople),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          key: _top,
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('team-search'),
                controller: _searchController,
                onChanged: _setQuery,
                decoration: InputDecoration(
                  labelText: widget.driverView ? s.m595 : s.m596,
                  hintText: s.m597,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          key: const ValueKey('team-search-clear'),
                          tooltip: s.m230,
                          onPressed: () {
                            _searchController.clear();
                            _setQuery('');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            FiltersButton(
              id: 'team',
              activeCount: filter == 'all' ? 0 : 1,
              onPressed: () => _showFilters(segments),
            ),
          ],
        ),
        // A thin bar while the server answers; the people shown so far stay
        // in place until then.
        SizedBox(
          height: 18,
          child: _ready && refreshing
              ? const Center(
                  child: LinearProgressIndicator(
                    key: ValueKey('team-loading'),
                    minHeight: 2,
                  ),
                )
              : null,
        ),
        if (!_ready)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          )
        else if (controller.directoryError != null && people.isEmpty)
          _DirectoryFailure(
            message: controller.directoryError!,
            onRetry: refreshing ? null : _refresh,
          )
        else if (people.isEmpty && refreshing)
          const SizedBox.shrink()
        else if (people.isEmpty)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(20),
              leading: const Icon(Icons.person_search_outlined),
              title: Text(s.m602),
              subtitle: Text(s.m603),
            ),
          )
        else
          // The page being replaced is dimmed and cannot be acted on.
          IgnorePointer(
            ignoring: refreshing,
            child: AnimatedOpacity(
              opacity: refreshing ? .55 : 1,
              duration: const Duration(milliseconds: 150),
              child: MediaQuery.sizeOf(context).width >= 720
                  ? ResponsiveGrid(
                      minItemWidth: 340,
                      spacing: 12,
                      children: [for (final person in people) card(person)],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final person in people) ...[
                          card(person),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
            ),
          ),
        if (people.isNotEmpty && controller.directoryError != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    controller.directoryError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('team-retry'),
                  tooltip: s.m606,
                  onPressed: refreshing ? null : _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
          ),
        if (_ready && controller.directoryTotal > 0) ...[
          const SizedBox(height: 14),
          Pager(
            id: 'team',
            page: controller.directoryPage,
            pages: controller.directoryPages,
            total: controller.directoryTotal,
            loading: refreshing,
            onPage: _openPage,
          ),
        ],
      ],
    );
  }
}

class _DirectoryFailure extends StatelessWidget {
  const _DirectoryFailure({required this.message, required this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_off_outlined),
              SizedBox(width: 10),
              Text(S.of(context).m605),
            ],
          ),
          const SizedBox(height: 8),
          Text(message),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(S.of(context).m606),
          ),
        ],
      ),
    ),
  );
}

class _DirectoryPersonCard extends StatelessWidget {
  const _DirectoryPersonCard({
    super.key,
    required this.person,
    required this.controller,
    required this.driverView,
    this.tripDirection,
    this.tripPassenger,
  });

  final DirectoryPerson person;
  final AppController controller;
  final bool driverView;
  final String? tripDirection;
  final TransportPassenger? tripPassenger;

  String get _details {
    final work = person.workplaceName;
    final route = [
      person.routeCode,
      person.routeName,
    ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');
    return [
      work,
      route,
    ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');
  }

  String? get _shiftLabel {
    if (person.shiftsToday.isEmpty) return null;
    return person.shiftsToday
        .map((shift) => '${shift.name} ${shift.startTime}–${shift.endTime}')
        .join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final stopName = tripPassenger?.stopName?.trim();
    final stopLabel = stopName == null || stopName.isEmpty
        ? S.of(context).m493
        : stopName;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('team-person-${person.id}'),
        onTap: () => _showDirectoryProfile(
          context,
          person: person,
          controller: controller,
          driverView: driverView,
          tripPassenger: tripPassenger,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                key: ValueKey('team-avatar-${person.id}'),
                child: _DirectoryAvatar(
                  person: person,
                  controller: controller,
                  radius: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.fullName,
                      key: ValueKey('team-name-${person.id}'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (person.roles.isNotEmpty || _details.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (person.roles.isNotEmpty)
                            Flexible(
                              child: Text(
                                person.roles
                                    .map((role) => _roleLabel(context, role))
                                    .join(', '),
                                key: ValueKey('team-roles-${person.id}'),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                              ),
                            ),
                          if (person.roles.isNotEmpty && _details.isNotEmpty)
                            const SizedBox(width: 8),
                          if (_details.isNotEmpty)
                            Expanded(
                              child: Text(
                                _details,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (tripPassenger == null && _shiftLabel != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        _shiftLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    if (tripPassenger case final passenger?) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${passenger.requiredAt} · ${tripDirection == 'outbound' ? passenger.workplaceName : stopLabel} → ${tripDirection == 'outbound' ? stopLabel : passenger.workplaceName}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showDirectoryProfile(
  BuildContext context, {
  required DirectoryPerson person,
  required AppController controller,
  required bool driverView,
  TransportPassenger? tripPassenger,
}) {
  final sheet = _DirectoryProfileSheet(
    person: person,
    controller: controller,
    driverView: driverView,
    tripPassenger: tripPassenger,
  );
  if (MediaQuery.sizeOf(context).width >= 700) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 520,
          height: MediaQuery.sizeOf(context).height * 0.85,
          child: sheet,
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    clipBehavior: Clip.antiAlias,
    builder: (context) =>
        FractionallySizedBox(heightFactor: 0.92, child: sheet),
  );
}

class _DirectoryProfileSheet extends StatelessWidget {
  const _DirectoryProfileSheet({
    required this.person,
    required this.controller,
    required this.driverView,
    this.tripPassenger,
  });

  final DirectoryPerson person;
  final AppController controller;
  final bool driverView;
  final TransportPassenger? tripPassenger;

  Future<void> _open(BuildContext context, Uri uri) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // A device without a phone/mail application must keep the profile usable.
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(S.of(context).m607)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final phone = person.phone?.trim();
    final digits = phone?.replaceAll(RegExp(r'\D'), '') ?? '';
    final email = person.email?.trim();
    final stop = person.boardingStop;
    final address = [
      person.address,
      person.city,
    ].whereType<String>().where((value) => value.trim().isNotEmpty).join(', ');
    final hasTransport =
        driverView &&
        (tripPassenger != null || address.isNotEmpty || stop != null);
    final callUri = Uri(scheme: 'tel', path: phone ?? '');

    Widget sectionTitle(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
      child: Text(title, style: theme.textTheme.titleSmall),
    );
    Widget group(List<Widget> children) => Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0)
              Divider(
                height: 1,
                indent: 64,
                color: colors.outlineVariant.withValues(alpha: 0.45),
              ),
            children[index],
          ],
        ],
      ),
    );

    return SafeArea(
      top: false,
      child: Column(
        key: const ValueKey('directory-profile-sheet'),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(s.profile, style: theme.textTheme.titleMedium),
                ),
                IconButton(
                  key: const ValueKey('profile-close'),
                  tooltip: s.m90,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              key: const ValueKey('profile-details-scroll'),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Padding(
                  key: const ValueKey('profile-identity'),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        key: const ValueKey('profile-avatar'),
                        child: _DirectoryAvatar(
                          person: person,
                          controller: controller,
                          radius: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          key: const ValueKey('profile-name-and-role'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              person.fullName,
                              key: const ValueKey('profile-full-name'),
                              style: theme.textTheme.titleLarge,
                            ),
                            if (person.roles.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                key: const ValueKey('profile-role-badges'),
                                alignment: WrapAlignment.start,
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final role in person.roles)
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: colors.primaryContainer,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        child: Text(
                                          _roleLabel(context, role),
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                                color:
                                                    colors.onPrimaryContainer,
                                              ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                            if (person.workplaceName?.isNotEmpty == true) ...[
                              const SizedBox(height: 8),
                              Text(
                                person.workplaceName!,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                sectionTitle(s.contactInformation),
                group([
                  _ProfileDetail(
                    icon: Icons.phone_outlined,
                    label: s.m158,
                    value: digits.isEmpty ? s.noPhone : phone!,
                    onTap: digits.isEmpty
                        ? null
                        : () => _open(context, callUri),
                  ),
                  if (email != null && email.isNotEmpty)
                    _ProfileDetail(
                      icon: Icons.email_outlined,
                      label: 'E-mail',
                      value: email,
                      onTap: () =>
                          _open(context, Uri(scheme: 'mailto', path: email)),
                    ),
                ]),
                if (hasTransport) ...[
                  sectionTitle(s.profileTransport),
                  group([
                    if (tripPassenger case final passenger?)
                      _ProfileDetail(
                        key: const ValueKey('profile-boarding-stop'),
                        icon: Icons.directions_bus_outlined,
                        label: s.boardingStop,
                        value: passenger.stopName?.trim().isNotEmpty == true
                            ? passenger.stopName!
                            : s.m493,
                      )
                    else if (stop != null)
                      _ProfileDetail(
                        key: const ValueKey('profile-boarding-stop'),
                        icon: Icons.directions_bus_outlined,
                        label: s.boardingStop,
                        value: [stop.name, stop.address, stop.city]
                            .whereType<String>()
                            .where((value) => value.isNotEmpty)
                            .join(' · '),
                      ),
                    if (tripPassenger == null && address.isNotEmpty)
                      _ProfileDetail(
                        icon: Icons.home_outlined,
                        label: s.address,
                        value: address,
                      ),
                  ]),
                ],
                if (person.shiftsToday.isNotEmpty) ...[
                  sectionTitle(s.m497),
                  group([
                    for (final shift in person.shiftsToday)
                      _ProfileDetail(
                        icon: Icons.schedule_rounded,
                        label: shift.name,
                        value: '${shift.startTime}–${shift.endTime}',
                      ),
                  ]),
                ],
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(
                top: BorderSide(
                  color: colors.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stacked =
                    constraints.maxWidth < 340 ||
                    MediaQuery.textScalerOf(context).scale(14) > 18;
                final message = FilledButton.icon(
                  key: const ValueKey('profile-whatsapp'),
                  onPressed: digits.isEmpty
                      ? null
                      : () => _open(context, Uri.https('wa.me', '/$digits')),
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  label: const Text('WhatsApp'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                );
                final call = OutlinedButton.icon(
                  key: const ValueKey('profile-call'),
                  onPressed: digits.isEmpty
                      ? null
                      : () => _open(context, callUri),
                  icon: const Icon(Icons.call_outlined),
                  label: Text(s.call),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                  ),
                );
                if (stacked) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [message, const SizedBox(height: 8), call],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: message),
                    const SizedBox(width: 12),
                    Expanded(child: call),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileDetail extends StatelessWidget {
  const _ProfileDetail({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.primary, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(value, style: Theme.of(context).textTheme.bodyLarge),
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: colors.onSurfaceVariant,
                size: 20,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DirectoryAvatar extends StatefulWidget {
  const _DirectoryAvatar({
    required this.person,
    required this.controller,
    this.radius = 24,
  });

  final DirectoryPerson person;
  final AppController controller;
  final double radius;

  @override
  State<_DirectoryAvatar> createState() => _DirectoryAvatarState();
}

class _DirectoryAvatarState extends State<_DirectoryAvatar> {
  Future<Uint8List?>? _image;
  String? _requestedUrl;

  /// The photo is asked for only once the avatar is on screen. A long list
  /// builds all of its rows at once, and most of them are never scrolled to.
  void _loadWhen(bool visible) {
    final url = widget.person.avatarUrl;
    if (!visible || url == _requestedUrl) return;
    _requestedUrl = url;
    _image = widget.controller.loadDirectoryAvatar(url);
  }

  @override
  Widget build(BuildContext context) => WhenVisible(
    builder: (context, visible) {
      _loadWhen(visible);
      return FutureBuilder<Uint8List?>(
        future: _image,
        // A photo downloaded earlier shows at once, on screen or not.
        initialData: widget.controller.keptDirectoryAvatar(
          widget.person.avatarUrl,
        ),
        builder: (context, snapshot) {
          final image = snapshot.data;
          return CircleAvatar(
            radius: widget.radius,
            foregroundImage: image == null ? null : MemoryImage(image),
            child: Text(
              widget.person.initials,
              style: TextStyle(fontSize: widget.radius <= 20 ? 13 : null),
            ),
          );
        },
      );
    },
  );
}
