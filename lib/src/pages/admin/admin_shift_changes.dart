part of 'admin_shift_pages.dart';

// Common days off, overtime of a whole shift on one day and one change of
// the salary of a group: the parts of the shifts page they are made in.

/// A header action that stands beside the main one, quieter than it.
class _TonalHeaderAction extends StatelessWidget {
  const _TonalHeaderAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => MediaQuery.sizeOf(context).width < 720
      ? IconButton.filledTonal(
          tooltip: label,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            minimumSize: const Size.square(34),
            maximumSize: const Size.square(34),
            padding: const EdgeInsets.all(7),
            tapTargetSize: MaterialTapTargetSize.padded,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon: Icon(icon, size: 18),
        )
      : FilledButton.tonalIcon(
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(label),
        );
}

/// "2 декабря 2026", "24 — 26 декабря 2026" or "30 декабря 2026 — 2 января
/// 2027".
String _dayOffDates(BuildContext context, CommonDayOff day) => _dayOffRange(
  context,
  DateTime.parse(day.startsOn),
  DateTime.parse(day.endsOn),
);

/// [start]..[end] as the rows of days off name them: «24 — 26 декабря 2026».
String _dayOffRange(BuildContext context, DateTime start, DateTime end) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final full = DateFormat('d MMMM y', locale);
  if (DateUtils.isSameDay(start, end)) return full.format(start);
  if (start.year == end.year && start.month == end.month) {
    return '${start.day} — ${full.format(end)}';
  }
  if (start.year == end.year) {
    return '${DateFormat('d MMMM', locale).format(start)} — ${full.format(end)}';
  }
  return '${full.format(start)} — ${full.format(end)}';
}

/// Who a day off is for, as its row names them.
String _dayOffAudience(S s, CommonDayOff day) {
  if (day.forEveryone) return s.commonDayOffEveryone;
  if (day.workplaces.isNotEmpty) {
    return day.workplaces.map((place) => place.name).join(', ');
  }
  if (day.users.length == 1) return day.users.single.name;
  return s.commonDayOffPeople(day.users.length);
}

/// The common days off, the earliest first, each with its dates, its name,
/// who it is for and whether it is paid.
class _CommonDaysOffCard extends StatelessWidget {
  const _CommonDaysOffCard({
    required this.days,
    required this.period,
    required this.onEdit,
    required this.onDelete,
  });

  /// Null while they are read.
  final List<CommonDayOff>? days;

  /// The month or the dates they are of, as the page names them.
  final String period;
  final ValueChanged<CommonDayOff>? onEdit;
  final ValueChanged<CommonDayOff>? onDelete;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final days = this.days;
    return Card(
      key: const ValueKey('common-days-off'),
      child: days == null
          ? const Padding(
              padding: EdgeInsets.all(20),
              child: LinearProgressIndicator(),
            )
          : days.isEmpty
          ? ListTile(
              contentPadding: const EdgeInsets.all(20),
              leading: const Icon(Icons.weekend_outlined),
              title: Text(s.commonDaysOffNoneIn(period)),
            )
          : Column(
              children: [
                for (final (index, day) in days.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  AdminRecordTile(
                    key: ValueKey('common-day-off-${day.id}'),
                    contentPadding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                    stackTrailingOnCompact: false,
                    leading: const Icon(Icons.weekend_outlined),
                    title: Text(_dayOffDates(context, day)),
                    subtitle: Text(
                      [
                        day.name,
                        _dayOffAudience(s, day),
                        day.isPaid ? s.commonDayOffPaid : s.commonDayOffUnpaid,
                      ].join(' · '),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          key: ValueKey('common-day-off-edit-${day.id}'),
                          tooltip: s.m58,
                          onPressed: onEdit == null ? null : () => onEdit!(day),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          key: ValueKey('common-day-off-delete-${day.id}'),
                          tooltip: s.m59,
                          onPressed: onDelete == null
                              ? null
                              : () => onDelete!(day),
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

/// An upper-case label over a group of fields, as the dialogs of this page
/// have them.
Widget _groupLabel(BuildContext context, String text, {Widget? trailing}) {
  final theme = Theme.of(context);
  final label = Text(
    text.toUpperCase(),
    style: theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
      letterSpacing: .5,
    ),
  );
  if (trailing == null) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: label,
    );
  }
  // A button of the group stands in the label's line, at its right edge.
  return Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 4),
    child: Row(
      children: [
        Expanded(child: label),
        const SizedBox(width: 8),
        trailing,
      ],
    ),
  );
}

/// One of the choices of who something is for: an icon over its name, the
/// chosen one in the colour of the page.
class _AudienceTile extends StatelessWidget {
  const _AudienceTile({
    required this.tapKey,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.row = false,
  });

  final Key tapKey;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  /// Drawn as one line, the icon beside the name.
  final bool row;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tone = selected ? colors.primary : colors.onSurfaceVariant;
    final text = Text(
      label,
      style: TextStyle(
        fontSize: row ? 15 : 14,
        fontWeight: FontWeight.w600,
        color: colors.onSurface,
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? colors.primary.withValues(alpha: .1)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: tapKey,
          onTap: onTap,
          child: row
              ? ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        Icon(icon, size: 22, color: tone),
                        const SizedBox(width: 12),
                        Expanded(child: text),
                      ],
                    ),
                  ),
                )
              : ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 72),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(icon, size: 20, color: tone),
                        const SizedBox(height: 8),
                        text,
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Chosen workplaces or people as chips that can be taken out again.
class _ChosenChips extends StatelessWidget {
  const _ChosenChips({
    required this.chosen,
    required this.onRemove,
    required this.keyPrefix,
  });

  final List<NamedRef> chosen;
  final ValueChanged<String>? onRemove;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in chosen)
          InputChip(
            key: ValueKey('$keyPrefix-${item.id}'),
            label: Text(item.name),
            backgroundColor: colors.primaryContainer,
            labelStyle: TextStyle(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w500,
            ),
            deleteIconColor: colors.onPrimaryContainer,
            deleteButtonTooltipMessage: S
                .of(context)
                .commonDayOffRemove(item.name),
            onDeleted: onRemove == null ? null : () => onRemove!(item.id),
          ),
      ],
    );
  }
}

