import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/models.dart';
import '../../models/transport_models.dart';
import '../debounce.dart';
import 'admin_boarding_stop_dialog.dart';
import 'transport_editor_widgets.dart';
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

/// The trip to work or the trip back for one shift, while it is edited.
class _Leg {
  _Leg(this.shiftTypeId, this.inbound);

  final String shiftTypeId;
  final bool inbound;
  bool enabled = false;
  String? driverId;
  String? vehicleId;
  TimeOfDay time = const TimeOfDay(hour: 5, minute: 0);

  /// The day of the departure counted from the day the shift starts, when
  /// the administrator chose it; otherwise it follows from the time.
  int? dayOffset;
  int workplaceOffset = 0;
  List<TripStop> stops = const [];

  String get direction => inbound ? 'inbound' : 'outbound';
  String get clock =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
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
      DateTime.tryParse(widget.plan?.validFrom ?? '') ?? _today;
  late DateTime? _validUntil = DateTime.tryParse(widget.plan?.validUntil ?? '');
  late DateTime _groupsDate = _validFrom.isAfter(_today) ? _validFrom : _today;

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
  final Set<String> _expanded = {};

  List<ScheduleGroup> _groups = const [];
  bool _groupsLoading = false;
  String? _groupsError;
  int _groupsGeneration = 0;
  List<AppUser> _drivers = const [];
  bool _saving = false;
  String? _error;

  static DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static String _key(String shiftTypeId, bool inbound) =>
      '$shiftTypeId|${inbound ? 'inbound' : 'outbound'}';

  _Leg _leg(String shiftTypeId, bool inbound) =>
      _legs[_key(shiftTypeId, inbound)] ??= _Leg(shiftTypeId, inbound);

  ShiftType? _shift(String id) =>
      widget.controller.shiftTypes.where((type) => type.id == id).firstOrNull;

  Workplace? get _workplace => widget.controller.workplaces
      .where((item) => item.id == _workplaceId)
      .firstOrNull;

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
        ..dayOffset = stored.serviceDayOffset
        ..workplaceOffset = stored.workplaceOffsetMinutes
        ..stops = stored.stops;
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

  int _dayOffset(_Leg leg) =>
      leg.dayOffset ??
      tripServiceDayOffset(
        shift: _shift(leg.shiftTypeId),
        direction: leg.direction,
        departureMinutes: leg.time.hour * 60 + leg.time.minute,
      );

