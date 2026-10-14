import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/transport_models.dart';
import '../../widgets/admin/admin_components.dart';
import '../../widgets/admin/list_table.dart';
import '../../widgets/admin/stop_widgets.dart';
import '../../widgets/admin/transport_editor_widgets.dart';
import '../../widgets/admin/transport_issue_widgets.dart';
import '../../widgets/admin/trip_calendar_dialog.dart';
import '../../widgets/admin/trip_form_widgets.dart';
import '../../widgets/admin/trip_plan_dialog.dart';
import '../../widgets/admin/trip_stops_editor.dart';
import '../../widgets/app_date_picker.dart';
import '../../widgets/debounce.dart';
import '../../widgets/filters_dialog.dart';
import '../../widgets/page_widgets.dart';
import '../../widgets/pager.dart';
import '../../widgets/theme/surface_theme.dart';

class AdminTransportPage extends StatefulWidget {
  const AdminTransportPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<AdminTransportPage> createState() => _AdminTransportPageState();
}

class _AdminTransportPageState extends State<AdminTransportPage> {
  int _section = 0;
  String _query = '';
  final _search = TextEditingController();
  DriverAssignmentStatus? _statusFilter;

  /// Only what is not an ordinary day of a standing trip: trips of their
  /// own and days changed by hand.
  bool _specialOnly = false;
  late final _debounce = Debounce(widget.controller.searchDelay);

  // What this page has asked for already, by the revision of trips: a read
  // that failed is not repeated until something changes or it is retried.
  bool _ensuring = false;
  int? _dayRevision, _figuresRevision;

  @override
  void dispose() {
    _debounce.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await widget.controller.refreshAdminData();
  }

