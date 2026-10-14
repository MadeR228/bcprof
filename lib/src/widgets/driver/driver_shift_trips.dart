import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/transport_models.dart';
import '../admin/list_table.dart';
import 'driver_route_actions.dart';
import '../app_date_picker.dart';

/// The driver's day: the trips of a date as a list, and the one chosen among
/// them in full - where it stands, when it leaves, who rides, its stops and
/// what can be done with it.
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

  // The card of the chosen trip: a trip picked from the list under it is
  // scrolled into view.
  final _cardKey = GlobalKey();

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

  /// Shows another trip of the day in full. [reveal] brings its card into
  /// view, for a trip picked from the list under the card.
  void _selectTrip(int index, {bool reveal = false}) {
    if (index < 0 || index >= trips.length) return;
    if (index != _activeTripIndex) setState(() => _activeTripIndex = index);
    if (!reveal) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final card = _cardKey.currentContext;
      if (card == null || !card.mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          card,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment: .04,
        ),
      );
    });
  }

  Future<void> _routeAction(
    DriverAssignment trip, {
    required bool handover,
  }) async {
    await showDriverRouteAction(
      context,
      widget.controller,
      trip,
      handover: handover,
    );
    if (mounted) await load();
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
    final next = await showAppDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (next == null || !mounted) return;
    _setDate(next);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final s = S.of(context);
      final theme = Theme.of(context);
      final scale = MediaQuery.textScalerOf(context).scale(1);
      // What the letters leave of the width, in the size they were drawn for.
      final room = constraints.maxWidth / scale;
      // The chosen trip and the trips of the day stand side by side where
      // both keep a readable width.
      final wide = room >= 860;
      final banners = [
        for (final request in handoverRequests)
          _handoverBanner(context, request),
      ];
      final Widget trip;
      if (error != null) {
        trip = Card(child: _errorState(context));
      } else if (loading && trips.isEmpty) {
        trip = const Card(child: _TripsSkeleton());
      } else if (trips.isEmpty) {
        trip = Card(child: _emptyState(context));
      } else {
        trip = _tripCard(
          context,
          wide: wide,
          // Large letters: the hour stands over the name of the trip.
          stacked: !wide && scale > 1.3,
          // The card is three fifths of the width: where that is enough,
          // who rides stands beside the name and all that can be done is
          // one line.
          roomy: wide && (room - 16) * .6 >= 648,
        );
      }
      if (wide) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...banners,
            // Both cards are as tall as the taller of them.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 3, child: trip),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: Card(
                      key: const ValueKey('driver-day-card'),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(left: 2),
                              child: _dayHeader(context, centered: false),
                            ),
                            if (trips.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: _segments(context),
                              ),
                              const SizedBox(height: 10),
                              _tripList(
                                context,
                                chevron: false,
                                pillBeside: true,
                                rounded: true,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _dayHeader(context, centered: true),
          if (trips.isNotEmpty) ...[
            const SizedBox(height: 8),
            _segments(context),
          ],
          const SizedBox(height: 14),
          ...banners,
          trip,
          if (trips.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              s.driverDayTrips,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              key: const ValueKey('driver-day-card'),
              clipBehavior: Clip.antiAlias,
              child: _tripList(
                context,
                chevron: true,
                // The state stands beside the name where the line holds it.
                pillBeside: room >= 340,
                rounded: false,
              ),
            ),
          ],
        ],
      );
    },
  );

  // ── The day ───────────────────────────────────────────────────────────────

  /// The day on screen between the steps to its neighbours; pressing it
  /// opens a calendar. [centered] puts it in the middle of the line, as on a
  /// phone; otherwise it starts the line and the steps end it.
  Widget _dayHeader(BuildContext context, {required bool centered}) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final completed = trips
        .where((trip) => trip.status == DriverAssignmentStatus.completed)
        .length;
    final day = InkWell(
      key: const ValueKey('driver-day-pick'),
      onTap: _pickDate,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: centered
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            Text(
              _isToday
                  ? s.m497
                  : MaterialLocalizations.of(context).formatMediumDate(date),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              // Nothing is said of a day that is still being read.
              loading && trips.isEmpty
                  ? ' '
                  : s.driverDaySummary(trips.length, completed),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: centered ? TextAlign.center : TextAlign.start,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
    Widget step(String tooltip, IconData icon, int days) => IconButton(
      tooltip: tooltip,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      onPressed: () => _moveDate(days),
      icon: Icon(icon, size: 22),
    );
    final previous = step(s.mobilePreviousDay, Icons.chevron_left_rounded, -1);
    final next = step(s.mobileNextDay, Icons.chevron_right_rounded, 1);
    return Row(
      children: centered
          ? [previous, Expanded(child: Center(child: day)), next]
          : [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: day,
                ),
              ),
              previous,
              next,
            ],
    );
  }

  /// A mark a trip, in the order they leave: done, on the road, still ahead.
  Widget _segments(BuildContext context) {
    final track = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ExcludeSemantics(
      child: Row(
        children: [
          for (final (index, trip) in trips.indexed) ...[
            if (index > 0) const SizedBox(width: 4),
            Expanded(
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: switch (trip.status) {
                    DriverAssignmentStatus.completed ||
                    DriverAssignmentStatus.inProgress => statusTone(
                      context,
                      tripStatusColor(trip.status),
                    ),
                    _ => track,
                  },
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// The trips of the day, a line each; pressing one shows it in full.
  Widget _tripList(
    BuildContext context, {
    required bool chevron,
    required bool pillBeside,
    required bool rounded,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final scaler = MediaQuery.textScalerOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, trip) in trips.indexed) ...[
          if (index > 0 && !rounded)
            Divider(
              height: 1,
              indent: 14,
              color: colors.outlineVariant.withValues(alpha: .6),
            ),
          () {
            final selected = index == _activeTripIndex;
            final done = trip.status == DriverAssignmentStatus.completed;
            final ink = done ? colors.onSurfaceVariant : colors.onSurface;
            final people = passengers[trip.id]?.length ?? trip.passengerCount;
            final pill = StatePill(
              label: trip.status.label,
              color: tripStatusColor(trip.status),
              dot: false,
            );
            return Material(
              color: selected
                  ? colors.primary.withValues(alpha: .09)
                  : Colors.transparent,
              borderRadius: rounded ? BorderRadius.circular(12) : null,
              clipBehavior: rounded ? Clip.antiAlias : Clip.none,
              child: InkWell(
                key: ValueKey('driver-day-trip-${trip.id}'),
                onTap: () => _selectTrip(index, reveal: chevron),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      rounded ? 12 : 14,
                      8,
                      chevron ? 6 : 10,
                      8,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: scaler.scale(46),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              trip.clockLabel(trip.departureDateTime),
                              maxLines: 1,
                              softWrap: false,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: ink,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                trip.routeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: ink,
                                ),
                              ),
                              Text(
                                [
                                  ?trip.shiftTypeName,
                                  trip.vehicleCapacity > 0
                                      ? '$people / ${trip.vehicleCapacity}'
                                      : '$people',
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              if (!pillBeside) ...[
                                const SizedBox(height: 4),
                                pill,
                              ],
                            ],
                          ),
                        ),
                        if (pillBeside) ...[const SizedBox(width: 8), pill],
                        if (chevron)
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: colors.onSurfaceVariant,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }(),
        ],
      ],
    );
  }

  // ── States ────────────────────────────────────────────────────────────────

  Widget _emptyState(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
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
      margin: const EdgeInsets.only(bottom: 12),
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

  // ── The chosen trip ───────────────────────────────────────────────────────

  /// The chosen trip in full. A swipe to a side shows its neighbour.
  Widget _tripCard(
    BuildContext context, {
    required bool wide,
    required bool stacked,
    required bool roomy,
  }) {
    final trip = trips[_activeTripIndex];
    return KeyedSubtree(
      key: _cardKey,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: GestureDetector(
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
            // The trip starts at the top of a card made taller than it.
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [...previous, ?current],
            ),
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
              key: ValueKey('driver-trip-${trip.id}'),
              padding: wide
                  ? const EdgeInsets.fromLTRB(24, 20, 24, 22)
                  : const EdgeInsets.all(16),
              child: _tripContent(
                context,
                trip,
                _activeTripIndex,
                wide: wide,
                stacked: stacked,
                roomy: roomy,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tripContent(
    BuildContext context,
    DriverAssignment trip,
    int index, {
    required bool wide,
    required bool stacked,
    required bool roomy,
  }) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final roster = passengers[trip.id] ?? const <TransportPassenger>[];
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

    final head = Row(
      children: [
        StatePill(
          label: trip.status.label,
          color: tripStatusColor(trip.status),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            s.driverTripSlidePosition(index + 1, trips.length),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: muted,
          ),
        ),
      ],
    );

    final hour = Text(
      trip.clockLabel(trip.departureDateTime),
      maxLines: 1,
      softWrap: false,
      style: theme.textTheme.headlineMedium?.copyWith(
        fontSize: wide ? 44 : 34,
        height: 1.05,
        fontWeight: FontWeight.w700,
        letterSpacing: -.5,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          trip.routeLabel,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: wide ? 20 : 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          [
            trip.inbound ? s.transportInbound : s.transportOutbound,
            ?trip.shiftTypeName,
            if (trip.vehicleLabel.isNotEmpty) trip.vehicleLabel,
          ].join(' · '),
          style: muted,
        ),
      ],
    );

    // Who rides: the list opens from here.
    Widget riders({required bool fill}) => Material(
      color: theme.scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('driver-trip-passengers-${trip.id}'),
        onTap: widget.onShowPassengers == null
            ? null
            : () => widget.onShowPassengers!(trip, roster),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 6, fill ? 8 : 14, 6),
            child: Row(
              mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
              children: [
                const Icon(Icons.people_outline_rounded, size: 20),
                const SizedBox(width: 10),
                if (fill)
                  Expanded(
                    child: Text(
                      s.m598,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
                  Text(
                    s.m598,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(width: 10),
                Text(
                  trip.vehicleCapacity > 0
                      ? '${roster.length} / ${trip.vehicleCapacity}'
                      : '${roster.length}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color:
                        trip.vehicleCapacity > 0 &&
                            roster.length > trip.vehicleCapacity
                        ? colors.error
                        : null,
                  ),
                ),
                if (fill)
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: colors.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    final Widget title;
    if (roomy) {
      title = Row(
        children: [
          hour,
          const SizedBox(width: 20),
          Expanded(child: name),
          const SizedBox(width: 12),
          riders(fill: false),
        ],
      );
    } else if (stacked) {
      title = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: hour,
          ),
          const SizedBox(height: 4),
          name,
        ],
      );
    } else {
      title = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          hour,
          SizedBox(width: wide ? 20 : 12),
          Expanded(child: name),
        ],
      );
    }

    // What can be done with the trip: the next step of it, and beside or
    // under that a delay to report and, before it starts, a driver to pass
    // it to.
    Widget lesser(
      String label, {
      required bool handover,
      required double height,
    }) => SizedBox(
      height: height,
      child: OutlinedButton(
        key: ValueKey(
          'driver-trip-${handover ? 'handover' : 'delay'}-${trip.id}',
        ),
        onPressed: () => _routeAction(trip, handover: handover),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(height > 48 ? 14 : 12),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, maxLines: 1, softWrap: false),
        ),
      ),
    );
    final next = SizedBox(
      height: 52,
      child: FilledButton.icon(
        key: ValueKey('driver-trip-progress-${trip.id}'),
        onPressed:
            widget.controller.actionLoading ||
                (!inProgress && !workdayOpen) ||
                (!inProgress && (previousUnfinished || !departureReached))
            ? null
            : () => _progress(trip, complete: inProgress),
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: theme.textTheme.titleSmall?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        icon: Icon(
          inProgress ? Icons.check_rounded : Icons.play_arrow_rounded,
          size: 20,
        ),
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            inProgress ? s.driverCompleteTrip : s.driverStartTrip,
            maxLines: 1,
            softWrap: false,
          ),
        ),
      ),
    );
    final Widget actions;
    if (roomy) {
      // Shares of the line, so the last of them ends where the card does.
      actions = Row(
        children: [
          Expanded(flex: 5, child: next),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: lesser(s.driverDelayAction, handover: false, height: 52),
          ),
          if (canHandover) ...[
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: lesser(s.driverHandoverAction, handover: true, height: 52),
            ),
          ],
        ],
      );
    } else {
      actions = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          next,
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: lesser(s.driverDelayAction, handover: false, height: 44),
              ),
              if (canHandover) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: lesser(
                    s.driverHandoverAction,
                    handover: true,
                    height: 44,
                  ),
                ),
              ],
            ],
          ),
        ],
      );
    }

    final gap = SizedBox(height: wide ? 18 : 14);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        head,
        gap,
        title,
        if (!roomy) ...[gap, riders(fill: true)],
        gap,
        _stops(context, trip, roster, wide: wide),
        if (canProgress) ...[
          gap,
          actions,
          if (trip.status == DriverAssignmentStatus.scheduled &&
              previousUnfinished)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(s.driverPreviousTrip, style: muted),
            ),
        ],
      ],
    );
  }

  /// The stops of a trip in the order they are driven, the workplace among
  /// them: when the bus is there and how many board or get off.
  Widget _stops(
    BuildContext context,
    DriverAssignment trip,
    List<TransportPassenger> roster, {
    required bool wide,
  }) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    // Everybody gets off at the workplace on the way there and boards at
    // it on the way back; at a stop it is the other way round.
    String count(int people, {required bool atWorkplace}) =>
        trip.inbound == atWorkplace
        ? s.driverStopAlighting(people)
        : s.driverStopBoarding(people);
    final workplace = (
      key: ValueKey('driver-trip-workplace-${trip.id}'),
      at: trip.workplaceTime,
      name: trip.workplaceName,
      note: count(roster.length, atWorkplace: true),
    );
    final points = [
      if (!trip.inbound) workplace,
      for (final stop in trip.stops)
        (
          key: ValueKey('driver-trip-stop-${trip.id}-${stop.stopId}'),
          at: trip.arrivalAtStop(stop.stopId),
          name: stop.name,
          note: count(
            roster.where((person) => person.stopId == stop.stopId).length,
            atWorkplace: false,
          ),
        ),
      if (trip.inbound) workplace,
    ];
    // How far the bus should be by the clock, a reported delay counted in:
    // the app is not told when a stop is really passed.
    final now = DateTime.now();
    final late = Duration(minutes: trip.delayMinutes);
    final reached = switch (trip.status) {
      DriverAssignmentStatus.completed => points.length,
      DriverAssignmentStatus.inProgress =>
        points
            .where((point) => point.at?.add(late).isAfter(now) == false)
            .length,
      _ => 0,
    };
    final unplaced = roster.where((person) => person.stopId == null);
    final times = [for (final point in points) trip.clockLabel(point.at)];
    // One width for every row, so that the marks stand under one another.
    final timeWidth = _StopRow.timeColumnWidth(
      context,
      times,
      delayMinutes: trip.delayMinutes,
      wide: wide,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, point) in points.indexed)
          _StopRow(
            key: point.key,
            time: times[index],
            timeWidth: timeWidth,
            name: point.name,
            note: point.note,
            delayMinutes: trip.delayMinutes,
            state: index < reached
                ? _StopState.passed
                : trip.status == DriverAssignmentStatus.inProgress &&
                      index == reached
                ? _StopState.next
                : _StopState.ahead,
            last: index == points.length - 1,
            wide: wide,
          ),
        // Passengers who have no stop on this trip.
        if (unplaced.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${s.m493}: ${unplaced.map((person) => person.fullName).join(', ')}',
              key: ValueKey('driver-trip-unplaced-${trip.id}'),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.error),
            ),
          ),
      ],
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

