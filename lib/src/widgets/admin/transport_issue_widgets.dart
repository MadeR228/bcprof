import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/transport_models.dart';
import '../debounce.dart';
import 'admin_boarding_stop_dialog.dart';
import 'admin_components.dart';

String _clock(String? instant) {
  final time = DateTime.tryParse(instant ?? '')?.toLocal();
  return time == null ? '' : DateFormat('HH:mm').format(time);
}

String _day(String? date) {
  final day = DateTime.tryParse(date ?? '');
  return day == null ? '' : DateFormat('dd.MM').format(day);
}

/// What an issue says, in the reader's language.
String transportIssueText(S s, TransportIssue issue) {
  final details = issue.details;
  final person = issue.userName ?? '';
  return switch (issue.kind) {
    'no_stop' => s.issueNoStop(person),
    'stop_not_in_trip' => s.issueStopNotInTrip(person, issue.ownStopName ?? ''),
    'over_capacity' => s.issueOverCapacity(
      '${details['passengers'] ?? ''}',
      '${details['capacity'] ?? ''}',
    ),
    'crew_conflict' =>
      details['resource'] == 'vehicle'
          ? s.issueCrewConflictVehicle(issue.otherTripName ?? '')
          : s.issueCrewConflictDriver(issue.otherTripName ?? ''),
    'trip_not_created' => s.issueTripNotCreated,
    'time_mismatch' =>
      details['direction'] == 'outbound'
          ? s.issueTimeMismatchOut(
              '${details['tripTime'] ?? ''}',
              '${details['shiftTime'] ?? ''}',
            )
          : s.issueTimeMismatchIn(
              '${details['tripTime'] ?? ''}',
              '${details['shiftTime'] ?? ''}',
            ),
    'needs_other_commute' => s.issueNeedsCommute(
      person,
      details['direction'] == 'outbound'
          ? s.transportOutbound.toLowerCase()
          : s.transportInbound.toLowerCase(),
      '${details['requiredTime'] ?? ''}',
      switch (details['reason']) {
        'overtime_before' => s.issueReasonOvertimeBefore,
        'overtime_after' => s.issueReasonOvertimeAfter,
        _ => s.issueReasonIndividual,
      },
    ),
    'template_not_running' => s.issueTemplateNotRunning,
    'workplace_address_missing' => s.issueWorkplaceAddress(
      issue.workplaceName ?? '',
    ),
    _ => issue.kind,
  };
}

/// The same matter on several days is one row with its days.
class _IssueGroup {
  _IssueGroup(this.first);

  final TransportIssue first;
  final List<TransportIssue> all = [];

  String get subject =>
      first.planName ?? first.seriesName ?? first.tripName ?? '';
  List<String> get days => [
    for (final issue in all)
      if (issue.serviceDate != null) issue.serviceDate!,
  ];
}

List<_IssueGroup> _grouped(List<TransportIssue> issues) {
  final groups = <String, _IssueGroup>{};
  for (final issue in issues) {
    // A person who needs another commute is a matter of that very day.
    final key = issue.kind == 'needs_other_commute'
        ? '${issue.subjectKey}|${issue.serviceDate}'
        : issue.subjectKey;
    (groups[key] ??= _IssueGroup(issue)).all.add(issue);
  }
  return groups.values.toList();
}

/// How many matters of the commute need a look: the same matter on several
/// days is one.
int transportIssueCount(List<TransportIssue> issues) => _grouped(issues).length;

/// How many people ride a trip without a boarding stop of their own.
int workersWithoutStop(List<TransportIssue> issues) => {
  for (final issue in issues)
    if (issue.kind == 'no_stop') ?issue.userId,
}.length;

/// The days of a matter, the first of them by date.
String _issueDates(S s, _IssueGroup group) => s.issueDates(
  [
    ...group.days.take(6).map(_day),
    if (group.days.length > 6) '+${group.days.length - 6}',
  ].join(', '),
);

/// What can be done about a matter right where it is shown. [id] keeps the
/// keys of two places that show the same matter apart.
class _IssueActions extends StatelessWidget {
  const _IssueActions({
    required this.controller,
    required this.issue,
    required this.id,
    required this.onCreateTrip,
    this.single = false,
  });

  final AppController controller;
  final TransportIssue issue;
  final String id;
  final Future<void> Function(TransportIssue issue) onCreateTrip;

  /// Only the first thing that can be done, in one line: for a place that
  /// has a line to spare and no more.
  final bool single;