/// A search for people by name, login or workplace; a person chosen from
/// its answers is handed to [onChosen] and the field is emptied again.
class _PeopleSearch extends StatefulWidget {
  const _PeopleSearch({
    required this.controller,
    required this.onChosen,
    required this.fieldKey,
    this.workersOnly = false,
    this.enabled = true,
  });

  final AppController controller;
  final ValueChanged<AppUser> onChosen;
  final Key fieldKey;

  /// Only workers: drivers have no shifts.
  final bool workersOnly;
  final bool enabled;

  @override
  State<_PeopleSearch> createState() => _PeopleSearchState();
}

class _PeopleSearchState extends State<_PeopleSearch> {
  String _query = '';
  int _total = 0;

  Future<Iterable<AppUser>> _search(TextEditingValue value) async {
    _query = value.text;
    final text = value.text.trim().replaceAll('@', ' ');
    if (text.isEmpty) return const [];
    final found = await widget.controller.findUsers(
      text,
      role: widget.workersOnly ? 'worker' : null,
      admins: false,
    );
    _total = found.total;
    return found.items;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Autocomplete<AppUser>(
      optionsViewOpenDirection: OptionsViewOpenDirection.mostSpace,
      // The field is emptied for the next person.
      displayStringForOption: (_) => '',
      optionsBuilder: _search,
      optionsViewBuilder: (context, onSelected, options) => WorkerSearchOptions(
        users: options.toList(growable: false),
        total: _total,
        query: _query,
        optionKeyPrefix: 'people-search-option',
        maxWidth: (MediaQuery.sizeOf(context).width - 72).clamp(0.0, 440.0),
        maxHeight: 260,
        detailsOf: (user) => [
          '@${user.login}',
          user.workplaceName,
        ].whereType<String>().join(' · '),
        onSelected: onSelected,
      ),
      onSelected: widget.onChosen,
      fieldViewBuilder: (context, textController, focusNode, onSubmitted) =>
          TextFormField(
            key: widget.fieldKey,
            controller: textController,
            focusNode: focusNode,
            enabled: widget.enabled,
            onFieldSubmitted: (_) => onSubmitted(),
            decoration: InputDecoration(
              hintText: s.announcementSearch,
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
    );
  }
}

/// A common day off made or changed: its name, its days, who it is for and
/// whether it is paid. Pops true once saved.
class _CommonDayOffDialog extends StatefulWidget {
  const _CommonDayOffDialog({required this.controller, this.editing});

  final AppController controller;
  final CommonDayOff? editing;

  @override
  State<_CommonDayOffDialog> createState() => _CommonDayOffDialogState();
}

class _CommonDayOffDialogState extends State<_CommonDayOffDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.editing?.name ?? '',
  );
  late DateTime _from = widget.editing == null
      ? _today()
      : DateTime.parse(widget.editing!.startsOn);
  late DateTime _through = widget.editing == null
      ? _today()
      : DateTime.parse(widget.editing!.endsOn);