/// Where the bus stands to a stop of its trip.
enum _StopState { passed, next, ahead }

/// A stop of a trip: when the bus is there, its mark on the line of the
/// trip, its name and how many board or get off.
class _StopRow extends StatelessWidget {
  const _StopRow({
    super.key,
    required this.time,
    required this.timeWidth,
    required this.name,
    required this.note,
    required this.delayMinutes,
    required this.state,
    required this.last,
    required this.wide,
  });

  final String time;

  /// How wide the column of the time is; see [timeColumnWidth].
  final double timeWidth;
  final String name;

  /// How many passengers board or get off here.
  final String note;
  final int delayMinutes;
  final _StopState state;

  /// Nothing follows it: the line of the trip ends here.
  final bool last;

  /// The count stands at the end of the line of the name, not under it.
  final bool wide;

  static TextStyle? _timeStyle(ThemeData theme, {required bool wide}) =>
      theme.textTheme.bodyMedium?.copyWith(
        fontSize: wide ? 15 : 14,
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static String _delayLabel(BuildContext context, int delayMinutes) =>
      '+$delayMinutes ${S.of(context).m330}';

  /// The width the column of times needs for every one of [times], and the
  /// delay under them, to stand on one line. It is measured in the font of
  /// the device: phones draw the same digits in different widths, and a
  /// width that suits one breaks «05:05» in two on another.
  static double timeColumnWidth(
    BuildContext context,
    Iterable<String> times, {
    required int delayMinutes,
    required bool wide,
  }) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final inherited = DefaultTextStyle.of(context).style;
    final bold = MediaQuery.boldTextOf(context);
    double widthOf(String text, TextStyle? style) {
      // The style a Text widget would draw it in.
      var drawn = inherited.merge(style);
      if (bold) {
        drawn = drawn.merge(const TextStyle(fontWeight: FontWeight.bold));
      }
      final painter = TextPainter(
        text: TextSpan(text: text, style: drawn),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        locale: Localizations.maybeLocaleOf(context),
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    // Never narrower than it was where the times fit already.
    var width = scaler.scale(wide ? 48 : 44);
    final timeStyle = _timeStyle(theme, wide: wide);
    for (final time in times) {
      final needed = widthOf(time, timeStyle);
      if (needed > width) width = needed;
    }
    if (delayMinutes > 0) {
      final needed = widthOf(
        _delayLabel(context, delayMinutes),
        theme.textTheme.labelSmall,
      );
      if (needed > width) width = needed;
    }
    return width.ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final passed = state == _StopState.passed;
    final ink = passed ? colors.onSurfaceVariant : colors.onSurface;
    final mark = switch (state) {
      _StopState.passed => statusTone(
        context,
        tripStatusColor(DriverAssignmentStatus.completed),
      ),
      _StopState.next => statusTone(
        context,
        tripStatusColor(DriverAssignmentStatus.inProgress),
      ),
      _StopState.ahead => colors.outline,
    };
    final nameText = Text(
      name,
      style: theme.textTheme.bodyMedium?.copyWith(
        fontSize: wide ? 15 : 14,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
    );
    final noteText = Text(
      note,
      style: theme.textTheme.bodySmall?.copyWith(
        color: colors.onSurfaceVariant,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    return IntrinsicHeight(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: timeWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    time,
                    maxLines: 1,
                    softWrap: false,
                    style: _timeStyle(theme, wide: wide)?.copyWith(color: ink),
                  ),
                  if (delayMinutes > 0)
                    Text(
                      _delayLabel(context, delayMinutes),
                      maxLines: 1,
                      softWrap: false,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.error,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 12,
              child: Column(
                children: [
                  const SizedBox(height: 4),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: state == _StopState.ahead
                          ? Colors.transparent
                          : mark,
                      border: Border.all(color: mark, width: 2),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      width: 2,
                      color: last
                          ? Colors.transparent
                          : passed
                          ? mark
                          : colors.outlineVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: wide
                    ? Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        children: [nameText, noteText],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [nameText, noteText],
                      ),
              ),
            ),
          ],
        ),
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
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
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