  Future<void> _seat(BuildContext context) async {
    // The trip is named by the issue: nothing has to be read to seat on it.
    final tripId = issue.suggestedTripId;
    final userId = issue.userId;
    if (tripId == null || userId == null) return;
    final riders = await controller.changeTripPassenger(
      tripId: tripId,
      userId: userId,
      add: true,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          riders == null
              ? controller.error ?? S.of(context).m405
              : S.of(context).issuePassengerAdded,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    Widget label(String text) => single
        ? Text(text, maxLines: 1, overflow: TextOverflow.ellipsis)
        : Text(text);
    final actions = [
      if ((issue.kind == 'no_stop' || issue.kind == 'stop_not_in_trip') &&
          issue.userId != null)
        TextButton.icon(
          key: ValueKey('transport-issue-stop-$id'),
          onPressed: () => showAdminBoardingStopDialog(
            context,
            controller,
            userId: issue.userId!,
            userName: issue.userName ?? '',
          ),
          icon: const Icon(Icons.add_location_alt_outlined, size: 18),
          label: label(s.issueAssignStop),
        ),
      if (issue.kind == 'needs_other_commute' && issue.suggestedTripId != null)
        TextButton.icon(
          key: ValueKey('transport-issue-seat-$id'),
          onPressed: controller.actionLoading ? null : () => _seat(context),
          icon: const Icon(Icons.event_seat_outlined, size: 18),
          label: label(
            s.issueSeatOnTrip(
              '${issue.suggestedTripName ?? ''} ${_clock(issue.suggestedDepartureAt)}'
                  .trim(),
            ),
          ),
        ),
      if (issue.kind == 'needs_other_commute')
        TextButton.icon(
          key: ValueKey('transport-issue-create-$id'),
          onPressed: controller.actionLoading
              ? null
              : () => onCreateTrip(issue),
          icon: const Icon(Icons.add_road_rounded, size: 18),
          label: label(s.issueCreateTrip),
        ),
    ];
    if (single) {
      return actions.isEmpty ? const SizedBox.shrink() : actions.first;
    }
    return Wrap(spacing: 8, children: actions);
  }
}

/// Says that transport needs a look and how much of it. On a wide screen
/// the first matter stands there with what can be done about it; the rest
/// opens from it.
class TransportIssuesStrip extends StatelessWidget {
  const TransportIssuesStrip({
    super.key,
    required this.controller,
    required this.onOpen,
    required this.onCreateTrip,
  });

  final AppController controller;
  final VoidCallback onOpen;

  /// Opens a new dated trip for a person left without one.
  final Future<void> Function(TransportIssue issue) onCreateTrip;

