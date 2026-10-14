import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart' show parseClockMinutes;
import '../../models/transport_models.dart';
import 'stop_widgets.dart';
import 'transport_editor_widgets.dart';
import 'trip_form_widgets.dart';

/// The stops of a trip in the order they are driven, each with the time the
/// bus is there; pressing a time opens the choice of another one. Times are
/// kept as minutes after the departure, so they move with it. The workplace
/// is not a stop of the list: it is always the last point on the way to work
/// and the first on the way back. A stop is put elsewhere in the order by
/// dragging its row.
class TripStopsEditor extends StatelessWidget {
  const TripStopsEditor({
    super.key,
    required this.controller,
    required this.id,
    required this.stops,
    required this.inbound,
    required this.departure,
    required this.workplaceOffsetMinutes,
    required this.workplaceName,
    required this.workplaceAddress,
    required this.onChanged,
    this.enabled = true,
    this.timesOnly = false,
    this.hint,
    this.riders,
  });

  final AppController controller;

  /// Starts the keys, so the editors of two trips stay apart.
  final String id;
  final List<TripStop> stops;
  final bool inbound;

  /// When the trip leaves, `HH:MM`.
  final String departure;
  final int workplaceOffsetMinutes;
  final String workplaceName;

  /// The address and city of the workplace; empty while not filled in.
  final String workplaceAddress;
  final void Function(List<TripStop> stops, int workplaceOffsetMinutes)
  onChanged;
  final bool enabled;

  /// Only the times can be changed: no stop is added, moved or removed.
  final bool timesOnly;

  /// Says which trips the times apply to.
  final String? hint;

  /// How many passengers use each stop, by the id of the stop. Null while
  /// that is not known: the rows then say nothing of passengers.
  final Map<String, int>? riders;

  /// Whether the times run forward from stop to stop and the workplace
  /// stands where it belongs.
  static bool ordered(
    List<TripStop> stops,
    bool inbound,
    int workplaceOffsetMinutes,
  ) {
    var previous = 0;
    for (final stop in stops) {
      if (stop.offsetMinutes < previous) return false;
      previous = stop.offsetMinutes;
    }
    if (stops.isEmpty) return true;
    return inbound
        ? workplaceOffsetMinutes >= stops.last.offsetMinutes
        : workplaceOffsetMinutes <= stops.first.offsetMinutes;
  }

  /// `HH:MM` of the departure plus [minutes], with the days it runs over.
  String _clock(int minutes) {
    final total = (parseClockMinutes(departure) ?? 0) + minutes;
    final days = total ~/ 1440;
    final time = clockAfter(departure, minutes);
    return days > 0 ? '$time (+$days)' : time;
  }

