import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../localization/app_localizations.dart';
import 'admin/list_table.dart';

/// Lets a day be chosen from the calendar of the app: a month at a time,
/// today ringed, the chosen day filled, and a button that names the day it
/// confirms. The months turn under a finger as well as by the arrows.
/// Answers the day, or nothing when the calendar is closed.
///
/// Takes what `showDatePicker` takes, so it stands in for it: days before
/// [firstDate], after [lastDate] or refused by [selectableDayPredicate]
/// cannot be chosen.
Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTime? initialDate,
  String? helpText,
  bool Function(DateTime day)? selectableDayPredicate,
}) async {
  final chosen = await showDialog<DateTimeRange>(
    context: context,
    builder: (_) => _DatePickerDialog(
      first: firstDate,
      last: lastDate,
      start: initialDate,
      end: null,
      range: false,
      helpText: helpText,
      selectable: selectableDayPredicate,
    ),
  );
  return chosen?.start;
}

/// Lets a run of days be chosen from the same calendar: the first press is
/// its first day, a press on a later day its last one.
Future<DateTimeRange?> showAppDateRangePicker({
  required BuildContext context,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTimeRange? initialDateRange,
  String? helpText,
}) => showDialog<DateTimeRange>(
  context: context,
  builder: (_) => _DatePickerDialog(
    first: firstDate,
    last: lastDate,
    start: initialDateRange?.start,
    end: initialDateRange?.end,
    range: true,
    helpText: helpText,
    selectable: null,
  ),
);

String _capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

String _dayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

class _DatePickerDialog extends StatefulWidget {
  const _DatePickerDialog({
    required this.first,
    required this.last,
    required this.start,
    required this.end,
    required this.range,
    required this.helpText,
    required this.selectable,
  });

  final DateTime first, last;
  final DateTime? start, end;

  /// A run of days is chosen, not one day.
  final bool range;
  final String? helpText;
  final bool Function(DateTime day)? selectable;

  @override
  State<_DatePickerDialog> createState() => _DatePickerDialogState();
}

class _DatePickerDialogState extends State<_DatePickerDialog> {
  // A page of months is turned the way Flutter's own date picker turns it.
  static const _turn = Duration(milliseconds: 200);
  static const _turnCurve = Curves.ease;

  // A month is six weeks tall whatever it holds, so a turned page fits.
  static const _weeks = 6;
  static const _weekHeight = 46.0;
  static const _monthRowHeight = 56.0;

  late final DateTime _first = DateUtils.dateOnly(widget.first);
  late final DateTime _last = DateUtils.dateOnly(widget.last);
  late final DateTime _firstMonth = DateTime(_first.year, _first.month);
  late final int _monthCount =
      DateUtils.monthDelta(_firstMonth, DateTime(_last.year, _last.month)) + 1;
  final DateTime _today = DateUtils.dateOnly(DateTime.now());

  // The month on screen, by its first day, and the pages of all of them.
  late DateTime _month;
  late PageController _days;
  DateTime? _start, _end;

  // Of a run of days the first is pressed and the last is waited for.
  bool _endAwaited = false;

  // The months of a year are on screen, to jump far: a page a year.
  bool _months = false;
  late int _year;
  PageController? _years;

  @override
  void initState() {
    super.initState();
    final start = widget.start == null
        ? null
        : DateUtils.dateOnly(widget.start!);
    if (start != null && _allowed(start)) {
      _start = start;
      final end = widget.end == null ? null : DateUtils.dateOnly(widget.end!);
      if (widget.range) {
        _end = end != null && !end.isBefore(start) && _allowed(end)
            ? end
            : start;
      }
    }
    // Opens on the chosen day, else on today, kept within what is allowed.
    var shown = start ?? _today;
    if (shown.isBefore(_first)) shown = _first;
    if (shown.isAfter(_last)) shown = _last;
    _month = DateTime(shown.year, shown.month);
    _year = _month.year;
    _days = PageController(initialPage: _pageOf(_month));
  }

  @override
  void dispose() {
    _days.dispose();
    _years?.dispose();
    super.dispose();
  }

  int _pageOf(DateTime month) => DateUtils.monthDelta(_firstMonth, month);