  /// Reads what the page shows of trips once it is in view and out of date:
  /// the date on screen and the figures. Other dates wait until they are
  /// opened.
  void _ensureTrips({required bool visible}) {
    final controller = widget.controller;
    if (_ensuring ||
        !visible ||
        controller.token == null ||
        controller.activeExperienceKind != AccountKind.admin) {
      return;
    }
    final revision = controller.tripsRevision;
    final day =
        _section == 0 &&
        controller.dayTripsStale &&
        !controller.dayTripsLoading &&
        _dayRevision != revision;
    final figures =
        controller.transportFiguresStale && _figuresRevision != revision;
    if (!day && !figures) return;
    _ensuring = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensuring = false;
      if (!mounted) return;
      if (day) {
        _dayRevision = revision;
        unawaited(controller.openTripDay());
      }
      if (figures) {
        _figuresRevision = revision;
        unawaited(controller.refreshTransportFigures());
      }
    });
  }

  Future<void> _pickDay() async {
    final controller = widget.controller;
    final picked = await showAppDatePicker(
      context: context,
      initialDate: controller.tripsDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) await controller.openTripDay(date: picked);
  }

  /// The trips of one date are few and are narrowed here; the words narrow
  /// the standing trips on the server.
  void _setSearch(String value) {
    setState(() => _query = value.trim().toLowerCase());
    if (_section == 1) {
      final controller = widget.controller;
      _debounce.run(() => controller.loadStandingTrips(search: _search.text));
    }
  }

  /// Shows the standing trips for what is typed now: asked at once, and only
  /// when the page on screen was read for other words.
  void _showStanding() {
    final controller = widget.controller;
    if (_search.text.trim() != controller.standingSearch.trim()) {
      unawaited(controller.loadStandingTrips(search: _search.text));
    }
  }

  Future<void> _showFilters() async {
    FocusScope.of(context).unfocus();
    var status = _statusFilter;
    var special = _specialOnly;
    final result = await showDialog<(DriverAssignmentStatus?, bool)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => FiltersDialog(
          id: 'admin-transport',
          child: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  S.of(context).m418,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 10),
                for (final entry
                    in <(DriverAssignmentStatus?, String, IconData)>[
                      (
                        null,
                        S.of(context).transportAllTrips,
                        Icons.route_outlined,
                      ),
                      for (final value in DriverAssignmentStatus.values)
                        (value, value.label, _iconForStatus(value)),
                    ])
                  FilterChoiceTile(
                    key: ValueKey(
                      'admin-transport-status-${entry.$1?.name ?? 'all'}',
                    ),
                    icon: Icon(entry.$3),
                    label: Text(entry.$2),
                    selected: status == entry.$1,
                    onTap: () => update(() => status = entry.$1),
                  ),
                const SizedBox(height: 16),
                Text(
                  S.of(context).tripKindFilter,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 10),
                // Trips of their own and days changed by hand stand on
                // their dates among the others; this leaves only them.
                for (final entry in <(bool, String, IconData)>[
                  (
                    false,
                    S.of(context).transportAllTrips,
                    Icons.event_repeat_rounded,
                  ),
                  (
                    true,
                    S.of(context).tripsSpecial,
                    Icons.edit_calendar_outlined,
                  ),
                ])
                  FilterChoiceTile(
                    key: ValueKey(
                      'admin-transport-kind-${entry.$1 ? 'special' : 'all'}',
                    ),
                    icon: Icon(entry.$3),
                    label: Text(entry.$2),
                    selected: special == entry.$1,
                    onTap: () => update(() => special = entry.$1),
                  ),
              ],
            ),
          ),
          onReset: () => update(() {
            status = null;
            special = false;
          }),
          onApply: () => Navigator.pop(dialogContext, (status, special)),
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _statusFilter = result.$1;
        _specialOnly = result.$2;
      });
    }
  }

  Future<void> _editVehicle([Vehicle? vehicle]) async {
    final success = await showDialog<bool>(
      context: context,
      builder: (_) =>
          _VehicleEditorDialog(controller: widget.controller, vehicle: vehicle),
    );
    if (!mounted || success != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          vehicle == null ? S.of(context).m360 : S.of(context).m361,
        ),
      ),
    );
  }

  /// Asks before something is taken away, does it and says how that went;
  /// [failed] is said when the server gave no reason of its own.
  Future<void> _confirmThen({
    required String title,
    required String text,
    required String cancel,
    required String confirm,
    Key? confirmKey,
    required Future<bool> Function() action,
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
            child: Text(cancel),
          ),
          FilledButton.tonal(
            key: confirmKey,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final success = await action();
    if (!mounted) return;
    showMessage(context, success ? done : widget.controller.error ?? failed);
  }

  Future<void> _deactivateVehicle(Vehicle vehicle) => _confirmThen(
    title: S.of(context).m362,
    text: S.of(context).m363(vehicle.label),
    cancel: S.of(context).m62,
    confirm: S.of(context).m364,
    action: () => widget.controller.deactivateVehicle(vehicle),
    done: S.of(context).m365,
    failed: S.of(context).m366,
  );

  Future<void> _deleteVehicle(Vehicle vehicle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AdminDialog(
        title: Text(S.of(context).vehicleDeleteTitle),
        content: Text(S.of(context).vehicleDeleteConfirm(vehicle.label)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.of(context).m303),
          ),
          FilledButton.tonal(
            key: const ValueKey('admin-vehicle-delete-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(S.of(context).m59),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final archived = await widget.controller.deleteVehicle(vehicle);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          archived == null
              ? widget.controller.error ?? S.of(context).vehicleDeleteFailed
              : archived
              ? S.of(context).vehicleArchived
              : S.of(context).vehicleDeleted,
        ),
      ),
    );
  }

  Future<void> _editAssignment([
    DriverAssignment? assignment,
    TransportIssue? need,
  ]) async {
    final success = await showDialog<bool>(
      context: context,
      builder: (_) => _DriverAssignmentEditorDialog(
        controller: widget.controller,
        assignment: assignment,
        need: need,
      ),
    );
    if (!mounted || success != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          assignment == null ? S.of(context).m367 : S.of(context).m368,
        ),
      ),
    );
  }

  Future<void> _cancelAssignment(DriverAssignment assignment) => _confirmThen(
    title: S.of(context).m369,
    text: S.of(context).m370(assignment.routeLabel, assignment.driverName),
    cancel: S.of(context).m303,
    confirm: S.of(context).m371,
    action: () => widget.controller.cancelDriverAssignment(assignment),
    done: S.of(context).m372,
    failed: S.of(context).m373,
  );

  Future<void> _archiveAssignment(DriverAssignment assignment) => _confirmThen(
    title: S.of(context).m59,
    text: S.of(context).tripArchiveConfirm,
    cancel: S.of(context).m303,
    confirm: S.of(context).m59,
    action: () => widget.controller.archiveDriverAssignment(assignment),
    done: S.of(context).tripArchived,
    failed: S.of(context).m373,
  );

  Future<void> _editSeries([TripSeries? series]) async {
    if (series != null) {
      // Edited from what the server holds now, not from the copy on screen.
      series = await widget.controller.currentTripSeries(series);
      if (!mounted) return;
      if (series == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.of(context).tripSeriesNotFound)),
        );
        return;
      }
    }
    final success = await showDialog<bool>(
      context: context,
      builder: (_) => series == null
          ? _StandingTripDialog(controller: widget.controller)
          : _TripSeriesEditorDialog(
              controller: widget.controller,
              series: series,
            ),
    );
    if (!mounted || success != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          series == null
              ? S.of(context).tripSeriesCreated
              : S.of(context).tripSeriesSaved,
        ),
      ),
    );
  }

  Future<void> _editPlan(TripPlan plan) async {
    // Edited from what the server holds now, not from the copy on screen.
    final current = await widget.controller.currentTripPlan(plan);
    if (!mounted) return;
    if (current == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(S.of(context).tripPlanNotFound)));
      return;
    }
    final success = await showDialog<bool>(
      context: context,
      builder: (_) =>
          TripPlanEditorDialog(controller: widget.controller, plan: current),
    );
    if (!mounted || success != true) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(S.of(context).tripPlanSaved)));
  }

  Future<void> _deletePlan(TripPlan plan) => _confirmThen(
    title: S.of(context).tripPlanDeleteTitle,
    text: S.of(context).tripPlanDeleteConfirm(plan.name),
    cancel: S.of(context).m303,
    confirm: S.of(context).m59,
    confirmKey: const ValueKey('trip-plan-delete-confirm'),
    action: () => widget.controller.deleteTripPlan(plan),
    done: S.of(context).tripPlanDeleted,
    failed: S.of(context).tripSeriesDeleteFailed,
  );

  /// Changes the stop times of one day of a standing trip. A calendar
  /// offers the coming days the trip runs on, read a month at a time; the
  /// trips of the day chosen are read then, and the day gets a timetable of
  /// its own there: it is a day changed by hand from then on.
  Future<void> _changeDayTimes(TripScope scope, String subject) async {
    final saved = await showTripCalendar(
      context,
      widget.controller,
      scope: scope,
      subject: subject,
    );
    if (saved == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(S.of(context).tripDayTimesSaved(_displayDate(saved))),
      ),
    );
  }

  Future<void> _addStop() async {
    final stop = await showStopEditor(context, widget.controller);
    if (!mounted || stop == null) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(S.of(context).stopSaved)));
  }

  /// What needs a look; a person left without a commute can be given a
  /// dated trip of their own from there.
  Future<void> _showIssues() => showTransportIssues(
    context,
    widget.controller,
    onCreateTrip: (issue) async {
      Navigator.of(context, rootNavigator: true).pop();
      await _editAssignment(null, issue);
    },
  );

  Future<void> _deleteSeries(TripSeries series) => _confirmThen(
    title: S.of(context).tripSeriesDeleteTitle,
    text: S.of(context).tripSeriesDeleteConfirm(series.routeName),
    cancel: S.of(context).m303,
    confirm: S.of(context).m59,
    confirmKey: const ValueKey('trip-series-delete-confirm'),
    action: () => widget.controller.deleteTripSeries(series),
    done: S.of(context).tripSeriesDeleted,
    failed: S.of(context).tripSeriesDeleteFailed,
  );

  /// The trips of the date on screen, narrowed by the words and the filters.
  List<DriverAssignment> _shownTrips() =>
      widget.controller.dayTrips
          .where(
            (trip) =>
                '${trip.routeLabel} ${trip.workplaceName} ${trip.shiftTypeName ?? ''} ${trip.driverName} ${trip.vehicleLabel}'
                    .toLowerCase()
                    .contains(_query) &&
                (_statusFilter == null || trip.status == _statusFilter) &&
                (!_specialOnly || trip.seriesId == null || trip.seriesDetached),
          )
          .toList()
        ..sort((a, b) => a.departureAt.compareTo(b.departureAt));

  /// One trip of the day: a row of the table on a wide screen, a card
  /// otherwise.
  Widget _trip(DriverAssignment trip, {required bool table}) {
    final controller = widget.controller;
    final onEdit =
        controller.actionLoading ||
            trip.status == DriverAssignmentStatus.completed
        ? null
        : () => _editAssignment(trip);
    final onCancel =
        !controller.actionLoading &&
            (trip.status == DriverAssignmentStatus.scheduled ||
                trip.status == DriverAssignmentStatus.inProgress)
        ? () => _cancelAssignment(trip)
        : null;
    final onArchive =
        !controller.actionLoading &&
            trip.status != DriverAssignmentStatus.inProgress
        ? () => _archiveAssignment(trip)
        : null;
    void onPassengers() => showTripPassengers(context, controller, trip);
    return table
        ? _TripRow(
            trip: trip,
            onEdit: onEdit,
            onCancel: onCancel,
            onArchive: onArchive,
            onPassengers: onPassengers,
          )
        : _TripCard(
            trip: trip,
            onEdit: onEdit,
            onCancel: onCancel,
            onArchive: onArchive,
            onPassengers: onPassengers,
          );
  }

  /// The date on screen: the week it stands in, and the trips that leave on
  /// it by the time they do.
  Widget _dayBoard(BuildContext context) {
    final controller = widget.controller;
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final loading = controller.dayTripsLoading;
    final error = controller.dayTripsError;
    final trips = _shownTrips();
    final narrowed = _query.isNotEmpty || _statusFilter != null || _specialOnly;
    final date = controller.tripsDate;
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    // Where the day stands now: before the first trip that has not left.
    final ahead = DateUtils.isSameDay(date, today)
        ? trips.indexWhere(
            (trip) => trip.departureDateTime?.isAfter(now) == true,
          )
        : -1;
    final counts = <DriverAssignmentStatus, int>{};
    for (final trip in controller.dayTrips) {
      counts[trip.status] = (counts[trip.status] ?? 0) + 1;
    }
    final summary = controller.dayTrips.isEmpty
        ? ''
        : [
            s.tripCalendarTrips(controller.dayTrips.length),
            for (final status in const [
              DriverAssignmentStatus.inProgress,
              DriverAssignmentStatus.completed,
              DriverAssignmentStatus.cancelled,
            ])
              if (counts[status] case final count?) '${status.label}: $count',
          ].join(' · ');
    final header = _TripDayHeader(
      date: date,
      today: today,
      summary: summary,
      // A day with something to look at carries a mark.
      issueDays: {
        for (final issue in controller.transportIssues) ?issue.serviceDate,
      },
      onDay: (day) => controller.openTripDay(date: day),
      onPick: _pickDay,
    );
    final head = [
      header,
      // A thin bar while the server answers; what is on screen stays in
      // place until then.
      SizedBox(
        height: 2,
        child: loading
            ? const LinearProgressIndicator(
                key: ValueKey('admin-trips-loading'),
                minHeight: 2,
              )
            : null,
      ),
      if (!controller.tripsReadyOn(date))
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Text(
            s.tripsBeyondHorizon(
              _displayDate(
                DateTime.tryParse(controller.transportSummary.horizonUntil) ??
                    date,
              ),
            ),
            key: const ValueKey('admin-trips-beyond'),
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
        ),
    ];
    final nowLine = _NowLine(time: _displayTime(now));
    return LayoutBuilder(
      builder: (context, constraints) {
        // A table where its columns have room; cards under the week
        // otherwise.
        final table = constraints.maxWidth >= 940;
        Widget alone(Widget child) => table ? child : Card(child: child);
        final Widget body;
        if (error != null && !loading) {
          body = alone(
            ListTile(
              leading: const Icon(Icons.cloud_off_outlined),
              title: Text(error),
              trailing: IconButton(
                key: const ValueKey('admin-trips-retry'),
                tooltip: s.m606,
                onPressed: () => controller.openTripDay(refresh: true),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ),
          );
        } else if (trips.isEmpty && !loading) {
          body = alone(
            AdminEmptyState(
              key: const ValueKey('admin-trips-empty'),
              icon: Icons.route_outlined,
              title: narrowed ? s.pickerSearchEmpty : s.tripsDayEmpty,
              subtitle: s.tripsDayEmptyHint,
            ),
          );
        } else {
          final Widget list;
          if (table) {
            list = ListTable(
              widths: _tripColumns,
              labels: [
                s.tripColumnDeparture,
                s.tripColumnTrip,
                s.tripColumnPlace,
                s.transportCrew,
                s.m598,
                s.m51,
                '',
              ],
              rows: [
                for (final (index, trip) in trips.indexed) ...[
                  if (index == ahead && index > 0) nowLine,
                  _trip(trip, table: true),
                ],
              ],
            );
          } else if (constraints.maxWidth < 700) {
            // In one column the day reads from top to bottom.
            list = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, trip) in trips.indexed) ...[
                  if (index == ahead && index > 0) nowLine,
                  _trip(trip, table: false),
                ],
              ],
            );
          } else {
            list = ResponsiveGrid(
              minItemWidth: 330,
              spacing: 8,
              children: [for (final trip in trips) _trip(trip, table: false)],
            );
          }
          // The trips being replaced are dimmed and cannot be acted on.
          body = IgnorePointer(
            ignoring: loading,
            child: AnimatedOpacity(
              opacity: loading ? .55 : 1,
              duration: const Duration(milliseconds: 150),
              child: list,
            ),
          );
        }
        if (table) {
          return Card(
            key: const ValueKey('admin-trips-board'),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [...head, body],
            ),
          );
        }
        return Column(
          key: const ValueKey('admin-trips-board'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: head,
              ),
            ),
            const SizedBox(height: 4),
            body,
          ],
        );
      },
    );
  }

  /// The standing trips of the page on screen: commutes by schedule first,
  /// then those by days of the week, as the server orders them.
  List<Widget> _standingList(BuildContext context) {
    final controller = widget.controller;
    final s = S.of(context);
    final standing = controller.standingTrips;
    final plans = [for (final item in standing) ?item.plan];
    final series = [for (final item in standing) ?item.series];
    VoidCallback? unlessBusy(VoidCallback action) =>
        controller.actionLoading ? null : action;
    Widget one(TripSeries item, {required bool table}) {
      final onEdit = unlessBusy(() => _editSeries(item));
      final onDelete = unlessBusy(() => _deleteSeries(item));
      final onTimes = unlessBusy(
        () => _changeDayTimes(TripScope.series(item.id), item.routeName),
      );
      return table
          ? _SeriesRow(
              series: item,
              onEdit: onEdit,
              onDelete: onDelete,
              onTimes: onTimes,
            )
          : _SeriesCard(
              series: item,
              onEdit: onEdit,
              onDelete: onDelete,
              onTimes: onTimes,
            );
    }

    return [
      if (plans.isNotEmpty) ...[
        _GroupHeading(title: s.tripModeSchedule, hint: s.tripPlanHint),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: plans.length == 1 ? 640 : double.infinity,
            ),
            child: ResponsiveGrid(
              minItemWidth: 420,
              spacing: 12,
              children: [
                for (final plan in plans)
                  _PlanCard(
                    plan: plan,
                    issues: controller.transportIssues
                        .where((issue) => issue.planId == plan.id)
                        .length,
                    onEdit: unlessBusy(() => _editPlan(plan)),
                    onDelete: unlessBusy(() => _deletePlan(plan)),
                    onTimes: unlessBusy(
                      () => _changeDayTimes(TripScope.plan(plan.id), plan.name),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
      if (series.isNotEmpty) ...[
        _GroupHeading(title: s.tripModeWeekdays, hint: s.tripSeriesHint),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth >= 1000
              ? Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTable(
                    widths: _seriesColumns,
                    labels: [
                      s.tripColumnDeparture,
                      s.tripColumnTrip,
                      s.tripColumnPlace,
                      s.tripColumnDays,
                      s.transportCrew,
                      '',
                    ],
                    rows: [for (final item in series) one(item, table: true)],
                  ),
                )
              : ResponsiveGrid(
                  minItemWidth: 360,
                  spacing: 12,
                  children: [
                    for (final item in series) one(item, table: false),
                  ],
                ),
        ),
      ],
    ];
  }

  /// The buses: a table on a wide screen, cards otherwise.
  Widget _vehicleList(BuildContext context, List<Vehicle> vehicles) {
    final controller = widget.controller;
    final s = S.of(context);
    Widget one(Vehicle vehicle, {required bool table}) {
      final onEdit = controller.actionLoading
          ? null
          : () => _editVehicle(vehicle);
      final onDeactivate = vehicle.isActive && !controller.actionLoading
          ? () => _deactivateVehicle(vehicle)
          : null;
      final onDelete = controller.actionLoading
          ? null
          : () => _deleteVehicle(vehicle);
      return table
          ? _VehicleRow(
              vehicle: vehicle,
              onEdit: onEdit,
              onDeactivate: onDeactivate,
              onDelete: onDelete,
            )
          : _VehicleCard(
              vehicle: vehicle,
              onEdit: onEdit,
              onDeactivate: onDeactivate,
              onDelete: onDelete,
            );
    }

    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= 760
          ? Card(
              clipBehavior: Clip.antiAlias,
              child: ListTable(
                widths: _vehicleColumns,
                labels: [s.m409, s.m400, s.m402, s.m51, ''],
                rows: [for (final item in vehicles) one(item, table: true)],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final item in vehicles) one(item, table: false)],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final compact = MediaQuery.sizeOf(context).width < 720;
    // Hidden behind another page of the dashboard, nothing is read.
    _ensureTrips(visible: Visibility.of(context));
    final vehicles = controller.vehicles
        .where(
          (vehicle) => '${vehicle.displayName} ${vehicle.kind}'
              .toLowerCase()
              .contains(_query),
        )
        .toList();
    final activeVehicles = controller.vehicles
        .where((item) => item.isActive)
        .length;
    // A standing trip counts once, however many days it runs on; trips of
    // their own and days changed by hand are counted by the server.
    final figures = controller.transportSummary;
    // An older server counts nothing: the list says how many there are.
    final standingTrips = figures.date.isEmpty
        ? controller.standingTotal
        : figures.standingTrips + figures.plans;
    final refresh = IconButton(
      tooltip: s.m376,
      onPressed: controller.actionLoading ? null : _refresh,
      icon: controller.actionLoading
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.refresh_rounded),
    );
    final standing = controller.standingTrips;
    final counted = _TransportFigures(
      figures: [
        (s.m377, activeVehicles),
        (s.m378, standingTrips + figures.specialTrips),
        (s.m7, controller.userCounts.activeWithDriverRole),
      ],
    );
    // The figures stand beside the title where there is room for both, and
    // under it on a narrower screen; a phone leaves them out.
    final beside =
        MediaQuery.sizeOf(context).width /
            MediaQuery.textScalerOf(context).scale(1) >=
        1100;
    return PageLayout(
      title: s.m374,
      subtitle: s.m375,
      actions: [
        if (beside)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [counted, const SizedBox(width: 10), refresh],
          )
        else
          refresh,
      ],
      children: [
        if (!beside && !compact) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: counted,
            ),
          ),
          const SizedBox(height: 10),
        ],
        TransportIssuesStrip(
          controller: controller,
          onOpen: _showIssues,
          onCreateTrip: (issue) => _editAssignment(null, issue),
        ),
        const SizedBox(height: 10),
        AdminUnderlineTabs(
          keyPrefix: 'admin-transport-section',
          labels: [s.adminTrips, s.tripSeriesTab, s.m379, s.stopsTab],
          counts: [null, standingTrips, controller.vehicles.length, null],
          selected: _section,
          onSelected: (value) {
            setState(() => _section = value);
            // The list is searched by the server with what is typed.
            if (value == 1) _showStanding();
          },
          action: AdminHeaderAction(
            label: switch (_section) {
              0 => s.m386,
              1 => s.tripSeriesAdd,
              2 => s.m381,
              _ => s.stopAdd,
            },
            icon: switch (_section) {
              0 => Icons.add_road_rounded,
              1 => Icons.event_repeat_rounded,
              2 => Icons.add_rounded,
              _ => Icons.add_location_alt_outlined,
            },
            onPressed: controller.actionLoading
                ? null
                : _section == 3
                ? _addStop
                : _section == 2
                ? () => _editVehicle()
                : activeVehicles == 0
                ? null
                : _section == 1
                ? () => _editSeries()
                : () => _editAssignment(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('admin-transport-search'),
                controller: _search,
                onChanged: _setSearch,
                decoration: InputDecoration(
                  hintText: switch (_section) {
                    0 => s.adminTransportSearch,
                    1 => s.tripSeriesSearch,
                    2 => s.transportVehicleSearch,
                    _ => s.stopSearchHint,
                  },
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          key: const ValueKey('admin-transport-search-clear'),
                          tooltip: s.adminClearSearch,
                          onPressed: () {
                            _search.clear();
                            _setSearch('');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            // The filters apply to dated trips only.
            if (_section == 0) ...[
              const SizedBox(width: 10),
              FiltersButton(
                id: 'admin-transport',
                activeCount:
                    (_statusFilter == null ? 0 : 1) + (_specialOnly ? 1 : 0),
                onPressed: _showFilters,
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        if (_section == 0) ...[
          if (activeVehicles == 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                s.m383,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ),
          _dayBoard(context),
        ] else if (_section == 1) ...[
          if (activeVehicles == 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                s.m383,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ),
          // A thin bar while the server answers; the page on screen stays
          // in place until then.
          SizedBox(
            height: 12,
            child: controller.standingLoading
                ? const Center(
                    child: LinearProgressIndicator(
                      key: ValueKey('admin-standing-loading'),
                      minHeight: 2,
                    ),
                  )
                : null,
          ),
          if (controller.standingError != null && !controller.standingLoading)
            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_off_outlined),
                title: Text(controller.standingError!),
                trailing: IconButton(
                  key: const ValueKey('admin-standing-retry'),
                  tooltip: s.m606,
                  onPressed: controller.loadStandingTrips,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ),
            )
          else if (standing.isEmpty && !controller.standingLoading)
            _EmptyTransportCard(
              key: const ValueKey('admin-standing-empty'),
              icon: Icons.event_repeat_rounded,
              title: controller.standingSearch.trim().isEmpty
                  ? s.tripSeriesEmptyTitle
                  : s.pickerSearchEmpty,
              subtitle: s.tripSeriesEmptyHint,
            ),
          // The page being replaced is dimmed and cannot be acted on.
          IgnorePointer(
            ignoring: controller.standingLoading,
            child: AnimatedOpacity(
              opacity: controller.standingLoading ? .55 : 1,
              duration: const Duration(milliseconds: 150),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _standingList(context),
              ),
            ),
          ),
          if (controller.standingTotal > 0) ...[
            const SizedBox(height: 10),
            Pager(
              id: 'admin-standing',
              page: controller.standingPage,
              pages: controller.standingPages,
              total: controller.standingTotal,
              loading: controller.standingLoading,
              onPage: (page) => controller.loadStandingTrips(page: page),
            ),
          ],
        ] else if (_section == 3) ...[
          StopsSection(controller: controller, query: _query),
        ] else ...[
          if (vehicles.isEmpty)
            _EmptyTransportCard(
              icon: Icons.directions_bus_outlined,
              title: _query.isEmpty ? s.m382 : s.m39,
              subtitle: s.m383,
            )
          else
            _vehicleList(context, vehicles),
        ],
      ],
    );
  }
}

/// The figures of transport in one line beside the title.
class _TransportFigures extends StatelessWidget {
  const _TransportFigures({required this.figures});

