import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_controller.dart';
import '../localization/app_localizations.dart';
import '../models/directory_models.dart';
import '../models/transport_models.dart';
import '../widgets/filters_dialog.dart';
import '../widgets/page_widgets.dart';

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
  late String filter = widget.selectedTrip != null
      ? 'trip'
      : widget.driverView
      ? 'passengers'
      : 'shift';
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void didUpdateWidget(covariant TeamDirectoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedTrip?.id != widget.selectedTrip?.id) {
      filter = widget.selectedTrip == null ? 'passengers' : 'trip';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await widget.controller.loadDirectory();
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
    if (result != null && mounted) setState(() => filter = result);
  }

  bool _matchesQuery(DirectoryPerson person) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return true;
    return [
      person.fullName,
      person.phone,
      person.email,
      person.workplaceCode,
      person.workplaceName,
      person.routeCode,
      person.routeName,
      ...person.roles.expand(
        (role) => [role.code, role.name, _roleLabel(context, role)],
      ),
      ...person.shiftsToday.expand((shift) => [shift.code, shift.name]),
    ].whereType<String>().any((value) => value.toLowerCase().contains(query));
  }

  List<DirectoryPerson> get _filteredPeople {
    final people = widget.controller.directoryFeed?.items ?? const [];
    return people
        .where((person) => !person.isSelf)
        .where((person) {
          if (widget.driverView) {
            return switch (filter) {
              'trip' =>
                widget.tripPassengers?.any(
                      (passenger) => passenger.userId == person.id,
                    ) ??
                    false,
              'passengers' => person.passengerOnMyRoute,
              'workers' => person.roleCodes.contains('worker'),
              'drivers' => person.roleCodes.contains('driver'),
              _ => true,
            };
          }
          return switch (filter) {
            'shift' => person.sameShift,
            'workplace' => person.sameWorkplace,
            'drivers' => person.roleCodes.contains('driver'),
            _ => true,
          };
        })
        .where(_matchesQuery)
        .toList(growable: false);
  }

  List<_DirectoryGroup> _groupsFor(List<DirectoryPerson> people) {
    if (filter == 'trip') {
      return [_DirectoryGroup(S.of(context).driverTripPassengers, people)];
    }
    if (filter == 'shift') {
      return [_DirectoryGroup(S.of(context).m582, people)];
    }
    if (filter == 'workplace') {
      return [_DirectoryGroup(S.of(context).m583, people)];
    }
    if (filter == 'passengers') {
      return [_DirectoryGroup(S.of(context).m584, people)];
    }
    if (filter == 'drivers') {
      return [_DirectoryGroup(S.of(context).m585, people)];
    }
    if (filter == 'workers') {
      return [_DirectoryGroup(S.of(context).m586, people)];
    }

    final byTitle = <String, List<DirectoryPerson>>{};
    for (final person in people) {
      final title = _groupTitle(person);
      (byTitle[title] ??= []).add(person);
    }
    return byTitle.entries
        .map((entry) => _DirectoryGroup(entry.key, entry.value))
        .toList(growable: false)
      ..sort((first, second) => first.title.compareTo(second.title));
  }

  String _groupTitle(DirectoryPerson person) {
    if (person.roleCodes.contains('worker')) {
      return S.of(context).m587(person.workplaceName ?? S.current.m507);
    }
    if (person.roleCodes.contains('driver')) return S.of(context).m585;
    if (person.roleCodes.contains('admin') ||
        person.roleCodes.contains('super_admin')) {
      return S.of(context).m588;
    }
    return S.of(context).m589;
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final selectedTrip = widget.selectedTrip;
    final people = _filteredPeople;
    final groups = _groupsFor(people);
    final subtitle = widget.driverView
        ? S.of(context).m590
        : S.of(context).m591;
    final segments = widget.driverView
        ? [
            if (widget.selectedTrip != null)
              ButtonSegment(
                value: 'trip',
                label: Text(S.of(context).driverTripPassengers),
                icon: const Icon(Icons.directions_bus_outlined),
              ),
            ButtonSegment(
              value: 'passengers',
              label: Text(S.of(context).m598),
              icon: Icon(Icons.groups_rounded),
            ),
            ButtonSegment(
              value: 'workers',
              label: Text(S.of(context).m586),
              icon: Icon(Icons.engineering_outlined),
            ),
            ButtonSegment(
              value: 'drivers',
              label: Text(S.of(context).m585),
              icon: Icon(Icons.directions_bus_rounded),
            ),
            ButtonSegment(
              value: 'all',
              label: Text(S.of(context).m599),
              icon: Icon(Icons.people_outline),
            ),
          ]
        : [
            ButtonSegment(
              value: 'shift',
              label: Text(S.of(context).m600),
              icon: Icon(Icons.schedule_rounded),
            ),
            ButtonSegment(
              value: 'workplace',
              label: Text(S.of(context).m601),
              icon: Icon(Icons.factory_outlined),
            ),
            ButtonSegment(
              value: 'drivers',
              label: Text(S.of(context).m585),
              icon: Icon(Icons.directions_bus_rounded),
            ),
            ButtonSegment(
              value: 'all',
              label: Text(S.of(context).m599),
              icon: Icon(Icons.groups_rounded),
            ),
          ];
    return PageLayout(
      title: widget.driverView ? S.of(context).m592 : S.of(context).m593,
      subtitle: subtitle,
      actions: [
        IconButton(
          tooltip: S.of(context).m594,
          onPressed: controller.directoryLoading ? null : _refresh,
          icon: controller.directoryLoading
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
                          S
                              .of(context)
                              .driverTripPassengerSubtitle(
                                selectedTrip.serviceDate,
                                widget.tripPassengers?.length ?? 0,
                              ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => filter = 'all'),
                    child: Text(S.of(context).driverAllPeople),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('team-search'),
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  labelText: widget.driverView
                      ? S.of(context).m595
                      : S.of(context).m596,
                  hintText: S.of(context).m597,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          key: const ValueKey('team-search-clear'),
                          tooltip: S.of(context).m230,
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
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
        const SizedBox(height: 18),
        if (controller.directoryLoading && controller.directoryFeed == null)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          )
        else if (controller.directoryError != null &&
            controller.directoryFeed == null)
          _DirectoryFailure(
            message: controller.directoryError!,
            onRetry: controller.directoryLoading ? null : _refresh,
          )
        else if (people.isEmpty)
          Card(
            child: ListTile(
              contentPadding: EdgeInsets.all(20),
              leading: Icon(Icons.person_search_outlined),
              title: Text(S.of(context).m602),
              subtitle: Text(S.of(context).m603),
            ),
          )
        else
          for (final group in groups) ...[
            SectionHeader(
              title: group.title,
              subtitle: S.of(context).m604(group.people.length),
            ),
            const SizedBox(height: 10),
            if (MediaQuery.sizeOf(context).width >= 720)
              ResponsiveGrid(
                minItemWidth: 340,
                spacing: 12,
                children: [
                  for (final person in group.people)
                    _DirectoryPersonCard(
                      person: person,
                      controller: controller,
                      driverView: widget.driverView,
                      tripDirection: widget.selectedTrip?.transportDirection,
                      tripPassenger: filter == 'trip'
                          ? widget.tripPassengers
                                ?.where((item) => item.userId == person.id)
                                .firstOrNull
                          : null,
                    ),
                ],
              )
            else
              for (final person in group.people) ...[
                _DirectoryPersonCard(
                  person: person,
                  controller: controller,
                  driverView: widget.driverView,
                  tripDirection: widget.selectedTrip?.transportDirection,
                  tripPassenger: filter == 'trip'
                      ? widget.tripPassengers
                            ?.where((item) => item.userId == person.id)
                            .firstOrNull
                      : null,
                ),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _DirectoryGroup {
  const _DirectoryGroup(this.title, this.people);

  final String title;
  final List<DirectoryPerson> people;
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

  @override
  void initState() {
    super.initState();
    _image = widget.controller.loadDirectoryAvatar(widget.person.avatarUrl);
  }

  @override
  void didUpdateWidget(covariant _DirectoryAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.person.avatarUrl != widget.person.avatarUrl) {
      _image = widget.controller.loadDirectoryAvatar(widget.person.avatarUrl);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _image,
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
}