  @override
  Widget build(BuildContext context) {
    final groups = _grouped(controller.transportIssues);
    if (groups.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final s = S.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: colors.error.withValues(alpha: .25)),
    );
    final fill = colors.errorContainer.withValues(alpha: .55);
    final warning = Icon(Icons.report_problem_outlined, color: colors.error);
    return LayoutBuilder(
      builder: (context, constraints) {
        // The first matter has a line of its own only where there is room
        // for it beside the rest, large letters counted.
        final room =
            constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1);
        if (room < 880) {
          return Material(
            color: fill,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const ValueKey('transport-issues-card'),
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Row(
                  children: [
                    warning,
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.transportIssuesCount(groups.length),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colors.onErrorContainer,
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        final first = groups.first;
        return Material(
          key: const ValueKey('transport-issues-card'),
          color: fill,
          shape: shape,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
            child: Row(
              children: [
                warning,
                const SizedBox(width: 10),
                Text(
                  s.transportIssuesTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.onErrorContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: colors.error,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${groups.length}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onError,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Container(
                  width: 1,
                  height: 34,
                  color: colors.error.withValues(alpha: .25),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        transportIssueText(s, first.first),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (first.subject.isNotEmpty || first.days.isNotEmpty)
                        Text(
                          [
                            if (first.subject.isNotEmpty) first.subject,
                            if (first.days.isNotEmpty) _issueDates(s, first),
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // As wide as its words, up to a part of the strip.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * .24,
                  ),
                  child: _IssueActions(
                    controller: controller,
                    issue: first.first,
                    id: 'first',
                    onCreateTrip: onCreateTrip,
                    single: true,
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('transport-issues-all'),
                  onPressed: onOpen,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  label: Text(s.transportAllIssues),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Lists what needs a look, with what can be done about each matter.
/// [onCreateTrip] opens a new dated trip for a person left without one.
Future<void> showTransportIssues(
  BuildContext context,
  AppController controller, {
  required Future<void> Function(TransportIssue issue) onCreateTrip,
}) => showDialog<void>(
  context: context,
  builder: (_) => ListenableBuilder(
    listenable: controller,
    builder: (dialogContext, _) =>
        _IssuesDialog(controller: controller, onCreateTrip: onCreateTrip),
  ),
);

class _IssuesDialog extends StatelessWidget {
  const _IssuesDialog({required this.controller, required this.onCreateTrip});

  final AppController controller;
  final Future<void> Function(TransportIssue issue) onCreateTrip;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final groups = _grouped(controller.transportIssues);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return AdminDialog(
      title: Text(s.transportIssuesTitle),
      content: SizedBox(
        width: 560,
        child: groups.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  s.transportIssuesEmpty,
                  key: const ValueKey('transport-issues-empty'),
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, group) in groups.indexed) ...[
                    if (index > 0) const Divider(height: 18),
                    Column(
                      key: ValueKey('transport-issue-$index'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (group.subject.isNotEmpty)
                          Text(
                            group.subject,
                            style: theme.textTheme.labelLarge,
                          ),
                        Text(transportIssueText(s, group.first)),
                        if (group.days.isNotEmpty)
                          Text(_issueDates(s, group), style: muted),
                        _IssueActions(
                          controller: controller,
                          issue: group.first,
                          id: '$index',
                          onCreateTrip: onCreateTrip,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.m90)),
      ],
    );
  }
}

/// The passengers of one trip: who boards where, who has no stop on it.
/// While the trip has not started, an administrator can take a person off
/// it or put another one on; a recalculation keeps both.
Future<void> showTripPassengers(
  BuildContext context,
  AppController controller,
  DriverAssignment trip,
) => showDialog<void>(
  context: context,
  builder: (_) => _TripPassengersDialog(controller: controller, trip: trip),
);

class _TripPassengersDialog extends StatefulWidget {
  const _TripPassengersDialog({required this.controller, required this.trip});

  final AppController controller;
  final DriverAssignment trip;

  @override
  State<_TripPassengersDialog> createState() => _TripPassengersDialogState();
}

class _TripPassengersDialogState extends State<_TripPassengersDialog> {
  final _search = TextEditingController();
  final _debounce = Debounce(const Duration(milliseconds: 300));
  List<TransportPassenger>? _riders;
  List<AppUser> _found = const [];
  bool _searching = false;
  bool _busy = false;
  String? _error;
  int _generation = 0;

  bool get _editable =>
      widget.trip.status == DriverAssignmentStatus.scheduled &&
      widget.trip.frozenAt == null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _debounce.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final token = widget.controller.token;
    if (token == null) return;
    try {
      final riders = await widget.controller.repository.getTransportPassengers(
        token,
        widget.trip.id,
      );
      if (mounted) setState(() => _riders = riders);
    } on RepositoryException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _find() async {
    final text = _search.text.trim();
    final generation = ++_generation;
    if (text.isEmpty) {
      setState(() {
        _found = const [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    try {
      final found = await widget.controller.searchWorkers(text);
      if (!mounted || generation != _generation) return;
      setState(() {
        _found = found;
        _searching = false;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _searching = false);
      }
    }
  }

  Future<void> _change(String userId, {required bool add}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final riders = await widget.controller.changeTripPassenger(
      tripId: widget.trip.id,
      serviceDate: widget.trip.serviceDate,
      userId: userId,
      add: add,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (riders == null) {
        _error = widget.controller.error;
      } else {
        _riders = riders;
        _search.clear();
        _found = const [];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final riders = _riders;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final onTrip = {for (final rider in riders ?? const []) rider.userId};
    return AdminDialog(
      title: Text(s.transportPassengersCount(riders?.length ?? 0)),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${widget.trip.routeLabel} · ${_day(widget.trip.serviceDate)} ${_clock(widget.trip.departureAt)}',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            if (riders == null && _error == null)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (riders != null && riders.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(s.tripPassengersNone, style: muted),
              )
            else
              for (final rider in riders ?? const <TransportPassenger>[])
                ListTile(
                  key: ValueKey('trip-rider-${rider.userId}'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(rider.fullName),
                  subtitle: Text.rich(
                    TextSpan(
                      children: [
                        if (rider.login != null)
                          TextSpan(text: '@${rider.login} · '),
                        TextSpan(
                          text: switch (rider.problem) {
                            'no_stop' => s.m493,
                            'stop_not_in_trip' => s.tripPassengerStopElsewhere(
                              rider.ownStopName ?? '',
                            ),
                            _ => rider.stopName ?? '',
                          },
                          style: rider.problem == null
                              ? null
                              : TextStyle(color: theme.colorScheme.error),
                        ),
                        if (rider.source == 'manual')
                          TextSpan(text: ' · ${s.tripPassengerManual}'),
                      ],
                    ),
                    style: muted,
                  ),
                  trailing: _editable
                      ? IconButton(
                          key: ValueKey('trip-rider-remove-${rider.userId}'),
                          tooltip: s.tripPassengerRemove,
                          onPressed: _busy
                              ? null
                              : () => _change(rider.userId, add: false),
                          icon: const Icon(
                            Icons.person_remove_outlined,
                            size: 20,
                          ),
                        )
                      : null,
                ),
            if (_editable) ...[
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('trip-rider-search'),
                controller: _search,
                enabled: !_busy,
                onChanged: (_) => _debounce.run(_find),
                decoration: InputDecoration(
                  labelText: s.tripPassengerAdd,
                  hintText: s.tripPlanSearch,
                  prefixIcon: const Icon(Icons.person_add_alt_outlined),
                ),
              ),
              SizedBox(
                height: 3,
                child: _searching
                    ? const LinearProgressIndicator(minHeight: 3)
                    : null,
              ),
              for (final user in _found.where(
                (user) => !onTrip.contains(user.id),
              ))
                ListTile(
                  key: ValueKey('trip-rider-add-${user.id}'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.add_rounded),
                  title: Text(user.displayName),
                  subtitle: Text(
                    '@${user.login}${user.workplaceName == null ? '' : ' · ${user.workplaceName}'}',
                  ),
                  onTap: _busy ? null : () => _change(user.id, add: true),
                ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.m90)),
      ],
    );
  }
}