  /// What is counted, and how many of it there are.
  final List<(String, int)> figures;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, figure) in figures.indexed) ...[
              if (index > 0)
                VerticalDivider(
                  width: 1,
                  color: colors.outlineVariant.withValues(alpha: .6),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      figure.$1,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${figure.$2}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        height: 1.15,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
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

/// The date whose trips are on screen, with the week it stands in: a day is
/// opened by tapping it, another week by the arrows, any date from the
/// calendar.
class _TripDayHeader extends StatelessWidget {
  const _TripDayHeader({
    required this.date,
    required this.today,
    required this.summary,
    required this.issueDays,
    required this.onDay,
    required this.onPick,
  });

  final DateTime date, today;

  /// How many trips the day has and where they stand; empty when unknown.
  final String summary;

  /// The days, as `YYYY-MM-DD`, that have something to look at.
  final Set<String> issueDays;
  final ValueChanged<DateTime> onDay;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.localeOf(context).languageCode;
    // The week starts on the day it starts on in the language of the app.
    final lead =
        (date.weekday % 7 -
            MaterialLocalizations.of(context).firstDayOfWeekIndex +
            7) %
        7;
    final first = DateUtils.addDaysToDate(date, -lead);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 780;
        final name = DateFormat(
          wide ? 'EEEE, d MMMM' : 'EE, d MMMM',
          locale,
        ).format(date);
        final title = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              capitalized(name),
              key: const ValueKey('admin-trips-date'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: wide ? 19 : 17,
              ),
            ),
            if (summary.isNotEmpty)
              Text(
                summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
          ],
        );
        final steps = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 6),
            SizedBox.square(
              dimension: 40,
              child: IconButton.outlined(
                key: const ValueKey('admin-trips-pick'),
                tooltip: s.tripsPickDate,
                onPressed: onPick,
                padding: EdgeInsets.zero,
                iconSize: 20,
                icon: const Icon(Icons.calendar_month_outlined),
              ),
            ),
          ],
        );
        final week = Row(
          children: [
            for (var index = 0; index < 7; index++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: _WeekDayCell(
                    key: ValueKey(
                      'admin-trips-day-${dateOnly(DateUtils.addDaysToDate(first, index))}',
                    ),
                    day: DateUtils.addDaysToDate(first, index),
                    selected: index == lead,
                    today: DateUtils.isSameDay(
                      DateUtils.addDaysToDate(first, index),
                      today,
                    ),
                    issues: issueDays.contains(
                      dateOnly(DateUtils.addDaysToDate(first, index)),
                    ),
                    onTap: () => onDay(DateUtils.addDaysToDate(first, index)),
                  ),
                ),
              ),
          ],
        );
        return Padding(
          padding: wide
              ? const EdgeInsets.fromLTRB(20, 14, 13, 14)
              : const EdgeInsets.fromLTRB(14, 12, 9, 12),
          child: wide
              ? Row(
                  children: [
                    Expanded(child: title),
                    const SizedBox(width: 12),
                    steps,
                    const SizedBox(width: 14),
                    SizedBox(
                      width: (constraints.maxWidth * .44).clamp(340.0, 520.0),
                      child: week,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: title),
                        const SizedBox(width: 8),
                        steps,
                        const SizedBox(width: 3),
                      ],
                    ),
                    const SizedBox(height: 10),
                    week,
                  ],
                ),
        );
      },
    );
  }
}

/// A day of the week on screen.
class _WeekDayCell extends StatelessWidget {
  const _WeekDayCell({
    super.key,
    required this.day,
    required this.selected,
    required this.today,
    required this.issues,
    required this.onTap,
  });

  final DateTime day;
  final bool selected, today;

  /// Something on the day has to be looked at.
  final bool issues;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final cell = Material(
      color: selected ? colors.primary : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected || today ? colors.primary : colors.outlineVariant,
          width: today && !selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 58,
          // With large letters a narrow cell scales its content down.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _weekdayName(context, day.weekday, short: true),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? colors.onPrimary
                          : today
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '${day.day}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 19,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      color: selected ? colors.onPrimary : colors.onSurface,
                    ),
                  ),
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(top: 1),
                    decoration: BoxDecoration(
                      color: !issues
                          ? Colors.transparent
                          : selected
                          ? colors.onPrimary
                          : colors.error,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      selected: selected,
      button: true,
      child: issues
          ? Tooltip(message: S.of(context).tripsDayHasIssues, child: cell)
          : cell,
    );
  }
}

/// Stands between the trips that have left and those still to leave.
class _NowLine extends StatelessWidget {
  const _NowLine({required this.time});

  final String time;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      key: const ValueKey('admin-trips-now'),
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      color: colors.primary.withValues(alpha: .06),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: colors.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            S.of(context).tripsNow(time),
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Divider(
              height: 1,
              color: colors.primary.withValues(alpha: .3),
            ),
          ),
        ],
      ),
    );
  }
}

/// Names a group of a list and says in a line what belongs to it.
class _GroupHeading extends StatelessWidget {
  const _GroupHeading({required this.title, required this.hint});

  final String title, hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Wrap(
        spacing: 12,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          Text(
            hint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTransportCard extends StatelessWidget {
  const _EmptyTransportCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Card(
    child: AdminEmptyState(icon: icon, title: title, subtitle: subtitle),
  );
}

// The columns of the lists on a wide screen: a positive width is fixed, a
// negative one a share of what is left.
const _tripColumns = <double>[88, -17, -10, -10, 112, 128, 84];
const _seriesColumns = <double>[88, -15, -10, 290, -10, 128];
const _vehicleColumns = <double>[-16, -10, 120, 148, 84];

/// Something that can be done with a row from its menu.
typedef _MenuEntry = ({
  String id,
  String label,
  VoidCallback action,
  bool danger,
});

/// The less frequent actions of a row, behind one button. Nothing to do
/// leaves its room empty, so the rows stay in line.
class _RowMenu extends StatelessWidget {
  const _RowMenu({required this.id, required this.entries});

  /// The key of the button; each entry has a key of its own.
  final String id;
  final List<_MenuEntry> entries;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 40,
    child: entries.isEmpty
        ? null
        : PopupMenuButton<VoidCallback>(
            key: ValueKey(id),
            tooltip: S.of(context).transportMoreActions,
            padding: EdgeInsets.zero,
            iconSize: 20,
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              for (final entry in entries)
                PopupMenuItem(
                  key: ValueKey(entry.id),
                  value: entry.action,
                  child: Text(
                    entry.label,
                    style: entry.danger
                        ? TextStyle(color: Theme.of(context).colorScheme.error)
                        : null,
                  ),
                ),
            ],
          ),
  );
}

/// An action of a row as a small button.
class _RowIconButton extends StatelessWidget {
  const _RowIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.tonal = false,
    this.danger = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Stands out from the buttons beside it.
  final bool tonal;

  /// Removes something: drawn in the colour of an error while it can be
  /// pressed.
  final bool danger;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 40,
    child: tonal
        ? IconButton.filledTonal(
            tooltip: tooltip,
            onPressed: onPressed,
            padding: EdgeInsets.zero,
            iconSize: 20,
            icon: Icon(icon),
          )
        : IconButton(
            tooltip: tooltip,
            onPressed: onPressed,
            padding: EdgeInsets.zero,
            iconSize: 20,
            icon: Icon(
              icon,
              color: danger && onPressed != null
                  ? Theme.of(context).colorScheme.error
                  : null,
            ),
          ),
  );
}

/// A few words in the colour of what they say.
class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .13),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: statusTone(context, color),
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// When a trip leaves and which way it goes.
class _DepartureCell extends StatelessWidget {
  const _DepartureCell({
    required this.time,
    required this.inbound,
    this.off = false,
    this.note,
  });

  final String time;
  final bool inbound;

  /// The trip does not run: its time is struck out.
  final bool off;

  /// Something to know about the time, shown as a mark beside it.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final way = off
        ? colors.onSurfaceVariant
        : inbound
        ? colors.primary
        : colors.tertiary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                time,
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 21,
                  height: 1.15,
                  letterSpacing: -.3,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: off ? colors.onSurfaceVariant : null,
                  decoration: off ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            if (note case final note?) ...[
              const SizedBox(width: 4),
              Tooltip(
                message: note,
                child: Icon(
                  Icons.nights_stay_outlined,
                  size: 14,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              inbound ? Icons.north_east_rounded : Icons.south_west_rounded,
              size: 13,
              color: way,
            ),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                inbound ? s.transportInbound : s.transportOutbound,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: way,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Two lines of a row: what matters, and what explains it.
class _TwoLines extends StatelessWidget {
  const _TwoLines({required this.first, required this.second});

  final String first, second;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          first,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          second,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// What a dated trip is called. An ordinary day of a standing trip carries
/// its mark; a trip of its own and a day changed by hand say so in words.
class _TripName extends StatelessWidget {
  const _TripName({required this.trip});

  final DriverAssignment trip;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        if (trip.seriesId != null && !trip.seriesDetached) ...[
          Tooltip(
            message: s.tripSeriesBadge,
            child: Icon(
              Icons.event_repeat_rounded,
              size: 15,
              color: colors.outline,
            ),
          ),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            trip.routeLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(fontSize: 15),
          ),
        ),
        if (trip.seriesId == null) ...[
          const SizedBox(width: 7),
          _Badge(label: s.tripSingleBadge, color: colors.primary),
        ] else if (trip.seriesDetached) ...[
          const SizedBox(width: 7),
          _Badge(label: s.tripChangedBadge, color: handChangedColor),
        ],
      ],
    );
  }
}

/// The stops of a trip in the order they are reached.
String _stopsLine(BuildContext context, List<TripStop> stops) => stops.isEmpty
    ? S.of(context).tripStopsEmpty
    : stops.map((stop) => stop.name).join(' → ');

/// How full a trip is; opens its passengers.
class _LoadButton extends StatelessWidget {
  const _LoadButton({required this.trip, required this.onTap, this.bar = true});

  final DriverAssignment trip;
  final VoidCallback onTap;

