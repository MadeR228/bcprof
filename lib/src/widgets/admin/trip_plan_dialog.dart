import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/transport_models.dart';
import '../debounce.dart';
import '../theme/surface_theme.dart';
import 'admin_boarding_stop_dialog.dart';
import 'transport_editor_widgets.dart';
import 'trip_form_widgets.dart';
import 'trip_stops_editor.dart';
import '../app_date_picker.dart';

/// What sets a person apart on a date without making a group of their own.
String? scheduleExceptionLabel(S s, ScheduleGroupMember member) {
  final until = DateTime.tryParse(member.exceptionUntil ?? '');
  final date = until == null ? '…' : DateFormat('dd.MM').format(until);
  return switch (member.exceptionKind) {
    null => null,
    'vacation' => s.scheduleExceptionVacation(date),
    'sick_leave' => s.scheduleExceptionSick(date),
    'dismissal' => s.scheduleExceptionDismissal,
    'no_show' => s.scheduleExceptionNoShow,
    'day_changed' => s.scheduleExceptionDayChanged,
    'extra_shift' => s.scheduleExceptionExtra,
    'overtime' => s.scheduleExceptionOvertime,
    _ => s.scheduleExceptionAway,
  };
}

// A warning that keeps nothing from being saved.
const _noticeLight = Color(0xFFFEF3C7);
const _noticeDark = Color(0xFF92400E);

