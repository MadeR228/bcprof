import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/transport_models.dart';
import 'driver_route_actions.dart';

enum _TripAction { delay, handover }

class DriverShiftTrips extends StatefulWidget {
  const DriverShiftTrips({
    super.key,
    required this.controller,
    this.onShowPassengers,
  });
  final AppController controller;
  final void Function(DriverAssignment, List<TransportPassenger>)?
  onShowPassengers;
  @override
  State<DriverShiftTrips> createState() => _DriverShiftTripsState();
}

class _DriverShiftTripsState extends State<DriverShiftTrips> {
  DateTime date = DateTime.now();
  List<DriverAssignment> trips = [];
  List<DriverHandoverRequest> handoverRequests = [];
  Map<String, List<TransportPassenger>> passengers = {};
  Timer? timer;
  bool loading = false;
  String? error;
  late List<DriverAssignment> _observedAssignments;
  bool _reloadPending = false;
  String? _decidingRequest;
  int _activeTripIndex = 0;
  double _swipeDistance = 0;

  void _onControllerUpdate() {
    if (identical(_observedAssignments, widget.controller.driverAssignments)) {
      return;
    }
    _observedAssignments = widget.controller.driverAssignments;
    if (loading) {
      _reloadPending = true;
    } else {
      unawaited(load());
    }
  }

