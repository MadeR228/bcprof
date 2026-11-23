part of 'admin_shift_pages.dart';

// The schedule of one worker: a page of its own in a browser, the tab
// «График» on a phone. A calendar of the month with the shift of each day,
// the days already worked ticked, and the actions of the chosen day.

/// What a day of the calendar shows, worked out once for its cell and panel.
class _DayLook {
  const _DayLook({
    required this.chip,
    required this.code,
    required this.chipColors,
    required this.line,
    required this.marks,
    required this.works,
    required this.done,
  });

  /// The shift or what takes its place: «Утренняя», «Больничный»...
  final String? chip;

  /// One sign of it for the narrow cells of a phone.
  final String code;
  final (Color, Color)? chipColors;

  /// The hours, or «Выходной» on a day with nothing.
  final String line;

  /// Overtime, an added lunch, a shift set or removed by hand.
  final String marks;
  final bool works;

  /// A day worked: its date is past, it had a shift and the worker came.
  final bool done;
}

_DayLook _dayLookOf(BuildContext context, ShiftScheduleDay day, String today) {
  final s = S.of(context);
  final colors = Theme.of(context).colorScheme;
  final dark = Theme.of(context).brightness == Brightness.dark;
  (Color, Color) tone(int lightBg, int lightFg, int darkBg, int darkFg) =>
      dark ? (Color(darkBg), Color(darkFg)) : (Color(lightBg), Color(lightFg));
  String sign(String label) =>
      label.isEmpty ? '' : label.characters.first.toUpperCase();

  final works = day.baseShift != null || day.approvedExtras.isNotEmpty;
  final done = works && !day.isNoShow && day.date.compareTo(today) < 0;
  String? chip;
  var code = '';
  (Color, Color)? palette;
  if (day.isNoShow) {
    chip = s.workerScheduleNoShowChip;
    code = '!';
    palette = tone(0xFFFBE4E1, 0xFF9A2A1F, 0xFF4E2622, 0xFFF5B8B0);
  } else if (day.baseShift case final shift?) {
    chip = shift.name;
    code = sign(shift.name);
    final start = parseClockMinutes(shift.startTime) ?? 0;
    palette = start >= 18 * 60 || start < 4 * 60
        ? tone(0xFFE2E8F3, 0xFF2E4A78, 0xFF2B3547, 0xFFC9D6EE)
        : (colors.primaryContainer, colors.onPrimaryContainer);
  } else if (day.absenceReason == 'sick_leave') {
    chip = s.sickLeave;
    code = sign(chip);
    palette = tone(0xFFF6E1DE, 0xFF8A2E25, 0xFF4A2A27, 0xFFF2C6C0);
  } else if (day.absenceReason == 'vacation' ||
      day.absenceReason == 'dismissal') {
    chip = day.absenceReason == 'vacation'
        ? s.rotationVacation
        : s.rotationDismissal;
    code = sign(chip);
    palette = (colors.surfaceContainerHighest, colors.onSurfaceVariant);
  } else if (day.commonDayOff != null) {
    chip = s.commonDayOffTitle;
    code = sign(chip);
    palette = tone(0xFFF4EAD8, 0xFF7A4E12, 0xFF463A26, 0xFFEDD3A8);
  } else if (day.approvedExtras.isNotEmpty) {
    chip = s.workerScheduleExtraChip;
    code = sign(chip);
    palette = tone(0xFFE1EFE9, 0xFF1F5E46, 0xFF22392F, 0xFFB5E0CB);
  }
  final marks = [
    if (day.overtimeMinutes > 0) '+${formatWorkedMinutes(day.overtimeMinutes)}',
    if (day.extraBreakMinutes > 0) s.workerScheduleLunch(day.extraBreakMinutes),
    if (day.override case final override?)
      override.isDayOff ? s.workerScheduleRemoved : s.workerScheduleAdded,
  ].join(' · ');
  return _DayLook(
    chip: chip,
    code: code,
    chipColors: palette,
    line: day.scheduleLabel ?? (chip == null ? s.m276 : ''),
    marks: marks,
    works: works,
    done: done,
  );
}