  /// Shows the share of the seats taken under the numbers.
  final bool bar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final over = trip.passengerCount > trip.vehicleCapacity;
    final off = trip.status == DriverAssignmentStatus.cancelled;
    final color = off
        ? colors.onSurfaceVariant
        : over
        ? colors.error
        : colors.onSurface;
    return Tooltip(
      message: S.of(context).m598,
      child: InkWell(
        key: ValueKey('trip-passengers-${trip.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.groups_outlined, size: 17, color: color),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '${trip.passengerCount} / ${trip.vehicleCapacity}',
                      maxLines: 1,
                      softWrap: false,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: color,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              if (bar) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: trip.vehicleCapacity <= 0
                        ? 0
                        : (trip.passengerCount / trip.vehicleCapacity).clamp(
                            0,
                            1,
                          ),
                    minHeight: 5,
                    backgroundColor: colors.surfaceContainerHighest,
                    color: off
                        ? colors.outlineVariant
                        : over
                        ? colors.error
                        : colors.tertiary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// What can be done with a dated trip from its menu; [onEdit] is among it
/// where the row has no button for it.
List<_MenuEntry> _tripMenu(
  BuildContext context,
  DriverAssignment trip, {
  VoidCallback? onEdit,
  required VoidCallback? onCancel,
  required VoidCallback? onArchive,
}) {
  final s = S.of(context);
  return [
    if (onEdit != null)
      (
        id: 'trip-edit-${trip.id}',
        label: s.m393,
        action: onEdit,
        danger: false,
      ),
    if (onCancel != null)
      (
        id: 'trip-cancel-${trip.id}',
        label: s.m371,
        action: onCancel,
        danger: false,
      ),
    if (onArchive != null)
      (
        id: 'trip-delete-${trip.id}',
        label: s.m59,
        action: onArchive,
        danger: true,
      ),
  ];
}

/// A dated trip as a row of the day's table.
class _TripRow extends StatelessWidget {
  const _TripRow({
    required this.trip,
    required this.onEdit,
    required this.onCancel,
    required this.onArchive,
    required this.onPassengers,
  });

  final DriverAssignment trip;
  final VoidCallback? onEdit, onCancel, onArchive;
  final VoidCallback onPassengers;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final departure = trip.departureDateTime;
    return Padding(
      key: ValueKey('trip-${trip.id}'),
      padding: listRowPadding,
      child: ListColumns(
        widths: _tripColumns,
        cells: [
          _DepartureCell(
            time: departure == null ? '—' : _displayTime(departure),
            inbound: trip.inbound,
            off: trip.status == DriverAssignmentStatus.cancelled,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _TripName(trip: trip),
              const SizedBox(height: 2),
              Text(
                _stopsLine(context, trip.stops),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          _TwoLines(
            first: trip.workplaceName,
            second: trip.shiftTypeName ?? s.m412,
          ),
          _TwoLines(first: trip.driverName, second: trip.vehicleLabel),
          _LoadButton(trip: trip, onTap: onPassengers),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatePill(
              label: trip.status.label,
              color: _colorForStatus(trip.status),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (onEdit != null)
                _RowIconButton(
                  icon: Icons.edit_outlined,
                  tooltip: s.m393,
                  onPressed: onEdit,
                )
              else
                const SizedBox(width: 40),
              const SizedBox(width: 4),
              _RowMenu(
                id: 'trip-menu-${trip.id}',
                entries: _tripMenu(
                  context,
                  trip,
                  onCancel: onCancel,
                  onArchive: onArchive,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A dated trip as a card, where a table has no room.
class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.trip,
    required this.onEdit,
    required this.onCancel,
    required this.onArchive,
    required this.onPassengers,
  });

  final DriverAssignment trip;
  final VoidCallback? onEdit, onCancel, onArchive;
  final VoidCallback onPassengers;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final departure = trip.departureDateTime;
    return Card(
      key: ValueKey('trip-${trip.id}'),
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: _DepartureCell(
                    time: departure == null ? '—' : _displayTime(departure),
                    inbound: trip.inbound,
                    off: trip.status == DriverAssignmentStatus.cancelled,
                  ),
                ),
                _RowMenu(
                  id: 'trip-menu-${trip.id}',
                  entries: _tripMenu(
                    context,
                    trip,
                    onEdit: onEdit,
                    onCancel: onCancel,
                    onArchive: onArchive,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TripName(trip: trip),
                  const SizedBox(height: 4),
                  Text(
                    '${trip.workplaceName} · ${trip.shiftTypeName ?? s.m412}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${trip.driverName} · ${trip.vehicleLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: StatePill(
                      label: trip.status.label,
                      color: _colorForStatus(trip.status),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _LoadButton(trip: trip, onTap: onPassengers, bar: false),
                const SizedBox(width: 4),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The days of the week a standing trip runs on, each with its time: a day
/// that leaves at another time than usual stands out, a day without the
/// trip is left empty.
class _SeriesWeek extends StatelessWidget {
  const _SeriesWeek({required this.series});

  final TripSeries series;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        for (var weekday = 1; weekday <= 7; weekday++)
          Expanded(
            child: Builder(
              builder: (context) {
                final runs = series.weekdays.contains(weekday);
                final time = series.timeOn(weekday);
                final usual = time == series.departureTime;
                final color = !runs
                    ? colors.onSurfaceVariant
                    : usual
                    ? colors.onPrimaryContainer
                    : colors.onPrimary;
                return Container(
                  height: 38,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: !runs
                        ? null
                        : usual
                        ? colors.primaryContainer.withValues(alpha: .65)
                        : colors.primary,
                    border: runs
                        ? null
                        : Border.all(
                            color: colors.outlineVariant.withValues(alpha: .7),
                          ),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  // With large letters the cell scales its content down.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _weekdayName(context, weekday, short: true),
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                              color: color,
                            ),
                          ),
                          Text(
                            runs ? time : '—',
                            key: ValueKey(
                              'trip-series-day-${series.id}-$weekday',
                            ),
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// How long a standing trip runs and what was done to its days by hand, as
/// the server counted it.
class _SeriesNotes extends StatelessWidget {
  const _SeriesNotes({required this.series});

  final TripSeries series;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final small = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12,
      color: colors.onSurfaceVariant,
    );
    final today = dateOnly(DateTime.now());
    // Dates that are over say nothing any more.
    final specialDates = series.dateTimes.keys
        .where((date) => date.compareTo(today) >= 0)
        .length;
    return Wrap(
      spacing: 10,
      runSpacing: 1,
      children: [
        Text(_seriesValidity(context, series), style: small),
        if (specialDates > 0)
          Text('${s.tripSeriesExceptions}: $specialDates', style: small),
        if (series.changedDays > 0)
          Text(
            s.tripSeriesChangedDays(series.changedDays),
            style: small?.copyWith(
              color: statusTone(context, handChangedColor),
              fontWeight: FontWeight.w600,
            ),
          ),
        if (series.cancelledDays > 0)
          Text(
            s.tripSeriesCancelledDays(series.cancelledDays),
            style: small?.copyWith(
              color: colors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

/// Who drives a standing trip; one made from an old route waits for a crew.
class _SeriesCrew extends StatelessWidget {
  const _SeriesCrew({required this.series});

  final TripSeries series;

  @override
  Widget build(BuildContext context) {
    if (series.isActive) {
      return _TwoLines(
        first: series.driverName ?? '—',
        second: series.vehicleDisplayName ?? '—',
      );
    }
    return Text(
      S.of(context).tripSeriesDraft,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: statusTone(context, handChangedColor),
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// The buttons of a standing trip: the calendar of its days, its settings
/// and its removal.
class _SeriesActions extends StatelessWidget {
  const _SeriesActions({
    required this.series,
    required this.onEdit,
    required this.onDelete,
    required this.onTimes,
  });

  final TripSeries series;
  final VoidCallback? onEdit, onDelete, onTimes;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RowIconButton(
          key: ValueKey('trip-series-times-${series.id}'),
          icon: Icons.calendar_month_outlined,
          tooltip: s.tripDayTimesAction,
          onPressed: onTimes,
          tonal: true,
        ),
        const SizedBox(width: 4),
        _RowIconButton(
          key: ValueKey('trip-series-edit-${series.id}'),
          icon: Icons.edit_outlined,
          tooltip: s.tripSeriesEdit,
          onPressed: onEdit,
        ),
        const SizedBox(width: 4),
        _RowIconButton(
          key: ValueKey('trip-series-delete-${series.id}'),
          icon: Icons.delete_outline_rounded,
          tooltip: s.m59,
          onPressed: onDelete,
          danger: true,
        ),
      ],
    );
  }
}

/// What the time of a standing trip has to say about the day it leaves on.
String? _seriesNight(BuildContext context, TripSeries series) =>
    series.serviceDayOffset == 0
    ? null
    : series.serviceDayOffset > 0
    ? S.of(context).tripSeriesNextDay
    : S.of(context).tripSeriesPreviousDay;

/// A standing trip by days of the week as a row: its route and crew once,
/// with the days it runs on and when it leaves on each of them.
class _SeriesRow extends StatelessWidget {
  const _SeriesRow({
    required this.series,
    required this.onEdit,
    required this.onDelete,
    required this.onTimes,
  });

  final TripSeries series;
  final VoidCallback? onEdit, onDelete;

  /// Opens the calendar of the trip, where the stop times of one day are
  /// changed.
  final VoidCallback? onTimes;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Padding(
      key: ValueKey('trip-series-${series.id}'),
      padding: listRowPadding,
      child: ListColumns(
        widths: _seriesColumns,
        cells: [
          _DepartureCell(
            time: series.departureTime,
            inbound: series.inbound,
            note: _seriesNight(context, series),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                series.routeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 2),
              Text(
                _stopsLine(context, series.stops),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          _TwoLines(
            first: series.workplaceName,
            second: series.shiftTypeName ?? s.m412,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _SeriesWeek(series: series),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _SeriesNotes(series: series),
              ),
            ],
          ),
          _SeriesCrew(series: series),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _SeriesActions(
              series: series,
              onEdit: onEdit,
              onDelete: onDelete,
              onTimes: onTimes,
            ),
          ),
        ],
      ),
    );
  }
}

/// A standing trip by days of the week as a card, where a table has no
/// room.
class _SeriesCard extends StatelessWidget {
  const _SeriesCard({
    required this.series,
    required this.onEdit,
    required this.onDelete,
    required this.onTimes,
  });

  final TripSeries series;
  final VoidCallback? onEdit, onDelete, onTimes;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      key: ValueKey('trip-series-${series.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: _DepartureCell(
                    time: series.departureTime,
                    inbound: series.inbound,
                    note: _seriesNight(context, series),
                  ),
                ),
                _SeriesActions(
                  series: series,
                  onEdit: onEdit,
                  onDelete: onDelete,
                  onTimes: onTimes,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    series.routeName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${series.workplaceName} · ${series.shiftTypeName ?? s.m412}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                  Text(
                    _stopsLine(context, series.stops),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                  const SizedBox(height: 8),
                  _SeriesCrew(series: series),
                  const SizedBox(height: 12),
                  _SeriesWeek(series: series),
                  const SizedBox(height: 8),
                  _SeriesNotes(series: series),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A commute by the employees' schedule: its people and, for every shift,
/// the trip to work and the trip back side by side.
class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.issues,
    required this.onEdit,
    required this.onDelete,
    required this.onTimes,
  });

  final TripPlan plan;
  final int issues;
  final VoidCallback? onEdit, onDelete;

  /// Opens the calendar of the commute, where the stop times of one day of
  /// one of its trips are changed.
  final VoidCallback? onTimes;

  static const _columns = <double>[-11, -10, -10];

  Widget _leg(BuildContext context, TripSeries? leg) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    if (leg == null) return Text('—', style: muted);
    final offset = leg.serviceDayOffset;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text:
                    '${leg.departureTime}${offset == 0 ? '' : ' (${offset > 0 ? '+' : ''}$offset)'}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              TextSpan(text: '  ${leg.driverName ?? '—'}'),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium,
        ),
        Text(
          leg.vehicleDisplayName ?? '—',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: muted,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    // The trips of a shift side by side: there and back.
    final shifts =
        <
          String,
          ({String name, List<TripSeries> there, List<TripSeries> back})
        >{};
    for (final leg in plan.legs) {
      final shift = shifts.putIfAbsent(
        leg.shiftTypeId ?? leg.shiftTypeName ?? '',
        () => (name: leg.shiftTypeName ?? s.m412, there: [], back: []),
      );
      (leg.inbound ? shift.there : shift.back).add(leg);
    }
    final line = Divider(
      height: 1,
      color: colors.outlineVariant.withValues(alpha: .6),
    );
    Widget heading(IconData? icon, String text, Color color) => Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 3),
        ],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
    final byHand = [
      if (plan.changedDays > 0) s.tripSeriesChangedDays(plan.changedDays),
      if (plan.cancelledDays > 0) s.tripSeriesCancelledDays(plan.cancelledDays),
    ].join(' · ');
    return Card(
      key: ValueKey('trip-plan-${plan.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Row(
                children: [
                  const AdminIconBadge(icon: Icons.groups_2_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${plan.workplaceName} · ${s.tripPlanMembers(plan.members.length)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (issues > 0) ...[
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatePill(
                  label: s.transportIssuesCount(issues),
                  color: colors.error,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: .6),
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      color: colors.surfaceContainerLow,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: ListColumns(
                        widths: _columns,
                        gap: 10,
                        cells: [
                          heading(
                            null,
                            s.tripColumnShift,
                            colors.onSurfaceVariant,
                          ),
                          heading(
                            Icons.north_east_rounded,
                            s.transportInbound,
                            colors.primary,
                          ),
                          heading(
                            Icons.south_west_rounded,
                            s.transportOutbound,
                            colors.tertiary,
                          ),
                        ],
                      ),
                    ),
                    for (final shift in shifts.values)
                      for (
                        var index = 0;
                        index < shift.there.length || index < shift.back.length;
                        index++
                      ) ...[
                        line,
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          child: ListColumns(
                            widths: _columns,
                            gap: 10,
                            cells: [
                              Text(
                                index == 0 ? shift.name : '',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              _leg(
                                context,
                                index < shift.there.length
                                    ? shift.there[index]
                                    : null,
                              ),
                              _leg(
                                context,
                                index < shift.back.length
                                    ? shift.back[index]
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ],
                  ],
                ),
              ),
            ),
            if (byHand.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                byHand,
                style: muted?.copyWith(
                  color: statusTone(context, handChangedColor),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FilledButton.tonalIcon(
                      key: ValueKey('trip-plan-times-${plan.id}'),
                      onPressed: onTimes,
                      icon: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: Text(
                        s.tripCalendarAction,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _RowIconButton(
                  key: ValueKey('trip-plan-edit-${plan.id}'),
                  icon: Icons.edit_outlined,
                  tooltip: s.m58,
                  onPressed: onEdit,
                ),
                _RowIconButton(
                  key: ValueKey('trip-plan-delete-${plan.id}'),
                  icon: Icons.delete_outline_rounded,
                  tooltip: s.m59,
                  onPressed: onDelete,
                  danger: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What can be done with a bus from its menu; [onEdit] is among it where
/// the row has no button for it.
List<_MenuEntry> _vehicleMenu(
  BuildContext context,
  Vehicle vehicle, {
  VoidCallback? onEdit,
  required VoidCallback? onDeactivate,
  required VoidCallback? onDelete,
}) {
  final s = S.of(context);
  return [
    if (onEdit != null)
      (
        id: 'admin-vehicle-edit-${vehicle.id}',
        label: s.m391,
        action: onEdit,
        danger: false,
      ),
    if (onDeactivate != null)
      (
        id: 'admin-vehicle-deactivate-${vehicle.id}',
        label: s.m392,
        action: onDeactivate,
        danger: false,
      ),
    if (onDelete != null)
      (
        id: 'admin-vehicle-delete-${vehicle.id}',
        label: s.m59,
        action: onDelete,
        danger: true,
      ),
  ];
}

/// A bus as a row of the table of buses.
class _VehicleRow extends StatelessWidget {
  const _VehicleRow({
    required this.vehicle,
    required this.onEdit,
    required this.onDeactivate,
    required this.onDelete,
  });

  final Vehicle vehicle;
  final VoidCallback? onEdit, onDeactivate, onDelete;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Padding(
      key: ValueKey('admin-vehicle-${vehicle.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: ListColumns(
        widths: _vehicleColumns,
        cells: [
          Row(
            children: [
              const AdminIconBadge(
                icon: Icons.directions_bus_rounded,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  vehicle.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(fontSize: 15),
                ),
              ),
            ],
          ),
          Text(
            _vehicleKindLabel(context, vehicle.kind),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            '${vehicle.capacity}',
            style: theme.textTheme.titleSmall?.copyWith(
              fontSize: 15,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatePill(
              label: vehicle.isActive ? s.m55 : s.m390,
              color: vehicle.isActive
                  ? const Color(0xFF0F766E)
                  : const Color(0xFF64748B),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _RowIconButton(
                icon: Icons.edit_outlined,
                tooltip: s.m391,
                onPressed: onEdit,
              ),
              const SizedBox(width: 4),
              _RowMenu(
                id: 'admin-vehicle-menu-${vehicle.id}',
                entries: _vehicleMenu(
                  context,
                  vehicle,
                  onDeactivate: onDeactivate,
                  onDelete: onDelete,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A bus as a card, where a table has no room.
class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.vehicle,
    required this.onEdit,
    required this.onDeactivate,
    required this.onDelete,
  });

  final Vehicle vehicle;
  final VoidCallback? onEdit, onDeactivate, onDelete;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 0.0),
      key: ValueKey('admin-vehicle-${vehicle.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        child: Row(
          children: [
            const AdminIconBadge(icon: Icons.directions_bus_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    vehicle.displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.vehicleDetails(
                      _vehicleKindLabel(context, vehicle.kind),
                      vehicle.capacity,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  StatePill(
                    label: vehicle.isActive ? s.m55 : s.m390,
                    color: vehicle.isActive
                        ? const Color(0xFF0F766E)
                        : const Color(0xFF64748B),
                  ),
                ],
              ),
            ),
            _RowMenu(
              id: 'admin-vehicle-menu-${vehicle.id}',
              entries: _vehicleMenu(
                context,
                vehicle,
                onEdit: onEdit,
                onDeactivate: onDeactivate,
                onDelete: onDelete,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A new standing trip is either a template by days of the week or a commute
/// by the employees' schedule; the choice stands above either form.
class _StandingTripDialog extends StatefulWidget {
  const _StandingTripDialog({required this.controller});

  final AppController controller;

  @override
  State<_StandingTripDialog> createState() => _StandingTripDialogState();
}

class _StandingTripDialogState extends State<_StandingTripDialog> {
  bool _bySchedule = false;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final mode = TripSwitch<bool>(
      key: const ValueKey('standing-trip-mode'),
      value: _bySchedule,
      options: [(false, s.tripModeWeekdays), (true, s.tripModeSchedule)],
      onChanged: (value) => setState(() => _bySchedule = value),
    );
    return _bySchedule
        ? TripPlanEditorDialog(controller: widget.controller, header: mode)
        : _TripSeriesEditorDialog(controller: widget.controller, header: mode);
  }
}

String _vehicleKindLabel(BuildContext context, String kind) =>
    vehicleKindLabel(S.of(context), kind);

class _VehicleEditorDialog extends StatefulWidget {
  const _VehicleEditorDialog({required this.controller, this.vehicle});

  final AppController controller;
  final Vehicle? vehicle;

  @override
  State<_VehicleEditorDialog> createState() => _VehicleEditorDialogState();
}

class _VehicleEditorDialogState extends State<_VehicleEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.vehicle?.displayName ?? '',
  );
  late final _kind = TextEditingController(text: widget.vehicle?.kind ?? '');
  late final _capacity = TextEditingController(
    text: '${widget.vehicle?.capacity ?? 50}',
  );
  late bool _active = widget.vehicle?.isActive ?? true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _kind.dispose();
    _capacity.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = VehicleInput(
      displayName: _name.text.trim(),
      kind: _kind.text.trim(),
      capacity: int.parse(_capacity.text.trim()),
      isActive: _active,
    );
    final success = widget.vehicle == null
        ? await widget.controller.createVehicle(input)
        : await widget.controller.updateVehicle(widget.vehicle!, input);
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? S.of(context).m394;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return TransportEditorDialog(
      title: widget.vehicle == null ? s.m395 : s.m391,
      subtitle: s.transportVehicleHint,
      icon: Icons.directions_bus_rounded,
      width: 500,
      saving: _saving,
      onSave: _save,
      error: _error,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const ValueKey('vehicle-name'),
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: s.m396,
                prefixIcon: const Icon(Icons.directions_bus_outlined),
                counterText: '',
              ),
              validator: (value) =>
                  (value?.trim().length ?? 0) < 2 ? s.m397 : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _kind,
              textInputAction: TextInputAction.next,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: s.m400,
                counterText: '',
                prefixIcon: const Icon(Icons.category_outlined),
              ),
              validator: (value) =>
                  (value?.trim().length ?? 0) < 2 ? s.m401 : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('vehicle-capacity'),
              controller: _capacity,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: s.m402,
                prefixIcon: const Icon(
                  Icons.airline_seat_recline_normal_rounded,
                ),
              ),
              validator: (value) {
                final parsed = int.tryParse(value?.trim() ?? '');
                return parsed == null || parsed < 1 || parsed > 500
                    ? s.m403
                    : null;
              },
              onFieldSubmitted: (_) {
                if (!_saving) _save();
              },
            ),
            const SizedBox(height: 16),
            Card(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              child: SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                value: _active,
                onChanged: (value) => setState(() => _active = value),
                title: Text(
                  s.m404,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                subtitle: Text(
                  s.transportVehicleAvailability,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DriverAssignmentEditorDialog extends StatefulWidget {
  const _DriverAssignmentEditorDialog({
    required this.controller,
    this.assignment,
    this.need,
  });

  final AppController controller;
  final DriverAssignment? assignment;

  /// Somebody the common trip does not suit: a new trip starts from the
  /// day, the direction and the hour this person needs.
  final TransportIssue? need;

  @override
  State<_DriverAssignmentEditorDialog> createState() =>
      _DriverAssignmentEditorDialogState();
}

/// The drivers a trip can be given to, for the dialogs that edit one. They
/// are read from the server when the dialog opens: the page keeps no list of
/// the staff to pick them from.
mixin _DriverChoice<T extends StatefulWidget> on State<T> {
  /// Where the drivers are read from.
  AppController get _driverSource;

  /// The driver chosen in the dialog; one who is not among those read gives
  /// way to the first of them.
  String? get _driverId;
  set _driverId(String? value);

  List<AppUser> _availableDrivers = const [];
  bool _driversLoaded = false;

  Future<void> _loadDrivers() async {
    final drivers = await _driverSource.activeDrivers();
    if (!mounted) return;
    setState(() {
      _availableDrivers = drivers;
      _driversLoaded = true;
      if (!drivers.any((item) => item.id == _driverId)) {
        _driverId = drivers.firstOrNull?.id;
      }
    });
  }
}

class _DriverAssignmentEditorDialogState
    extends State<_DriverAssignmentEditorDialog>
    with _DriverChoice {
  @override
  AppController get _driverSource => widget.controller;

  final _formKey = GlobalKey<FormState>();
  List<TransportPassenger> _passengers = const [];
  int _passengerGeneration = 0;
  bool _loadingPassengers = false;
  String? _passengerError;
  String? _error;

  @override
  void dispose() {
    _passengerGeneration++;
    _name.dispose();
    super.dispose();
  }

  Future<void> _reloadPassengers() async {
    final generation = ++_passengerGeneration;
    final workplaceId = _workplaceId;
    final token = widget.controller.token;
    setState(() {
      _passengers = const [];
      _passengerError = null;
      _loadingPassengers = workplaceId != null && token != null;
    });
    if (!_loadingPassengers) return;
    final repository = widget.controller.repository;
    try {
      // A trip as it was saved has its own passengers, with the people put
      // on it or taken off it by hand; a changed one is worked out anew.
      final passengers = _asSaved
          ? await repository.getTransportPassengers(
              token!,
              widget.assignment!.id,
            )
          : await repository.previewTransportPassengers(
              token!,
              workplaceId: workplaceId!,
              serviceDate: dateOnly(_date),
              shiftTypeId: _shiftTypeId,
              shiftWorkDate: dateOnly(_shiftDate),
              transportDirection: _direction,
              departureTime: _clockText(_time),
              workplaceOffsetMinutes: _workplaceOffset,
              stopIds: [for (final stop in _stops) stop.stopId],
            );
      if (!mounted || generation != _passengerGeneration) return;
      setState(() {
        _passengers = passengers;
        _loadingPassengers = false;
      });
    } catch (error) {
      if (!mounted || generation != _passengerGeneration) return;
      setState(() {
        _loadingPassengers = false;
        _passengerError = error is RepositoryException
            ? error.message
            : S.of(context).transportPassengersError;
      });
    }
  }

  late final _name = TextEditingController(text: widget.assignment?.name);
  late String? _workplaceId =
      widget.assignment?.workplaceId ??
      widget.need?.details['workplaceId']?.toString() ??
      (widget.controller.workplaces.length == 1
          ? widget.controller.workplaces.single.id
          : null);
  late List<TripStop> _stops = [...?widget.assignment?.stops];
  late int _workplaceOffset = widget.assignment?.workplaceOffsetMinutes ?? 0;

  Workplace? get _workplace => widget.controller.workplaceById(_workplaceId);

  String get _workplaceAddress => [
    _workplace?.address,
    _workplace?.city,
  ].whereType<String>().where((part) => part.isNotEmpty).join(', ');

  void _selectWorkplace(String? value) {
    if (_workplaceId == value) return;
    setState(() {
      _workplaceId = value;
      // A shift of another workplace does not go with this one.
      final shift = widget.controller.shiftTypes
          .where((type) => type.id == _shiftTypeId)
          .firstOrNull;
      if (shift?.workplaceId != null && shift?.workplaceId != value) {
        _shiftTypeId = null;
      }
    });
    _reloadPassengers();
  }

  /// When the person of [TransportIssue] has to be at work or leaves it.
  TimeOfDay? get _neededTime {
    final minutes = parseClockMinutes(
      widget.need?.details['requiredTime']?.toString() ?? '',
    );
    if (minutes == null) return null;
    // To work a little earlier, back a little later.
    final shifted = widget.need?.details['direction'] == 'outbound'
        ? minutes + 10
        : minutes - 40;
    final clock = (shifted + 1440) % 1440;
    return TimeOfDay(hour: clock ~/ 60, minute: clock % 60);
  }

  @override
  late String? _driverId = widget.assignment?.driverUserId;
  late String? _vehicleId =
      widget.assignment?.vehicleId ??
      widget.controller.vehicles.where((item) => item.isActive).firstOrNull?.id;
  late DateTime _date =
      DateTime.tryParse(
        widget.assignment?.serviceDate ?? widget.need?.serviceDate ?? '',
      ) ??
      DateTime.now();
  late TimeOfDay _time =
      _timeFrom(widget.assignment?.departureDateTime) ??
      _neededTime ??
      const TimeOfDay(hour: 6, minute: 0);
  late DriverAssignmentStatus _status =
      widget.assignment?.status ?? DriverAssignmentStatus.scheduled;
  bool _saving = false;
  late String? _shiftTypeId = widget.assignment?.shiftTypeId;
  late String _direction =
      widget.assignment?.transportDirection ??
      (widget.need?.details['direction'] == 'outbound'
          ? 'outbound'
          : 'inbound');
  late DateTime _shiftDate =
      DateTime.tryParse(widget.assignment?.shiftWorkDate ?? '') ?? _date;

  void _suggestShiftTime() {
    final type = widget.controller.shiftTypes
        .where((t) => t.id == _shiftTypeId)
        .firstOrNull;
    if (type == null) return;
    final start = parseClockMinutes(type.startTime) ?? 360;
    final total = start + (_direction == 'outbound' ? type.durationMinutes : 0);
    _date = DateTime(
      _shiftDate.year,
      _shiftDate.month,
      _shiftDate.day,
    ).add(Duration(days: total ~/ 1440));
  }

  // The other trips the chosen driver has on the chosen day: read for that
  // driver and day when either changes.
  List<DriverAssignment> _driverDay = const [];
  String? _driverDayKey;
  int _driverDayGeneration = 0;

  void _syncDriverDay() {
    final driver = _driverId;
    final key = driver == null ? null : '$driver|${dateOnly(_date)}';
    if (key == _driverDayKey) return;
    _driverDayKey = key;
    final generation = ++_driverDayGeneration;
    _driverDay = const [];
    if (driver == null) return;
    final date = _date;
    unawaited(() async {
      var trips = const <DriverAssignment>[];
      try {
        trips = await widget.controller.tripsOn(date, driverUserId: driver);
      } catch (_) {
        // The hint is left out; the server checks the crew on saving.
      }
      // Another driver or day was chosen meanwhile.
      if (!mounted || generation != _driverDayGeneration) return;
      setState(() => _driverDay = trips);
    }());
  }

  List<DriverAssignmentStatus> get _statusOptions {
    final current = widget.assignment?.status;
    return switch (current) {
      null => const [DriverAssignmentStatus.scheduled],
      DriverAssignmentStatus.scheduled => const [
        DriverAssignmentStatus.scheduled,
        DriverAssignmentStatus.inProgress,
        DriverAssignmentStatus.cancelled,
      ],
      DriverAssignmentStatus.inProgress => const [
        DriverAssignmentStatus.inProgress,
        DriverAssignmentStatus.completed,
        DriverAssignmentStatus.cancelled,
      ],
      DriverAssignmentStatus.cancelled => const [
        DriverAssignmentStatus.cancelled,
        DriverAssignmentStatus.scheduled,
      ],
      DriverAssignmentStatus.completed => const [
        DriverAssignmentStatus.completed,
      ],
    };
  }

  @override
  void initState() {
    super.initState();
    _loadDrivers();
    _reloadPassengers();
  }

  Future<void> _pickDate() async {
    final value = await showAppDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (value != null && mounted) setState(() => _date = value);
  }

  Future<void> _pickTime() async {
    final value = await showTimePicker(context: context, initialTime: _time);
    if (value != null && mounted) setState(() => _time = value);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_workplaceId == null || _driverId == null || _vehicleId == null) return;
    if (!TripStopsEditor.ordered(
      _stops,
      _direction != 'outbound',
      _workplaceOffset,
    )) {
      setState(() => _error = S.of(context).tripStopsOrderHint);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final departure = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    final input = DriverAssignmentInput(
      workplaceId: _workplaceId!,
      name: _name.text,
      shiftTypeId: _shiftTypeId,
      shiftWorkDate: _shiftTypeId == null ? null : dateOnly(_shiftDate),
      transportDirection: _direction,
      driverUserId: _driverId!,
      vehicleId: _vehicleId!,
      serviceDate: dateOnly(_date),
      departureAt: departure,
      stops: _stops,
      workplaceOffsetMinutes: _workplaceOffset,
      status: _status,
    );
    final success = widget.assignment == null
        ? await widget.controller.createDriverAssignment(input)
        : await widget.controller.updateDriverAssignment(
            widget.assignment!,
            input,
          );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? S.of(context).m405;
      });
    }
  }

  Future<void> _pickShiftDate() async {
    final value = await showAppDatePicker(
      context: context,
      initialDate: _shiftDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (value == null || !mounted) return;
    setState(() {
      _shiftDate = value;
      _suggestShiftTime();
    });
    _reloadPassengers();
  }

  void _setDirection(String value) {
    setState(() {
      _direction = value;
      // The workplace changes ends: its minutes start anew.
      _workplaceOffset = _direction == 'outbound'
          ? 0
          : (_stops.isEmpty ? 0 : _stops.last.offsetMinutes);
      _suggestShiftTime();
    });
    _reloadPassengers();
  }

  /// Whether the trip on screen is still the saved one: nothing that decides
  /// who rides it has been changed.
  bool get _asSaved {
    final trip = widget.assignment;
    if (trip == null) return false;
    final stops = trip.stops;
    return trip.workplaceId == _workplaceId &&
        trip.serviceDate == dateOnly(_date) &&
        trip.shiftTypeId == _shiftTypeId &&
        (_shiftTypeId == null || trip.shiftWorkDate == dateOnly(_shiftDate)) &&
        trip.transportDirection == _direction &&
        _timeFrom(trip.departureDateTime) == _time &&
        trip.workplaceOffsetMinutes == _workplaceOffset &&
        stops.length == _stops.length &&
        [
          for (final (index, stop) in stops.indexed)
            stop.stopId == _stops[index].stopId &&
                stop.offsetMinutes == _stops[index].offsetMinutes,
        ].every((same) => same);
  }

  /// The passengers of the saved trip, to put people on it or take them off
  /// as on the page of trips; what the window changes is shown here after.
  Future<void> _editPassengers() async {
    await showTripPassengers(context, widget.controller, widget.assignment!);
    if (mounted) _reloadPassengers();
  }

  void _showPassengers() => showDialog<void>(
    context: context,
    builder: (_) => _PassengerListDialog(
      controller: widget.controller,
      passengers: _passengers,
    ),
  );

  /// How many of the seats of [vehicle] the passengers take.
  String _seatsText(Vehicle? vehicle) {
    if (_workplaceId == null || _passengerError != null) return '—';
    if (_loadingPassengers) return '…';
    return vehicle == null
        ? '${_passengers.length}'
        : S.of(context).tripSeatsTaken(_passengers.length, vehicle.capacity);
  }

  /// Who rides: how much of the bus they take, and their names. Pressing
  /// the names opens the whole list, with the stop and the hour of each.
  Widget _passengersBlock(Vehicle? vehicle, bool phone) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final muted = tripHintText(colors);
    final total = _passengers.length;
    final seats = vehicle?.capacity;
    final over = seats != null && total > seats;
    // One name more is shown rather than a mark that hides it alone.
    final limit = phone ? 3 : 5;
    final shown = total <= limit + 1 ? total : limit;

    Widget chip(String text, {bool more = false, bool problem = false}) =>
        Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: more ? colors.primaryContainer : colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            // Somebody the trip does not pick up as it is.
            border: problem ? Border.all(color: colors.error) : null,
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: more ? FontWeight.w600 : FontWeight.w400,
                color: more ? colors.onPrimaryContainer : colors.onSurface,
              ),
            ),
          ),
        );

    final Widget content;
    if (_workplaceId == null) {
      content = Text(s.tripWorkplaceRequired, style: muted);
    } else if (_loadingPassengers) {
      content = const Align(
        alignment: AlignmentDirectional.centerStart,
        child: SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    } else if (_passengerError != null) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_passengerError!, style: TextStyle(color: colors.error)),
          TextButton.icon(
            onPressed: _reloadPassengers,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(s.m376),
          ),
        ],
      );
    } else if (total == 0) {
      content = Text(s.transportNoPassengers, style: muted);
    } else {
      content = Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final person in _passengers.take(shown))
            chip(person.fullName, problem: person.problem != null),
          if (total > shown)
            chip(s.tripPassengersMore(total - shown), more: true),
        ],
      );
    }
    final listed =
        _workplaceId != null &&
        !_loadingPassengers &&
        _passengerError == null &&
        total > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TripSectionHeading(
          s.m598,
          trailing: Text(
            _seatsText(vehicle),
            key: const ValueKey('trip-seats'),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: over ? colors.error : colors.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 10),
        TripSeatsBar(taken: total, seats: seats),
        if (seats != null && total > seats) ...[
          const SizedBox(height: 8),
          Text(
            s.transportCapacityWarning(total, seats),
            style: TextStyle(fontSize: 13, color: colors.error),
          ),
        ],
        const SizedBox(height: 10),
        Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: tripFormHairline(colors)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey('trip-passenger-preview'),
            // A saved trip opens the window that puts people on it and takes
            // them off; a new one only shows who it would carry.
            onTap: widget.assignment != null
                ? (_workplaceId == null || _loadingPassengers
                      ? null
                      : _editPassengers)
                : listed
                ? _showPassengers
                : null,
            child: Padding(
              padding: phone
                  ? const EdgeInsets.all(12)
                  : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: content,
            ),
          ),
        ),
      ],
    );
  }

  /// The status of an edited trip: the one it has, and those it can be
  /// moved to.
  Widget _statusTiles(bool phone) {
    final colors = Theme.of(context).colorScheme;
    Widget tile(DriverAssignmentStatus status) {
      final selected = status == _status;
      final tone = statusTone(context, _colorForStatus(status));
      return Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? tone.withValues(alpha: .08) : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: selected ? tone : colors.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('trip-status-${status.name}'),
            onTap: selected ? null : () => setState(() => _status = status),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: phone ? 52 : 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tone,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        status.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: selected ? tone : colors.onSurface,
                        ),
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.check_rounded, size: 20, color: tone),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final tiles = [for (final status in _statusOptions) tile(status)];
    return TripSection(
      title: S.of(context).m418,
      children: [
        if (phone)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (index, item) in tiles.indexed) ...[
                if (index > 0) const SizedBox(height: 8),
                item,
              ],
            ],
          )
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Three places, so a tile is as wide whatever the status.
                for (var index = 0; index < 3; index++) ...[
                  if (index > 0) const SizedBox(width: 12),
                  Expanded(
                    child: index < tiles.length
                        ? tiles[index]
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final phone = tripFormIsPhone(context);
    final locale = Localizations.localeOf(context).languageCode;
    final workplaces = widget.controller.workplaces;
    final vehicles = widget.controller.vehicles
        .where((item) => item.isActive)
        .toList();
    final vehicle = vehicles.where((item) => item.id == _vehicleId).firstOrNull;
    final drivers = _availableDrivers;
    // Not said while the drivers are still being read.
    final noDrivers = _driversLoaded && drivers.isEmpty;
    final workplace = _workplace;
    final inbound = _direction != 'outbound';
    final editing = widget.assignment != null;
    _syncDriverDay();
    final dayTrips =
        _driverDay
            .where(
              (trip) =>
                  trip.id != widget.assignment?.id &&
                  trip.status != DriverAssignmentStatus.cancelled,
            )
            .toList()
          ..sort((a, b) => a.departureAt.compareTo(b.departureAt));

    final itinerary = TripSection(
      title: s.transportItinerary,
      children: [
        TripLabeled(
          label: s.tripName,
          child: TextFormField(
            key: const ValueKey('trip-name'),
            controller: _name,
            enabled: !_saving,
            style: tripFieldText,
            decoration: InputDecoration(hintText: s.tripNameHint),
          ),
        ),
        tripWorkplaceField(
          context,
          key: const ValueKey('trip-workplace'),
          workplaces: workplaces,
          value: _workplaceId,
          onChanged: _saving ? null : _selectWorkplace,
        ),
        _shiftField(
          context,
          key: const ValueKey('trip-shift'),
          controller: widget.controller,
          workplaceId: _workplaceId,
          value: _shiftTypeId,
          onChanged: _saving || _workplaceId == null
              ? null
              : (value) {
                  setState(() {
                    _shiftTypeId = value;
                    _suggestShiftTime();
                  });
                  _reloadPassengers();
                },
        ),
      ],
    );
    final crew = TripSection(
      title: s.transportCrew,
      children: [
        tripDriverField(
          context,
          key: const ValueKey('trip-driver'),
          drivers: drivers,
          value: _driverId,
          noDrivers: noDrivers,
          onChanged: _saving
              ? null
              : (value) => setState(() => _driverId = value),
        ),
        tripVehicleField(
          context,
          key: const ValueKey('trip-vehicle'),
          vehicles: vehicles,
          value: _vehicleId,
          withPlate: !phone,
          onChanged: _saving
              ? null
              : (value) => setState(() => _vehicleId = value),
        ),
        if (dayTrips.isNotEmpty)
          TripLabeled(
            label: s.driverTripsThatDay,
            child: Container(
              key: const ValueKey('trip-driver-day'),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final trip in dayTrips)
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        children: [
                          Text(
                            trip.departureDateTime == null
                                ? '—'
                                : _displayTime(trip.departureDateTime!),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${trip.inbound ? s.transportInbound : s.transportOutbound} · ${trip.routeName}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (!phone) ...[
                            const SizedBox(width: 10),
                            Text(
                              trip.status.label,
                              style: TextStyle(
                                fontSize: 13,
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
          ),
      ],
    );

    final direction = TripSwitch<String>(
      key: const ValueKey('trip-direction'),
      value: _direction,
      options: [
        ('inbound', s.transportInbound),
        ('outbound', s.transportOutbound),
      ],
      onChanged: _saving ? null : _setDirection,
    );
    final shiftDate = TripLabeled(
      label: s.transportShiftDate,
      child: TripOpener(
        key: const ValueKey('trip-shift-date'),
        icon: Icons.calendar_month_outlined,
        text: _displayDate(_shiftDate),
        onTap: _pickShiftDate,
      ),
    );
    final departureDate = TripLabeled(
      label: s.transportDepartureDate,
      child: TripOpener(
        key: const ValueKey('trip-date'),
        icon: phone ? null : Icons.calendar_month_outlined,
        text: _displayDate(_date),
        onTap: _pickDate,
      ),
    );
    final departureTime = TripLabeled(
      label: s.transportDepartureTime,
      child: TripOpener(
        key: const ValueKey('trip-time'),
        icon: phone ? null : Icons.schedule_outlined,
        text: _time.format(context),
        strong: true,
        onTap: _pickTime,
      ),
    );
    final schedule = TripSection(
      title: s.transportSchedule,
      children: [
        if (phone) ...[
          direction,
          if (_shiftTypeId != null) shiftDate,
          TripFieldRow(gap: 10, children: [departureDate, departureTime]),
        ] else
          TripFieldRow(
            children: [
              TripLabeled(label: s.m98, child: direction),
              if (_shiftTypeId != null) shiftDate,
              departureDate,
              departureTime,
            ],
          ),
        // On a phone each of its two sentences takes a line.
        Text(
          phone
              ? s.transportScheduleHint
              : s.transportScheduleHint.replaceAll('\n', ' '),
          textAlign: phone ? TextAlign.justify : TextAlign.start,
          style: tripHintText(colors),
        ),
      ],
    );

    final counted =
        _workplaceId != null && !_loadingPassengers && _passengerError == null;
    final stops = TripStopsEditor(
      controller: widget.controller,
      id: 'trip',
      stops: _stops,
      inbound: inbound,
      departure: _clockText(_time),
      workplaceOffsetMinutes: _workplaceOffset,
      workplaceName: workplace?.name ?? '',
      workplaceAddress: _workplaceAddress,
      riders: counted
          ? {
              for (final stop in _stops)
                stop.stopId: _passengers
                    .where((person) => person.stopId == stop.stopId)
                    .length,
            }
          : null,
      enabled:
          !_saving &&
          widget.assignment?.status != DriverAssignmentStatus.inProgress,
      onChanged: (stops, offset) {
        setState(() {
          _stops = stops;
          _workplaceOffset = offset;
        });
        _reloadPassengers();
      },
    );
    final passengers = _passengersBlock(vehicle, phone);

    final leaves = _clockText(_time);
    // Where the trip ends: at work, or at its last stop on the way back.
    final lastOffset = inbound || _stops.isEmpty
        ? _workplaceOffset
        : _stops.last.offsetMinutes;
    const gap = SizedBox(height: 22);
    return TripFormDialog(
      title: editing ? s.m393 : s.m386,
      icon: Icons.directions_bus_outlined,
      hero: TripHero(
        figureLabel: s.tripHeroTimes,
        figure: lastOffset > 0
            ? '$leaves — ${clockAfter(leaves, lastOffset)}'
            : leaves,
        label: inbound ? s.transportInbound : s.transportOutbound,
        text: [
          ?workplace?.name,
          DateFormat('EEEE, d MMMM', locale).format(_date),
        ].join(' · '),
        phoneText: [
          ?workplace?.name,
          DateFormat('E, d MMMM', locale).format(_date),
        ].join(' · '),
        sideLabel: s.m598,
        side: _seatsText(vehicle),
      ),
      saveLabel: editing ? s.m105 : s.m386,
      saving: _saving,
      error: _error,
      onSave: workplaces.isEmpty || vehicles.isEmpty || drivers.isEmpty
          ? null
          : _save,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (editing) ...[_statusTiles(phone), gap],
            // Side by side only where each column has room for its rows.
            if (!tripFormIsWide(context)) ...[
              itinerary,
              gap,
              schedule,
              gap,
              crew,
              gap,
              stops,
              gap,
              passengers,
            ] else ...[
              TripColumns(left: itinerary, right: crew),
              gap,
              schedule,
              gap,
              TripColumns(left: stops, right: passengers),
            ],
          ],
        ),
      ),
    );
  }
}

/// The people a trip is going to carry, with the stop and the hour of each.
class _PassengerListDialog extends StatefulWidget {
  const _PassengerListDialog({
    required this.controller,
    required this.passengers,
  });

  final AppController controller;
  final List<TransportPassenger> passengers;

  @override
  State<_PassengerListDialog> createState() => _PassengerListDialogState();
}

class _PassengerListDialogState extends State<_PassengerListDialog> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = compactSurfaceTheme(Theme.of(context));
    final words = _search.text.trim().toLowerCase().split(RegExp(r'\s+'));
    final found = widget.passengers.where((person) {
      // The login is known for people the app has already seen elsewhere.
      final text =
          '${person.fullName} ${widget.controller.knownUser(person.userId)?.login ?? ''} ${person.stopName ?? ''} ${person.workplaceName} ${person.phone ?? ''}'
              .toLowerCase();
      return words.every(text.contains);
    }).toList();
    return Theme(
      data: theme,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 520,
          height: 560,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.transportPassengersCount(widget.passengers.length),
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  key: const ValueKey('trip-passenger-search'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: s.transportPassengerSearch,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: s.adminClearSearch,
                            onPressed: () => setState(_search.clear),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: found.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(s.m39),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        itemCount: found.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final person = found[index];
                          final user = widget.controller.knownUser(
                            person.userId,
                          );
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 3,
                            ),
                            leading: CircleAvatar(
                              radius: 17,
                              child: Text(
                                user?.initials ??
                                    person.fullName.characters
                                        .take(1)
                                        .toString(),
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                            title: Text(
                              person.fullName,
                              style: theme.textTheme.bodyMedium,
                            ),
                            subtitle: Text(
                              [
                                if (person.login ?? user?.login
                                    case final login?)
                                  '@$login',
                                switch (person.problem) {
                                  'stop_not_in_trip' =>
                                    s.tripPassengerStopElsewhere(
                                      person.ownStopName ?? '',
                                    ),
                                  'no_stop' => s.m493,
                                  _ => person.stopName ?? s.m493,
                                },
                              ].join(' · '),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: person.problem == null
                                    ? null
                                    : theme.colorScheme.error,
                              ),
                            ),
                            trailing: Text(
                              person.requiredAt,
                              style: theme.textTheme.labelMedium,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Creates or edits a standing trip: one trip for all the days of a shift,
/// with a departure time that may differ from day to day.
class _TripSeriesEditorDialog extends StatefulWidget {
  const _TripSeriesEditorDialog({
    required this.controller,
    this.series,
    this.header,
  });

  final AppController controller;
  final TripSeries? series;

  /// Shown above the form: the choice of how the standing trip repeats.
  final Widget? header;

  @override
  State<_TripSeriesEditorDialog> createState() =>
      _TripSeriesEditorDialogState();
}

class _TripSeriesEditorDialogState extends State<_TripSeriesEditorDialog>
    with _DriverChoice {
  @override
  AppController get _driverSource => widget.controller;

  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  late final _name = TextEditingController(text: widget.series?.name);
  late String? _workplaceId =
      widget.series?.workplaceId ??
      (widget.controller.workplaces.length == 1
          ? widget.controller.workplaces.single.id
          : null);
  late List<TripStop> _stops = [...?widget.series?.stops];
  late int _workplaceOffset = widget.series?.workplaceOffsetMinutes ?? 0;
  late String? _shiftTypeId = widget.series?.shiftTypeId;
  late String _direction = widget.series?.transportDirection ?? 'inbound';
  @override
  late String? _driverId = widget.series?.driverUserId;
  late String? _vehicleId =
      widget.series?.vehicleId ??
      widget.controller.vehicles.where((item) => item.isActive).firstOrNull?.id;

  /// The shift days the trip runs on: those of the shift, until the
  /// administrator chooses days by hand.
  late Set<int> _weekdays = {
    ...widget.series?.weekdays ?? _shiftDays ?? const [1, 2, 3, 4, 5],
  };
  late bool _daysChosen = widget.series != null;

  /// The working days of the chosen shift, when it names any.
  List<int>? get _shiftDays {
    final days = _shift?.workingWeekdays;
    return days == null || days.isEmpty ? null : days;
  }

  /// The usual departure and the weekdays that leave at another time.
  late TimeOfDay _time =
      _clockOf(widget.series?.departureTime) ??
      const TimeOfDay(hour: 6, minute: 0);
  late final Map<int, TimeOfDay> _dayTimes = {
    for (final entry
        in (widget.series?.weekdayTimes ?? const <int, String>{}).entries)
      entry.key: ?_clockOf(entry.value),
  };

  /// Single dates with a time of their own; null is a day without the trip.
  late final Map<String, TimeOfDay?> _dateTimes = {
    for (final entry
        in (widget.series?.dateTimes ?? const <String, String?>{}).entries)
      entry.key: _clockOf(entry.value),
  };
  late DateTime _validFrom =
      DateTime.tryParse(widget.series?.validFrom ?? '') ?? startOfToday();
  late DateTime? _validUntil = DateTime.tryParse(
    widget.series?.validUntil ?? '',
  );
  Workplace? get _workplace => widget.controller.workplaceById(_workplaceId);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  ShiftType? get _shift => widget.controller.shiftTypes
      .where((type) => type.id == _shiftTypeId)
      .firstOrNull;

  /// Days between the shift day and the departure, from the usual time.
  int get _dayOffset => tripServiceDayOffset(
    shift: _shift,
    direction: _direction,
    departureMinutes: _time.hour * 60 + _time.minute,
  );

  TimeOfDay _timeOn(DateTime day) => _dayTimes[day.weekday] ?? _time;

  @override
  void initState() {
    super.initState();
    _loadDrivers();
  }

  void _selectWorkplace(String? value) {
    if (_workplaceId == value) return;
    setState(() {
      _workplaceId = value;
      // A shift of another workplace does not go with this one.
      if (_shift?.workplaceId != null && _shift?.workplaceId != value) {
        _selectShift(null);
      }
    });
  }

  /// A newly chosen shift brings its working days, unless the administrator
  /// has already chosen the days of the trip.
  void _selectShift(String? value) {
    _shiftTypeId = value;
    final days = _shiftDays;
    if (!_daysChosen && days != null) _weekdays = {...days};
  }

  Future<TimeOfDay?> _askTime(TimeOfDay initial) =>
      showClockPicker(context, initial);

  Future<void> _pickTime() async {
    final value = await _askTime(_time);
    if (value != null && mounted) setState(() => _time = value);
  }

  Future<void> _pickDayTime(int weekday) async {
    final value = await _askTime(_dayTimes[weekday] ?? _time);
    if (value == null || !mounted) return;
    setState(() => _dayTimes[weekday] = value);
  }

  Future<void> _pickValidFrom() async {
    final value = await showAppDatePicker(
      context: context,
      initialDate: _validFrom,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (value == null || !mounted) return;
    setState(() {
      _validFrom = value;
      // An end before the new start would leave the trip without a day.
      if (_validUntil?.isBefore(value) ?? false) _validUntil = null;
    });
  }

  Future<void> _pickValidUntil() async {
    final today = startOfToday();
    final value = await showAppDatePicker(
      context: context,
      initialDate:
          _validUntil ?? (today.isAfter(_validFrom) ? today : _validFrom),
      firstDate: _validFrom,
      lastDate: DateTime(2100),
    );
    if (value != null && mounted) setState(() => _validUntil = value);
  }

  /// The first and the last day that can be given a time of its own.
  (DateTime, DateTime) get _specialRange {
    final today = startOfToday();
    final first = _validFrom.isAfter(today) ? _validFrom : today;
    return (
      first,
      _validUntil ?? DateTime(first.year, first.month, first.day + 365),
    );
  }

  /// Whether [day] is a coming day of the trip that has no entry yet.
  bool _canBeSpecial(DateTime day) {
    final (first, last) = _specialRange;
    return _weekdays.contains(day.weekday) &&
        !day.isBefore(first) &&
        !day.isAfter(last) &&
        !_dateTimes.containsKey(dateOnly(day));
  }

  DateTime? _firstSpecialDay() {
    final (first, last) = _specialRange;
    for (
      var day = first;
      !day.isAfter(last);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      if (_canBeSpecial(day)) return day;
    }
    return null;
  }

  /// Adds a date with a time of its own, or changes the one of [date].
  Future<void> _editSpecialDay([String? date]) async {
    final day = date == null ? _firstSpecialDay() : DateTime.tryParse(date);
    if (day == null) return;
    final (first, last) = _specialRange;
    final s = S.of(context);
    final result = await showDialog<(DateTime, TimeOfDay?)>(
      context: context,
      builder: (_) => _SpecialDayDialog(
        day: day,
        time: _dateTimes[date] ?? _timeOn(day),
        noTrip: date != null && _dateTimes[date] == null,
        usualTimeOn: _timeOn,
        dateLabel: _shiftTypeId == null
            ? s.transportDepartureDate
            : s.transportShiftDate,
        first: first,
        last: last,
        // The date of an existing entry stays; a new one is picked among
        // the coming days of the trip that have none.
        selectable: date == null ? _canBeSpecial : null,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _dateTimes[dateOnly(result.$1)] = result.$2);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_workplaceId == null || _driverId == null || _vehicleId == null) return;
    if (!TripStopsEditor.ordered(
      _stops,
      _direction != 'outbound',
      _workplaceOffset,
    )) {
      setState(() => _error = S.of(context).tripStopsOrderHint);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final days = _weekdays.toList()..sort();
    final input = TripSeriesInput(
      name: _name.text,
      workplaceId: _workplaceId!,
      driverUserId: _driverId!,
      vehicleId: _vehicleId!,
      shiftTypeId: _shiftTypeId,
      transportDirection: _direction,
      weekdays: days,
      departureTime: _clockText(_time),
      weekdayTimes: {
        for (final day in days)
          if (_dayTimes[day] case final time? when time != _time)
            day: _clockText(time),
      },
      dateTimes: {
        for (final entry in _dateTimes.entries)
          if (_weekdays.contains(DateTime.tryParse(entry.key)?.weekday))
            entry.key: entry.value == null ? null : _clockText(entry.value!),
      },
      serviceDayOffset: _dayOffset,
      workplaceOffsetMinutes: _workplaceOffset,
      stops: _stops,
      validFrom: dateOnly(_validFrom),
      validUntil: _validUntil == null ? null : dateOnly(_validUntil!),
    );
    final success = widget.series == null
        ? await widget.controller.createTripSeries(input)
        : await widget.controller.updateTripSeries(widget.series!, input);
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? S.of(context).tripSeriesSaveFailed;
      });
    }
  }

  void _toggleDay(int weekday) => setState(() {
    _daysChosen = true;
    if (!_weekdays.contains(weekday)) {
      _weekdays.add(weekday);
    } else if (_weekdays.length > 1) {
      // A trip runs on one day at least.
      _weekdays.remove(weekday);
    }
  });

  void _setDirection(String value) => setState(() {
    _direction = value;
    // The workplace changes ends: its minutes start anew.
    _workplaceOffset = _direction == 'outbound'
        ? 0
        : (_stops.isEmpty ? 0 : _stops.last.offsetMinutes);
  });

  /// One day of the week. Pressing it turns the trip on or off for that
  /// day; pressing its time gives the day a time of its own, which the mark
  /// beside the name of the day takes back.
  Widget _dayTile(int weekday, int dayOffset) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final on = _weekdays.contains(weekday);
    final time = _dayTimes[weekday] ?? _time;
    final own = on && time != _time;
    String short(int day) =>
        capitalized(_weekdayName(context, day, short: true));
    return Material(
      color: on ? colors.primary.withValues(alpha: .08) : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: on ? colors.primary : colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('series-weekday-$weekday'),
        onTap: _saving ? null : () => _toggleDay(weekday),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 28,
                child: Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          // With a day between them, the day the trip
                          // leaves on follows the shift day.
                          dayOffset == 0
                              ? short(weekday)
                              : '${short(weekday)} → ${short((weekday - 1 + dayOffset) % 7 + 1)}',
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: on ? FontWeight.w700 : FontWeight.w600,
                            color: on
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    if (own)
                      IconButton(
                        key: ValueKey('series-day-reset-$weekday'),
                        tooltip: s.tripSeriesDayReset,
                        onPressed: () =>
                            setState(() => _dayTimes.remove(weekday)),
                        iconSize: 16,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 28,
                          height: 28,
                        ),
                        // No wider than it is drawn: the name of the day
                        // needs the room of a narrow tile.
                        style: IconButton.styleFrom(
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        color: colors.primary,
                        icon: const Icon(Icons.restart_alt),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              if (on)
                Material(
                  color: own ? colors.primary : colors.surface,
                  borderRadius: BorderRadius.circular(9),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('series-day-time-$weekday'),
                    onTap: () => _pickDayTime(weekday),
                    child: SizedBox(
                      height: 36,
                      width: double.infinity,
                      child: Center(
                        child: Text(
                          _clockText(time),
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: own ? FontWeight.w700 : FontWeight.w600,
                            color: own ? colors.onPrimary : colors.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 36,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        s.tripSeriesDayOff,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 14,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final phone = tripFormIsPhone(context);
    // Room for two columns, and for a note beside a heading.
    final wide = tripFormIsWide(context);
    final locale = Localizations.localeOf(context).languageCode;
    final muted = tripHintText(colors);
    final workplaces = widget.controller.workplaces;
    final vehicles = widget.controller.vehicles
        .where((item) => item.isActive)
        .toList();
    final drivers = _availableDrivers;
    // Not said while the drivers are still being read.
    final noDrivers = _driversLoaded && drivers.isEmpty;
    final workplace = _workplace;
    final inbound = _direction != 'outbound';
    final days = _weekdays.toList()..sort();
    final dayOffset = _dayOffset;
    final specialDates =
        _dateTimes.keys
            .where(
              (date) => _weekdays.contains(DateTime.tryParse(date)?.weekday),
            )
            .toList()
          ..sort();

    final itinerary = TripSection(
      title: s.transportItinerary,
      children: [
        TripLabeled(
          label: s.tripName,
          child: TextFormField(
            key: const ValueKey('series-name'),
            controller: _name,
            enabled: !_saving,
            style: tripFieldText,
            validator: (value) =>
                (value?.trim().length ?? 0) < 2 ? s.tripNameRequired : null,
            decoration: InputDecoration(hintText: s.tripNameHint),
          ),
        ),
        tripWorkplaceField(
          context,
          key: const ValueKey('series-workplace'),
          workplaces: workplaces,
          value: _workplaceId,
          onChanged: _saving ? null : _selectWorkplace,
        ),
        _shiftField(
          context,
          key: const ValueKey('series-shift'),
          controller: widget.controller,
          workplaceId: _workplaceId,
          value: _shiftTypeId,
          onChanged: _saving || _workplaceId == null
              ? null
              : (value) => setState(() => _selectShift(value)),
        ),
      ],
    );
    final crew = TripSection(
      title: s.transportCrew,
      children: [
        tripDriverField(
          context,
          key: const ValueKey('series-driver'),
          drivers: drivers,
          value: _driverId,
          noDrivers: noDrivers,
          onChanged: _saving
              ? null
              : (value) => setState(() => _driverId = value),
        ),
        tripVehicleField(
          context,
          key: const ValueKey('series-vehicle'),
          vehicles: vehicles,
          value: _vehicleId,
          withPlate: !phone,
          onChanged: _saving
              ? null
              : (value) => setState(() => _vehicleId = value),
        ),
        TripLabeled(
          label: s.m98,
          child: TripSwitch<String>(
            key: const ValueKey('series-direction'),
            value: _direction,
            options: [
              ('inbound', s.transportInbound),
              ('outbound', s.transportOutbound),
            ],
            onChanged: _saving ? null : _setDirection,
          ),
        ),
      ],
    );

    Widget week(List<int> weekdays, int places) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < places; index++) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
            child: index < weekdays.length
                ? _dayTile(weekdays[index], dayOffset)
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
    final usualTime = TripLabeled(
      label: s.tripSeriesUsualTime,
      child: TripOpener(
        key: const ValueKey('series-time'),
        icon: Icons.schedule_outlined,
        text: _clockText(_time),
        strong: true,
        onTap: _pickTime,
      ),
    );
    final validFrom = TripLabeled(
      label: s.tripSeriesValidFrom,
      child: TripOpener(
        key: const ValueKey('series-valid-from'),
        icon: phone ? null : Icons.calendar_month_outlined,
        text: _displayDate(_validFrom),
        onTap: _pickValidFrom,
      ),
    );
    final validUntil = TripLabeled(
      label: s.tripSeriesValidUntil,
      child: TripOpener(
        key: const ValueKey('series-valid-until'),
        icon: phone ? null : Icons.calendar_month_outlined,
        text: _validUntil == null
            ? s.tripSeriesNoEnd
            : _displayDate(_validUntil!),
        muted: _validUntil == null,
        onTap: _pickValidUntil,
        trailing: _validUntil == null
            ? null
            : IconButton(
                key: const ValueKey('series-valid-until-clear'),
                tooltip: s.tripSeriesNoEnd,
                onPressed: () => setState(() => _validUntil = null),
                iconSize: 18,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 44,
                  height: 44,
                ),
                color: colors.onSurfaceVariant,
                icon: const Icon(Icons.close_rounded),
              ),
      ),
    );
    final timetable = TripSection(
      title: s.tripColumnDays,
      trailing: wide
          ? Text(
              s.tripSeriesTilesHint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
            )
          : null,
      children: [
        if (!wide) Text(s.tripSeriesTilesHint, style: muted),
        if (phone) ...[
          week(const [1, 2, 3, 4], 4),
          week(const [5, 6, 7], 4),
          usualTime,
          TripFieldRow(gap: 10, children: [validFrom, validUntil]),
        ] else ...[
          week(const [1, 2, 3, 4, 5, 6, 7], 7),
          TripFieldRow(children: [usualTime, validFrom, validUntil]),
        ],
        if (dayOffset != 0)
          Text(
            dayOffset > 0 ? s.tripSeriesNextDay : s.tripSeriesPreviousDay,
            key: const ValueKey('series-day-offset'),
            style: muted,
          ),
      ],
    );

    final stops = TripStopsEditor(
      controller: widget.controller,
      id: 'series',
      hint: s.tripSeriesStopsShiftHint,
      stops: _stops,
      inbound: inbound,
      departure: _clockText(_time),
      workplaceOffsetMinutes: _workplaceOffset,
      workplaceName: workplace?.name ?? '',
      workplaceAddress: [
        workplace?.address,
        workplace?.city,
      ].whereType<String>().where((part) => part.isNotEmpty).join(', '),
      enabled: !_saving,
      onChanged: (stops, offset) => setState(() {
        _stops = stops;
        _workplaceOffset = offset;
      }),
    );

    Widget specialRow(int index, String date) {
      final time = _dateTimes[date];
      return Container(
        constraints: const BoxConstraints(minHeight: 52),
        decoration: index == 0
            ? null
            : BoxDecoration(
                border: Border(
                  top: BorderSide(color: tripFormHairline(colors)),
                ),
              ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                DateFormat('d MMMM, EEEE', locale).format(DateTime.parse(date)),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: colors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // The mark opens the choice of another time for the date.
            InkWell(
              key: ValueKey('series-date-$date'),
              borderRadius: BorderRadius.circular(14),
              onTap: () => _editSpecialDay(date),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Center(
                  widthFactor: 1,
                  child: TripPill(
                    text: time == null
                        ? s.tripSeriesNoTrip
                        : s.tripSeriesLeavesAt(_clockText(time)),
                    fill: time == null
                        ? colors.errorContainer
                        : colors.primaryContainer,
                    color: time == null
                        ? colors.onErrorContainer
                        : colors.onPrimaryContainer,
                  ),
                ),
              ),
            ),
            IconButton(
              key: ValueKey('series-date-remove-$date'),
              tooltip: s.m59,
              onPressed: () => setState(() => _dateTimes.remove(date)),
              iconSize: 18,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 44, height: 44),
              color: colors.onSurfaceVariant,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      );
    }

    final special = Column(
      key: const ValueKey('series-special-dates'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TripSectionHeading(
          s.tripSeriesExceptions,
          trailing: specialDates.isEmpty
              ? null
              : Text(
                  '${specialDates.length}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
        ),
        const SizedBox(height: 10),
        if (specialDates.isEmpty)
          Text(s.tripSeriesExceptionsHint, style: muted)
        else
          TripBox(
            padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (index, date) in specialDates.indexed)
                  specialRow(index, date),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TripAddButton(
            key: const ValueKey('series-add-date'),
            label: s.tripSeriesAddDate,
            wide: phone,
            onPressed: _firstSpecialDay() == null
                ? null
                : () => _editSpecialDay(),
          ),
        ),
      ],
    );

    const gap = SizedBox(height: 22);
    return TripFormDialog(
      title: widget.series == null ? s.tripSeriesNew : s.tripSeriesSettings,
      icon: Icons.repeat_rounded,
      above: widget.header,
      hero: TripHero(
        figureLabel: s.tripSeriesHeroTime,
        figure: _clockText(_time),
        label: inbound ? s.transportInbound : s.transportOutbound,
        text: [?workplace?.name, _weekdayRuns(context, days)].join(' · '),
        sideLabel: s.tripValidity,
        side: tripValidityWords(context, _validFrom, _validUntil),
      ),
      saveLabel: widget.series == null ? s.issueCreateTrip : s.m105,
      saving: _saving,
      error: _error,
      onSave: workplaces.isEmpty || vehicles.isEmpty || drivers.isEmpty
          ? null
          : _save,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: !wide
              ? [itinerary, gap, crew, gap, timetable, gap, stops, gap, special]
              : [
                  TripColumns(left: itinerary, right: crew),
                  gap,
                  timetable,
                  gap,
                  TripColumns(left: stops, right: special),
                ],
        ),
      ),
    );
  }
}

/// One date of a standing trip that differs from its timetable: another
/// departure time, or no trip on that day.
class _SpecialDayDialog extends StatefulWidget {
  const _SpecialDayDialog({
    required this.day,
    required this.time,
    required this.noTrip,
    required this.usualTimeOn,
    required this.dateLabel,
    required this.first,
    required this.last,
    this.selectable,
  });

  final DateTime day;
  final TimeOfDay time;
  final bool noTrip;

  /// When the trip leaves on a day nobody has changed.
  final TimeOfDay Function(DateTime day) usualTimeOn;
  final String dateLabel;
  final DateTime first, last;

  /// The days that can be chosen; null keeps the date as it is.
  final bool Function(DateTime day)? selectable;

  @override
  State<_SpecialDayDialog> createState() => _SpecialDayDialogState();
}

class _SpecialDayDialogState extends State<_SpecialDayDialog> {
  late DateTime _day = widget.day;
  late TimeOfDay _time = widget.time;
  late bool _noTrip = widget.noTrip;

  Future<void> _pickDay() async {
    final value = await showAppDatePicker(
      context: context,
      initialDate: _day,
      firstDate: widget.first,
      lastDate: widget.last,
      selectableDayPredicate: widget.selectable,
    );
    if (value == null || !mounted) return;
    setState(() {
      // A time nobody has entered follows the timetable of the new day.
      if (_time == widget.usualTimeOn(_day)) _time = widget.usualTimeOn(value);
      _day = value;
    });
  }

  Future<void> _pickTime() async {
    final value = await showClockPicker(context, _time);
    if (value != null && mounted) setState(() => _time = value);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AdminDialog(
      title: Text(s.tripSeriesSpecialDay),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TransportDateField(
              key: const ValueKey('series-special-date'),
              label: widget.dateLabel,
              value: _dayLabel(context, _day),
              icon: Icons.event_outlined,
              onTap: widget.selectable == null ? null : _pickDay,
            ),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.schedule_outlined),
                  label: Text(s.tripSeriesOtherTime),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.event_busy_outlined),
                  label: Text(s.tripSeriesNoTrip),
                ),
              ],
              selected: {_noTrip},
              onSelectionChanged: (value) =>
                  setState(() => _noTrip = value.single),
            ),
            if (!_noTrip) ...[
              const SizedBox(height: 14),
              _TransportDateField(
                key: const ValueKey('series-special-time'),
                label: s.transportDepartureTime,
                value: _clockText(_time),
                icon: Icons.schedule_outlined,
                onTap: _pickTime,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.m62)),
        FilledButton(
          key: const ValueKey('series-special-save'),
          onPressed: () =>
              Navigator.pop(context, (_day, _noTrip ? null : _time)),
          child: Text(s.filtersApply),
        ),
      ],
    );
  }
}

/// The field the shift of the passengers is chosen in: a shift of the
/// workplace, or none.
Widget _shiftField(
  BuildContext context, {
  required Key key,
  required AppController controller,
  required String? workplaceId,
  required String? value,
  required ValueChanged<String?>? onChanged,
}) {
  final s = S.of(context);
  final workplace = controller.workplaceById(workplaceId);
  final chosen = controller.shiftTypes
      .where((type) => type.id == value)
      .firstOrNull;
  final summary = chosen == null
      ? null
      : '${chosen.name} · ${shiftHours(chosen)}';
  return TripLabeled(
    label: s.m411,
    child: TripChoiceField(
      key: key,
      title: s.m411,
      searchHint: s.adminShiftSearch,
      icon: Icons.schedule_outlined,
      value: value ?? '',
      text: summary,
      // A shift that is no longer offered is still named.
      placeholder: summary,
      choices: [
        TransportChoice(
          id: '',
          title: s.m412,
          icon: Icons.remove_circle_outline,
        ),
        for (final shift in controller.shiftTypes)
          if (shift.active &&
              (shift.workplaceId == null || shift.workplaceId == workplaceId))
            TransportChoice(
              id: shift.id,
              title: shift.name,
              subtitle:
                  '${shift.scheduleLabel} · ${shift.workplaceId == null ? s.transportAnyWorkplace : workplace?.name ?? ''}',
              searchText: shift.code,
              icon: Icons.schedule_outlined,
            ),
      ],
      onChanged: onChanged == null
          ? null
          : (id) => onChanged(id.isEmpty ? null : id),
    ),
  );
}

/// The days of a trip as runs of weekdays, such as `Пн–Пт, Вс`.
String _weekdayRuns(BuildContext context, List<int> days) {
  String short(int day) => capitalized(_weekdayName(context, day, short: true));
  final runs = <String>[];
  for (var first = 0; first < days.length;) {
    var last = first;
    while (last + 1 < days.length && days[last + 1] == days[last] + 1) {
      last++;
    }
    runs.add(switch (last - first) {
      0 => short(days[first]),
      1 => '${short(days[first])}, ${short(days[last])}',
      _ => '${short(days[first])}–${short(days[last])}',
    });
    first = last + 1;
  }
  return runs.join(', ');
}

class _TransportDateField extends StatelessWidget {
  const _TransportDateField({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });
  final String label, value;
  final IconData icon;

  /// Null shows the value without letting it be changed.
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 19),
        ),
        child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
      ),
    ),
  );
}

Color _colorForStatus(DriverAssignmentStatus status) => tripStatusColor(status);

IconData _iconForStatus(DriverAssignmentStatus status) => switch (status) {
  DriverAssignmentStatus.scheduled => Icons.event_available_outlined,
  DriverAssignmentStatus.inProgress => Icons.directions_bus_rounded,
  DriverAssignmentStatus.completed => Icons.task_alt_outlined,
  DriverAssignmentStatus.cancelled => Icons.cancel_outlined,
};

TimeOfDay? _timeFrom(DateTime? value) =>
    value == null ? null : TimeOfDay(hour: value.hour, minute: value.minute);

String _displayDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year}';

String _displayTime(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

/// `HH:MM`, the way standing trips keep their times.
String _clockText(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

TimeOfDay? _clockOf(String? text) {
  final minutes = text == null ? null : parseClockMinutes(text);
  return minutes == null
      ? null
      : TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
}

/// The name of an ISO weekday (1 = Monday) in the language of the app.
String _weekdayName(BuildContext context, int weekday, {bool short = false}) {
  final locale = Localizations.localeOf(context).languageCode;
  // The first of January 2024 was a Monday.
  final day = DateTime(2024, 1, weekday);
  if (short) return DateFormat.E(locale).format(day);
  final name = DateFormat.EEEE(locale).format(day);
  return capitalized(name);
}

/// A date with its weekday, such as `чт, 08.10.2026`.
String _dayLabel(BuildContext context, DateTime day) =>
    '${_weekdayName(context, day.weekday, short: true)}, ${_displayDate(day)}';

/// The period a standing trip runs in.
String _seriesValidity(BuildContext context, TripSeries series) {
  final s = S.of(context);
  final from = DateTime.tryParse(series.validFrom);
  final until = DateTime.tryParse(series.validUntil ?? '');
  return [
    if (from != null) s.tripSeriesFrom(_displayDate(from)),
    until == null ? s.tripSeriesNoEnd : s.tripSeriesUntil(_displayDate(until)),
  ].join(until == null ? ' · ' : ' ');
}