  /// Asks for the time of a point that is reached [current] minutes after
  /// the departure. A time earlier than the point before it, which is
  /// reached after [previous] minutes, means the following day. Null when
  /// nothing was chosen or the time is out of reach.
  Future<int?> _pickOffset(
    BuildContext context, {
    required int current,
    required int previous,
  }) async {
    final start = parseClockMinutes(departure) ?? 0;
    final shown = (start + current) % 1440;
    final time = await showClockPicker(
      context,
      TimeOfDay(hour: shown ~/ 60, minute: shown % 60),
    );
    if (time == null || !context.mounted) return null;
    final from = start + previous;
    var at = from - from % 1440 + time.hour * 60 + time.minute;
    if (at < from) at += 1440;
    final offset = at - start;
    if (offset > 2879) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.of(context).tripStopTimeInvalid)),
      );
      return null;
    }
    return offset;
  }

  Future<void> _pickStopTime(BuildContext context, int index) async {
    final offset = await _pickOffset(
      context,
      current: stops[index].offsetMinutes,
      // The way back starts at the workplace.
      previous: index > 0
          ? stops[index - 1].offsetMinutes
          : (inbound ? 0 : workplaceOffsetMinutes),
    );
    if (offset == null) return;
    onChanged([
      for (final (position, stop) in stops.indexed)
        position == index ? stop.withOffset(offset) : stop,
    ], workplaceOffsetMinutes);
  }

  Future<void> _pickWorkplaceTime(BuildContext context) async {
    final offset = await _pickOffset(
      context,
      current: workplaceOffsetMinutes,
      // The way to work ends at the workplace, after its last stop.
      previous: inbound && stops.isNotEmpty ? stops.last.offsetMinutes : 0,
    );
    if (offset != null) onChanged(stops, offset);
  }

  Future<void> _add(BuildContext context) async {
    final stop = await showStopPicker(
      context,
      controller,
      taken: {for (final item in stops) item.stopId},
    );
    if (stop == null) return;
    // A new stop comes a few minutes after the one before it.
    final offset = stops.isEmpty
        ? (inbound ? 0 : workplaceOffsetMinutes + 5)
        : stops.last.offsetMinutes + 5;
    final next = [...stops, TripStop.of(stop, offset.clamp(0, 2879))];
    onChanged(
      next,
      inbound && workplaceOffsetMinutes < offset + 5
          ? (offset + 5).clamp(0, 2879)
          : workplaceOffsetMinutes,
    );
  }

  /// Puts the stop at [from] before the one that stands at [to].
  void _reorder(int from, int to) {
    if (to > from) to--;
    if (to == from || to < 0 || to >= stops.length) return;
    final order = [...stops];
    order.insert(to, order.removeAt(from));
    // The places move; the times stay in their order.
    onChanged([
      for (final (position, stop) in order.indexed)
        stop.withOffset(stops[position].offsetMinutes),
    ], workplaceOffsetMinutes);
  }

  // The rows are laid out for the room the list has, not for the screen: a
  // column of a wide window is as narrow as a phone.
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        _list(context, phone: constraints.maxWidth < 440),
  );

  Widget _list(BuildContext context, {required bool phone}) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final muted = tripHintText(colors);
    final riders = this.riders;
    final editable = enabled && !timesOnly;
    final movable = editable && stops.length > 1;

    // On the way to work people board at the stops and get off at the
    // workplace; on the way back it is the other way round.
    String? count(int? people, {required bool boarding}) => people == null
        ? null
        : boarding
        ? s.driverStopBoarding(people)
        : s.driverStopAlighting(people);
    final carried = riders == null
        ? null
        : stops.fold<int>(0, (sum, stop) => sum + (riders[stop.stopId] ?? 0));

    final workplace = _PointRow(
      key: ValueKey('$id-workplace-point'),
      phone: phone,
      first: !inbound,
      workplace: true,
      title: workplaceName.isEmpty ? s.tripWorkplacePoint : workplaceName,
      role: workplaceName.isEmpty ? null : s.tripWorkplacePoint,
      warning: workplaceAddress.trim().isEmpty
          ? s.tripWorkplaceAddressMissing
          : null,
      address: workplaceAddress.trim(),
      count: count(carried, boarding: !inbound),
      timeKey: ValueKey('$id-workplace-time'),
      clock: _clock(workplaceOffsetMinutes),
      onPickTime: enabled ? () => _pickWorkplaceTime(context) : null,
    );

    Widget stopRow(BuildContext context, int index) {
      final stop = stops[index];
      return _PointRow(
        key: ValueKey('$id-stop-${stop.stopId}'),
        phone: phone,
        first: inbound && index == 0,
        workplace: false,
        title: stop.name,
        warning: stop.isActive ? null : s.stopOutOfUse,
        address: stop.addressLabel,
        count: count(
          riders == null ? null : riders[stop.stopId] ?? 0,
          boarding: inbound,
        ),
        timeKey: ValueKey('$id-time-${stop.stopId}'),
        clock: _clock(stop.offsetMinutes),
        onPickTime: enabled ? () => _pickStopTime(context, index) : null,
        dragIndex: movable ? index : null,
        dragHint: s.tripStopDragHint,
        onMoveUp: movable && index > 0
            ? () => _reorder(index, index - 1)
            : null,
        onMoveDown: movable && index < stops.length - 1
            ? () => _reorder(index, index + 2)
            : null,
        moveUpLabel: s.tripStopMoveUp,
        moveDownLabel: s.tripStopMoveDown,
        remove: timesOnly
            ? null
            : IconButton(
                key: ValueKey('$id-remove-${stop.stopId}'),
                tooltip: s.tripStopRemove,
                onPressed: enabled
                    ? () => onChanged([
                        for (final item in stops)
                          if (item.stopId != stop.stopId) item,
                      ], workplaceOffsetMinutes)
                    : null,
                iconSize: 18,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 44,
                  height: 44,
                ),
                color: colors.onSurfaceVariant,
                icon: const Icon(Icons.close_rounded),
              ),
      );
    }

    final add = timesOnly
        ? null
        : TripAddButton(
            key: ValueKey('$id-add-stop'),
            label: s.tripStopAdd,
            wide: phone,
            onPressed: enabled ? () => _add(context) : null,
          );
    final note = hint == null ? null : Text(hint!, style: muted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TripSectionHeading(s.tripStops),
        const SizedBox(height: 10),
        TripBox(
          padding: phone
              ? const EdgeInsets.fromLTRB(12, 6, 4, 6)
              : const EdgeInsets.fromLTRB(14, 6, 8, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!inbound) workplace,
              if (stops.isEmpty)
                Container(
                  constraints: BoxConstraints(minHeight: phone ? 56 : 52),
                  alignment: AlignmentDirectional.centerStart,
                  decoration: inbound
                      ? null
                      : BoxDecoration(
                          border: Border(
                            top: BorderSide(color: tripFormHairline(colors)),
                          ),
                        ),
                  child: Text(s.tripStopsEmpty, style: muted),
                )
              else if (movable)
                ReorderableList(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: stops.length,
                  onReorder: _reorder,
                  proxyDecorator: (child, _, _) => Material(
                    color: colors.surface,
                    elevation: 4,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: child,
                    ),
                  ),
                  itemBuilder: stopRow,
                )
              else
                for (var index = 0; index < stops.length; index++)
                  stopRow(context, index),
              if (inbound) workplace,
            ],
          ),
        ),
        if (!ordered(stops, inbound, workplaceOffsetMinutes))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              s.tripStopsOrderHint,
              key: ValueKey('$id-stops-order-error'),
              style: TextStyle(fontSize: 13, color: colors.error),
            ),
          ),
        if (add != null) ...[
          const SizedBox(height: 10),
          if (phone || note == null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: phone ? null : 1,
              child: add,
            )
          else
            Row(
              children: [
                add,
                const SizedBox(width: 12),
                Expanded(child: note),
              ],
            ),
        ],
        if (note != null && (add == null || phone)) ...[
          const SizedBox(height: 10),
          note,
        ],
      ],
    );
  }
}