  /// 'all', 'workplaces' or 'users'.
  late String _mode = switch (widget.editing) {
    final day? when day.workplaces.isNotEmpty => 'workplaces',
    final day? when day.users.isNotEmpty => 'users',
    _ => 'all',
  };
  late final List<NamedRef> _workplaces = [...?widget.editing?.workplaces];
  late final List<NamedRef> _people = [...?widget.editing?.users];
  late bool _paid = widget.editing?.isPaid ?? true;
  bool _saving = false;
  String? _error;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Both days from the calendar of a run of days, as the period of the
  /// page is chosen: the first press is the first day, a later one the last.
  Future<void> _pick() async {
    final picked = await showAppDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _from, end: _through),
      firstDate: DateTime(2020),
      lastDate: DateTime(2200, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _error = null;
      _from = DateUtils.dateOnly(picked.start);
      _through = DateUtils.dateOnly(picked.end);
    });
  }

  Future<void> _save() async {
    final s = S.of(context);
    final name = _name.text.trim();
    final problem = name.isEmpty
        ? s.dayOffNameRequired
        : (_mode == 'workplaces' && _workplaces.isEmpty) ||
              (_mode == 'users' && _people.isEmpty)
        ? s.dayOffAudienceRequired
        : null;
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final saved = await widget.controller.saveCommonDayOff(
      CommonDayOffInput(
        name: name,
        startsOn: dateOnly(_from),
        endsOn: dateOnly(_through),
        isPaid: _paid,
        forEveryone: _mode == 'all',
        workplaceIds: _mode == 'workplaces'
            ? [for (final place in _workplaces) place.id]
            : const [],
        userIds: _mode == 'users'
            ? [for (final person in _people) person.id]
            : const [],
      ),
      editing: widget.editing,
    );
    if (!mounted) return;
    if (saved) {
      _closeDialog(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? s.commonDayOffSaveFailed;
      });
    }
  }

  /// One button for the days: it names them all and opens the calendar of a
  /// run of days.
  Widget _daysField(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('common-day-off-days'),
        onTap: _saving ? null : _pick,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _dayOffRange(context, _from, _through),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
    final narrow = MediaQuery.sizeOf(context).width < 480;
    final days = _dayCount(_from, _through);
    Widget tile(String mode, String label, IconData icon) => _AudienceTile(
      tapKey: ValueKey('common-day-off-audience-$mode'),
      label: label,
      icon: icon,
      selected: _mode == mode,
      onTap: _saving
          ? null
          : () => setState(() {
              _mode = mode;
              _error = null;
            }),
    );
    final tiles = [
      tile('all', s.commonDayOffForAll, Icons.public_rounded),
      tile('workplaces', s.commonDayOffForWorkplaces, Icons.apartment_outlined),
      tile('users', s.commonDayOffForPeople, Icons.person_outline),
    ];
    final chosenWorkplaces = {for (final place in _workplaces) place.id};
    return AppDialog(
      key: const ValueKey('common-day-off-dialog'),
      icon: Icons.weekend_outlined,
      title: Text(s.commonDayOffTitle),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 4),
            TextFormField(
              key: const ValueKey('common-day-off-name'),
              controller: _name,
              enabled: !_saving,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(labelText: s.m173, counterText: ''),
            ),
            _groupLabel(context, s.commonDayOffDays),
            _daysField(context),
            const SizedBox(height: 8),
            Text(s.commonDayOffDaysHint(days), style: muted),
            _groupLabel(context, s.commonDayOffWho),
            if (narrow)
              for (final (index, item) in tiles.indexed) ...[
                if (index > 0) const SizedBox(height: 8),
                item,
              ]
            else
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, item) in tiles.indexed) ...[
                      if (index > 0) const SizedBox(width: 8),
                      Expanded(child: item),
                    ],
                  ],
                ),
              ),
            if (_mode == 'workplaces') ...[
              if (_workplaces.isNotEmpty) ...[
                const SizedBox(height: 10),
                _ChosenChips(
                  chosen: _workplaces,
                  keyPrefix: 'common-day-off-workplace',
                  onRemove: _saving
                      ? null
                      : (id) => setState(
                          () =>
                              _workplaces.removeWhere((item) => item.id == id),
                        ),
                ),
              ],
              const SizedBox(height: 10),
              WorkplacePicker(
                key: const ValueKey('common-day-off-workplace-add'),
                workplaces: [
                  for (final place in widget.controller.workplaces)
                    if (!chosenWorkplaces.contains(place.id)) place,
                ],
                value: '',
                label: s.commonDayOffAddWorkplace,
                showLabel: false,
                allTitle: s.commonDayOffAddWorkplace,
                allSubtitle: '',
                allIcon: Icons.apartment_outlined,
                enabled: !_saving,
                onChanged: (id) {
                  if (id.isEmpty) return;
                  final place = widget.controller.workplaces
                      .where((item) => item.id == id)
                      .firstOrNull;
                  if (place == null) return;
                  setState(() {
                    _workplaces.add(NamedRef(id: place.id, name: place.name));
                    _error = null;
                  });
                },
              ),
            ],
            if (_mode == 'users') ...[
              if (_people.isNotEmpty) ...[
                const SizedBox(height: 10),
                _ChosenChips(
                  chosen: _people,
                  keyPrefix: 'common-day-off-person',
                  onRemove: _saving
                      ? null
                      : (id) => setState(
                          () => _people.removeWhere((item) => item.id == id),
                        ),
                ),
              ],
              const SizedBox(height: 10),
              _PeopleSearch(
                controller: widget.controller,
                fieldKey: const ValueKey('common-day-off-people-search'),
                workersOnly: true,
                enabled: !_saving,
                onChosen: (user) {
                  if (_people.any((person) => person.id == user.id)) return;
                  setState(() {
                    _people.add(NamedRef(id: user.id, name: user.displayName));
                    _error = null;
                  });
                },
              ),
            ],
            _groupLabel(context, s.userSectionPay),
            Material(
              color: _paid
                  ? colors.primary.withValues(alpha: .08)
                  : colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: _paid ? colors.primary : colors.outlineVariant,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _saving ? null : () => setState(() => _paid = !_paid),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.commonDayOffPaidTitle,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(s.commonDayOffPaidHelp, style: muted),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Switch.adaptive(
                        key: const ValueKey('common-day-off-paid'),
                        value: _paid,
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _paid = value),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(s.commonDayOffUnpaidHelp, style: muted),
            const SizedBox(height: 14),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.commonDayOffInfo,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                key: const ValueKey('common-day-off-error'),
                style: TextStyle(color: colors.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => _closeDialog(context, false),
          child: Text(s.m62),
        ),
        FilledButton(
          key: const ValueKey('common-day-off-save'),
          onPressed: _saving ? null : _save,
          child: Text(_saving ? s.m171 : s.m105),
        ),
      ],
    );
  }
}

/// Overtime for everybody who works one shift on one day: the hours they
/// really came and left, the rate of the day and the rates of single people.
/// Pops what was assigned.
class _ShiftDayOvertimeDialog extends StatefulWidget {
  const _ShiftDayOvertimeDialog({required this.controller});

  final AppController controller;

  @override
  State<_ShiftDayOvertimeDialog> createState() =>
      _ShiftDayOvertimeDialogState();
}

class _ShiftDayOvertimeDialogState extends State<_ShiftDayOvertimeDialog> {
  static const _shownPeople = 3;

  late DateTime _date = _today();
  late DateTime _paymentMonth = DateTime(_date.year, _date.month);
  String? _shiftTypeId;
  OvertimeTimes _times = const OvertimeTimes();
  final _rate = TextEditingController();
  final _note = TextEditingController();

  /// The people of the shift and the rate of the shift type; null while
  /// they are read or nothing is chosen.
  ShiftDayOvertimePreview? _preview;
  bool _loading = false;
  int _generation = 0;
  final Set<String> _chosen = {};