Color _noticeFill(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? _noticeDark.withValues(alpha: .35)
    : _noticeLight;

Color _noticeText(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? _noticeLight
    : _noticeDark;

/// The trip to work or the trip back for one shift, while it is edited.
class _Leg {
  _Leg(this.shiftTypeId, this.inbound);

  final String shiftTypeId;
  final bool inbound;
  bool enabled = false;
  String? driverId;
  String? vehicleId;
  TimeOfDay time = const TimeOfDay(hour: 5, minute: 0);
  int workplaceOffset = 0;
  List<TripStop> stops = const [];

  String get direction => inbound ? 'inbound' : 'outbound';
  String get clock =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  /// The same leg to change apart from this one.
  _Leg copy() => _Leg(shiftTypeId, inbound)
    ..enabled = enabled
    ..driverId = driverId
    ..vehicleId = vehicleId
    ..time = time
    ..workplaceOffset = workplaceOffset
    ..stops = stops;

  /// The day the leg leaves on, counted from the day [shift] starts. Nobody
  /// chooses it: it follows from the time, which is the day of the shift
  /// unless the shift runs over midnight.
  int dayOffsetFor(ShiftType? shift) => tripServiceDayOffset(
    shift: shift,
    direction: direction,
    departureMinutes: time.hour * 60 + time.minute,
  );

  /// Whether the bus suits the usual hours of [shift]: at work not after
  /// the start, leaving not before the end, and without a wait over two
  /// hours either way.
  bool fits(ShiftType? shift) {
    if (shift == null) return true;
    final start = parseClockMinutes(shift.startTime) ?? 0;
    final atWork =
        dayOffsetFor(shift) * 1440 +
        time.hour * 60 +
        time.minute +
        workplaceOffset;
    final wait = inbound
        ? start - atWork
        : atWork - (start + shift.durationMinutes);
    return wait >= 0 && wait <= 120;
  }

  /// When the bus is at work and what hour of [shift] that is for.
  String fitLine(S s, ShiftType? shift) {
    final edge = shift == null
        ? ''
        : inbound
        ? shift.startTime
        : clockAfter(shift.startTime, shift.durationMinutes);
    final atWork = clockAfter(clock, workplaceOffset);
    return inbound
        ? s.tripPlanArrival(atWork, edge)
        : s.tripPlanLeaving(atWork, edge);
  }
}

/// Creates or edits a commute "by the employees' schedule": the people it is
/// for, chosen by groups with a common schedule, and for every shift of
/// their cycle a trip to work and a trip back. The trips themselves are made
/// by the server for the days these people work.
class TripPlanEditorDialog extends StatefulWidget {
  const TripPlanEditorDialog({
    super.key,
    required this.controller,
    this.plan,
    this.header,
  });

  final AppController controller;
  final TripPlan? plan;

  /// Shown above the form: the choice between a template by days of the
  /// week and this commute, while a new standing trip is being entered.
  final Widget? header;

  @override
  State<TripPlanEditorDialog> createState() => _TripPlanEditorDialogState();
}

class _TripPlanEditorDialogState extends State<TripPlanEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _search = TextEditingController();
  final _debounce = Debounce(const Duration(milliseconds: 300));
  late final _name = TextEditingController(text: widget.plan?.name);
  late String? _workplaceId =
      widget.plan?.workplaceId ??
      (widget.controller.workplaces.length == 1
          ? widget.controller.workplaces.single.id
          : null);
  late DateTime _validFrom =
      DateTime.tryParse(widget.plan?.validFrom ?? '') ?? startOfToday();
  late DateTime? _validUntil = DateTime.tryParse(widget.plan?.validUntil ?? '');
  late DateTime _groupsDate = _validFrom.isAfter(startOfToday())
      ? _validFrom
      : startOfToday();

  /// The chosen people, with what is known of each for the summary.
  late final Set<String> _selected = {
    for (final member in widget.plan?.members ?? const <TripPlanMember>[])
      member.id,
  };
  late final Map<String, ScheduleGroupMember> _known = {
    for (final member in widget.plan?.members ?? const <TripPlanMember>[])
      member.id: ScheduleGroupMember(
        id: member.id,
        fullName: member.fullName,
        login: member.login,
      ),
  };
  final Map<String, _Leg> _legs = {};
  final List<String> _extraShiftIds = [];

  /// The drivers and buses of the stored trips by id: named in the summary
  /// of a trip even when they are no longer among those to choose from.
  final Map<String, String> _storedNames = {};

  List<ScheduleGroup> _groups = const [];
  bool _groupsLoading = false;
  String? _groupsError;
  int _groupsGeneration = 0;
  List<AppUser> _drivers = const [];
  bool _saving = false;
  String? _error;

  static String _key(String shiftTypeId, bool inbound) =>
      '$shiftTypeId|${inbound ? 'inbound' : 'outbound'}';

  _Leg _leg(String shiftTypeId, bool inbound) =>
      _legs[_key(shiftTypeId, inbound)] ??= _Leg(shiftTypeId, inbound);

  ShiftType? _shift(String id) =>
      widget.controller.shiftTypes.where((type) => type.id == id).firstOrNull;

  Workplace? get _workplace => widget.controller.workplaceById(_workplaceId);

  @override
  void initState() {
    super.initState();
    for (final stored in widget.plan?.legs ?? const <TripSeries>[]) {
      final shiftTypeId = stored.shiftTypeId;
      if (shiftTypeId == null) continue;
      final minutes = parseClockMinutes(stored.departureTime) ?? 300;
      _leg(shiftTypeId, stored.inbound)
        ..enabled = true
        ..driverId = stored.driverUserId
        ..vehicleId = stored.vehicleId
        ..time = TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60)
        ..workplaceOffset = stored.workplaceOffsetMinutes
        ..stops = stored.stops;
      if ((stored.driverUserId, stored.driverName) case (
        final id?,
        final name?,
      )) {
        _storedNames[id] = name;
      }
      if ((stored.vehicleId, stored.vehicleDisplayName) case (
        final id?,
        final name?,
      )) {
        _storedNames[id] = name;
      }
    }
    _loadDrivers();
    _loadGroups();
  }

  @override
  void dispose() {
    _groupsGeneration++;
    _debounce.cancel();
    _search.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _loadDrivers() async {
    final drivers = await widget.controller.activeDrivers();
    if (mounted) setState(() => _drivers = drivers);
  }

  Future<void> _loadGroups() async {
    final generation = ++_groupsGeneration;
    setState(() {
      _groupsLoading = true;
      _groupsError = null;
    });
    try {
      final groups = await widget.controller.scheduleGroups(
        date: _groupsDate,
        search: _search.text,
        workplaceId: _workplaceId,
      );
      if (!mounted || generation != _groupsGeneration) return;
      setState(() {
        _groups = groups;
        _groupsLoading = false;
        for (final group in groups) {
          for (final member in group.members) {
            if (_selected.contains(member.id)) _known[member.id] = member;
          }
        }
      });
    } catch (error) {
      if (!mounted || generation != _groupsGeneration) return;
      setState(() {
        _groupsLoading = false;
        _groupsError = error is RepositoryException
            ? error.message
            : S.of(context).tripPlanGroupsFailed;
      });
    }
  }

  void _toggleMember(ScheduleGroupMember member, bool chosen) => setState(() {
    if (chosen) {
      _selected.add(member.id);
      _known[member.id] = member;
    } else {
      _selected.remove(member.id);
    }
  });

  void _toggleGroup(ScheduleGroup group, bool chosen) => setState(() {
    for (final member in group.members) {
      if (chosen) {
        _selected.add(member.id);
        _known[member.id] = member;
      } else {
        _selected.remove(member.id);
      }
    }
  });

  /// The shifts to set up a commute for: those of the cycles of the chosen
  /// people, those already set up, and any added by hand.
  List<String> get _shiftIds {
    final ids = <String>{
      for (final leg in _legs.values)
        if (leg.enabled) leg.shiftTypeId,
      for (final group in _groups)
        if (group.members.any((member) => _selected.contains(member.id)))
          for (final shift in group.sequence) shift.shiftTypeId,
      ..._extraShiftIds,
    };
    return [
      for (final id in ids)
        if (_shift(id) != null) id,
    ];
  }

  void _enable(_Leg leg, bool enabled) => setState(() {
    leg.enabled = enabled;
    if (!enabled || leg.driverId != null) return;
    // A usual start: an hour before the shift, a quarter after its end.
    final shift = _shift(leg.shiftTypeId);
    final start = parseClockMinutes(shift?.startTime ?? '06:00') ?? 360;
    final minutes = leg.inbound
        ? (start - 60 + 1440) % 1440
        : (start + (shift?.durationMinutes ?? 480) + 15) % 1440;
    leg
      ..time = TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60)
      ..workplaceOffset = leg.inbound ? 40 : 0
      ..driverId = _drivers.firstOrNull?.id
      ..vehicleId = widget.controller.vehicles
          .where((vehicle) => vehicle.isActive)
          .firstOrNull
          ?.id;
  });

  /// Opens the driver, the bus, the time and the stops of [leg]; what was
  /// entered there replaces the leg when it is applied.
  Future<void> _setUp(_Leg leg) async {
    final edited = await showDialog<_Leg>(
      context: context,
      builder: (_) => _LegDialog(
        controller: widget.controller,
        leg: leg.copy(),
        shift: _shift(leg.shiftTypeId),
        workplace: _workplace,
        drivers: _drivers,
        other: _legs[_key(leg.shiftTypeId, !leg.inbound)],
        // The stops of the chosen people, to say which of them the trip
        // does not pass.
        memberStops: {
          for (final memberId in _selected)
            if (_known[memberId] case final member? when member.stopId != null)
              member.stopId!: member.stopName ?? '',
        },
      ),
    );
    if (edited == null || !mounted) return;
    setState(() => _legs[_key(leg.shiftTypeId, leg.inbound)] = edited);
  }

  Future<void> _pickDate({required bool from}) async {
    final value = await showAppDatePicker(
      context: context,
      initialDate: from ? _validFrom : _validUntil ?? _validFrom,
      firstDate: from ? DateTime(2000) : _validFrom,
      lastDate: DateTime(2100),
    );
    if (value == null || !mounted) return;
    setState(() {
      if (from) {
        _validFrom = value;
        if (_validUntil?.isBefore(value) ?? false) _validUntil = null;
      } else {
        _validUntil = value;
      }
    });
  }

  Future<void> _pickGroupsDate() async {
    final value = await showAppDatePicker(
      context: context,
      initialDate: _groupsDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (value == null || !mounted) return;
    setState(() => _groupsDate = value);
    _loadGroups();
  }

  /// Asks for the shifts to add: those of the workplace the commute has
  /// none of yet.
  Future<void> _addShift() async {
    final shown = _shiftIds.toSet();
    final ids = await showDialog<List<String>>(
      context: context,
      builder: (_) => _AddShiftDialog(
        shifts: [
          for (final shift in widget.controller.shiftTypes)
            if (shift.active &&
                !shown.contains(shift.id) &&
                (shift.workplaceId == null ||
                    shift.workplaceId == _workplaceId))
              shift,
        ],
      ),
    );
    if (ids != null && mounted) setState(() => _extraShiftIds.addAll(ids));
  }

  Future<void> _assignStop(ScheduleGroupMember member) async {
    await showAdminBoardingStopDialog(
      context,
      widget.controller,
      userId: member.id,
      userName: member.fullName,
    );
    if (mounted) _loadGroups();
  }

  Future<void> _save() async {
    final s = S.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final legs = _legs.values
        .where((leg) => leg.enabled && _shift(leg.shiftTypeId) != null)
        .toList();
    String? problem;
    if (_workplaceId == null) {
      problem = s.tripWorkplaceRequired;
    } else if (_selected.isEmpty) {
      problem = s.tripPlanMembersRequired;
    } else if (legs.isEmpty) {
      problem = s.tripPlanLegsRequired;
    } else if (legs.any(
      (leg) => leg.driverId == null || leg.vehicleId == null,
    )) {
      problem = s.tripPlanLegIncomplete;
    } else if (legs.any(
      (leg) =>
          !TripStopsEditor.ordered(leg.stops, leg.inbound, leg.workplaceOffset),
    )) {
      problem = s.tripStopsOrderHint;
    }
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = TripPlanInput(
      name: _name.text,
      workplaceId: _workplaceId!,
      validFrom: dateOnly(_validFrom),
      validUntil: _validUntil == null ? null : dateOnly(_validUntil!),
      memberIds: _selected.toList(),
      legs: [
        for (final leg in legs)
          TripPlanLegInput(
            shiftTypeId: leg.shiftTypeId,
            transportDirection: leg.direction,
            driverUserId: leg.driverId!,
            vehicleId: leg.vehicleId!,
            departureTime: leg.clock,
            serviceDayOffset: leg.dayOffsetFor(_shift(leg.shiftTypeId)),
            workplaceOffsetMinutes: leg.workplaceOffset,
            stops: leg.stops,
          ),
      ],
    );
    final success = await widget.controller.saveTripPlan(
      input,
      plan: widget.plan,
    );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? s.tripPlanSaveFailed;
      });
    }
  }

  /// What a group is called: the shifts of its cycle and how long it is.
  String _groupTitle(S s, ScheduleGroup group) => group.hasCycle
      ? [
          group.sequence.map((shift) => shift.name).join(' → '),
          if (group.cycleDays > 0) s.tripPlanCycleDays(group.cycleDays),
        ].join(' · ')
      : s.tripPlanNoCycle;

  /// Opens the people of [group] to choose some of them; what is ticked
  /// there is chosen at once.
  Future<void> _chooseMembers(ScheduleGroup group) => showDialog<void>(
    context: context,
    builder: (_) => _GroupMembersDialog(
      title: _groupTitle(S.of(context), group),
      members: group.members,
      isChosen: _selected.contains,
      onToggle: _toggleMember,
    ),
  );

  /// A group of people with a common schedule. Its box chooses all of them;
  /// pressing the row opens them to choose one by one.
  Widget _groupRow(ScheduleGroup group, int index) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final chosen = group.members
        .where((member) => _selected.contains(member.id))
        .length;
    return Material(
      color: chosen > 0
          ? colors.primary.withValues(alpha: .08)
          : Colors.transparent,
      child: InkWell(
        key: ValueKey('plan-group-$index'),
        onTap: _saving ? null : () => _chooseMembers(group),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.fromLTRB(2, 8, 14, 8),
          decoration: index == 0
              ? null
              : BoxDecoration(
                  border: Border(
                    top: BorderSide(color: tripFormHairline(colors)),
                  ),
                ),
          child: Row(
            children: [
              Checkbox(
                key: ValueKey('plan-group-check-$index'),
                tristate: true,
                value: chosen == 0
                    ? false
                    : chosen == group.count
                    ? true
                    : null,
                onChanged: _saving
                    ? null
                    : (_) => _toggleGroup(group, chosen != group.count),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _groupTitle(s, group),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        // Groups of every workplace are listed until one is
                        // chosen for the commute.
                        if (_workplaceId == null) ?group.workplaceName,
                        chosen == 0 || chosen == group.count
                            ? s.tripPlanGroupCount(group.count)
                            : s.tripPlanGroupPartial(chosen, group.count),
                        if (group.hasCycle)
                          s.tripPlanGroupStage(group.currentShiftName ?? '—'),
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The people chosen without a stop: no trip picks them up.
  Widget _withoutStopNote(List<ScheduleGroupMember> people, bool phone) {
    final s = S.of(context);
    final tone = _noticeText(context);
    // As wide as its words wherever it stands.
    final label = Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Center(
        widthFactor: 1,
        child: Text(
          s.issueAssignStop,
          maxLines: 1,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: tone,
          ),
        ),
      ),
    );
    // One person goes straight to their stop; several are listed first.
    final assign = people.length == 1
        ? InkWell(
            key: const ValueKey('plan-assign-stop'),
            borderRadius: BorderRadius.circular(10),
            onTap: _saving ? null : () => _assignStop(people.single),
            child: label,
          )
        : PopupMenuButton<ScheduleGroupMember>(
            key: const ValueKey('plan-assign-stop'),
            enabled: !_saving,
            tooltip: '',
            onSelected: _assignStop,
            itemBuilder: (_) => [
              for (final member in people)
                PopupMenuItem(
                  key: ValueKey('plan-assign-stop-${member.id}'),
                  value: member,
                  child: Text(member.fullName),
                ),
            ],
            child: label,
          );
    final text = Text(
      '${s.tripPlanWithoutStop(people.length)}\n${people.length == 1 ? s.tripPlanWithoutStopOne : s.tripPlanWithoutStopMany}',
      style: TextStyle(fontSize: 14, height: 18 / 14, color: tone),
    );
    return Container(
      key: const ValueKey('plan-without-stop'),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: _noticeFill(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: phone
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [text, assign],
            )
          : Row(
              children: [
                Expanded(child: text),
                const SizedBox(width: 10),
                assign,
              ],
            ),
    );
  }

  /// One of the two trips of a shift: whether it runs, when it leaves, who
  /// drives it, and whether it suits the hours of the shift.
  Widget _legRow(_Leg leg, {required bool first, required bool phone}) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final shift = _shift(leg.shiftTypeId);
    final id = 'leg-${leg.shiftTypeId}-${leg.direction}';
    final faded = TextStyle(
      fontSize: 13,
      height: 17 / 13,
      color: colors.onSurfaceVariant,
    );
    final direction = leg.inbound ? s.transportInbound : s.transportOutbound;
    final driver =
        _drivers
            .where((item) => item.id == leg.driverId)
            .firstOrNull
            ?.displayName ??
        _storedNames[leg.driverId];
    final vehicle =
        widget.controller.vehicles
            .where((item) => item.id == leg.vehicleId)
            .firstOrNull
            ?.displayName ??
        _storedNames[leg.vehicleId];
    // The stops of the chosen people this trip does not pass.
    final stopIds = {for (final stop in leg.stops) stop.stopId};
    final missing = <String>{
      for (final memberId in _selected)
        if (_known[memberId] case final member?
            when member.stopId != null && !stopIds.contains(member.stopId))
          member.stopName ?? '',
    };
    final setUp = Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('$id-setup'),
        onTap: _saving ? null : () => _setUp(leg),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            widthFactor: 1,
            child: Text(
              s.tripPlanSetup,
              maxLines: 1,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colors.primary,
              ),
            ),
          ),
        ),
      ),
    );
    final lines = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          leg.enabled ? s.tripPlanLegLeaves(direction, leg.clock) : direction,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: leg.enabled ? colors.onSurface : colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 3),
        if (!leg.enabled)
          Text(s.tripPlanLegOff, style: faded)
        else ...[
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: driver ?? s.m407,
                  style: driver == null ? TextStyle(color: colors.error) : null,
                ),
                const TextSpan(text: ' · '),
                TextSpan(
                  text: vehicle ?? s.m410,
                  style: vehicle == null
                      ? TextStyle(color: colors.error)
                      : null,
                ),
                TextSpan(text: ' · ${s.tripStopsCount(leg.stops.length)}'),
              ],
            ),
            style: faded,
          ),
          const SizedBox(height: 3),
          if (leg.fits(shift))
            Text(
              leg.fitLine(s, shift),
              key: ValueKey('$id-fit'),
              style: faded.copyWith(color: colors.tertiary),
            )
          else
            Text(
              s.tripPlanTimeMismatch,
              key: ValueKey('$id-mismatch'),
              style: faded.copyWith(color: colors.error),
            ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              s.tripPlanMissingStops(missing.join(', ')),
              key: ValueKey('$id-missing-stops'),
              style: faded.copyWith(color: colors.error),
            ),
          ],
          if (phone) ...[const SizedBox(height: 8), setUp],
        ],
      ],
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: first
          ? null
          : BoxDecoration(
              border: Border(top: BorderSide(color: tripFormHairline(colors))),
            ),
      child: Row(
        children: [
          // Drawn at the size of the canvas; the row around it is what a
          // finger finds.
          SizedBox(
            height: 26,
            child: FittedBox(
              child: Switch(
                key: ValueKey('$id-enabled'),
                value: leg.enabled,
                onChanged: _saving ? null : (value) => _enable(leg, value),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: lines),
          if (leg.enabled && !phone) ...[const SizedBox(width: 8), setUp],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final phone = tripFormIsPhone(context);
    final muted = tripHintText(colors);
    final dates = DateFormat('dd.MM.yyyy');
    final shiftIds = _shiftIds;
    final running = [
      for (final leg in _legs.values)
        if (leg.enabled && shiftIds.contains(leg.shiftTypeId)) leg,
    ];
    final unfit = running
        .where((leg) => !leg.fits(_shift(leg.shiftTypeId)))
        .firstOrNull;
    final withoutStop = _selected
        .map((id) => _known[id])
        .whereType<ScheduleGroupMember>()
        .where((member) => member.stopId == null)
        .toList();

    final name = TripLabeled(
      label: s.tripPlanName,
      child: TextFormField(
        key: const ValueKey('plan-name'),
        controller: _name,
        enabled: !_saving,
        style: tripFieldText,
        validator: (value) =>
            (value?.trim().length ?? 0) < 2 ? s.tripNameRequired : null,
      ),
    );
    final workplace = tripWorkplaceField(
      context,
      key: const ValueKey('plan-workplace'),
      workplaces: widget.controller.workplaces,
      value: _workplaceId,
      withIcon: false,
      onChanged: _saving
          ? null
          : (value) {
              setState(() => _workplaceId = value);
              _loadGroups();
            },
    );
    final validFrom = TripLabeled(
      label: s.tripSeriesValidFrom,
      child: TripOpener(
        key: const ValueKey('plan-valid-from'),
        icon: phone ? null : Icons.calendar_month_outlined,
        text: dates.format(_validFrom),
        onTap: _saving ? null : () => _pickDate(from: true),
      ),
    );
    final validUntil = TripLabeled(
      label: s.tripSeriesValidUntil,
      child: TripOpener(
        key: const ValueKey('plan-valid-until'),
        icon: phone ? null : Icons.calendar_month_outlined,
        text: _validUntil == null
            ? s.tripSeriesNoEnd
            : dates.format(_validUntil!),
        muted: _validUntil == null,
        onTap: _saving ? null : () => _pickDate(from: false),
        trailing: _validUntil == null
            ? null
            : IconButton(
                key: const ValueKey('plan-valid-until-clear'),
                tooltip: s.tripSeriesNoEnd,
                onPressed: _saving
                    ? null
                    : () => setState(() => _validUntil = null),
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

    final search = TextField(
      key: const ValueKey('plan-people-search'),
      controller: _search,
      style: tripFieldText,
      onChanged: (_) => _debounce.run(_loadGroups),
      decoration: InputDecoration(
        hintText: s.tripPlanSearch,
        prefixIcon: const Icon(Icons.search_rounded, size: 18),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: s.adminClearSearch,
                onPressed: () {
                  _search.clear();
                  _loadGroups();
                },
                iconSize: 18,
                icon: const Icon(Icons.close_rounded),
              ),
      ),
    );
    // The day the groups are worked out for: a cycle puts people in other
    // shifts on other days.
    final groupsDate = Tooltip(
      message: s.tripPlanGroupsDate,
      child: TripOpener(
        key: const ValueKey('plan-groups-date'),
        icon: Icons.calendar_month_outlined,
        text: s.tripPlanOnDate(dates.format(_groupsDate)),
        onTap: _pickGroupsDate,
      ),
    );
    final people = TripSection(
      title: s.tripPlanPeople,
      trailing: Text(
        s.tripPlanSelected(_selected.length),
        key: const ValueKey('plan-selected'),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: colors.primary,
        ),
      ),
      children: [
        if (phone) ...[
          search,
          groupsDate,
        ] else
          Row(
            children: [
              Expanded(flex: 3, child: search),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: groupsDate),
            ],
          ),
        if (_groupsError != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  _groupsError!,
                  style: TextStyle(color: colors.error),
                ),
              ),
              TextButton(onPressed: _loadGroups, child: Text(s.retryAction)),
            ],
          )
        else if (_groups.isEmpty)
          _groupsLoading
              ? const LinearProgressIndicator(minHeight: 3)
              : Text(
                  s.tripPlanNoGroups,
                  key: const ValueKey('plan-groups-empty'),
                  style: muted,
                )
        else
          // The groups shown stay until the new answer has come.
          AnimatedOpacity(
            duration: const Duration(milliseconds: 150),
            opacity: _groupsLoading ? .55 : 1,
            child: TripBox(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: ListView(
                  shrinkWrap: true,
                  primary: false,
                  padding: EdgeInsets.zero,
                  children: [
                    for (final (index, group) in _groups.indexed)
                      _groupRow(group, index),
                  ],
                ),
              ),
            ),
          ),
        if (withoutStop.isNotEmpty) _withoutStopNote(withoutStop, phone),
      ],
    );

    final shifts = TripSection(
      title: s.tripPlanShiftsJourneys,
      children: [
        if (shiftIds.isEmpty) Text(s.tripPlanChoosePeopleFirst, style: muted),
        for (final shiftId in shiftIds)
          TripBox(
            key: ValueKey('plan-shift-$shiftId'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  color: colors.surfaceContainerLow,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _shift(shiftId)!.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        shiftHours(_shift(shiftId)!),
                        style: TextStyle(
                          fontSize: 14,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _legRow(_leg(shiftId, true), first: true, phone: phone),
                _legRow(_leg(shiftId, false), first: false, phone: phone),
              ],
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TripAddButton(
            key: const ValueKey('plan-add-shift'),
            label: s.tripPlanAddShift,
            wide: phone,
            onPressed: _saving || _workplaceId == null ? null : _addShift,
          ),
        ),
      ],
    );

    const gap = SizedBox(height: 22);
    const rowGap = SizedBox(height: 10);
    return TripFormDialog(
      title: widget.plan == null ? s.tripPlanNew : s.tripPlanEdit,
      icon: Icons.calendar_month_outlined,
      above: widget.header,
      hero: TripHero(
        figureLabel: s.tripPlanPeople,
        figure: '${_selected.length}',
        phoneFigure: s.tripPlanGroupCount(_selected.length),
        label: s.tripPlanHeroHint,
        text: [
          ?_workplace?.name,
          s.tripPlanShiftsCount(shiftIds.length),
          s.tripPlanJourneysCount(running.length),
        ].join(' · '),
        sideLabel: s.tripValidity,
        side: tripValidityWords(
          context,
          _validFrom,
          _validUntil,
          sayNoEnd: false,
        ),
      ),
      saveLabel: widget.plan == null ? s.tripPlanCreate : s.m105,
      saving: _saving,
      error: _error,
      // Said, but the commute is saved all the same.
      notice: unfit == null
          ? null
          : s.tripPlanCheckLeg(_shift(unfit.shiftTypeId)?.name ?? ''),
      onSave: _save,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (phone) ...[
              name,
              rowGap,
              workplace,
              rowGap,
              TripFieldRow(gap: 10, children: [validFrom, validUntil]),
            ] else
              TripFieldRow(children: [name, workplace, validFrom, validUntil]),
            gap,
            // Side by side only where each column has room for its rows.
            if (tripFormIsWide(context))
              TripColumns(left: people, right: shifts)
            else ...[
              people,
              gap,
              shifts,
            ],
          ],
        ),
      ),
    );
  }
}