/// One point of a trip: the time the bus is there, which is a button that
/// opens the choice of another one, and where it is.
class _PointRow extends StatelessWidget {
  const _PointRow({
    super.key,
    required this.phone,
    required this.first,
    required this.workplace,
    required this.title,
    required this.timeKey,
    required this.clock,
    required this.onPickTime,
    this.role,
    this.warning,
    this.address = '',
    this.count,
    this.remove,
    this.dragIndex,
    this.dragHint = '',
    this.onMoveUp,
    this.onMoveDown,
    this.moveUpLabel = '',
    this.moveDownLabel = '',
  });

  final bool phone;

  /// The row on top of the list: no line above it.
  final bool first;
  final bool workplace;
  final String title;

  /// What the point is, said after the name of a workplace.
  final String? role;

  /// What is wrong with the point.
  final String? warning;
  final String address;

  /// How many people board or get off here.
  final String? count;
  final Key timeKey;
  final String clock;
  final VoidCallback? onPickTime;
  final Widget? remove;

  /// The place of the row in the list it can be dragged within; null for a
  /// row that stays where it is.
  final int? dragIndex;
  final String dragHint;
  final VoidCallback? onMoveUp, onMoveDown;
  final String moveUpLabel, moveDownLabel;

  static bool get _touch => switch (defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.fuchsia => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 13, color: colors.onSurfaceVariant);
    final name = TextStyle(
      fontSize: 15,
      height: 20 / 15,
      fontWeight: workplace ? FontWeight.w600 : FontWeight.w500,
      color: colors.onSurface,
    );
    final problem = warning == null
        ? null
        : Text(
            warning!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: muted.copyWith(color: colors.error),
          );