  /// Rates named for single people, in hellers.
  final Map<String, int> _ownRates = {};
  bool _showAll = false;
  bool _saving = false;
  String? _error;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _rate.dispose();
    _note.dispose();
    super.dispose();
  }

  /// The active regular shifts, of every workplace.
  List<ShiftType> get _types => [
    for (final type in widget.controller.shiftTypes)
      if (type.active && !type.isExtra) type,
  ];

  ShiftType? get _shift =>
      _types.where((type) => type.id == _shiftTypeId).firstOrNull;

  /// The rate of the day as typed; null when the field is empty.
  int? get _dayRate =>
      _rate.text.trim().isEmpty ? null : parseKcMinor(_rate.text);

  /// What one person is paid an hour of overtime; null when nothing pays
  /// them: paid by the month, without any rate.
  int? _rateOf(ShiftDayWorker worker) =>
      _ownRates[worker.userId] ?? _dayRate ?? worker.hourlyRateMinor;

  Future<void> _load() async {
    final shift = _shift;
    final generation = ++_generation;
    if (shift == null) {
      setState(() {
        _preview = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final preview = await widget.controller.shiftDayOvertime(
      workDate: _date,
      shiftTypeId: shift.id,
    );
    if (!mounted || generation != _generation) return;
    setState(() {
      _loading = false;
      _preview = preview;
      _error = preview == null ? widget.controller.error : null;
      _chosen
        ..clear()
        ..addAll([for (final worker in preview?.items ?? []) worker.userId]);
      _ownRates.removeWhere(
        (id, _) => !(preview?.items.any((item) => item.userId == id) ?? false),
      );
      final rate = preview?.overtimeHourlyRateMinor;
      _rate.text = rate == null ? '' : formatKcInput(rate);
      _showAll = false;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 366)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final followed =
          _paymentMonth.year == _date.year &&
          _paymentMonth.month == _date.month;
      _date = picked;
      final month = DateTime(picked.year, picked.month);
      if (followed || _paymentMonth.isBefore(month)) _paymentMonth = month;
    });
    await _load();
  }

  /// A rate of one person: typed in a small window, or taken back.
  Future<void> _editOwnRate(ShiftDayWorker worker) async {
    final result = await showDialog<({int? rate})>(
      context: context,
      builder: (_) =>
          _OwnRateDialog(name: worker.fullName, rate: _ownRates[worker.userId]),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (result.rate == null) {
        _ownRates.remove(worker.userId);
      } else {
        _ownRates[worker.userId] = result.rate!;
      }
    });
  }

  Future<void> _save() async {
    final s = S.of(context);
    final shift = _shift;
    final preview = _preview;
    if (shift == null || preview == null) return;
    final people = [
      for (final worker in preview.items)
        if (_chosen.contains(worker.userId)) worker,
    ];
    final problem = people.isEmpty
        ? s.shiftDayPeopleRequired
        : !_times.isValidFor(shift)
        ? s.overtimeInvalidTime
        : _rate.text.trim().isNotEmpty && _dayRate == null
        ? s.overtimeRateInvalid
        : people.any((worker) => _rateOf(worker) == null)
        ? s.overtimeRateRequired
        : null;
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    // The rate of the shift itself is not named again: only a changed one.
    final dayRate = _dayRate == preview.overtimeHourlyRateMinor
        ? null
        : _dayRate;
    final result = await widget.controller.assignShiftDayOvertime(
      ShiftDayOvertimeInput(
        workDate: _date,
        shiftTypeId: shift.id,
        actualStartTime: _times.startClock,
        actualEndTime: _times.endClock(shift),
        paymentMonth: dateOnly(_paymentMonth).substring(0, 7),
        hourlyRateMinor: dayRate,
        note: _note.text,
        people: {
          for (final worker in people) worker.userId: _ownRates[worker.userId],
        },
      ),
    );
    if (!mounted) return;
    if (result != null) {
      Navigator.of(context).pop(result);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? s.shiftDayAssignFailed;
      });
    }
  }

  Widget _personRow(BuildContext context, ShiftDayWorker worker, bool first) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final own = _ownRates.containsKey(worker.userId);
    final rate = _rateOf(worker);
    final chosen = _chosen.contains(worker.userId);
    return Container(
      key: ValueKey('shift-day-person-${worker.userId}'),
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.only(left: 4, right: 8),
      decoration: BoxDecoration(
        color: own ? colors.primary.withValues(alpha: .06) : null,
        border: first
            ? null
            : Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: [
          Checkbox(
            key: ValueKey('shift-day-check-${worker.userId}'),
            value: chosen,
            onChanged: _saving
                ? null
                : (value) => setState(() {
                    if (value == true) {
                      _chosen.add(worker.userId);
                    } else {
                      _chosen.remove(worker.userId);
                    }
                    _error = null;
                  }),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  worker.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15),
                ),
                Text(
                  worker.login,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            key: ValueKey('shift-day-rate-${worker.userId}'),
            onPressed: _saving ? null : () => _editOwnRate(worker),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: rate == null ? colors.error : colors.onSurface,
              side: BorderSide(
                color: own
                    ? colors.primary
                    : rate == null
                    ? colors.error
                    : colors.outlineVariant,
                width: own ? 2 : 1,
              ),
              backgroundColor: own
                  ? colors.primary.withValues(alpha: .12)
                  : colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: TextStyle(
                fontSize: 14,
                fontWeight: own ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            child: Text(
              rate == null ? s.shiftDayNoRate : '${formatKc(rate)} ${s.m139}',
            ),
          ),
        ],
      ),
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
    final shift = _shift;
    final preview = _preview;
    final people = preview?.items ?? const <ShiftDayWorker>[];
    final shown = _showAll ? people : people.take(_shownPeople).toList();
    final shiftRate = preview?.overtimeHourlyRateMinor;
    final ready =
        !_saving &&
        !_loading &&
        shift != null &&
        preview != null &&
        _chosen.isNotEmpty &&
        _times.isValidFor(shift);

    final typePicker = OptionPicker(
      key: const ValueKey('shift-day-type'),
      keyPrefix: 'shift-day-type',
      options: [
        for (final type in _types)
          PickerOption(
            id: type.id,
            title: type.name,
            details: [type.scheduleLabel, ?type.workplaceName].join(' · '),
            icon: Icons.schedule_outlined,
          ),
      ],
      value: _shiftTypeId,
      label: s.announcementShift,
      icon: Icons.schedule_outlined,
      enabled: !_saving,
      onChanged: (id) {
        setState(() {
          _shiftTypeId = id;
          _times = const OvertimeTimes();
          _ownRates.clear();
        });
        _load();
      },
    );
    return AppDialog(
      key: const ValueKey('shift-day-dialog'),
      icon: Icons.groups_outlined,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(s.shiftDayOvertime),
          Text(
            s.shiftDayOvertimeHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 4),
            // Any shift can be chosen, so no workplace is asked for first.
            typePicker,
            const SizedBox(height: 14),
            OvertimeShiftDateField(
              key: const ValueKey('shift-day-date'),
              date: _date,
              shift: shift,
              onTap: _saving ? null : _pickDate,
            ),
            const SizedBox(height: 14),
            if (shift == null)
              Text(s.shiftDayPickShift, style: muted)
            else ...[
              OvertimeTimesEditor(
                shift: shift,
                times: _times,
                enabled: !_saving,
                totalLabel: s.shiftDayEach,
                emptyHint: s.overtimeAssignEmptyHint,
                onChanged: (value) => setState(() {
                  _times = value;
                  _error = null;
                }),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('shift-day-rate'),
                controller: _rate,
                enabled: !_saving && preview != null,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() => _error = null),
                decoration: InputDecoration(
                  labelText: s.shiftTypeOvertimeRate,
                  suffixText: s.m139,
                  helperText: shiftRate == null
                      ? s.shiftDayRateEmptyHint
                      : s.shiftDayRateHint(shift.name, formatKc(shiftRate)),
                  helperMaxLines: 3,
                  suffixIcon: _dayRate == shiftRate || preview == null
                      ? null
                      : IconButton(
                          key: const ValueKey('shift-day-rate-reset'),
                          tooltip: s.shiftDayRateReset,
                          onPressed: _saving
                              ? null
                              : () => setState(() {
                                  _rate.text = shiftRate == null
                                      ? ''
                                      : formatKcInput(shiftRate);
                                }),
                          icon: const Icon(Icons.restart_alt_rounded),
                        ),
                ),
              ),
              _groupLabel(
                context,
                s.shiftDayPeopleCount(_chosen.length, people.length),
                trailing: _loading || people.isEmpty
                    ? null
                    : TextButton(
                        key: const ValueKey('shift-day-check-all'),
                        onPressed: _saving
                            ? null
                            : () => setState(() {
                                if (_chosen.length == people.length) {
                                  _chosen.clear();
                                } else {
                                  _chosen.addAll(
                                    people.map((item) => item.userId),
                                  );
                                }
                              }),
                        child: Text(
                          _chosen.length == people.length
                              ? s.shiftDayUncheckAll
                              : s.shiftDayCheckAll,
                        ),
                      ),
              ),
              if (_loading)
                const LinearProgressIndicator()
              else if (people.isEmpty)
                Text(s.shiftDayNobody, style: muted)
              else ...[
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (index, worker) in shown.indexed)
                          _personRow(context, worker, index == 0),
                        if (people.length > shown.length)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(color: colors.outlineVariant),
                              ),
                            ),
                            child: TextButton(
                              key: const ValueKey('shift-day-show-all'),
                              style: TextButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                alignment: AlignmentDirectional.centerStart,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                shape: const RoundedRectangleBorder(),
                              ),
                              onPressed: () => setState(() => _showAll = true),
                              child: Text(s.shiftDayShowAll(people.length)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(s.shiftDayPeopleHint, style: muted),
              ],
            ],
            const SizedBox(height: 14),
            OutlinedButton.icon(
              key: const ValueKey('shift-day-payment-month'),
              onPressed: _saving
                  ? null
                  : () async {
                      final month = await showPaymentMonthPicker(
                        context,
                        initialMonth: _paymentMonth,
                        firstMonth: _date,
                      );
                      if (month != null && mounted) {
                        setState(() => _paymentMonth = month);
                      }
                    },
              icon: const Icon(Icons.payments_outlined),
              label: Text(
                '${s.overtimePaymentMonth}: ${paymentMonthLabel(context, dateOnly(_paymentMonth).substring(0, 7))}',
              ),
            ),
            Text(s.overtimePaymentHint, style: theme.textTheme.bodySmall),
            const SizedBox(height: 14),
            TextFormField(
              key: const ValueKey('shift-day-note'),
              controller: _note,
              enabled: !_saving,
              minLines: 2,
              maxLines: 4,
              keyboardType: multilineKeyboardType,
              textInputAction: multilineInputAction,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: s.m314,
                alignLabelWithHint: true,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                key: const ValueKey('shift-day-error'),
                style: TextStyle(color: colors.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(s.m62),
        ),
        FilledButton(
          key: const ValueKey('shift-day-save'),
          onPressed: ready ? _save : null,
          child: Text(
            _saving
                ? s.m171
                : _chosen.isEmpty
                ? s.m220
                : s.shiftDayAssign(_chosen.length),
          ),
        ),
      ],
    );
  }
}