  DateTime _monthOf(int page) =>
      DateTime(_firstMonth.year, _firstMonth.month + page);

  bool _allowed(DateTime day) =>
      !day.isBefore(_first) &&
      !day.isAfter(_last) &&
      (widget.selectable?.call(day) ?? true);

  bool _monthAllowed(int year, int month) =>
      !DateTime(year, month + 1, 0).isBefore(_first) &&
      !DateTime(year, month).isAfter(_last);

  /// Brings the month of [day] on screen: the page next to the one shown is
  /// turned to, a month further away is shown at once.
  void _show(DateTime day) {
    if (!_days.hasClients) return;
    final page = _pageOf(DateTime(day.year, day.month));
    final current = _days.page?.round() ?? page;
    if ((page - current).abs() == 1) {
      _days.animateToPage(page, duration: _turn, curve: _turnCurve);
    } else if (page != current) {
      _days.jumpToPage(page);
    }
  }

  void _pick(DateTime day) {
    if (!_allowed(day)) return;
    setState(() {
      if (!widget.range) {
        _start = day;
      } else if (!_endAwaited || day.isBefore(_start!)) {
        // A new run starts: it is one day long until its end is pressed.
        _start = day;
        _end = day;
        _endAwaited = true;
      } else {
        _end = day;
        _endAwaited = false;
      }
    });
    _show(day);
  }

  void _confirm() {
    final start = _start;
    if (start == null) return;
    Navigator.of(context).pop(DateTimeRange(start: start, end: _end ?? start));
  }

  void _openMonths() => setState(() {
    _year = _month.year;
    _years?.dispose();
    _years = PageController(initialPage: _year - _first.year);
    _months = true;
  });

