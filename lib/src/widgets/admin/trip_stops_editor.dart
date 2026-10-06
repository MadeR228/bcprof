import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart' show parseClockMinutes;
import '../../models/transport_models.dart';
import 'stop_widgets.dart';
import 'transport_editor_widgets.dart';

/// The stops of a trip in the order they are driven, each with the time the
/// bus is there; pressing a time opens the choice of another one. Times are
/// kept as minutes after the departure, so they move with it. The workplace
/// is not a stop of the list: it is always the last point on the way to work
/// and the first on the way back.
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

  void _move(int index, int by) {
    final target = index + by;
    if (target < 0 || target >= stops.length) return;
    final next = [...stops];
    // The places swap; the times stay in their order.
    final first = next[index].withOffset(next[target].offsetMinutes);
    final second = next[target].withOffset(next[index].offsetMinutes);
    next[target] = first;
    next[index] = second;
    onChanged(next, workplaceOffsetMinutes);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final workplace = _PointRow(
      key: ValueKey('$id-workplace-point'),
      leading: Icon(
        Icons.factory_outlined,
        size: 18,
        color: theme.colorScheme.primary,
      ),
      title: workplaceName.isEmpty ? s.tripWorkplacePoint : workplaceName,
      subtitle: workplaceAddress.trim().isEmpty
          ? s.tripWorkplaceAddressMissing
          : workplaceAddress,
      subtitleIsError: workplaceAddress.trim().isEmpty,
      caption: inbound ? s.tripWorkplaceLast : s.tripWorkplaceFirst,
      timeKey: ValueKey('$id-workplace-time'),
      clock: _clock(workplaceOffsetMinutes),
      enabled: enabled,
      onPickTime: () => _pickWorkplaceTime(context),
      // Keeps its time in line with the times of the stops.
      menu: timesOnly ? null : const [],
    );
    return Card(
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.alt_route_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(s.tripStops, style: theme.textTheme.titleSmall),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(hint ?? s.tripStopsHint, style: muted),
            const SizedBox(height: 8),
            if (!inbound) workplace,
            if (stops.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(s.tripStopsEmpty, style: muted),
              ),
            for (final (index, stop) in stops.indexed)
              _PointRow(
                key: ValueKey('$id-stop-${stop.stopId}'),
                leading: CircleAvatar(
                  radius: 12,
                  child: Text(
                    '${index + 1}',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
                title: stop.name,
                subtitle: stop.isActive
                    ? stop.addressLabel
                    : '${stop.addressLabel} · ${s.stopOutOfUse}',
                subtitleIsError: !stop.isActive,
                timeKey: ValueKey('$id-time-${stop.stopId}'),
                clock: _clock(stop.offsetMinutes),
                enabled: enabled,
                onPickTime: () => _pickStopTime(context, index),
                menu: timesOnly
                    ? null
                    : [
                        if (index > 0)
                          PopupMenuItem(
                            onTap: () => _move(index, -1),
                            child: Text(s.tripStopMoveUp),
                          ),
                        if (index < stops.length - 1)
                          PopupMenuItem(
                            onTap: () => _move(index, 1),
                            child: Text(s.tripStopMoveDown),
                          ),
                        PopupMenuItem(
                          key: ValueKey('$id-remove-${stop.stopId}'),
                          onTap: () => onChanged([
                            for (final item in stops)
                              if (item.stopId != stop.stopId) item,
                          ], workplaceOffsetMinutes),
                          child: Text(s.tripStopRemove),
                        ),
                      ],
              ),
            if (inbound) workplace,
            if (!ordered(stops, inbound, workplaceOffsetMinutes))
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  s.tripStopsOrderHint,
                  key: ValueKey('$id-stops-order-error'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            if (!timesOnly)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: ValueKey('$id-add-stop'),
                  onPressed: enabled ? () => _add(context) : null,
                  icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                  label: Text(s.tripStopAdd),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One point of a trip: where, and the time the bus is there. The time is a
/// button that opens the choice of another one.
class _PointRow extends StatelessWidget {
  const _PointRow({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.timeKey,
    required this.clock,
    required this.onPickTime,
    required this.enabled,
    this.caption,
    this.subtitleIsError = false,
    this.menu,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final String? caption;
  final bool subtitleIsError;
  final Key timeKey;
  final String clock;
  final VoidCallback onPickTime;
  final bool enabled;

  /// What can be done with the point besides its time. Null leaves no room
  /// for a menu at all; an empty one keeps the room, so times stay in line.
  final List<PopupMenuEntry<void>>? menu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(width: 26, child: Center(child: leading)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
                if (subtitle.isNotEmpty || caption != null)
                  Text(
                    [?caption, if (subtitle.isNotEmpty) subtitle].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: subtitleIsError
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            key: timeKey,
            onPressed: enabled ? onPickTime : null,
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: Text(clock),
          ),
          if (menu case final menu?)
            SizedBox(
              width: 36,
              child: menu.isEmpty
                  ? null
                  : PopupMenuButton<void>(
                      enabled: enabled,
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.more_vert_rounded, size: 20),
                      itemBuilder: (_) => menu,
                    ),
            ),
        ],
      ),
    );
  }
}