class _WorkerSchedule extends StatelessWidget {
  const _WorkerSchedule({
    required this.worker,
    required this.schedule,
    required this.plans,
    required this.month,
    required this.selectedDate,
    required this.compact,
    required this.busy,
    required this.canPlan,
    required this.onBack,
    required this.onPickWorker,
    required this.onStep,
    required this.onPickMonth,
    required this.onCycle,
    required this.onDay,
    required this.onAbsence,
    required this.onPdf,
    required this.onEditInterruption,
    required this.onSelectDay,
    required this.onEdit,
    required this.onDelete,
    required this.onDeleteExtra,
    required this.onRestore,
    required this.onNoShow,
    required this.onExtraBreak,
    required this.onOvertime,
  });

  final AppUser? worker;

  /// The month shown; null while it is read.
  final ShiftSchedule? schedule;
  final List<ShiftRotationPlan> plans;

  /// The first day of the month shown.
  final DateTime month;

  /// The day whose details are shown, `YYYY-MM-DD`.
  final String selectedDate;

  /// A phone: the cells are narrow and the parts stand one under another.
  final bool compact;
  final bool busy;

  /// Some regular shift exists, so a cycle or a day can be planned.
  final bool canPlan;

  /// Back to «Смены и зарплата»; none on a phone, where it is a tab.
  final VoidCallback? onBack;
  final VoidCallback onPickWorker;
  final ValueChanged<int> onStep;
  final VoidCallback onPickMonth;
  final VoidCallback onCycle;
  final VoidCallback onDay;
  final VoidCallback onAbsence;
  final VoidCallback onPdf;
  final ValueChanged<ShiftRotationPlan> onEditInterruption;
  final ValueChanged<String> onSelectDay;
  final ValueChanged<ShiftScheduleDay> onEdit;
  final ValueChanged<ShiftScheduleDay> onDelete;
  final void Function(ShiftScheduleDay, ShiftRequest) onDeleteExtra;
  final ValueChanged<ShiftScheduleDay> onRestore;
  final ValueChanged<ShiftScheduleDay> onNoShow;
  final ValueChanged<ShiftScheduleDay> onExtraBreak;

  /// Overtime of the worker on that day, in the window it is assigned in.
  final ValueChanged<ShiftScheduleDay> onOvertime;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final worker = this.worker;
    final days = {
      for (final day in schedule?.items ?? const <ShiftScheduleDay>[])
        day.date: day,
    };
    final working = days.values
        .where((day) => day.baseShift != null || day.approvedExtras.isNotEmpty)
        .length;
    final summary = s.workerScheduleSummary(working, days.length - working);
    final monthLabel = capitalized(DateFormat('LLLL y', locale).format(month));

