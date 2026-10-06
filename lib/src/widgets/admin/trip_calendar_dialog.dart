import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/transport_models.dart';
import 'list_table.dart';
import 'trip_stops_editor.dart';

/// Lets an administrator change the stop times of one day of a standing
/// trip or of a commute by schedule, and answers the day that was saved. A
/// month is read when it is shown - which days have trips, when the first
/// of them leaves, and whether one was changed or cancelled by hand - and
/// the trips of a day only once the day is chosen. Their times are changed
/// beside the calendar; saving them makes the day a trip changed by hand.
Future<DateTime?> showTripCalendar(
  BuildContext context,
  AppController controller, {
  required TripScope scope,
  required String subject,
}) => showDialog<DateTime>(
  context: context,
  builder: (_) => _TripCalendarDialog(
    controller: controller,
    scope: scope,
    subject: subject,
  ),
);

class _TripCalendarDialog extends StatefulWidget {
  const _TripCalendarDialog({
    required this.controller,
    required this.scope,
    required this.subject,
  });

  final AppController controller;
  final TripScope scope;

  /// What the standing trip or the commute is called.
  final String subject;

  @override
  State<_TripCalendarDialog> createState() => _TripCalendarDialogState();
}

class _TripCalendarDialogState extends State<_TripCalendarDialog> {
  late final DateTime _today = DateUtils.dateOnly(DateTime.now());
  late DateTime _month = DateTime(_today.year, _today.month);

  // The days of [_month]; null until they have been read.
  TripCalendar? _calendar;
  bool _loading = false;
  String? _error;
  int _generation = 0;

  // The day chosen and the trips of it that can still be changed; null
  // until they have been read.
  DateTime? _day;
  List<DriverAssignment>? _trips;
  bool _opening = false;
  int _dayGeneration = 0;