/// The driver, the bus, the time and the stops of one trip of a commute.
/// It works on a leg of its own and hands it back when it is applied.
class _LegDialog extends StatefulWidget {
  const _LegDialog({
    required this.controller,
    required this.leg,
    required this.shift,
    required this.workplace,
    required this.drivers,
    required this.other,
    required this.memberStops,
  });

  final AppController controller;
  final _Leg leg;
  final ShiftType? shift;
  final Workplace? workplace;
  final List<AppUser> drivers;

  /// The trip of the same shift in the other direction.
  final _Leg? other;

  /// The stops of the people of the commute, by id.
  final Map<String, String> memberStops;

  @override
  State<_LegDialog> createState() => _LegDialogState();
}

class _LegDialogState extends State<_LegDialog> {
  _Leg get _leg => widget.leg;

  /// The stops of the other trip in the opposite order, for the way back.
  void _copyReversed(_Leg from) => setState(() {
    final last = from.stops.isEmpty ? 0 : from.stops.last.offsetMinutes;
    final span = from.inbound ? from.workplaceOffset : last;
    _leg.stops = [
      for (final stop in from.stops.reversed)
        stop.withOffset((span - stop.offsetMinutes).clamp(0, 2879)),
    ];
    _leg.workplaceOffset = _leg.inbound ? span : 0;
  });