    Widget stepButton(int direction) => IconButton(
      key: ValueKey(direction < 0 ? 'schedule-previous' : 'schedule-next'),
      tooltip: direction < 0 ? s.m224 : s.m225,
      onPressed: busy ? null : () => onStep(direction),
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
    final monthText = Text(
      monthLabel,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.titleLarge?.copyWith(
        fontSize: compact ? 16 : 20,
        fontWeight: FontWeight.w600,
      ),
    );
    final monthButton = Tooltip(
      message: s.datePickerPickMonth,
      child: TextButton(
        key: const ValueKey('schedule-month'),
        onPressed: busy ? null : onPickMonth,
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          foregroundColor: colors.onSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: compact
            ? monthText
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  monthText,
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

    final initials = worker == null
        ? ''
        : worker.displayName
              .split(RegExp(r'\s+'))
              .where((part) => part.isNotEmpty)
              .take(2)
              .map((part) => part.characters.first.toUpperCase())
              .join();
    final person = Row(
      children: [
        Container(
          width: compact ? 48 : 64,
          height: compact ? 48 : 64,
          decoration: BoxDecoration(
            color: worker == null
                ? colors.surfaceContainerHighest
                : colors.primary,
            borderRadius: BorderRadius.circular(compact ? 14 : 16),
          ),
          alignment: Alignment.center,
          child: worker == null
              ? Icon(Icons.person_outline, color: colors.onSurfaceVariant)
              : Text(
                  initials,
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontSize: compact ? 18 : 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
        SizedBox(width: compact ? 12 : 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                worker?.displayName ?? s.workerScheduleNobody,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    (compact
                            ? theme.textTheme.titleLarge
                            : theme.textTheme.headlineSmall)
                        ?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (worker != null)
                Text(
                  [
                    '@${worker.login}',
                    ?worker.workplaceName,
                    worker.hourlyRateLabel,
                  ].join(' · '),
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontSize: compact ? 12 : 14,
                  ),
                ),
            ],
          ),
        ),
        if (!compact) ...[
          const SizedBox(width: 16),
          FilledButton.icon(
            key: const ValueKey('schedule-pick-worker'),
            onPressed: busy ? null : onPickWorker,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            icon: const Icon(Icons.search_rounded),
            label: Text(s.workerSchedulePick),
          ),
        ],
      ],
    );

    final cycle = _RotationSummary(
      plans: plans,
      onEdit: busy ? null : onEditInterruption,
    );
    final calendar = _calendar(context, days, summary);
    final panel = _dayPanel(context, days[selectedDate], locale);

    if (compact) {
      final actions = [
        (
          'schedule-action-0',
          Icons.event_repeat_outlined,
          s.adminCycle,
          worker == null || busy || !canPlan ? null : onCycle,
        ),
        (
          'schedule-action-1',
          Icons.edit_calendar_outlined,
          s.adminDay,
          worker == null || busy || !canPlan ? null : onDay,
        ),
        (
          'rotation-interruption',
          Icons.event_busy_outlined,
          s.workerScheduleAbsenceShort,
          worker == null || busy || plans.isEmpty ? null : onAbsence,
        ),
        (
          'schedule-action-2',
          Icons.picture_as_pdf_outlined,
          'PDF',
          worker == null || busy ? null : onPdf,
        ),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  stepButton(-1),
                  const SizedBox(width: 6),
                  Expanded(child: monthButton),
                  const SizedBox(width: 6),
                  stepButton(1),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          person,
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('schedule-pick-worker'),
            onPressed: busy ? null : onPickWorker,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            icon: const Icon(Icons.search_rounded),
            label: Text(s.workerSchedulePick),
          ),
          if (worker != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                for (final (index, action) in actions.indexed) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      key: ValueKey(action.$1),
                      onPressed: action.$4,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 60),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(action.$2, size: 18),
                          const SizedBox(height: 4),
                          Text(
                            action.$3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: cycle,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
                child: calendar,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(padding: const EdgeInsets.all(14), child: panel),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const Icon(Icons.calendar_month_outlined),
                title: Text(s.workerScheduleEmpty),
              ),
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onBack != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('schedule-back'),
              onPressed: onBack,
              style: TextButton.styleFrom(
                foregroundColor: colors.onSurfaceVariant,
              ),
              icon: const Icon(Icons.chevron_left_rounded),
              label: Text(s.m191),
            ),
          ),
        const SizedBox(height: 8),
        person,
        const SizedBox(height: 24),
        if (worker == null)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(20),
              leading: const Icon(Icons.calendar_month_outlined),
              title: Text(s.workerScheduleEmpty),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.adminSchedule,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              summary,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      stepButton(-1),
                      const SizedBox(width: 8),
                      monthButton,
                      const SizedBox(width: 8),
                      stepButton(1),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.tonalIcon(
                        key: const ValueKey('schedule-cycle'),
                        onPressed: busy || !canPlan ? null : onCycle,
                        icon: const Icon(Icons.event_repeat_outlined),
                        label: Text(s.m214),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('schedule-change-day'),
                        onPressed: busy || !canPlan ? null : onDay,
                        icon: const Icon(Icons.edit_calendar_outlined),
                        label: Text(s.m215),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('rotation-interruption'),
                        onPressed: busy || plans.isEmpty ? null : onAbsence,
                        icon: const Icon(Icons.event_busy_outlined),
                        label: Text(s.rotationInterruption),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('schedule-pdf'),
                        onPressed: busy ? null : onPdf,
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: Text(s.m298),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: cycle,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) =>
                        constraints.maxWidth >= 900
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: calendar),
                              const SizedBox(width: 16),
                              SizedBox(
                                width: 320,
                                child: _panelBox(context, panel),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              calendar,
                              const SizedBox(height: 16),
                              _panelBox(context, panel),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _panelBox(BuildContext context, Widget panel) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Padding(padding: const EdgeInsets.all(16), child: panel),
  );