  /// Whether the bus suits the usual hours of the shift: at work not after
  /// the start, leaving not before the end, and without a wait over two
  /// hours either way.
  bool _fits(_Leg leg) {
    final shift = _shift(leg.shiftTypeId);
    if (shift == null) return true;
    final start = parseClockMinutes(shift.startTime) ?? 0;
    final atWork =
        _dayOffset(leg) * 1440 +
        leg.time.hour * 60 +
        leg.time.minute +
        leg.workplaceOffset;
    final wait = leg.inbound
        ? start - atWork
        : atWork - (start + shift.durationMinutes);
    return wait >= 0 && wait <= 120;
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

  /// The stops of another leg in the opposite order, for the way back.
  void _copyReversed(_Leg leg, _Leg from) => setState(() {
    final last = from.stops.isEmpty ? 0 : from.stops.last.offsetMinutes;
    final span = from.inbound ? from.workplaceOffset : last;
    leg.stops = [
      for (final stop in from.stops.reversed)
        stop.withOffset((span - stop.offsetMinutes).clamp(0, 2879)),
    ];
    leg.workplaceOffset = leg.inbound ? span : 0;
  });

  Future<void> _pickTime(_Leg leg) async {
    final value = await showClockPicker(context, leg.time);
    if (value != null && mounted) setState(() => leg.time = value);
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

  Future<void> _addShift() async {
    final s = S.of(context);
    final shown = _shiftIds.toSet();
    final id = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(s.tripPlanAddShift),
        children: [
          for (final shift in widget.controller.shiftTypes)
            if (shift.active &&
                !shown.contains(shift.id) &&
                (shift.workplaceId == null ||
                    shift.workplaceId == _workplaceId))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, shift.id),
                child: Text('${shift.name} · ${shift.scheduleLabel}'),
              ),
        ],
      ),
    );
    if (id != null && mounted) setState(() => _extraShiftIds.add(id));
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
            serviceDayOffset: _dayOffset(leg),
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

  Widget _dateField({
    required String label,
    required String value,
    required VoidCallback? onTap,
    Key? key,
    VoidCallback? onClear,
  }) => InkWell(
    key: key,
    borderRadius: BorderRadius.circular(14),
    onTap: onTap,
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.event_outlined, size: 20),
        suffixIcon: onClear == null
            ? null
            : IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
      ),
      child: Text(value),
    ),
  );

  Widget _groupCard(ScheduleGroup group, int index) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final chosen = group.members
        .where((member) => _selected.contains(member.id))
        .length;
    final expanded = _expanded.contains(group.key);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      key: ValueKey('plan-group-$index'),
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.only(left: 4, right: 4),
            leading: Checkbox(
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
            title: Text(
              '${group.workplaceName ?? '—'} · ${s.tripPlanGroupCount(group.count)}',
              style: theme.textTheme.titleSmall,
            ),
            subtitle: Text(
              group.hasCycle
                  ? '${group.sequence.map((shift) => '${shift.name} ${shift.startTime}–${shift.endTime}').join(' → ')}\n${s.tripPlanGroupStage(group.currentShiftName ?? '—')}'
                  : s.tripPlanNoCycle,
              style: muted,
            ),
            trailing: IconButton(
              key: ValueKey('plan-group-expand-$index'),
              onPressed: () => setState(
                () => expanded
                    ? _expanded.remove(group.key)
                    : _expanded.add(group.key),
              ),
              icon: Icon(
                expanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
              ),
            ),
          ),
          if (expanded)
            for (final member in group.members)
              CheckboxListTile(
                key: ValueKey('plan-member-${member.id}'),
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                value: _selected.contains(member.id),
                onChanged: _saving
                    ? null
                    : (value) => _toggleMember(member, value ?? false),
                title: Text(member.fullName),
                subtitle: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '@${member.login} · '),
                      TextSpan(
                        text: member.stopName ?? s.tripPlanNoStop,
                        style: member.stopId == null
                            ? TextStyle(color: theme.colorScheme.error)
                            : null,
                      ),
                      if (scheduleExceptionLabel(s, member) case final label?)
                        TextSpan(text: ' · $label'),
                    ],
                  ),
                  style: muted,
                ),
              ),
        ],
      ),
    );
  }

  Widget _legEditor(_Leg leg) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final shift = _shift(leg.shiftTypeId);
    final id = 'leg-${leg.shiftTypeId}-${leg.direction}';
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final vehicles = widget.controller.vehicles
        .where((item) => item.isActive || item.id == leg.vehicleId)
        .toList();
    final other = _legs[_key(leg.shiftTypeId, !leg.inbound)];
    final dayOffset = _dayOffset(leg);
    // The people whose stop this trip does not pass.
    final stopIds = {for (final stop in leg.stops) stop.stopId};
    final missing = <String>{
      for (final memberId in _selected)
        if (_known[memberId] case final member?
            when member.stopId != null && !stopIds.contains(member.stopId))
          member.stopName ?? '',
    };
    final shiftEdge = shift == null
        ? ''
        : leg.inbound
        ? shift.startTime
        : clockAfter(shift.startTime, shift.durationMinutes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile.adaptive(
          key: ValueKey('$id-enabled'),
          contentPadding: EdgeInsets.zero,
          secondary: Icon(
            leg.inbound ? Icons.north_east_rounded : Icons.south_west_rounded,
          ),
          title: Text(leg.inbound ? s.transportInbound : s.transportOutbound),
          value: leg.enabled,
          onChanged: _saving ? null : (value) => _enable(leg, value),
        ),
        if (leg.enabled) ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final driver = TransportSearchField(
                key: ValueKey('$id-driver'),
                label: s.m177,
                hint: s.transportDriverSearch,
                icon: Icons.person_outline_rounded,
                value: leg.driverId,
                requiredMessage: s.m407,
                choices: [
                  for (final driver in _drivers)
                    TransportChoice(
                      id: driver.id,
                      title: driver.displayName,
                      subtitle: '@${driver.login}',
                      icon: Icons.person_outline_rounded,
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(() => leg.driverId = value),
              );
              final vehicle = TransportSearchField(
                key: ValueKey('$id-vehicle'),
                label: s.m409,
                hint: s.transportVehicleSearch,
                icon: Icons.directions_bus_outlined,
                value: leg.vehicleId,
                requiredMessage: s.m410,
                choices: [
                  for (final item in vehicles)
                    TransportChoice(
                      id: item.id,
                      title: item.displayName,
                      subtitle: '${item.capacity}',
                      icon: Icons.directions_bus_outlined,
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(() => leg.vehicleId = value),
              );
              return constraints.maxWidth < 560
                  ? Column(
                      children: [driver, const SizedBox(height: 8), vehicle],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: driver),
                        const SizedBox(width: 12),
                        Expanded(child: vehicle),
                      ],
                    );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  key: ValueKey('$id-time'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: _saving ? null : () => _pickTime(leg),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: s.transportDepartureTime,
                      prefixIcon: const Icon(Icons.schedule_outlined, size: 20),
                    ),
                    child: Text(leg.clock),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  key: ValueKey('$id-day-$dayOffset'),
                  initialValue: dayOffset,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: s.tripPlanDepartureDay,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: -1,
                      child: Text(s.tripPlanDayBefore),
                    ),
                    DropdownMenuItem(value: 0, child: Text(s.tripPlanDaySame)),
                    DropdownMenuItem(value: 1, child: Text(s.tripPlanDayNext)),
                    DropdownMenuItem(
                      value: 2,
                      child: Text(s.tripPlanDayAfterNext),
                    ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => leg.dayOffset = value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            leg.inbound
                ? s.tripPlanArrival(
                    clockAfter(leg.clock, leg.workplaceOffset),
                    shiftEdge,
                  )
                : s.tripPlanLeaving(
                    clockAfter(leg.clock, leg.workplaceOffset),
                    shiftEdge,
                  ),
            key: ValueKey('$id-fit'),
            style: _fits(leg)
                ? muted
                : TextStyle(color: theme.colorScheme.error),
          ),
          if (!_fits(leg))
            Text(
              s.tripPlanTimeMismatch,
              key: ValueKey('$id-mismatch'),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          const SizedBox(height: 8),
          TripStopsEditor(
            controller: widget.controller,
            id: id,
            hint: s.tripSeriesStopTimesHint,
            stops: leg.stops,
            inbound: leg.inbound,
            departure: leg.clock,
            workplaceOffsetMinutes: leg.workplaceOffset,
            workplaceName: _workplace?.name ?? '',
            workplaceAddress: [
              _workplace?.address,
              _workplace?.city,
            ].whereType<String>().where((part) => part.isNotEmpty).join(', '),
            enabled: !_saving,
            onChanged: (stops, offset) => setState(() {
              leg.stops = stops;
              leg.workplaceOffset = offset;
            }),
          ),
          if (leg.stops.isEmpty && (other?.stops.isNotEmpty ?? false))
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: ValueKey('$id-copy'),
                onPressed: _saving ? null : () => _copyReversed(leg, other!),
                icon: const Icon(Icons.swap_vert_rounded, size: 18),
                label: Text(s.tripPlanCopyReversed),
              ),
            ),
          if (missing.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                s.tripPlanMissingStops(missing.join(', ')),
                key: ValueKey('$id-missing-stops'),
                style: TextStyle(color: theme.colorScheme.error),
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
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final dates = DateFormat('dd.MM.yyyy');
    final shiftIds = _shiftIds;
    final withoutStop = _selected
        .map((id) => _known[id])
        .whereType<ScheduleGroupMember>()
        .where((member) => member.stopId == null)
        .toList();
    return TransportEditorDialog(
      title: widget.plan == null ? s.tripPlanNew : s.tripPlanEdit,
      subtitle: s.tripPlanHint,
      icon: Icons.groups_2_outlined,
      saving: _saving,
      error: _error,
      width: 860,
      onSave: _save,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.header case final header?) ...[
              header,
              const SizedBox(height: 20),
            ],
            TransportFormSection(
              title: s.commute,
              icon: Icons.directions_bus_outlined,
              children: [
                TextFormField(
                  key: const ValueKey('plan-name'),
                  controller: _name,
                  enabled: !_saving,
                  validator: (value) => (value?.trim().length ?? 0) < 2
                      ? s.tripNameRequired
                      : null,
                  decoration: InputDecoration(
                    labelText: s.tripName,
                    prefixIcon: const Icon(Icons.label_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TransportSearchField(
                  key: const ValueKey('plan-workplace'),
                  label: s.tripWorkplace,
                  hint: s.tripWorkplaceSearch,
                  icon: Icons.factory_outlined,
                  value: _workplaceId,
                  requiredMessage: s.tripWorkplaceRequired,
                  choices: [
                    for (final item in widget.controller.workplaces)
                      TransportChoice(
                        id: item.id,
                        title: item.name,
                        subtitle: [item.address, item.city]
                            .whereType<String>()
                            .where((part) => part.isNotEmpty)
                            .join(', '),
                        icon: Icons.factory_outlined,
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          setState(() => _workplaceId = value);
                          _loadGroups();
                        },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _dateField(
                        key: const ValueKey('plan-valid-from'),
                        label: s.tripSeriesValidFrom,
                        value: dates.format(_validFrom),
                        onTap: _saving ? null : () => _pickDate(from: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _dateField(
                        key: const ValueKey('plan-valid-until'),
                        label: s.tripSeriesValidUntil,
                        value: _validUntil == null
                            ? s.tripSeriesNoEnd
                            : dates.format(_validUntil!),
                        onTap: _saving ? null : () => _pickDate(from: false),
                        onClear: _validUntil == null || _saving
                            ? null
                            : () => setState(() => _validUntil = null),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            TransportFormSection(
              title:
                  '${s.tripPlanPeople} · ${s.tripPlanSelected(_selected.length)}',
              icon: Icons.groups_outlined,
              children: [
                Text(s.tripPlanPeopleHint, style: muted),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        key: const ValueKey('plan-people-search'),
                        controller: _search,
                        onChanged: (_) => _debounce.run(_loadGroups),
                        decoration: InputDecoration(
                          hintText: s.tripPlanSearch,
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: s.adminClearSearch,
                                  onPressed: () {
                                    _search.clear();
                                    _loadGroups();
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: _dateField(
                        key: const ValueKey('plan-groups-date'),
                        label: s.tripPlanGroupsDate,
                        value: dates.format(_groupsDate),
                        onTap: _pickGroupsDate,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 3,
                  child: _groupsLoading
                      ? const LinearProgressIndicator(minHeight: 3)
                      : null,
                ),
                const SizedBox(height: 6),
                if (_groupsError != null)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _groupsError!,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                      TextButton(
                        onPressed: _loadGroups,
                        child: Text(s.retryAction),
                      ),
                    ],
                  )
                else if (_groups.isEmpty && !_groupsLoading)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      s.tripPlanNoGroups,
                      key: const ValueKey('plan-groups-empty'),
                      style: muted,
                    ),
                  )
                else
                  // The groups shown stay until the new answer has come.
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: _groupsLoading ? .55 : 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 340),
                      child: ListView(
                        shrinkWrap: true,
                        primary: false,
                        children: [
                          for (final (index, group) in _groups.indexed)
                            _groupCard(group, index),
                        ],
                      ),
                    ),
                  ),
                if (withoutStop.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    s.tripPlanWithoutStop(withoutStop.length),
                    key: const ValueKey('plan-without-stop'),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    children: [
                      for (final member in withoutStop.take(8))
                        ActionChip(
                          key: ValueKey('plan-assign-stop-${member.id}'),
                          avatar: const Icon(
                            Icons.add_location_alt_outlined,
                            size: 16,
                          ),
                          label: Text(member.fullName),
                          onPressed: _saving ? null : () => _assignStop(member),
                        ),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),
            TransportFormSection(
              title: s.tripPlanShifts,
              icon: Icons.schedule_outlined,
              children: [
                Text(s.tripPlanShiftsHint, style: muted),
                const SizedBox(height: 8),
                if (shiftIds.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(s.tripPlanChoosePeopleFirst, style: muted),
                  ),
                for (final shiftId in shiftIds)
                  Card(
                    key: ValueKey('plan-shift-$shiftId'),
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${_shift(shiftId)!.name} · ${_shift(shiftId)!.scheduleLabel}',
                            style: theme.textTheme.titleSmall,
                          ),
                          _legEditor(_leg(shiftId, true)),
                          const Divider(height: 20),
                          _legEditor(_leg(shiftId, false)),
                        ],
                      ),
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey('plan-add-shift'),
                    onPressed: _saving || _workplaceId == null
                        ? null
                        : _addShift,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(s.tripPlanAddShift),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