  Future<void> _pickTime() async {
    final value = await showClockPicker(context, _leg.time);
    if (value != null && mounted) setState(() => _leg.time = value);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final phone = tripFormIsPhone(context);
    final leg = _leg;
    final shift = widget.shift;
    final other = widget.other;
    final id = 'leg-${leg.shiftTypeId}-${leg.direction}';
    final muted = tripHintText(colors);
    final wrong = TextStyle(fontSize: 13, height: 17 / 13, color: colors.error);
    final vehicles = widget.controller.vehicles
        .where((item) => item.isActive || item.id == leg.vehicleId)
        .toList();
    // The stops of the people this trip does not pass.
    final stopIds = {for (final stop in leg.stops) stop.stopId};
    final missing = <String>{
      for (final entry in widget.memberStops.entries)
        if (!stopIds.contains(entry.key)) entry.value,
    };

    final driver = tripDriverField(
      context,
      key: ValueKey('$id-driver'),
      drivers: widget.drivers,
      value: leg.driverId,
      onChanged: (value) => setState(() => leg.driverId = value),
    );
    final vehicle = tripVehicleField(
      context,
      key: ValueKey('$id-vehicle'),
      vehicles: vehicles,
      value: leg.vehicleId,
      withPlate: false,
      onChanged: (value) => setState(() => leg.vehicleId = value),
    );
    final time = TripLabeled(
      label: s.transportDepartureTime,
      child: TripOpener(
        key: ValueKey('$id-time'),
        icon: Icons.schedule_outlined,
        text: leg.clock,
        strong: true,
        onTap: _pickTime,
      ),
    );

    const rowGap = SizedBox(height: 10);
    return TripFormDialog(
      title: [
        leg.inbound ? s.transportInbound : s.transportOutbound,
        ?shift?.name,
      ].join(' · '),
      icon: leg.inbound ? Icons.north_east_rounded : Icons.south_west_rounded,
      width: 640,
      saveLabel: s.filtersApply,
      saving: false,
      onSave: () => Navigator.pop(context, leg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (phone) ...[
            driver,
            rowGap,
            vehicle,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: driver),
                const SizedBox(width: 12),
                Expanded(child: vehicle),
              ],
            ),
          rowGap,
          // As wide as the driver above it.
          if (phone)
            time
          else
            TripFieldRow(children: [time, const SizedBox.shrink()]),
          rowGap,
          Text(
            leg.fitLine(s, shift),
            key: ValueKey('$id-fit'),
            style: leg.fits(shift) ? muted : wrong,
          ),
          if (!leg.fits(shift))
            Text(
              s.tripPlanTimeMismatch,
              key: ValueKey('$id-mismatch'),
              style: wrong,
            ),
          const SizedBox(height: 22),
          TripStopsEditor(
            controller: widget.controller,
            id: id,
            hint: s.tripSeriesStopTimesHint,
            stops: leg.stops,
            inbound: leg.inbound,
            departure: leg.clock,
            workplaceOffsetMinutes: leg.workplaceOffset,
            workplaceName: widget.workplace?.name ?? '',
            workplaceAddress: [
              widget.workplace?.address,
              widget.workplace?.city,
            ].whereType<String>().where((part) => part.isNotEmpty).join(', '),
            onChanged: (stops, offset) => setState(() {
              leg.stops = stops;
              leg.workplaceOffset = offset;
            }),
          ),
          if (leg.stops.isEmpty && (other?.stops.isNotEmpty ?? false))
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: ValueKey('$id-copy'),
                onPressed: () => _copyReversed(other!),
                icon: const Icon(Icons.swap_vert_rounded, size: 18),
                label: Text(s.tripPlanCopyReversed),
              ),
            ),
          if (missing.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                s.tripPlanMissingStops(missing.join(', ')),
                key: ValueKey('$id-missing-stops'),
                style: wrong,
              ),
            ),
        ],
      ),
    );
  }
}