  @override
  void initState() {
    super.initState();
    _observedAssignments = widget.controller.driverAssignments;
    widget.controller.addListener(_onControllerUpdate);
    unawaited(load());
    timer = Timer.periodic(const Duration(seconds: 30), (_) => load());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerUpdate);
    timer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant DriverShiftTrips oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerUpdate);
      widget.controller.addListener(_onControllerUpdate);
      _onControllerUpdate();
    }
  }

  Future<void> load() async {
    final token = widget.controller.token;
    if (token == null || loading) return;
    final requestedDate = date;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final schedule = await widget.controller.repository.getDriverAssignments(
        token,
        from: requestedDate,
        to: requestedDate,
        driverUserId: widget.controller.currentUser!.id,
      );
      final requests = await widget.controller.repository
          .getDriverHandoverRequests(token);
      final selected =
          schedule.items
              .where((t) => t.status != DriverAssignmentStatus.cancelled)
              .toList()
            ..sort((a, b) => a.departureAt.compareTo(b.departureAt));
      final roster = <String, List<TransportPassenger>>{};
      final passengerLists = await Future.wait([
        for (final trip in selected)
          widget.controller.repository.getTransportPassengers(token, trip.id),
      ]);
      for (var index = 0; index < selected.length; index++) {
        roster[selected[index].id] = passengerLists[index];
      }
      if (mounted && requestedDate == date) {
        final previousTripId = trips.elementAtOrNull(_activeTripIndex)?.id;
        final retainedIndex = selected.indexWhere(
          (trip) => trip.id == previousTripId,
        );
        final nextIndex = selected.indexWhere(
          (trip) =>
              trip.status == DriverAssignmentStatus.inProgress ||
              trip.status == DriverAssignmentStatus.scheduled,
        );
        setState(() {
          trips = selected;
          _activeTripIndex = retainedIndex >= 0
              ? retainedIndex
              : nextIndex >= 0
              ? nextIndex
              : 0;
          // Requests for trips of the coming days wait for an answer too.
          handoverRequests = requests
              .where(
                (r) =>
                    r.toDriverId == widget.controller.currentUser?.id &&
                    r.status == 'pending',
              )
              .toList();
          passengers = roster;
        });
      }
    } catch (_) {
      if (mounted) setState(() => error = S.of(context).m462);
    } finally {
      if (mounted) setState(() => loading = false);
      if (mounted && _reloadPending) {
        _reloadPending = false;
        unawaited(load());
      }
    }
  }

  Future<void> _decide(DriverHandoverRequest request, bool accept) async {
    if (widget.controller.token == null || _decidingRequest != null) return;
    setState(() => _decidingRequest = request.id);
    // The controller also brings the page of requests up to date.
    final problem = await widget.controller.decideHandover(
      request,
      accept: accept,
    );
    if (!mounted) return;
    setState(() => _decidingRequest = null);
    if (problem != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(problem)));
    }
    await load();
  }

  Future<void> _progress(
    DriverAssignment trip, {
    required bool complete,
  }) async {
    final success = await widget.controller.progressDriverTrip(
      trip,
      complete: complete,
    );
    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.controller.error ?? S.of(context).m462)),
      );
      return;
    }
    if (complete) {
      final currentIndex = trips.indexWhere((item) => item.id == trip.id);
      if (currentIndex >= 0 && currentIndex + 1 < trips.length) {
        setState(() => _activeTripIndex = currentIndex + 1);
      }
    }
    await load();
  }

  void _selectTrip(int index) {
    if (index < 0 || index >= trips.length || index == _activeTripIndex) return;
    setState(() => _activeTripIndex = index);
  }

  bool get _isToday => dateOnly(date) == dateOnly(DateTime.now());

  void _setDate(DateTime next) {
    final normalized = DateTime(next.year, next.month, next.day);
    if (normalized == DateTime(date.year, date.month, date.day)) return;
    setState(() {
      date = normalized;
      trips = [];
      passengers = {};
      _activeTripIndex = 0;
      error = null;
    });
    // A request for the previous date may still be in flight: queue a reload
    // (handled in load()'s finally block) instead of blocking the UI.
    if (loading) {
      _reloadPending = true;
    } else {
      unawaited(load());
    }
  }

  void _moveDate(int days) =>
      _setDate(DateTime(date.year, date.month, date.day + days));

  Future<void> _pickDate() async {
    final next = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (next == null || !mounted) return;
    _setDate(next);
  }

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context),
        if (trips.isNotEmpty) _progressSummary(context),
        for (final request in handoverRequests)
          _handoverBanner(context, request),
        if (error != null)
          _errorState(context)
        else if (loading && trips.isEmpty)
          const _TripsSkeleton()
        else if (trips.isEmpty)
          _emptyState(context)
        else
          _tripSlider(context),
      ],
    ),
  );

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _header(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 8, 6),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final title = Text(
          S.of(context).mobileTrips,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        );
        final refresh = IconButton(
          tooltip: S.of(context).m464,
          onPressed: loading ? null : load,
          visualDensity: VisualDensity.compact,
          icon: loading
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded, size: 22),
        );
        // Room left for the title beside the date switcher and the button.
        double titleRoom(bool compact) =>
            constraints.maxWidth -
            TripDateSwitcher.widthFor(context, date, compact: compact) -
            50;
        final compact = titleRoom(false) < 72;
        TripDateSwitcher switcher({required bool compact}) => TripDateSwitcher(
          date: date,
          // On narrow screens the calendar icon is dropped so the title fits.
          showIcon: constraints.maxWidth >= 420,
          compact: compact,
          onPrevious: () => _moveDate(-1),
          onNext: () => _moveDate(1),
          onPick: _pickDate,
        );
        // With a large font on a narrow phone even the short date leaves no
        // room: the switcher then takes its own line under the title.
        if (compact && titleRoom(true) < 72) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: title),
                  refresh,
                ],
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: switcher(compact: false),
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: title),
            switcher(compact: compact),
            const SizedBox(width: 2),
            refresh,
          ],
        );
      },
    ),
  );

  Widget _progressSummary(BuildContext context) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final completed = trips
        .where((trip) => trip.status == DriverAssignmentStatus.completed)
        .length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.driverTripsProgress(completed, trips.length),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (trips.length > 1) ...[
                IconButton(
                  tooltip: s.driverPreviousTripSlide,
                  visualDensity: VisualDensity.compact,
                  onPressed: _activeTripIndex == 0
                      ? null
                      : () => _selectTrip(_activeTripIndex - 1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Semantics(
                  label: s.driverTripSlidePosition(
                    _activeTripIndex + 1,
                    trips.length,
                  ),
                  excludeSemantics: true,
                  child: Text(
                    '${_activeTripIndex + 1} / ${trips.length}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
                IconButton(
                  tooltip: s.driverNextTripSlide,
                  visualDensity: VisualDensity.compact,
                  onPressed: _activeTripIndex == trips.length - 1
                      ? null
                      : () => _selectTrip(_activeTripIndex + 1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: completed / trips.length,
                minHeight: 6,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── States ────────────────────────────────────────────────────────────────

  Widget _emptyState(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
      child: Column(
        children: [
          Icon(
            Icons.directions_bus_outlined,
            size: 44,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 12),
          Text(
            S.of(context).m465,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          if (!_isToday) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => _setDate(DateTime.now()),
              child: Text(S.of(context).m497),
            ),
          ],
        ],
      ),
    );
  }

  Widget _errorState(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 24),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: scheme.error),
          const SizedBox(width: 12),
          Expanded(child: Text(error!)),
          TextButton(
            onPressed: loading ? null : load,
            child: Text(S.of(context).m464),
          ),
        ],
      ),
    );
  }

  // ── Incoming handover ─────────────────────────────────────────────────────

  Widget _handoverBanner(BuildContext context, DriverHandoverRequest request) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final departure = DateTime.tryParse(request.departureAt ?? '');
    final direction = request.direction == 'outbound'
        ? s.transportOutbound
        : s.transportInbound;
    final time = departure == null
        ? ''
        : ' · ${TimeOfDay.fromDateTime(departure.toLocal()).format(context)}';
    // A trip of another day is named with its day.
    final day = DateTime.tryParse(request.serviceDate);
    final date = day == null || request.serviceDate == dateOnly(DateTime.now())
        ? ''
        : ' · ${MaterialLocalizations.of(context).formatMediumDate(day)}';
    final onColor = scheme.onTertiaryContainer;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.swap_horiz_rounded, size: 20, color: onColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.driverHandoverIncoming,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: onColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            request.routeName,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: onColor),
          ),
          const SizedBox(height: 2),
          Text(
            '${request.fromDriverName} · $direction$date$time',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: onColor),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _decidingRequest == null
                    ? () => _decide(request, true)
                    : null,
                icon: const Icon(Icons.check_rounded),
                label: Text(s.driverHandoverAccept),
              ),
              OutlinedButton(
                onPressed: _decidingRequest == null
                    ? () => _decide(request, false)
                    : null,
                child: Text(s.driverHandoverReject),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Trip slider (one trip at a time, swipe or arrows) ─────────────────────

  Widget _tripSlider(BuildContext context) => GestureDetector(
    key: const ValueKey('driver-trip-slider'),
    behavior: HitTestBehavior.opaque,
    onHorizontalDragStart: (_) => _swipeDistance = 0,
    onHorizontalDragUpdate: (details) =>
        _swipeDistance += details.primaryDelta ?? 0,
    onHorizontalDragEnd: (_) {
      if (_swipeDistance.abs() >= 48) {
        _selectTrip(_activeTripIndex + (_swipeDistance < 0 ? 1 : -1));
      }
      _swipeDistance = 0;
    },
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.06, 0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Padding(
        key: ValueKey('driver-trip-${trips[_activeTripIndex].id}'),
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: _tripCard(context, trips[_activeTripIndex], _activeTripIndex),
      ),
    ),
  );

  Widget _tripCard(BuildContext context, DriverAssignment trip, int index) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final inProgress = trip.status == DriverAssignmentStatus.inProgress;
    final outbound = trip.transportDirection == 'outbound';
    final roster = passengers[trip.id] ?? const <TransportPassenger>[];
    final time = trip.departureDateTime == null
        ? '—'
        : TimeOfDay.fromDateTime(trip.departureDateTime!).format(context);
    final onTime = inProgress ? scheme.onPrimary : scheme.onPrimaryContainer;
    return Material(
      color: inProgress
          ? scheme.primaryContainer.withValues(alpha: 0.35)
          : scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: inProgress ? scheme.primary : scheme.outlineVariant,
          width: inProgress ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 56,
                  decoration: BoxDecoration(
                    color: inProgress
                        ? scheme.primary
                        : scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${index + 1}'.padLeft(2, '0'),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: onTime.withValues(alpha: 0.8),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          time,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: onTime,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${outbound ? s.m466 : s.m467} · ${trip.workplaceName}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _statusPill(context, trip),
                          if (trip.shiftTypeName != null)
                            Text(
                              trip.shiftTypeName!,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _tripDetails(context, trip, index, roster),
        ],
      ),
    );
  }

  Widget _statusPill(BuildContext context, DriverAssignment trip) {
    final scheme = Theme.of(context).colorScheme;
    final inProgress = trip.status == DriverAssignmentStatus.inProgress;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: inProgress
            ? scheme.primaryContainer
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: Text(
          trip.status.label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: inProgress
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _tripDetails(
    BuildContext context,
    DriverAssignment trip,
    int index,
    List<TransportPassenger> roster,
  ) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final today = trip.serviceDate == dateOnly(DateTime.now());
    final previousUnfinished = trips
        .take(index)
        .any(
          (other) =>
              other.status != DriverAssignmentStatus.completed &&
              other.status != DriverAssignmentStatus.cancelled,
        );
    final departureReached =
        trip.departureDateTime?.isAfter(DateTime.now()) != true;
    final inProgress = trip.status == DriverAssignmentStatus.inProgress;
    final workdayOpen = widget.controller.currentWorkday?.isOpen ?? false;
    final canProgress =
        today &&
        (trip.status == DriverAssignmentStatus.scheduled || inProgress);
    final canHandover =
        today && trip.status == DriverAssignmentStatus.scheduled;
    // A trip carries its own stops, in the order they are driven.
    final stops = trip.stops;

    // Passengers are the most frequent secondary action, so they get a
    // full-width, thumb-sized tile right under the trip header. The primary
    // action and the "more" menu (delay / handover) share one row below it.
    final passengersTile = _PassengersTile(
      label: s.driverShowPassengers(roster.length),
      onTap: widget.onShowPassengers == null
          ? null
          : () => widget.onShowPassengers!(trip, roster),
    );
    final moreMenu = DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SizedBox.square(
        dimension: 48,
        child: PopupMenuButton<_TripAction>(
          icon: const Icon(Icons.more_horiz_rounded),
          onSelected: (action) async {
            await showDriverRouteAction(
              context,
              widget.controller,
              trip,
              handover: action == _TripAction.handover,
            );
            if (mounted) {
              await load();
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: _TripAction.delay,
              child: Row(
                children: [
                  const Icon(Icons.more_time_rounded, size: 20),
                  const SizedBox(width: 12),
                  Flexible(child: Text(s.driverDelayAction)),
                ],
              ),
            ),
            if (canHandover)
              PopupMenuItem(
                value: _TripAction.handover,
                child: Row(
                  children: [
                    const Icon(Icons.swap_horiz_rounded, size: 20),
                    const SizedBox(width: 12),
                    Flexible(child: Text(s.driverHandoverAction)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        passengersTile,
        if (canProgress) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed:
                        widget.controller.actionLoading ||
                            (!inProgress && !workdayOpen) ||
                            (!inProgress &&
                                (previousUnfinished || !departureReached))
                        ? null
                        : () => _progress(trip, complete: inProgress),
                    style: FilledButton.styleFrom(
                      backgroundColor: inProgress ? scheme.tertiary : null,
                      foregroundColor: inProgress ? scheme.onTertiary : null,
                    ),
                    icon: Icon(
                      inProgress
                          ? Icons.check_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      inProgress ? s.driverCompleteTrip : s.driverStartTrip,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              moreMenu,
            ],
          ),
          if (trip.status == DriverAssignmentStatus.scheduled &&
              previousUnfinished)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                s.driverPreviousTrip,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, color: scheme.outlineVariant),
        Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 640;
              final stopsBlock = _stopsBlock(
                context,
                trip,
                stops,
                roster,
                wide: wide,
                initiallyExpanded: inProgress,
              );
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 260, child: actions),
                    const SizedBox(width: 24),
                    Expanded(child: stopsBlock),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [actions, const SizedBox(height: 8), stopsBlock],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Wide layout: always visible next to the actions.
  /// Narrow layout: collapsible, open by default only for the active trip.
  Widget _stopsBlock(
    BuildContext context,
    DriverAssignment trip,
    List<TripStop> stops,
    List<TransportPassenger> roster, {
    required bool wide,
    required bool initiallyExpanded,
  }) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final titleRow = Row(
      children: [
        Icon(Icons.alt_route_rounded, size: 20, color: scheme.primary),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            s.tripStopTimes,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ],
    );
    // Everybody gets off at the workplace on the way there and boards at
    // it on the way back; at a stop it is the other way round.
    String count(int people, {required bool atWorkplace}) =>
        trip.inbound == atWorkplace
        ? s.driverStopAlighting(people)
        : s.driverStopBoarding(people);
    String names(Iterable<TransportPassenger> people) =>
        people.map((person) => person.fullName).join(', ');
    final workplace = _StopRow(
      key: ValueKey('driver-trip-workplace-${trip.id}'),
      time: trip.clockLabel(trip.workplaceTime),
      name: trip.workplaceName,
      place: trip.workplaceAddressLabel,
      countLabel: count(roster.length, atWorkplace: true),
      people: '',
      delayMinutes: trip.delayMinutes,
      first: !trip.inbound,
      last: trip.inbound,
      workplace: true,
    );
    final unplaced = roster.where((person) => person.stopId == null);
    final list = Column(
      children: [
        if (!trip.inbound) workplace,
        for (final (i, stop) in stops.indexed)
          _StopRow(
            key: ValueKey('driver-trip-stop-${trip.id}-${stop.stopId}'),
            time: trip.arrivalLabelAtStop(stop.stopId),
            name: stop.name,
            place: stop.addressLabel,
            countLabel: count(
              roster.where((person) => person.stopId == stop.stopId).length,
              atWorkplace: false,
            ),
            people: names(
              roster.where((person) => person.stopId == stop.stopId),
            ),
            delayMinutes: trip.delayMinutes,
            first: trip.inbound && i == 0,
            last: !trip.inbound && i == stops.length - 1,
          ),
        if (trip.inbound) workplace,
        // Passengers who have no stop on this trip.
        if (unplaced.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${s.m493}: ${names(unplaced)}',
                key: ValueKey('driver-trip-unplaced-${trip.id}'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ),
          ),
      ],
    );
    if (wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [titleRow, const SizedBox(height: 8), list],
      );
    }
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: ValueKey('driver-trip-stops-${trip.id}'),
        dense: true,
        initiallyExpanded: initiallyExpanded,
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 4),
        shape: const Border(),
        collapsedShape: const Border(),
        title: titleRow,
        children: [list],
      ),
    );
  }
}