  /// Back to the days, on [month] when one was chosen from the year.
  void _openDays([DateTime? month]) => setState(() {
    if (month != null) _month = month;
    // The pages of the days are laid out anew, on the month to show.
    _days.dispose();
    _days = PageController(initialPage: _pageOf(_month));
    _months = false;
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        key: const ValueKey('date-picker'),
        constraints: const BoxConstraints(maxWidth: 348),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _months ? _monthsOfYear(context) : _daysOfMonth(context),
          ),
        ),
      ),
    );
  }

  Widget _step({
    required String id,
    required String tooltip,
    required IconData icon,
    required VoidCallback? onPressed,
  }) => IconButton(
    key: ValueKey('date-picker-$id'),
    tooltip: tooltip,
    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    onPressed: onPressed,
    icon: Icon(icon, size: 22),
  );

  ButtonStyle _flat(BuildContext context, {bool accent = false}) =>
      TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        foregroundColor: accent
            ? null
            : Theme.of(context).colorScheme.onSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      );

  // ── A month, a day a cell ────────────────────────────────────────────────

  List<Widget> _daysOfMonth(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final material = MaterialLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final weekend = statusTone(context, handChangedColor);
    final firstWeekday = material.firstDayOfWeekIndex;
    final start = _start, end = _end;

    final chosen = start == null
        ? null
        : end != null && end.isAfter(start)
        ? '${DateFormat.MMMd(locale).format(start)} – ${DateFormat.MMMd(locale).format(end)}'
        : DateFormat.MMMd(locale).format(start);

    return [
      if (widget.helpText case final help? when help.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
          child: Text(
            help,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Tooltip(
                message: s.datePickerPickMonth,
                child: InkWell(
                  key: const ValueKey('date-picker-month'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: _openMonths,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              _capitalized(
                                DateFormat('LLLL y', locale).format(_month),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.expand_more_rounded,
                            size: 20,
                            color: colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          _step(
            id: 'prev',
            tooltip: material.previousMonthTooltip,
            icon: Icons.chevron_left_rounded,
            onPressed: _monthAllowed(_month.year, _month.month - 1)
                ? () => _days.previousPage(duration: _turn, curve: _turnCurve)
                : null,
          ),
          _step(
            id: 'next',
            tooltip: material.nextMonthTooltip,
            icon: Icons.chevron_right_rounded,
            onPressed: _monthAllowed(_month.year, _month.month + 1)
                ? () => _days.nextPage(duration: _turn, curve: _turnCurve)
                : null,
          ),
        ],
      ),
      const SizedBox(height: 8),
      // The numbers of the days keep to their circles: large letters grow
      // them only so far.
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final circle = (constraints.maxWidth / 7 - 4).clamp(24.0, 40.0);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Row(
                    children: [
                      for (var column = 0; column < 7; column++)
                        Expanded(
                          child: Text(
                            _capitalized(
                              // 7 January 2024 was a Sunday.
                              DateFormat.E(locale).format(
                                DateTime(2024, 1, 7 + firstWeekday + column),
                              ),
                            ),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.clip,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color:
                                  (firstWeekday + column) % 7 == 0 ||
                                      (firstWeekday + column) % 7 == 6
                                  ? weekend
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // A page a month: it follows the finger, and the arrows turn
                // it.
                SizedBox(
                  height: _weeks * _weekHeight,
                  child: PageView.builder(
                    key: const ValueKey('date-picker-days'),
                    controller: _days,
                    itemCount: _monthCount,
                    onPageChanged: (page) =>
                        setState(() => _month = _monthOf(page)),
                    itemBuilder: (context, page) =>
                        _weeksOf(context, _monthOf(page), circle),
                  ),
                ),
              ],
            );
          },
        ),
      ),
      const SizedBox(height: 6),
      Divider(height: 1, color: colors.outlineVariant.withValues(alpha: .7)),
      const SizedBox(height: 10),
      OverflowBar(
        alignment: MainAxisAlignment.spaceBetween,
        overflowAlignment: OverflowBarAlignment.end,
        overflowSpacing: 4,
        children: [
          TextButton(
            key: const ValueKey('date-picker-today'),
            style: _flat(context, accent: true),
            onPressed: _allowed(_today) ? () => _pick(_today) : null,
            child: Text(s.m497),
          ),
          OverflowBar(
            spacing: 8,
            overflowSpacing: 4,
            overflowAlignment: OverflowBarAlignment.end,
            children: [
              TextButton(
                key: const ValueKey('date-picker-cancel'),
                style: _flat(context),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(s.m62),
              ),
              FilledButton(
                key: const ValueKey('date-picker-confirm'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: start == null ? null : _confirm,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    chosen == null
                        ? s.datePickerChooseNothing
                        : s.datePickerChoose(chosen),
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ];
  }

  /// The six weeks of [month], the days of its neighbours filling those it
  /// starts and ends in.
  Widget _weeksOf(BuildContext context, DateTime month, double circle) {
    final material = MaterialLocalizations.of(context);
    final lead = (month.weekday % 7 - material.firstDayOfWeekIndex + 7) % 7;
    final start = _start, end = _end;
    final run =
        widget.range && start != null && end != null && end.isAfter(start);
    return Column(
      children: [
        for (var week = 0; week < _weeks; week++)
          SizedBox(
            height: _weekHeight,
            child: Row(
              children: [
                for (var column = 0; column < 7; column++)
                  Expanded(
                    child: () {
                      final day = DateTime(
                        month.year,
                        month.month,
                        1 - lead + week * 7 + column,
                      );
                      final isStart =
                          start != null && DateUtils.isSameDay(day, start);
                      final isEnd =
                          end != null && DateUtils.isSameDay(day, end);
                      return _DayCell(
                        key: ValueKey('date-picker-day-${_dayKey(day)}'),
                        day: day,
                        label: material.formatFullDate(day),
                        circle: circle,
                        selected: isStart || isEnd,
                        today: DateUtils.isSameDay(day, _today),
                        outside: day.month != month.month,
                        weekend: day.weekday >= DateTime.saturday,
                        // The band of a run: between its ends, and from
                        // each end towards the other.
                        bandBefore:
                            run && day.isAfter(start) && !day.isAfter(end),
                        bandAfter:
                            run && !day.isBefore(start) && day.isBefore(end),
                        onTap: _allowed(day) ? () => _pick(day) : null,
                      );
                    }(),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  // ── A year, a month a button ─────────────────────────────────────────────

  List<Widget> _monthsOfYear(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final years = _years!;
    return [
      Row(
        children: [
          _step(
            id: 'year-prev',
            tooltip: s.datePickerPreviousYear,
            icon: Icons.chevron_left_rounded,
            onPressed: _year > _first.year
                ? () => years.previousPage(duration: _turn, curve: _turnCurve)
                : null,
          ),
          Expanded(
            child: Text(
              '$_year',
              key: const ValueKey('date-picker-year'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          _step(
            id: 'year-next',
            tooltip: s.datePickerNextYear,
            icon: Icons.chevron_right_rounded,
            onPressed: _year < _last.year
                ? () => years.nextPage(duration: _turn, curve: _turnCurve)
                : null,
          ),
        ],
      ),
      const SizedBox(height: 8),
      // A page a year, turned like the months.
      SizedBox(
        height: 4 * _monthRowHeight,
        child: PageView.builder(
          key: const ValueKey('date-picker-years'),
          controller: years,
          itemCount: _last.year - _first.year + 1,
          onPageChanged: (page) => setState(() => _year = _first.year + page),
          itemBuilder: (context, page) =>
              _monthsIn(context, _first.year + page),
        ),
      ),
      const SizedBox(height: 2),
      Divider(height: 1, color: colors.outlineVariant.withValues(alpha: .7)),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                s.datePickerMonthHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            key: const ValueKey('date-picker-back'),
            style: _flat(context),
            onPressed: _openDays,
            child: Text(s.m303),
          ),
        ],
      ),
    ];
  }

  /// The twelve months of [year], three to a line.
  Widget _monthsIn(BuildContext context, int year) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.localeOf(context).languageCode;
    return Column(
      children: [
        for (var row = 0; row < 4; row++)
          SizedBox(
            height: _monthRowHeight,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var column = 0; column < 3; column++) ...[
                    if (column > 0) const SizedBox(width: 8),
                    Expanded(
                      child: () {
                        final month = row * 3 + column + 1;
                        final shown =
                            year == _month.year && month == _month.month;
                        final allowed = _monthAllowed(year, month);
                        return Material(
                          color: shown ? colors.primary : Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              width: 1.5,
                              color: shown
                                  ? colors.primary
                                  : colors.outlineVariant,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: ValueKey('date-picker-month-$month'),
                            onTap: allowed
                                ? () => _openDays(DateTime(year, month))
                                : null,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    _capitalized(
                                      DateFormat.LLLL(
                                        locale,
                                      ).format(DateTime(year, month)),
                                    ),
                                    maxLines: 1,
                                    softWrap: false,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: shown
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: shown
                                          ? colors.onPrimary
                                          : allowed
                                          ? colors.onSurface
                                          : colors.onSurface.withValues(
                                              alpha: .38,
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }(),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A day of the calendar: its number in a circle that is filled when the
/// day is chosen and ringed when it is today.
class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.label,
    required this.circle,
    required this.selected,
    required this.today,
    required this.outside,
    required this.weekend,
    required this.bandBefore,
    required this.bandAfter,
    required this.onTap,
  });

  final DateTime day;

  /// The whole date, as it is read aloud.
  final String label;
  final double circle;
  final bool selected, today;

  /// A day of a neighbouring month.
  final bool outside;
  final bool weekend;

  /// A chosen run of days reaches this one from the day before it, or goes
  /// on from it to the day after.
  final bool bandBefore, bandAfter;

  /// Nothing when the day cannot be chosen.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final enabled = onTap != null;
    final ink = selected
        ? colors.onPrimary
        : !enabled || outside
        ? colors.onSurface.withValues(alpha: enabled ? .45 : .32)
        : today
        ? colors.primary
        : weekend
        ? statusTone(context, handChangedColor)
        : colors.onSurface;
    final band = colors.primary.withValues(alpha: .14);
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (bandBefore || bandAfter)
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: circle,
                    color: bandBefore ? band : null,
                  ),
                ),
                Expanded(
                  child: Container(
                    height: circle,
                    color: bandAfter ? band : null,
                  ),
                ),
              ],
            ),
          Material(
            color: selected ? colors.primary : Colors.transparent,
            shape: CircleBorder(
              side: today && !selected
                  ? BorderSide(color: colors.primary, width: 1.5)
                  : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox.square(
                dimension: circle,
                child: Center(
                  child: Text(
                    '${day.day}',
                    maxLines: 1,
                    softWrap: false,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 14.5,
                      fontWeight: selected || today
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