/// The overtime rate of one person of a shift: typed, or taken back to the
/// rate of the others. Pops the rate, null for the others' one; nothing when
/// closed.
class _OwnRateDialog extends StatefulWidget {
  const _OwnRateDialog({required this.name, required this.rate});

  final String name;

  /// The rate named for the person so far, if any.
  final int? rate;

  @override
  State<_OwnRateDialog> createState() => _OwnRateDialogState();
}

class _OwnRateDialogState extends State<_OwnRateDialog> {
  late final _field = TextEditingController(
    text: widget.rate == null ? '' : formatKcInput(widget.rate!),
  );

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _save() {
    final rate = parseKcMinor(_field.text);
    if (rate != null) Navigator.pop(context, (rate: rate));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AppDialog(
      icon: Icons.payments_outlined,
      title: Text(s.shiftDayOwnRateTitle(widget.name)),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 4),
            TextField(
              key: const ValueKey('shift-day-own-rate'),
              controller: _field,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(
                labelText: s.shiftTypeOvertimeRate,
                suffixText: s.m139,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              s.shiftDayOwnRateHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.m62)),
        TextButton(
          key: const ValueKey('shift-day-own-rate-clear'),
          onPressed: () => Navigator.pop(context, (rate: null)),
          child: Text(s.shiftDayOwnRateClear),
        ),
        FilledButton(
          key: const ValueKey('shift-day-own-rate-save'),
          onPressed: _save,
          child: Text(s.m105),
        ),
      ],
    );
  }
}

/// One amount taken off, or added to, the salaries of a group: everybody,
/// a workplace or a shift, or people chosen by hand. Pops what was saved.
class _GroupSalaryDialog extends StatefulWidget {
  const _GroupSalaryDialog({required this.controller, required this.month});

  final AppController controller;

  /// The month on screen, `YYYY-MM`.
  final String month;

  @override
  State<_GroupSalaryDialog> createState() => _GroupSalaryDialogState();
}

class _GroupSalaryDialogState extends State<_GroupSalaryDialog> {
  static const _largestKc = 1000000;
  static const _longestComment = 300;
  static const _heroFill = Color(0xFF4C1D95);
  static const _heroSoft = Color(0xFFDDD6FE);

  final _amount = TextEditingController();
  final _comment = TextEditingController();
  bool _addition = false;