  // The trip whose times are on screen, and the times as they are entered.
  DriverAssignment? _trip;
  List<TripStop> _stops = const [];
  int _workplaceOffset = 0;
  bool _saving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _showMonth(_month);
  }

  /// The last month a day can be opened in.
  DateTime get _lastMonth {
    final until =
        DateTime.tryParse(_calendar?.calendarUntil ?? '') ??
        DateTime.tryParse(widget.controller.transportSummary.calendarUntil) ??
        DateTime(_today.year, _today.month, _today.day + 366);
    return DateTime(until.year, until.month);
  }

  /// Shows [month] and reads its days - that month and nothing else. An
  /// answer for a month that is no longer on screen is left out.
  Future<void> _showMonth(DateTime month) async {
    final generation = ++_generation;
    setState(() {
      _month = month;
      _calendar = null;
      _loading = true;
      _error = null;
    });
    try {
      final calendar = await widget.controller.tripCalendar(
        widget.scope,
        month,
      );
      if (!mounted || generation != _generation) return;
      setState(() => _calendar = calendar);
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(
        () => _error = error is RepositoryException
            ? error.message
            : S.of(context).tripsLoadFailed,
      );
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  void _choose(DriverAssignment trip) {
    _trip = trip;
    _stops = [...trip.stops];
    _workplaceOffset = trip.workplaceOffsetMinutes;
    _saveError = null;
  }

  /// Chooses [day] and reads its trips; the only one that can be changed is
  /// opened at once. An answer for a day left meanwhile is dropped.
  Future<void> _open(DateTime day) async {
    if (_saving) return;
    final generation = ++_dayGeneration;
    setState(() {
      _day = day;
      _trips = null;
      _trip = null;
      _opening = true;
      _error = null;
      _saveError = null;
    });
    try {
      final trips = await widget.controller.tripsOn(day, scope: widget.scope);
      if (!mounted || generation != _dayGeneration) return;
      final now = DateTime.now();
      final open =
          trips
              .where(
                (trip) =>
                    trip.status == DriverAssignmentStatus.scheduled &&
                    trip.frozenAt == null &&
                    trip.departureDateTime?.isAfter(now) == true,
              )
              .toList()
            ..sort((a, b) => a.departureAt.compareTo(b.departureAt));
      setState(() {
        _trips = open;
        _opening = false;
        // A commute by schedule may have several trips on one day.
        if (open.length == 1) _choose(open.single);
      });
    } catch (error) {
      if (!mounted || generation != _dayGeneration) return;
      setState(() {
        _opening = false;
        _day = null;
        _error = error is RepositoryException
            ? error.message
            : S.of(context).tripsLoadFailed;
      });
    }
  }

  Future<void> _save() async {
    final trip = _trip;
    final day = _day;
    final departure = trip?.departureDateTime;
    if (trip == null || day == null || departure == null) return;
    if (!TripStopsEditor.ordered(_stops, trip.inbound, _workplaceOffset)) {
      setState(() => _saveError = S.of(context).tripStopsOrderHint);
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
    });
    // Everything but the times stays as the day has it.
    final success = await widget.controller.updateDriverAssignment(
      trip,
      DriverAssignmentInput(
        workplaceId: trip.workplaceId,
        name: trip.name,
        shiftTypeId: trip.shiftTypeId,
        shiftWorkDate: trip.shiftWorkDate,
        transportDirection: trip.transportDirection,
        driverUserId: trip.driverUserId,
        vehicleId: trip.vehicleId,
        serviceDate: trip.serviceDate,
        departureAt: departure,
        status: trip.status,
        stops: _stops,
        workplaceOffsetMinutes: _workplaceOffset,
      ),
    );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, day);
    } else {
      setState(() {
        _saving = false;
        _saveError = widget.controller.error ?? S.of(context).m405;
      });
    }
  }

  String _clock(DateTime time) => DateFormat('HH:mm').format(time);

  Widget _cell(BuildContext context, DateTime day, {required double height}) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final date = dateOnly(day);
    final info = _calendar?.days[date];
    final open = (info?.editable ?? 0) > 0 && !day.isBefore(_today) && !_saving;
    final selected = _day != null && DateUtils.isSameDay(_day, day);
    final changed = info?.changed == true;
    final cancelled = info?.cancelled == true;
    final leaves = info != null && info.trips > 0;
    // Nothing of the day is left to change and something was called off.
    final off = cancelled && (info?.editable ?? 0) == 0;
    final amber = statusTone(context, handChangedColor);
    final marks = [
      if (leaves) s.tripCalendarTrips(info.trips),
      if (changed) s.tripCalendarChanged,
      if (cancelled) s.tripCalendarCancelled,
    ];
    final foreground = selected
        ? scheme.onPrimary
        : open
        ? scheme.onSurface
        : scheme.onSurfaceVariant;
    final time = !leaves
        ? null
        : [
            info.time ?? (info.trips > 1 ? '×${info.trips}' : '•'),
            if (info.time != null && info.trips > 1) '+${info.trips - 1}',
          ].join(' ');
    final cell = Material(
      color: selected
          ? scheme.primary
          : changed && open
          ? handChangedColor.withValues(alpha: .14)
          : off
          ? scheme.error.withValues(alpha: .09)
          : open
          ? scheme.surface
          : leaves
          ? scheme.surfaceContainerLow
          : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected || day == _today
              ? scheme.primary
              : scheme.outlineVariant.withValues(alpha: open ? 1 : .5),
          width: day == _today ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('trip-calendar-day-$date'),
        onTap: open ? () => _open(day) : null,
        child: SizedBox(
          height: height,
          // With large letters on a narrow phone a cell is narrower than
          // what it says: its content is scaled down, not wrapped.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${day.day}',
                        maxLines: 1,
                        softWrap: false,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: open ? FontWeight.w700 : FontWeight.w500,
                          color: foreground,
                        ),
                      ),
                      if (changed)
                        _Dot(
                          key: ValueKey('trip-calendar-changed-$date'),
                          color: selected ? scheme.onPrimary : amber,
                        ),
                      if (cancelled)
                        _Dot(
                          key: ValueKey('trip-calendar-cancelled-$date'),
                          color: selected ? scheme.onPrimary : scheme.error,
                        ),
                    ],
                  ),
                  if (time != null)
                    Text(
                      time,
                      maxLines: 1,
                      softWrap: false,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: selected
                            ? scheme.onPrimary
                            : off
                            ? scheme.error
                            : changed && open
                            ? amber
                            : foreground,
                        decoration: off ? TextDecoration.lineThrough : null,
                      ),
                    )
                  else if (cancelled)
                    Icon(
                      Icons.event_busy_outlined,
                      size: 14,
                      color: scheme.error,
                    )
                  else
                    Text(
                      '—',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(2.5),
      child: marks.isEmpty
          ? cell
          : Tooltip(message: marks.join(' · '), child: cell),
    );
  }

  Widget _calendarPane(BuildContext context, {required double cellHeight}) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final lead = DateUtils.firstDayOffset(
      _month.year,
      _month.month,
      localizations,
    );
    final first = DateTime(_today.year, _today.month);
    final cells = <Widget?>[
      for (var blank = 0; blank < lead; blank++) null,
      for (var day = 1; day <= days; day++)
        _cell(
          context,
          DateTime(_month.year, _month.month, day),
          height: cellHeight,
        ),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final nothing =
        _calendar != null &&
        !_loading &&
        !_calendar!.days.values.any(
          (day) =>
              day.editable > 0 && day.date.compareTo(dateOnly(_today)) >= 0,
        );
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    Widget legend(Widget mark, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 5),
        Flexible(child: Text(text, style: muted)),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton.outlined(
              key: const ValueKey('trip-calendar-prev'),
              tooltip: localizations.previousMonthTooltip,
              onPressed: _month.isAfter(first) && !_saving
                  ? () => _showMonth(DateTime(_month.year, _month.month - 1))
                  : null,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                localizations.formatMonthYear(_month),
                key: const ValueKey('trip-calendar-month'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton.outlined(
              key: const ValueKey('trip-calendar-next'),
              tooltip: localizations.nextMonthTooltip,
              onPressed: _month.isBefore(_lastMonth) && !_saving
                  ? () => _showMonth(DateTime(_month.year, _month.month + 1))
                  : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        // A thin bar while the month is read.
        SizedBox(
          height: 8,
          child: _loading
              ? const Center(
                  child: LinearProgressIndicator(
                    key: ValueKey('trip-calendar-loading'),
                    minHeight: 2,
                  ),
                )
              : null,
        ),
        Row(
          children: [
            for (var index = 0; index < 7; index++)
              Expanded(
                child: Text(
                  localizations.narrowWeekdays[(localizations
                              .firstDayOfWeekIndex +
                          index) %
                      7],
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var week = 0; week < cells.length; week += 7)
          Row(
            children: [
              for (final cell in cells.skip(week).take(7))
                Expanded(child: cell ?? SizedBox(height: cellHeight + 5)),
            ],
          ),
        const SizedBox(height: 8),
        if (_error != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  _error!,
                  key: const ValueKey('trip-calendar-error'),
                  style: TextStyle(color: scheme.error),
                ),
              ),
              // The trips of a day are asked for again by tapping it.
              if (_calendar == null)
                TextButton(
                  key: const ValueKey('trip-calendar-retry'),
                  onPressed: _loading ? null : () => _showMonth(_month),
                  child: Text(s.m606),
                ),
            ],
          )
        else if (nothing)
          Text(
            s.tripCalendarNoDays,
            key: const ValueKey('trip-calendar-empty'),
            style: muted,
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            legend(
              _Dot(color: statusTone(context, handChangedColor)),
              s.tripCalendarChanged,
            ),
            legend(_Dot(color: scheme.error), s.tripCalendarCancelled),
            legend(Text('—', style: muted), s.tripCalendarNoTrip),
            legend(
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  border: Border.all(color: scheme.primary, width: 2),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              s.m497,
            ),
          ],
        ),
      ],
    );
  }

  /// The day chosen: its trips, and the stop times of the one being changed.
  Widget _dayPane(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final day = _day;
    if (day == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.touch_app_outlined,
              size: 28,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(height: 10),
            Text(
              s.tripDayTimesPickDate,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }
    final locale = Localizations.localeOf(context).languageCode;
    final label = DateFormat('EEEE, d MMMM', locale).format(day);
    final trips = _trips;
    final trip = _trip;
    final departure = trip?.departureDateTime;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label.isEmpty ? label : label[0].toUpperCase() + label.substring(1),
          key: const ValueKey('trip-calendar-chosen'),
          style: theme.textTheme.titleMedium,
        ),
        if (trip != null) ...[
          const SizedBox(height: 2),
          Text(
            [
              if (departure != null) _clock(departure),
              trip.inbound ? s.transportInbound : s.transportOutbound,
              trip.driverName,
              trip.vehicleLabel,
            ].join(' · '),
            style: muted,
          ),
        ],
        const SizedBox(height: 12),
        if (_opening || trips == null)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(
                key: ValueKey('trip-calendar-opening'),
              ),
            ),
          )
        else if (trips.isEmpty)
          Text(
            s.tripDayTimesNoDays,
            key: const ValueKey('trip-calendar-no-trips'),
            style: muted,
          )
        else ...[
          if (trips.length > 1) ...[
            Text(s.tripDayTimesChoose, style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final item in trips)
                  ChoiceChip(
                    key: ValueKey('trip-day-choice-${item.id}'),
                    showCheckmark: false,
                    selected: item.id == trip?.id,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _choose(item)),
                    label: Text(
                      [
                        if (item.departureDateTime case final leaves?)
                          _clock(leaves),
                        item.inbound ? s.transportInbound : s.transportOutbound,
                        ?item.shiftTypeName,
                      ].join(' · '),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (trip != null)
            AbsorbPointer(
              absorbing: _saving,
              child: TripStopsEditor(
                controller: widget.controller,
                id: 'day',
                hint: s.tripDayTimesHint,
                timesOnly: true,
                stops: _stops,
                inbound: trip.inbound,
                departure: departure == null ? '00:00' : _clock(departure),
                workplaceOffsetMinutes: _workplaceOffset,
                workplaceName: trip.workplaceName,
                workplaceAddress: trip.workplaceAddressLabel,
                enabled: !_saving,
                onChanged: (stops, offset) => setState(() {
                  _stops = stops;
                  _workplaceOffset = offset;
                }),
              ),
            ),
        ],
        if (_saveError != null) ...[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(
              _saveError!,
              key: const ValueKey('trip-calendar-save-error'),
              style: TextStyle(color: scheme.error),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 900;
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.tripDayTimesAction,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.subject,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: _saving ? null : () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
    final actions = Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: OutlinedButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: Text(s.m62),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: FilledButton.icon(
              key: const ValueKey('trip-calendar-save'),
              onPressed: _trip?.departureDateTime == null || _saving
                  ? null
                  : _save,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded, size: 18),
              label: Text(s.m105),
            ),
          ),
        ],
      ),
    );
    final line = Divider(
      height: 1,
      color: scheme.outlineVariant.withValues(alpha: .7),
    );
    if (!wide) {
      // On a phone the whole screen: the month, then the day under it.
      return PopScope(
        canPop: !_saving,
        child: Dialog.fullscreen(
          key: const ValueKey('trip-calendar-dialog'),
          child: SafeArea(
            child: Column(
              children: [
                header,
                line,
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                          child: _calendarPane(context, cellHeight: 46),
                        ),
                        line,
                        Container(
                          color: scheme.surfaceContainerLow,
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                          child: _dayPane(context),
                        ),
                      ],
                    ),
                  ),
                ),
                line,
                actions,
              ],
            ),
          ),
        ),
      );
    }
    return PopScope(
      canPop: !_saving,
      child: Dialog(
        key: const ValueKey('trip-calendar-dialog'),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 980,
          height: (size.height - 48).clamp(420.0, 680.0),
          child: Column(
            children: [
              header,
              line,
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 500,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                        child: _calendarPane(context, cellHeight: 52),
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      color: scheme.outlineVariant.withValues(alpha: .7),
                    ),
                    Expanded(
                      child: ColoredBox(
                        color: scheme.surfaceContainerLow,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: _dayPane(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              line,
              actions,
            ],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    margin: const EdgeInsets.symmetric(horizontal: 1.5),
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