/// The people of one group, to choose some of them. It looks like the list
/// of the passengers of a trip; what is ticked here is chosen at once.
class _GroupMembersDialog extends StatefulWidget {
  const _GroupMembersDialog({
    required this.title,
    required this.members,
    required this.isChosen,
    required this.onToggle,
  });

  /// What the group is called.
  final String title;
  final List<ScheduleGroupMember> members;
  final bool Function(String memberId) isChosen;
  final void Function(ScheduleGroupMember member, bool chosen) onToggle;

  @override
  State<_GroupMembersDialog> createState() => _GroupMembersDialogState();
}

class _GroupMembersDialogState extends State<_GroupMembersDialog> {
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
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final words = searchTerms(_search.text);
    final found = widget.members.where((member) {
      final text = '${member.fullName} ${member.login} ${member.stopName ?? ''}'
          .toLowerCase();
      return words.every(text.contains);
    }).toList();
    final chosen = widget.members
        .where((member) => widget.isChosen(member.id))
        .length;
    return Theme(
      data: theme,
      child: Dialog(
        key: const ValueKey('plan-members-dialog'),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${s.tripPlanPeople} · ${s.tripPlanGroupPartial(chosen, widget.members.length)}',
                            key: const ValueKey('plan-members-count'),
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: muted,
                          ),
                        ],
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
                  key: const ValueKey('plan-members-search'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: s.pickerSearchHint,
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
                          final member = found[index];
                          return CheckboxListTile(
                            key: ValueKey('plan-member-${member.id}'),
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 3,
                            ),
                            value: widget.isChosen(member.id),
                            onChanged: (value) {
                              widget.onToggle(member, value ?? false);
                              setState(() {});
                            },
                            title: Text(
                              member.fullName,
                              style: theme.textTheme.bodyMedium,
                            ),
                            subtitle: Text.rich(
                              TextSpan(
                                children: [
                                  if (member.login.isNotEmpty)
                                    TextSpan(text: '@${member.login} · '),
                                  TextSpan(
                                    text: member.stopName ?? s.tripPlanNoStop,
                                    style: member.stopId == null
                                        ? TextStyle(color: colors.error)
                                        : null,
                                  ),
                                  if (scheduleExceptionLabel(s, member)
                                      case final label?)
                                    TextSpan(text: ' · $label'),
                                ],
                              ),
                              style: muted,
                            ),
                          );
                        },
                      ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    key: const ValueKey('plan-members-close'),
                    onPressed: () => Navigator.pop(context),
                    child: Text(s.m90),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The shifts a commute can still be given, to choose one or several of