    final Widget where;
    if (phone) {
      // The second line says what the point is and who uses it.
      final second = [
        ?role,
        if (count != null) role == null ? count! : count!.toLowerCase(),
      ].join(' · ');
      where = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: name,
          ),
          if (second.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              second,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: muted,
            ),
          ],
          ?problem,
        ],
      );
    } else {
      final label = Text.rich(
        TextSpan(
          text: title,
          children: [
            if (role != null)
              TextSpan(
                text: ' · ${role!.toLowerCase()}',
                style: TextStyle(
                  fontWeight: FontWeight.w400,
                  color: colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: name,
      );
      final dot = Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: workplace ? colors.primary : null,
          border: workplace
              ? null
              : Border.all(color: colors.primary, width: 2),
        ),
      );
      where = Row(
        children: [
          // Said to the mouse only: a finger held on the row drags it.
          dragIndex == null || _touch
              ? dot
              : Tooltip(message: dragHint, child: dot),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                address.isEmpty || _touch
                    ? label
                    : Tooltip(message: address, child: label),
                ?problem,
              ],
            ),
          ),
        ],
      );
    }

    // The whole middle of the row takes the drag, not only its letters.
    Widget handle = Container(
      color: Colors.transparent,
      constraints: const BoxConstraints(minHeight: 44),
      alignment: AlignmentDirectional.centerStart,
      child: where,
    );
    if (dragIndex case final index?) {
      handle = _touch
          ? ReorderableDelayedDragStartListener(index: index, child: handle)
          : MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: ReorderableDragStartListener(index: index, child: handle),
            );
    }

    // An action is named only where there is one: it cannot be nameless.
    final moves = <CustomSemanticsAction, VoidCallback>{};
    final up = onMoveUp, down = onMoveDown;
    if (up != null) moves[CustomSemanticsAction(label: moveUpLabel)] = up;
    if (down != null) moves[CustomSemanticsAction(label: moveDownLabel)] = down;

    return Semantics(
      customSemanticsActions: moves,
      child: Container(
        constraints: BoxConstraints(minHeight: phone ? 56 : 52),
        padding: EdgeInsets.only(right: remove == null ? (phone ? 8 : 6) : 0),
        decoration: first
            ? null
            : BoxDecoration(
                border: Border(
                  top: BorderSide(color: tripFormHairline(colors)),
                ),
              ),
        child: Row(
          children: [
            _TimeButton(key: timeKey, clock: clock, onTap: onPickTime),
            SizedBox(width: phone ? 10 : 12),
            Expanded(child: handle),
            if (!phone && count != null) ...[
              const SizedBox(width: 8),
              Text(count!, maxLines: 1, style: muted),
            ],
            ?remove,
          ],
        ),
      ),
    );
  }
}

/// The time of a point; pressing it opens the choice of another one.
class _TimeButton extends StatelessWidget {
  const _TimeButton({super.key, required this.clock, required this.onTap});

  final String clock;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(color: colors.outlineVariant),
    );
    return Material(
      color: colors.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          child: Text(
            clock,
            maxLines: 1,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: colors.onSurface.withValues(alpha: onTap == null ? .5 : 1),
            ),
          ),
        ),
      ),
    );
  }
}