/// Compact "‹ date ›" pill. A Material (not DecoratedBox) so the InkWell splash
/// is drawn above the tonal fill.
class TripDateSwitcher extends StatelessWidget {
  const TripDateSwitcher({
    super.key,
    required this.date,
    required this.showIcon,
    required this.onPrevious,
    required this.onNext,
    required this.onPick,
    this.compact = false,
  });

  final DateTime date;
  final bool showIcon;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPick;

  /// Shows only day and month, for placement beside other content.
  final bool compact;

  static double _navWidth(bool compact) => compact ? 30 : 34;
  static double _labelPadding(bool compact) => compact ? 4 : 6;

  static String _label(BuildContext context, DateTime date, bool compact) {
    final localizations = MaterialLocalizations.of(context);
    return compact
        ? localizations.formatShortMonthDay(date)
        : localizations.formatMediumDate(date);
  }

  /// Laid-out width of an icon-less switcher, so a parent can decide whether
  /// it fits on one line with other content.
  static double widthFor(
    BuildContext context,
    DateTime date, {
    bool compact = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: _label(context, date, compact),
        style: Theme.of(context).textTheme.labelLarge,
      ),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return 2 * _navWidth(compact) +
        2 * _labelPadding(compact) +
        width.ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = S.of(context);
    final navStyle = IconButton.styleFrom(
      minimumSize: Size(_navWidth(compact), 36),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: s.mobilePreviousDay,
            onPressed: onPrevious,
            style: navStyle,
            iconSize: 22,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          InkWell(
            onTap: onPick,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: _labelPadding(compact),
                vertical: 8,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showIcon) ...[
                    Icon(
                      Icons.calendar_month_outlined,
                      size: 16,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    _label(context, date, compact),
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: s.mobileNextDay,
            onPressed: onNext,
            style: navStyle,
            iconSize: 22,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

/// Full-width tappable row that opens the passenger list of a trip.
class _PassengersTile extends StatelessWidget {
  const _PassengersTile({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = onTap == null
        ? scheme.onSurfaceVariant.withValues(alpha: 0.5)
        : scheme.onSecondaryContainer;
    return Material(
      color: scheme.secondaryContainer.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                Icon(Icons.people_outline_rounded, size: 22, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({
    super.key,
    required this.time,
    required this.name,
    required this.place,
    required this.countLabel,
    required this.people,
    required this.delayMinutes,
    required this.first,
    required this.last,
    this.workplace = false,
  });

  final String time;
  final String name;
  final String place;

  /// How many passengers board or get off here.
  final String countLabel;

  /// Their names.
  final String people;
  final int delayMinutes;
  final bool first;
  final bool last;

  /// The workplace: the last point to work, the first on the way back.
  final bool workplace;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final lineColor = scheme.outlineVariant;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 54,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    time,
                    textAlign: TextAlign.right,
                    style: text.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (delayMinutes > 0)
                    Text(
                      '+$delayMinutes ${S.of(context).m330}',
                      style: text.labelSmall?.copyWith(color: scheme.error),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 2,
                  height: 6,
                  color: first ? Colors.transparent : lineColor,
                ),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: first || last || workplace
                        ? scheme.primary
                        : scheme.surface,
                    border: Border.all(color: scheme.primary, width: 2),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: last ? Colors.transparent : lineColor,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.people_outline_rounded,
                        size: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          countLabel,
                          style: text.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (place.isNotEmpty)
                    Text(
                      place,
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  if (people.isNotEmpty) Text(people, style: text.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Placeholder shown while a date is loading and there is nothing to show yet.
class _TripsSkeleton extends StatelessWidget {
  const _TripsSkeleton();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(
      context,
    ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: Column(
        children: [
          for (var i = 0; i < 2; i++)
            Container(
              height: 76,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
        ],
      ),
    );
  }
}