/// them. Pressing a shift marks it; the window is closed by its buttons.
class _AddShiftDialog extends StatefulWidget {
  const _AddShiftDialog({required this.shifts});

  final List<ShiftType> shifts;

  @override
  State<_AddShiftDialog> createState() => _AddShiftDialogState();
}

class _AddShiftDialogState extends State<_AddShiftDialog> {
  final _search = TextEditingController();
  final Set<String> _chosen = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _tile(ShiftType shift, ColorScheme colors) {
    final chosen = _chosen.contains(shift.id);
    return Semantics(
      button: true,
      selected: chosen,
      child: Material(
        color: chosen
            ? colors.primary.withValues(alpha: .1)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: chosen ? colors.primary : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('plan-add-shift-${shift.id}'),
          onTap: () => setState(
            () => chosen ? _chosen.remove(shift.id) : _chosen.add(shift.id),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      shift.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    shiftHours(shift),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: colors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = compactSurfaceTheme(Theme.of(context));
    final colors = theme.colorScheme;
    final phone = tripFormIsPhone(context);
    final side = phone ? 16.0 : 24.0;
    final words = searchTerms(_search.text);
    final found = [
      for (final shift in widget.shifts)
        if (words.every(shift.name.toLowerCase().contains)) shift,
    ];
    final muted = TextStyle(
      fontSize: 14,
      height: 20 / 14,
      color: colors.onSurfaceVariant,
    );
    final button = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final cancel = TextButton(
      key: const ValueKey('plan-add-shift-cancel'),
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: shape,
        textStyle: button,
      ),
      onPressed: () => Navigator.pop(context),
      child: Text(s.m62),
    );
    final choose = FilledButton(
      key: const ValueKey('plan-add-shift-choose'),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: shape,
        textStyle: button,
      ),
      onPressed: _chosen.isEmpty
          ? null
          : () => Navigator.pop(context, [
              // In the order of the list, whatever the order of pressing.
              for (final shift in widget.shifts)
                if (_chosen.contains(shift.id)) shift.id,
            ]),
      child: Text(s.tripPlanShiftsChoose),
    );
    return Theme(
      data: theme,
      child: Dialog(
        key: const ValueKey('plan-add-shift-dialog'),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: theme.brightness == Brightness.dark
              ? BorderSide(color: colors.outlineVariant)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: phone
                    ? const EdgeInsets.fromLTRB(16, 16, 8, 14)
                    : const EdgeInsets.fromLTRB(24, 20, 16, 16),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.schedule_outlined,
                        size: 22,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    SizedBox(width: phone ? 12 : 14),
                    Expanded(
                      child: Text(
                        s.tripPlanAddShift,
                        style: TextStyle(
                          fontSize: phone ? 18 : 20,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      onPressed: () => Navigator.pop(context),
                      iconSize: 20,
                      color: colors.onSurfaceVariant,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              if (widget.shifts.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 12, 32, 36),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHigh,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.event_available_outlined,
                          size: 26,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.tripPlanNoMoreShifts,
                        key: const ValueKey('plan-add-shift-none'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          height: 22 / 16,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.tripPlanNoMoreShiftsHint,
                        textAlign: TextAlign.center,
                        style: muted,
                      ),
                    ],
                  ),
                )
              else ...[
                // A search only for a list too long to look through.
                if (widget.shifts.length > 6)
                  Padding(
                    padding: EdgeInsets.fromLTRB(side, 0, side, 12),
                    child: TextField(
                      key: const ValueKey('plan-add-shift-search'),
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.search,
                      style: tripFieldText,
                      decoration: InputDecoration(
                        hintText: s.tripPlanShiftSearch,
                        isDense: true,
                        constraints: const BoxConstraints(minHeight: 48),
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: colors.outlineVariant),
                        ),
                      ),
                    ),
                  ),
                Flexible(
                  child: found.isEmpty
                      ? Padding(
                          padding: EdgeInsets.fromLTRB(side, 12, side, 24),
                          child: Text(
                            s.pickerSearchEmpty,
                            textAlign: TextAlign.center,
                            style: muted,
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: EdgeInsets.fromLTRB(
                            side,
                            0,
                            side,
                            phone ? 16 : 20,
                          ),
                          itemCount: found.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, index) =>
                              _tile(found[index], colors),
                        ),
                ),
                Container(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: tripFormHairline(colors)),
                    ),
                  ),
                  padding: phone
                      ? const EdgeInsets.fromLTRB(16, 14, 16, 16)
                      : const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                  child: phone
                      ? Row(
                          children: [
                            Expanded(child: cancel),
                            const SizedBox(width: 10),
                            Expanded(child: choose),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [cancel, const SizedBox(width: 12), choose],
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