  /// The weeks of the month, Monday first, a cell a day.
  Widget _calendar(
    BuildContext context,
    Map<String, ShiftScheduleDay> days,
    String summary,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dark = theme.brightness == Brightness.dark;
    final weekend = dark ? const Color(0xFFE0A458) : const Color(0xFF8A4B0A);
    final today = dateOnly(DateTime.now());
    final lead = month.weekday - 1;
    final count = DateTime(month.year, month.month + 1, 0).day;
    final weeks = ((lead + count) / 7).ceil();
    final gap = compact ? 4.0 : 6.0;

    Widget cell(int index) {
      final date = DateTime(month.year, month.month, index - lead + 1);
      final key = dateOnly(date);
      final outside = date.month != month.month;
      final isWeekend = date.weekday >= DateTime.saturday;
      final number = Text(
        '${date.day}',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: key == today
              ? colors.onPrimary
              : outside
              ? colors.onSurface.withValues(alpha: .35)
              : isWeekend
              ? weekend
              : colors.onSurface,
        ),
      );
      final circle = Container(
        width: compact ? 24 : 26,
        height: compact ? 24 : 26,
        decoration: BoxDecoration(
          color: key == today ? colors.primary : null,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: number,
      );
      final minHeight = compact ? 58.0 : 100.0;
      final day = days[key];
      if (outside || day == null) {
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: EdgeInsets.all(compact ? 4 : 8),
            child: Align(
              alignment: compact
                  ? Alignment.topCenter
                  : AlignmentDirectional.topStart,
              child: circle,
            ),
          ),
        );
      }
      final look = _dayLookOf(context, day, today);
      final selected = key == selectedDate;
      final doneMark = Icon(
        Icons.check_circle_rounded,
        size: compact ? 14 : 20,
        color: dark ? const Color(0xFF7FCFA6) : const Color(0xFF2F7D5B),
        semanticLabel: S.of(context).workerScheduleDone,
      );
      Widget chip(String text, {double size = 12}) => Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 8, vertical: 2),
        decoration: BoxDecoration(
          color: look.chipColors?.$1,
          borderRadius: BorderRadius.circular(compact ? 6 : 8),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w700,
            color: look.chipColors?.$2,
          ),
        ),
      );
      final muted = TextStyle(fontSize: 12, color: colors.onSurfaceVariant);
      final content = compact
          ? Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(child: circle),
                      if (look.chip != null) ...[
                        const SizedBox(height: 4),
                        chip(look.code, size: 11),
                      ],
                    ],
                  ),
                ),
                if (look.done)
                  PositionedDirectional(top: 3, end: 3, child: doneMark),
              ],
            )
          : Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      circle,
                      if (key == today)
                        Flexible(
                          child: Text(
                            S.of(context).workerScheduleToday,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        )
                      else if (look.done)
                        doneMark,
                    ],
                  ),
                  if (look.chip != null) ...[
                    const SizedBox(height: 4),
                    chip(look.chip!),
                  ],
                  if (look.line.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      look.line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ],
                  if (look.marks.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      look.marks,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ],
              ),
            );
      final label = [
        DateFormat('d MMMM', locale).format(date),
        look.chip ?? S.of(context).m276,
        if (look.done) S.of(context).workerScheduleDone,
        if (key == today) S.of(context).workerScheduleToday,
      ].join(', ');
      return Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: selected
              ? colors.primary.withValues(alpha: .05)
              : isWeekend && !look.works
              ? colors.surfaceContainerLow
              : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(compact ? 10 : 12),
            side: BorderSide(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('schedule-day-$key'),
            onTap: () => onSelectDay(key),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: content,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var column = 0; column < 7; column++)
              Expanded(
                child: Text(
                  capitalized(
                    // 1 January 2024 was a Monday.
                    DateFormat.E(locale).format(DateTime(2024, 1, 1 + column)),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: compact ? 11 : 12,
                    fontWeight: FontWeight.w600,
                    color: column >= 5 ? weekend : colors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: gap),
        for (var week = 0; week < weeks; week++)
          Padding(
            padding: EdgeInsets.only(bottom: gap),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var column = 0; column < 7; column++) ...[
                    if (column > 0) SizedBox(width: gap),
                    Expanded(child: cell(week * 7 + column)),
                  ],
                ],
              ),
            ),
          ),
        if (compact)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              summary,
              style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
            ),
          ),
      ],
    );
  }

  /// What the chosen day holds, and everything that can be done with it.
  Widget _dayPanel(BuildContext context, ShiftScheduleDay? day, String locale) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (day == null) return const LinearProgressIndicator();
    final today = dateOnly(DateTime.now());
    final look = _dayLookOf(context, day, today);
    final date = DateTime.parse(day.date);
    final heading = capitalized(
      DateFormat(
        compact ? 'EEEE, d MMMM' : 'EEEE, d MMMM y',
        locale,
      ).format(date),
    );
    final lines = [
      if (day.baseShift != null)
        '${day.baseShift!.name} · ${day.scheduleLabel}'
      else if (day.isNoShow)
        s.noShow
      else if (day.absenceReason == 'sick_leave')
        s.sickLeave
      else if (day.absenceReason == 'vacation')
        s.rotationVacation
      else if (day.absenceReason == 'dismissal')
        s.rotationDismissal
      else if (day.approvedExtras.isEmpty &&
          day.commonDayOff == null &&
          day.override == null)
        s.m276,
      if (day.baseShift != null && day.isNoShow) s.noShow,
      if (day.commonDayOff case final off?)
        s.commonDayOffLine(
          off.name,
          off.isPaid ? s.commonDayOffPaid : s.commonDayOffUnpaid,
        ),
      if (day.override != null) day.override!.isDayOff ? s.m277 : s.m278,
      for (final extra in day.approvedExtras)
        s.m279([extra.shiftTypeName, ?extra.scheduleLabel].join(' · ')),
      if (day.overtimeMinutes > 0) day.overtimeLine,
      if (day.extraBreakMinutes > 0) s.extraBreakLine(day.extraBreakMinutes),
    ];

    Widget action(
      String key,
      String label,
      VoidCallback onPressed, {
      bool danger = false,
    }) {
      final color = danger ? colors.error : colors.onSurface;
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: OutlinedButton(
          key: ValueKey(key),
          onPressed: busy ? null : onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: Size(0, compact ? 48 : 44),
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            foregroundColor: color,
            side: BorderSide(
              color: danger
                  ? colors.error.withValues(alpha: .35)
                  : colors.outlineVariant,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(label)),
            ],
          ),
        ),
      );
    }

    final dayKey = day.date;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!compact) ...[
          Text(
            s.workerScheduleDay.toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              letterSpacing: .5,
            ),
          ),
          const SizedBox(height: 4),
        ],
        Text(
          heading,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: compact ? 17 : 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        for (final line in lines) ...[
          const SizedBox(height: 8),
          Text(line, style: theme.textTheme.bodyMedium),
        ],
        const SizedBox(height: 12),
        Divider(height: 1, color: colors.outlineVariant),
        const SizedBox(height: 6),
        action(
          'schedule-edit-$dayKey',
          day.baseShift == null ? s.m282 : s.m283,
          () => onEdit(day),
        ),
        if (day.baseShift != null)
          action('delete-scheduled-shift-$dayKey', s.m284, () => onDelete(day)),
        if (day.override != null)
          action('schedule-restore-$dayKey', s.m285, () => onRestore(day)),
        if (look.works)
          action(
            'extra-break-$dayKey',
            s.extraBreakTitle,
            () => onExtraBreak(day),
          ),
        if (look.works && !day.isNoShow)
          action(
            'schedule-overtime-$dayKey',
            // Overtime the day has is changed, not assigned again.
            day.overtimeMinutes > 0 ? s.m310 : s.m309,
            () => onOvertime(day),
          ),
        if (day.isNoShow)
          action('no-show-$dayKey', s.noShowUndo, () => onNoShow(day))
        else if (look.works && dayKey.compareTo(today) <= 0)
          action(
            'no-show-$dayKey',
            s.noShowMark,
            () => onNoShow(day),
            danger: true,
          ),
        for (final extra in day.approvedExtras)
          action(
            'delete-extra-shift-$dayKey-${extra.id}',
            s.m281(extra.shiftTypeName),
            () => onDeleteExtra(day, extra),
            danger: true,
          ),
      ],
    );
  }
}