  /// 'all', 'group' or 'users', as an announcement names them.
  String _mode = 'all';
  String? _workplaceId;
  String? _shiftTypeId;
  DateTime _date = DateTime.now();
  final List<NamedRef> _people = [];
  late String _month = widget.month;

  /// Who the amount reaches, as last read; null while not known.
  List<SalaryGroupRecipient>? _recipients;
  bool _loading = false;
  int _generation = 0;
  late final _debounce = Debounce(widget.controller.searchDelay);
  bool _saving = false;
  String? _error;

  int get _amountMinor => (int.tryParse(_amount.text) ?? 0) * 100;

  @override
  void initState() {
    super.initState();
    // Everybody is chosen at first: who that is is read at once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _audienceChanged();
    });
  }

  @override
  void dispose() {
    _debounce.cancel();
    _generation++;
    _amount.dispose();
    _comment.dispose();
    super.dispose();
  }

  List<ShiftType> get _shiftChoices => [
    for (final shift in widget.controller.shiftTypes)
      if (shift.active &&
          (_workplaceId == null ||
              shift.workplaceId == null ||
              shift.workplaceId == _workplaceId))
        shift,
  ];

  /// The group as the server reads it; null while it names nobody yet.
  AnnouncementAudience? get _audience {
    switch (_mode) {
      case 'group':
        if (_workplaceId == null && _shiftTypeId == null) return null;
        return AnnouncementAudience(
          mode: 'group',
          workplaceId: _workplaceId,
          shiftTypeId: _shiftTypeId,
          date: _shiftTypeId == null ? null : dateOnly(_date),
        );
      case 'users':
        if (_people.isEmpty) return null;
        return AnnouncementAudience(
          mode: 'users',
          userIds: [for (final person in _people) person.id]..sort(),
        );
      default:
        return const AnnouncementAudience(mode: 'all');
    }
  }

  /// Reads who the group is now, a moment after the last change of it.
  void _audienceChanged() {
    final generation = ++_generation;
    final audience = _audience;
    setState(() {
      _recipients = null;
      _loading = audience != null;
      _error = null;
    });
    if (audience == null) return;
    _debounce.run(() async {
      final found = await widget.controller.previewSalaryGroup(
        _month,
        audience,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _recipients = found;
        if (found == null) _error = widget.controller.error;
      });
    });
  }

  Future<void> _pickMonth() async {
    final now = DateTime.now();
    final picked = await showPaymentMonthPicker(
      context,
      initialMonth: DateTime.parse('$_month-01'),
      firstMonth: DateTime(now.year, now.month - 1),
      lastMonth: DateTime(now.year, now.month),
      title: _addition
          ? S.of(context).additionMonth
          : S.of(context).deductionMonth,
    );
    if (picked == null || !mounted) return;
    final value = dateOnly(picked).substring(0, 7);
    if (value == _month) return;
    _month = value;
    _audienceChanged();
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2200),
    );
    if (picked == null || !mounted) return;
    _date = picked;
    _audienceChanged();
  }

  Future<void> _submit() async {
    final s = S.of(context);
    final audience = _audience;
    final amountMinor = _amountMinor;
    final comment = _comment.text.trim();
    final problem = audience == null
        ? s.salaryGroupRequired
        : amountMinor < 100 || amountMinor > _largestKc * 100
        ? s.deductionInvalidAmount
        : comment.isEmpty || comment.length > _longestComment
        ? s.deductionInvalidComment
        : null;
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await widget.controller.createSalaryGroupChange(
      SalaryGroupInput(
        month: _month,
        amountMinor: amountMinor,
        comment: comment,
        audience: audience!,
        isAddition: _addition,
      ),
    );
    if (!mounted) return;
    if (result != null) {
      Navigator.of(context).pop(result);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error ?? s.salaryGroupSaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: compactSurfaceTheme(Theme.of(context)),
    child: Builder(builder: _dialog),
  );

  Widget _dialog(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final mobile = MediaQuery.sizeOf(context).width < 720;
    final addition = _addition;
    final accent = addition ? salaryAdditionColor(context) : colors.error;
    final amountMinor = _amountMinor;
    final recipients = _recipients;
    final open = recipients?.where((person) => person.open).toList();
    final closed = (recipients?.length ?? 0) - (open?.length ?? 0);
    final gap = SizedBox(height: mobile ? 14 : 16);
    final label = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: .5,
      color: colors.onSurfaceVariant,
    );
    final fieldLabel = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: colors.onSurfaceVariant,
    );
    Widget labeled(String text, Widget field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: fieldLabel),
        const SizedBox(height: 6),
        field,
      ],
    );
    Widget tile(String mode, String text, IconData icon) => _AudienceTile(
      tapKey: ValueKey('salary-group-audience-$mode'),
      label: text,
      icon: icon,
      selected: _mode == mode,
      row: true,
      onTap: _saving
          ? null
          : () {
              _mode = mode;
              _audienceChanged();
            },
    );
    final names = [for (final person in open ?? const []) person.fullName];

    final submit = FilledButton(
      key: const ValueKey('salary-group-submit'),
      style: FilledButton.styleFrom(
        backgroundColor: addition ? const Color(0xFF0F766E) : colors.error,
        foregroundColor: addition ? Colors.white : colors.onError,
        minimumSize: Size(0, mobile ? 48 : 44),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mobile ? 14 : 12),
        ),
        textStyle: TextStyle(
          fontSize: mobile ? 16 : 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      onPressed: _saving || _loading || (open?.isEmpty ?? true)
          ? null
          : _submit,
      child: Text(
        _saving
            ? s.m171
            : open == null || open.isEmpty
            ? (addition ? s.additionSubmitEmpty : s.deductionSubmitEmpty)
            : addition
            ? s.salaryGroupSubmitAddition(open.length)
            : s.salaryGroupSubmitDeduction(open.length),
      ),
    );
    final cancel = TextButton(
      key: const ValueKey('salary-group-cancel'),
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: EdgeInsets.symmetric(horizontal: mobile ? 14 : 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      onPressed: _saving ? null : () => Navigator.of(context).pop(),
      child: Text(s.m62),
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: dark ? BorderSide(color: colors.outlineVariant) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        key: const ValueKey('salary-group-dialog'),
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(mobile ? 20 : 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: addition
                          ? accent.withValues(alpha: dark ? .18 : .12)
                          : colors.errorContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      addition
                          ? Icons.add_circle_outline_rounded
                          : Icons.remove_circle_outline_rounded,
                      size: 22,
                      color: addition
                          ? accent
                          : dark
                          ? colors.onErrorContainer
                          : colors.error,
                    ),
                  ),
                  SizedBox(width: mobile ? 12 : 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          addition
                              ? s.salaryGroupAdditionTitle
                              : s.salaryGroupDeductionTitle,
                          style: TextStyle(
                            fontSize: mobile ? 19 : 20,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.salaryGroupSubtitle(
                            paymentMonthLabel(context, _month),
                          ),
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
              gap,
              SegmentedButton<bool>(
                key: const ValueKey('salary-group-kind'),
                showSelectedIcon: true,
                style: SegmentedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  selectedBackgroundColor: addition
                      ? accent.withValues(alpha: dark ? .18 : .12)
                      : colors.errorContainer,
                  selectedForegroundColor: addition
                      ? accent
                      : colors.onErrorContainer,
                ),
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(s.salaryGroupDeduction),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text(s.salaryGroupAddition),
                  ),
                ],
                selected: {addition},
                onSelectionChanged: _saving
                    ? null
                    : (value) => setState(() {
                        _addition = value.single;
                        _error = null;
                      }),
              ),
              gap,
              Text(s.salaryGroupWho.toUpperCase(), style: label),
              const SizedBox(height: 8),
              tile('all', s.salaryGroupAll, Icons.public_rounded),
              const SizedBox(height: 8),
              tile('group', s.announcementGroup, Icons.groups_outlined),
              const SizedBox(height: 8),
              tile('users', s.salaryGroupUsers, Icons.person_outline),
              if (_mode == 'group') ...[
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: labeled(
                        s.announcementWorkplace,
                        WorkplacePicker(
                          key: const ValueKey('salary-group-workplace'),
                          workplaces: widget.controller.workplaces,
                          value: _workplaceId ?? '',
                          label: s.announcementWorkplace,
                          allTitle: s.announcementAny,
                          allSubtitle: '',
                          showLabel: false,
                          enabled: !_saving,
                          onChanged: (value) {
                            _workplaceId = value.isEmpty ? null : value;
                            if (!_shiftChoices.any(
                              (shift) => shift.id == _shiftTypeId,
                            )) {
                              _shiftTypeId = null;
                            }
                            _audienceChanged();
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: labeled(
                        s.announcementShift,
                        OptionPicker(
                          key: const ValueKey('salary-group-shift'),
                          keyPrefix: 'salary-group-shift',
                          options: [
                            for (final shift in _shiftChoices)
                              PickerOption(
                                id: shift.id,
                                title: shift.name,
                                details: shift.scheduleLabel,
                                icon: Icons.schedule_outlined,
                              ),
                          ],
                          value: _shiftTypeId,
                          label: s.announcementShift,
                          icon: Icons.schedule_outlined,
                          noneTitle: s.announcementAny,
                          showLabel: false,
                          enabled: !_saving,
                          onChanged: (id) {
                            _shiftTypeId = id;
                            _audienceChanged();
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                // The people of a shift are those who work it on one day.
                if (_shiftTypeId != null) ...[
                  const SizedBox(height: 10),
                  labeled(
                    s.announcementDate,
                    OutlinedButton.icon(
                      key: const ValueKey('salary-group-date'),
                      onPressed: _saving ? null : _pickDate,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        alignment: AlignmentDirectional.centerStart,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.calendar_month_outlined),
                      label: Text(DateFormat('dd.MM.yyyy').format(_date)),
                    ),
                  ),
                ],
              ],
              if (_mode == 'users') ...[
                if (_people.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _ChosenChips(
                    chosen: _people,
                    keyPrefix: 'salary-group-person',
                    onRemove: _saving
                        ? null
                        : (id) {
                            _people.removeWhere((item) => item.id == id);
                            _audienceChanged();
                          },
                  ),
                ],
                const SizedBox(height: 10),
                _PeopleSearch(
                  controller: widget.controller,
                  fieldKey: const ValueKey('salary-group-people-search'),
                  enabled: !_saving,
                  onChosen: (user) {
                    if (_people.any((person) => person.id == user.id)) return;
                    _people.add(NamedRef(id: user.id, name: user.displayName));
                    _audienceChanged();
                  },
                ),
              ],
              gap,
              Text(s.salaryGroupAmount.toUpperCase(), style: label),
              const SizedBox(height: 8),
              Container(
                height: mobile ? 60 : 64,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border.all(color: colors.primary, width: 2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('salary-group-amount'),
                        controller: _amount,
                        enabled: !_saving,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(7),
                        ],
                        onChanged: (_) => setState(() => _error = null),
                        style: TextStyle(
                          fontSize: mobile ? 30 : 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5,
                          height: 1.1,
                          color: colors.onSurface,
                        ),
                        decoration: InputDecoration(
                          filled: false,
                          isCollapsed: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          hintText: '0',
                          hintStyle: TextStyle(
                            fontSize: mobile ? 30 : 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.5,
                            height: 1.1,
                            color: colors.onSurface.withValues(alpha: .28),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Kč',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              gap,
              Text(
                (addition ? s.additionMonth : s.deductionMonth).toUpperCase(),
                style: label,
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const ValueKey('salary-group-month'),
                onPressed: _saving ? null : _pickMonth,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  foregroundColor: colors.onSurface,
                  side: BorderSide(color: colors.outlineVariant),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_month_outlined,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _salaryMonthLabel(_month),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.expand_more_rounded,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
              gap,
              Text(s.deductionComment.toUpperCase(), style: label),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('salary-group-comment'),
                controller: _comment,
                enabled: !_saving,
                minLines: mobile ? 2 : 3,
                maxLines: mobile ? 2 : 3,
                keyboardType: multilineKeyboardType,
                textInputAction: multilineInputAction,
                maxLength: _longestComment,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() => _error = null),
                buildCounter:
                    (
                      context, {
                      required currentLength,
                      required isFocused,
                      required maxLength,
                    }) => null,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: colors.onSurface,
                ),
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.visibility_outlined,
                    size: 14,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      s.deductionCommentShown,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_comment.text.characters.length} / $_longestComment',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              gap,
              Container(
                key: const ValueKey('salary-group-summary'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: _heroFill,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _HeroFigure(
                            valueKey: const ValueKey('salary-group-count'),
                            name: s.salaryGroupPeople,
                            value: open == null ? '—' : '${open.length}',
                            nameStyle: label.copyWith(color: _heroSoft),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _HeroFigure(
                            valueKey: const ValueKey('salary-group-total'),
                            name: s.salaryGroupTotal,
                            value: open == null
                                ? '—'
                                : '${addition ? '+' : '−'}${formatKc(amountMinor * open.length)} Kč',
                            nameStyle: label.copyWith(color: _heroSoft),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _loading
                          ? s.salaryGroupReading
                          : open == null
                          ? s.salaryGroupRequired
                          : open.isEmpty
                          ? s.salaryGroupClosed
                          : [
                              names.length > 3
                                  ? s.salaryGroupNamesMore(
                                      names.take(3).join(', '),
                                      names.length - 3,
                                    )
                                  : names.join(', '),
                              if (amountMinor > 0)
                                (addition
                                    ? s.additionEmployeeSees
                                    : s.deductionEmployeeSees)(
                                  formatKc(amountMinor),
                                ),
                              if (closed > 0) s.salaryGroupClosedSome(closed),
                            ].join(' '),
                      style: const TextStyle(fontSize: 12, color: _heroSoft),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  key: const ValueKey('salary-group-error'),
                  style: TextStyle(fontSize: 13, color: colors.error),
                ),
              ],
              gap,
              Text(
                addition
                    ? s.salaryGroupHintAddition
                    : s.salaryGroupHintDeduction,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: colors.onSurfaceVariant,
                ),
              ),
              SizedBox(height: mobile ? 16 : 20),
              if (mobile) ...[
                submit,
                const SizedBox(height: 4),
                Align(alignment: Alignment.centerRight, child: cancel),
              ] else
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: 8,
                  overflowSpacing: 4,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: [cancel, submit],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The month or the dates the Shifts page shows, and how to change them: a
/// month at a time, any run of days from the calendar, or back to this
/// month. On a phone it stands in two lines.
class _PeriodBar extends StatelessWidget {
  const _PeriodBar({
    required this.byMonth,
    required this.label,
    required this.compact,
    required this.onMode,
    required this.onToday,
    required this.onStep,
    required this.onPick,
  });

  /// A whole month is shown, not chosen dates.
  final bool byMonth;

  /// The month's name, or the first and the last date.
  final String label;
  final bool compact;
  final ValueChanged<bool>? onMode;
  final VoidCallback? onToday;
  final ValueChanged<int>? onStep;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Widget segment(
      String key,
      String text, {
      bool selected = false,
      bool today = false,
      VoidCallback? onTap,
    }) {
      final color = selected || today
          ? colors.primary
          : colors.onSurfaceVariant;
      return Semantics(
        selected: today ? null : selected,
        button: true,
        child: Material(
          color: selected ? colors.primaryContainer : Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey(key),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (today) ...[
                    Icon(Icons.adjust_rounded, size: 16, color: color),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontSize: compact ? 14 : 15,
                        fontWeight: selected || today
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final modes = Container(
      height: compact ? 46 : 48,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: segment(
              'period-mode-month',
              s.periodByMonth,
              selected: byMonth,
              onTap: onMode == null ? null : () => onMode!(true),
            ),
          ),
          Expanded(
            child: segment(
              'period-mode-dates',
              s.periodByDates,
              selected: !byMonth,
              onTap: onMode == null ? null : () => onMode!(false),
            ),
          ),
          Expanded(
            child: segment('period-today', s.m497, today: true, onTap: onToday),
          ),
        ],
      ),
    );

    Widget step(int direction) => IconButton(
      key: ValueKey(direction < 0 ? 'period-previous' : 'period-next'),
      tooltip: direction < 0
          ? (byMonth ? s.m224 : s.periodPrevious)
          : (byMonth ? s.m225 : s.periodNext),
      onPressed: onStep == null ? null : () => onStep!(direction),
      style: IconButton.styleFrom(
        fixedSize: const Size(44, 44),
        backgroundColor: colors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(
        direction < 0
            ? Icons.chevron_left_rounded
            : Icons.chevron_right_rounded,
      ),
    );

    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.titleLarge?.copyWith(
        fontSize: compact ? 15 : 20,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    // The arrows and the month or dates between them. [fill]: the line is
    // as wide as there is room and the text gives way; otherwise it is as
    // wide as it needs.
    Widget stepper(bool fill) {
      final pick = Tooltip(
        message: byMonth ? s.datePickerPickMonth : s.periodPickDates,
        child: TextButton(
          key: const ValueKey('period-pick'),
          onPressed: onPick,
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            foregroundColor: colors.onSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Only a bounded line may shorten the text.
              if (fill) Flexible(child: text) else text,
              const SizedBox(width: 6),
              Icon(
                Icons.expand_more_rounded,
                size: 20,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      );
      return Row(
        mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
        children: [
          step(-1),
          const SizedBox(width: 8),
          if (fill) Expanded(child: pick) else pick,
          const SizedBox(width: 8),
          step(1),
        ],
      );
    }

    if (compact) {
      return Card(
        key: const ValueKey('period-bar'),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [modes, const SizedBox(height: 8), stepper(true)],
          ),
        ),
      );
    }
    final title = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.calendar_month_outlined, color: colors.onSurface),
        const SizedBox(width: 12),
        Text(
          s.periodTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
    final divider = Container(
      width: 1,
      height: 32,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      color: colors.outlineVariant,
    );
    return Card(
      key: const ValueKey('period-bar'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 16, 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 900) {
              // The switch takes up to 360 of what is left and gives way
              // first; the arrows keep to the right edge.
              return Row(
                children: [
                  title,
                  divider,
                  Flexible(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: modes,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  stepper(false),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                title,
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: modes,
                  ),
                ),
                const SizedBox(height: 8),
                stepper(true),
              ],
            );
          },
        ),
      ),
    );
  }
}
