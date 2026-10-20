import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../models/admin_overview.dart';
import '../../models/models.dart';
import '../../models/request_feed.dart';
import '../../models/transport_models.dart';
import '../../widgets/admin/admin_mobile.dart';
import '../../widgets/admin/list_table.dart';
import '../../widgets/admin/transport_issue_widgets.dart';
import '../../widgets/equal_height_grid.dart';
import '../../widgets/page_widgets.dart';

// Where the pages an overview leads to stand in the navigation of an
// administrator.
const _shiftsPage = 3;
const _transportPage = 4;
const _requestsPage = 6;

// The colours of the kinds of request, in the order they are stacked; the
// same in a light and a dark theme. Overtime and sick leave have their
// colours wherever they are shown.
const _advanceRequestColor = Color(0xFF3F60FE);
const _shiftRequestColor = Color(0xFFC816FE);
const _overtimeColor = Color(0xFF2BDCFE);
const _sickLeaveColor = Color(0xFF64BDAE);

/// What an administrator looks at first: who works today, the hours of the
/// last days against the schedule, the money of the month, transport and the
/// requests - counted by the server, with what needs a look on top.
class AdminOverviewPage extends StatefulWidget {
  const AdminOverviewPage({
    super.key,
    required this.controller,
    this.onNavigate,
    this.mobileHeaderAction,
  });

  final AppController controller;

  /// Opens another page of the dashboard by its place in the navigation.
  final ValueChanged<int>? onNavigate;

  /// What stands beside the title on a phone: announcements and
  /// notifications.
  final Widget? mobileHeaderAction;

  @override
  State<AdminOverviewPage> createState() => _AdminOverviewPageState();
}

class _AdminOverviewPageState extends State<AdminOverviewPage> {
  // What this page has asked for already, by the revision of what it
  // counts: a read that failed is not repeated until something changes or
  // it is retried.
  bool _ensuring = false;
  int? _revision;

  /// Reads the overview once the page is in view and what is kept of it is
  /// out of date. Behind another page of the dashboard nothing is read.
  void _ensure({required bool visible}) {
    final controller = widget.controller;
    if (_ensuring ||
        !visible ||
        controller.token == null ||
        controller.activeExperienceKind != AccountKind.admin ||
        !controller.overviewStale ||
        controller.overviewLoading ||
        _revision == controller.tripsRevision) {
      return;
    }
    final revision = controller.tripsRevision;
    _ensuring = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensuring = false;
      if (!mounted) return;
      _revision = revision;
      unawaited(controller.loadAdminOverview());
    });
  }

  void _go(int page) {
    final mobile = AdminMobileScope.maybeOf(context);
    if (mobile != null) {
      mobile.navigate(page);
    } else {
      widget.onNavigate?.call(page);
    }
  }

  String _periodLabel(S s, int days) => switch (days) {
    7 => s.overviewPeriodWeek,
    90 => s.overviewPeriodQuarter,
    _ => s.overviewPeriodMonth,
  };

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final mobile = AdminMobileScope.maybeOf(context) != null;
    _ensure(visible: Visibility.of(context));
    final overview = controller.adminOverview;
    final period = _periodLabel(s, controller.overviewDays);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final kpiWidth = mobile ? 136.0 * (textScale > 1.3 ? textScale : 1) : 230.0;

    final requests = _RequestsKpi(
      counts: controller.requestCounts,
      olderThanTwoDays: overview?.requests.olderThanTwoDays ?? 0,
      onOpen: () => _go(_requestsPage),
    );
    final attention = _AttentionCard(
      controller: controller,
      overview: overview,
      onRequests: () => _go(_requestsPage),
      onTransport: () => _go(_transportPage),
      onShifts: () => _go(_shiftsPage),
    );
    final transport = _TransportCard(
      trips: controller.todayTrips,
      issues: transportIssueCount(controller.transportIssues),
      onOpen: () => _go(_transportPage),
    );
    final periodMenu = _PeriodMenu(
      days: controller.overviewDays,
      label: period,
      labelOf: (days) => _periodLabel(s, days),
      onSelected: (days) => controller.loadAdminOverview(days: days),
    );

    final content = <Widget>[
      // A thin bar while the server answers; what is on screen stays in
      // place until then.
      SizedBox(
        height: 6,
        child: controller.overviewLoading
            ? const Align(
                alignment: Alignment.topCenter,
                child: LinearProgressIndicator(
                  key: ValueKey('overview-loading'),
                  minHeight: 2,
                ),
              )
            : null,
      ),
      if (controller.overviewError != null && !controller.overviewLoading) ...[
        Card(
          child: ListTile(
            leading: const Icon(Icons.cloud_off_outlined),
            title: Text(controller.overviewError!),
            trailing: IconButton(
              key: const ValueKey('overview-retry'),
              tooltip: s.m606,
              onPressed: controller.loadAdminOverview,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (controller.overviewUnavailable) ...[
        Card(
          key: const ValueKey('overview-unavailable'),
          child: ListTile(
            leading: const Icon(Icons.insights_outlined),
            title: Text(s.overviewUnavailable),
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (overview == null) ...[
        // Without the figures of the server: what the app knows already.
        _CardGrid(minWidth: kpiWidth, children: [requests]),
        const SizedBox(height: 12),
        _CardGrid(minWidth: 320, children: [attention, transport]),
      ] else ...[
        _CardGrid(
          minWidth: kpiWidth,
          children: [
            _StaffKpi(today: overview.today),
            _HoursKpi(hours: overview.hours, period: period),
            _PayrollKpi(payroll: overview.payroll),
            requests,
          ],
        ),
        const SizedBox(height: 12),
        if (mobile) ...[
          attention,
          const SizedBox(height: 12),
          _StaffCard(today: overview.today, compact: true),
          const SizedBox(height: 12),
          _HoursCard(
            hours: overview.hours,
            compact: true,
            trailing: periodMenu,
          ),
          const SizedBox(height: 12),
          transport,
          const SizedBox(height: 12),
          _RequestsCard(requests: overview.requests, compact: true),
          const SizedBox(height: 12),
          _WorkplacesCard(workplaces: overview.workplaces, period: period),
          const SizedBox(height: 12),
          _OvertimeCard(people: overview.overtimeTop, period: period),
        ] else ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final hours = _HoursCard(hours: overview.hours);
              final staff = _StaffCard(today: overview.today);
              // Side by side where the chart keeps a readable width.
              if (constraints.maxWidth < 860) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [hours, const SizedBox(height: 12), staff],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 2, child: hours),
                    const SizedBox(width: 12),
                    Expanded(child: staff),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _CardGrid(
            minWidth: 320,
            children: [
              transport,
              _RequestsCard(requests: overview.requests),
              _WorkplacesCard(workplaces: overview.workplaces, period: period),
            ],
          ),
          const SizedBox(height: 12),
          _CardGrid(
            minWidth: 420,
            children: [
              attention,
              _OvertimeCard(people: overview.overtimeTop, period: period),
            ],
          ),
        ],
      ],
    ];
    final body = Column(
      key: const ValueKey('admin-overview'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: content,
    );
    if (mobile) {
      return RefreshIndicator(
        onRefresh: controller.refreshAdminData,
        child: PageLayout(
          title: s.overview,
          titleTrailing: widget.mobileHeaderAction,
          subtitle: MaterialLocalizations.of(
            context,
          ).formatFullDate(DateTime.now()),
          children: [body],
        ),
      );
    }
    return PageLayout(
      title: s.m1(controller.currentUser!.firstName),
      subtitle: s.m2,
      actions: [
        _PeriodSwitch(
          days: controller.overviewDays,
          labelOf: (days) => _periodLabel(s, days),
          onSelected: (days) => controller.loadAdminOverview(days: days),
          color: colors,
        ),
      ],
      children: [body],
    );
  }
}

// ----------------------------------------------------------------- text --

/// A whole number with its thousands set apart.
String _grouped(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ' ',
);

/// Minutes as whole hours, the way a total reads.
String _hours(S s, int minutes) =>
    s.overviewHours(_grouped((minutes / 60).round()));

/// A date of the period as a chart names it: `6.10`.
String _dayLabel(String date) {
  final day = DateTime.tryParse(date);
  return day == null
      ? date
      : '${day.day}.${day.month.toString().padLeft(2, '0')}';
}

int _percent(int part, int whole) =>
    whole <= 0 ? 0 : (part * 100 / whole).round();

// --------------------------------------------------------------- layout --

/// Cards in as many columns as fit, in rows as even as they can be; the
/// cards of a row are as tall as the tallest of them and fill its width.
class _CardGrid extends StatelessWidget {
  const _CardGrid({required this.minWidth, required this.children});

  final double minWidth;
  final List<Widget> children;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (children.isEmpty) return const SizedBox.shrink();
      final fit = ((constraints.maxWidth + _gap) / (minWidth + _gap))
          .floor()
          .clamp(1, children.length);
      final rows = (children.length / fit).ceil();
      final columns = (children.length / rows).ceil();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var start = 0; start < children.length; start += columns) ...[
            if (start > 0) const SizedBox(height: _gap),
            EqualHeightGrid(
              columns: children.skip(start).take(columns).length,
              spacing: _gap,
              children: children.skip(start).take(columns).toList(),
            ),
          ],
        ],
      );
    },
  );
}

/// A card of the overview: a heading with a few words beside it, then what
/// it shows.
class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.title,
    required this.children,
    this.aside,
    this.trailing,
  });

  final String title;

  /// A few words that say what the figures cover.
  final String? aside;

  /// Stands in the place of [aside] when the card has a control of its own.
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ] else if (aside != null) ...[
                  const SizedBox(width: 12),
                  // As wide as its words and no wider than a few of them:
                  // the heading has the rest of the line, and the words
                  // stand at its end.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.textScalerOf(context).scale(120),
                    ),
                    child: Text(
                      aside!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// A bar whose parts share its length by their size.
class _SplitBar extends StatelessWidget {
  const _SplitBar({required this.parts, this.height = 12});

  /// The size of every part and its colour; a part of no size is left out.
  final List<(int, Color)> parts;
  final double height;

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final part in parts)
        if (part.$1 > 0) part,
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: shown.isEmpty
            ? ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final part in shown)
                    Expanded(
                      flex: part.$1,
                      child: ColoredBox(color: part.$2),
                    ),
                ],
              ),
      ),
    );
  }
}

/// How much of something is there, as a line filled to its share.
class _Meter extends StatelessWidget {
  const _Meter({required this.value, required this.color, this.height = 6});

  /// From 0 to 1.
  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height),
    child: LinearProgressIndicator(
      value: value.isNaN ? 0 : value.clamp(0, 1).toDouble(),
      minHeight: height,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      color: color,
    ),
  );
}

/// A colour of a chart with what it stands for.
class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, this.value});

  final Color color;
  final String label;

  /// A figure at the end of the line; without it the entry is as short as
  /// its words.
  final String? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mark = Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: value == null
          ? theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            )
          : theme.textTheme.bodyMedium,
    );
    if (value == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          mark,
          const SizedBox(width: 6),
          Flexible(child: text),
        ],
      );
    }
    return Row(
      children: [
        mark,
        const SizedBox(width: 8),
        Expanded(child: text),
        const SizedBox(width: 8),
        Text(
          value!,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------- KPIs --

/// One of the leading figures: what it counts, the figure with a few words
/// beside it, and what explains it.
class _Kpi extends StatelessWidget {
  const _Kpi({
    super.key,
    required this.label,
    required this.value,
    this.aside,
    this.asideColor,
    this.body,
    this.note,
    this.onTap,
  });

  final String label;
  final String value;
  final String? aside;
  final Color? asideColor;
  final Widget? body;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: muted,
          ),
          const SizedBox(height: 4),
          // A long figure is scaled down rather than cut off.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              softWrap: false,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontSize: 28,
                height: 1.15,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (aside != null)
            Text(
              aside!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: asideColor == null
                  ? muted
                  : muted?.copyWith(
                      color: asideColor,
                      fontWeight: FontWeight.w600,
                    ),
            ),
          if (body != null) ...[const SizedBox(height: 8), body!],
          if (note != null) ...[
            const SizedBox(height: 6),
            Text(
              note!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: muted,
            ),
          ],
        ],
      ),
    );
    return Card(
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

class _StaffKpi extends StatelessWidget {
  const _StaffKpi({required this.today});

  final OverviewToday today;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return _Kpi(
      key: const ValueKey('overview-kpi-staff'),
      label: s.overviewOnShiftToday,
      value: '${today.working}',
      aside: s.overviewOfScheduled('${today.scheduled}'),
      body: _Meter(
        value: today.scheduled == 0 ? 0 : today.working / today.scheduled,
        color: Theme.of(context).colorScheme.primary,
      ),
      note: today.missing > 0 ? s.overviewMissing(today.missing) : null,
    );
  }
}

class _HoursKpi extends StatelessWidget {
  const _HoursKpi({required this.hours, required this.period});

  final OverviewHours hours;

  /// What the period is called.
  final String period;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return _Kpi(
      key: const ValueKey('overview-kpi-hours'),
      label: '${s.overviewWorked} · $period',
      value: _hours(s, hours.workedMinutes),
      aside: s.overviewOfScheduled(_hours(s, hours.plannedMinutes)),
      body: _Meter(
        value: hours.plannedMinutes == 0
            ? 0
            : hours.workedMinutes / hours.plannedMinutes,
        color: Theme.of(context).colorScheme.tertiary,
      ),
      note: [
        s.overviewPlanShare(
          _percent(hours.workedMinutes, hours.plannedMinutes),
        ),
        if (hours.overtimeMinutes > 0)
          s.overviewOvertimeHours(_hours(s, hours.overtimeMinutes)),
      ].join(' · '),
    );
  }
}

class _PayrollKpi extends StatelessWidget {
  const _PayrollKpi({required this.payroll});

  final OverviewPayroll payroll;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).languageCode;
    final month = DateTime.tryParse('${payroll.month}-01');
    final accrued = payroll.accruedMinor;
    // What is held back cannot be shown as a share of nothing.
    final payable = payroll.payableMinor < 0 ? 0 : payroll.payableMinor;
    return _Kpi(
      key: const ValueKey('overview-kpi-payroll'),
      label: s.overviewAccrued(
        month == null ? payroll.month : DateFormat.LLLL(locale).format(month),
      ),
      value: '${formatKc(accrued)} Kč',
      body: _SplitBar(
        height: 6,
        parts: [
          (payable, colors.primary),
          (payroll.advanceMinor, statusTone(context, handChangedColor)),
          (payroll.housingMinor, colors.outline),
          (payroll.deductionMinor, colors.error),
        ],
      ),
      note: accrued <= 0
          ? null
          : [
              s.overviewPayable(_percent(payable, accrued)),
              if (payroll.advanceMinor > 0)
                s.overviewAdvances(_percent(payroll.advanceMinor, accrued)),
              if (payroll.housingMinor > 0)
                s.overviewHousing(_percent(payroll.housingMinor, accrued)),
              if (payroll.deductionMinor > 0)
                s.overviewDeductions(_percent(payroll.deductionMinor, accrued)),
            ].join(' · '),
    );
  }
}

class _RequestsKpi extends StatelessWidget {
  const _RequestsKpi({
    required this.counts,
    required this.olderThanTwoDays,
    required this.onOpen,
  });

  final RequestCounts counts;
  final int olderThanTwoDays;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final kinds = [
      (s.advance, counts.advance),
      (s.tripColumnShift, counts.shift),
      (s.m218, counts.overtime),
      (s.sickLeave, counts.sickLeave),
    ];
    return _Kpi(
      key: const ValueKey('admin-open-requests'),
      label: s.overviewPendingRequests,
      value: '${counts.pending}',
      aside: olderThanTwoDays > 0
          ? s.overviewOlderThanTwoDays(olderThanTwoDays)
          : counts.pending == 0
          ? s.m9
          : s.m10,
      asideColor: olderThanTwoDays > 0
          ? statusTone(context, handChangedColor)
          : null,
      body: counts.pending == 0
          ? null
          : Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final kind in kinds)
                  if (kind.$2 > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${kind.$1} ${kind.$2}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
              ],
            ),
      onTap: onOpen,
    );
  }
}

// ------------------------------------------------------------- the hours --

/// The hours of the period: what was worked over what was on the schedule,
/// with overtime on top, a bar a day - or a week once the days are many.
class _HoursCard extends StatelessWidget {
  const _HoursCard({required this.hours, this.compact = false, this.trailing});

  final OverviewHours hours;

  /// On a phone: a lower chart without the scale beside it.
  final bool compact;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bars = hours.bars;
    final today = dateOnly(DateTime.now());
    // The day that fell furthest behind its schedule; today is still going.
    OverviewDay? weakest;
    for (final day in hours.daily) {
      if (day.plannedMinutes <= 0 || day.date == today) continue;
      if (weakest == null ||
          day.workedMinutes * weakest.plannedMinutes <
              weakest.workedMinutes * day.plannedMinutes) {
        weakest = day;
      }
    }
    final behind =
        weakest != null && weakest.workedMinutes < weakest.plannedMinutes;
    return _Section(
      key: const ValueKey('overview-hours'),
      title: hours.byWeek ? s.overviewHoursByWeek : s.overviewHoursByDay,
      trailing: trailing,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            _Legend(color: colors.primary, label: s.overviewLegendWorked),
            _Legend(
              color: colors.surfaceContainerHighest,
              label: s.overviewLegendPlanned,
            ),
            _Legend(color: _overtimeColor, label: s.overviewLegendOvertime),
          ],
        ),
        const SizedBox(height: 12),
        if (hours.plannedMinutes == 0 && hours.overtimeMinutes == 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Text(
              s.overviewNoData,
              key: const ValueKey('overview-hours-empty'),
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          )
        else
          _BarChart(
            bars: bars,
            height: compact ? 130 : 200,
            scale: !compact,
            worked: colors.primary,
            planned: colors.surfaceContainerHighest,
            overtime: _overtimeColor,
          ),
        if (behind) ...[
          const SizedBox(height: 10),
          Text(
            s.overviewWeakestDay(
              _dayLabel(weakest.date),
              _percent(weakest.workedMinutes, weakest.plannedMinutes),
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// Bars of hours side by side: the schedule as a wide pale bar, what was
/// worked as a narrower one in front of it, overtime on top of that.
class _BarChart extends StatelessWidget {
  const _BarChart({
    required this.bars,
    required this.height,
    required this.scale,
    required this.worked,
    required this.planned,
    required this.overtime,
  });

  final List<OverviewDay> bars;
  final double height;

  /// Shows the hours the lines of the chart stand for.
  final bool scale;
  final Color worked, planned, overtime;

  /// A round number of hours not below [hours], for the top of the chart:
  /// a few steps of 3, 6 or 15 times a power of ten, so the lines at a
  /// third and two thirds of it stand for round numbers as well.
  static int _ceiling(double hours) {
    for (var scale = 1; ; scale *= 10) {
      for (final base in const [3, 6, 15]) {
        final step = base * scale;
        if (hours <= step * 4) {
          final steps = (hours / step).ceil();
          return (steps < 1 ? 1 : steps) * step;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    var most = 0;
    for (final bar in bars) {
      final tall = bar.workedMinutes + bar.overtimeMinutes;
      most = [most, bar.plannedMinutes, tall].reduce((a, b) => a > b ? a : b);
    }
    final top = _ceiling(most / 60);
    double px(int minutes) => height * (minutes / 60) / top;
    final small = theme.textTheme.labelSmall?.copyWith(
      fontSize: 10.5,
      color: colors.onSurfaceVariant,
    );
    final gutter = scale ? MediaQuery.textScalerOf(context).scale(36) : 0.0;
    // A label for about every sixth of the bars, the last one among them.
    final every = (bars.length / 6).ceil().clamp(1, bars.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: height,
          child: Stack(
            children: [
              for (final part in const [1.0, 2 / 3, 1 / 3])
                Positioned(
                  left: 0,
                  right: 0,
                  top: height * (1 - part),
                  child: Row(
                    children: [
                      if (scale)
                        SizedBox(
                          width: gutter,
                          child: Text(
                            _grouped((top * part).round()),
                            maxLines: 1,
                            softWrap: false,
                            style: small,
                          ),
                        ),
                      Expanded(
                        child: Divider(
                          height: 1,
                          color: colors.outlineVariant.withValues(alpha: .6),
                        ),
                      ),
                    ],
                  ),
                ),
              Positioned.fill(
                left: gutter,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final bar in bars)
                      Expanded(
                        child: Tooltip(
                          message: [
                            _dayLabel(bar.date),
                            '${s.overviewLegendWorked} ${_hours(s, bar.workedMinutes)}',
                            '${s.overviewLegendPlanned} ${_hours(s, bar.plannedMinutes)}',
                            if (bar.overtimeMinutes > 0)
                              '${s.overviewLegendOvertime} ${_hours(s, bar.overtimeMinutes)}',
                          ].join(' · '),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: bars.length > 40 ? .5 : 1.5,
                            ),
                            child: Stack(
                              alignment: Alignment.bottomCenter,
                              children: [
                                Container(
                                  height: px(bar.plannedMinutes),
                                  decoration: BoxDecoration(
                                    color: planned,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(3),
                                    ),
                                  ),
                                ),
                                FractionallySizedBox(
                                  widthFactor: .56,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Container(
                                        height: px(bar.overtimeMinutes),
                                        decoration: BoxDecoration(
                                          color: overtime,
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                top: Radius.circular(2),
                                              ),
                                        ),
                                      ),
                                      Container(
                                        height: px(bar.workedMinutes),
                                        color: worked,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: colors.outlineVariant),
        const SizedBox(height: 4),
        Padding(
          padding: EdgeInsets.only(left: gutter),
          child: Row(
            children: [
              for (final (index, bar) in bars.indexed)
                Expanded(
                  child: SizedBox(
                    height: 14,
                    child: (bars.length - 1 - index) % every == 0
                        ? OverflowBox(
                            minWidth: 0,
                            maxWidth: 56,
                            child: Text(
                              _dayLabel(bar.date),
                              maxLines: 1,
                              softWrap: false,
                              textAlign: TextAlign.center,
                              style: small,
                            ),
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Lets the period of the figures be chosen where three buttons have room.
class _PeriodSwitch extends StatelessWidget {
  const _PeriodSwitch({
    required this.days,
    required this.labelOf,
    required this.onSelected,
    required this.color,
  });

  final int days;
  final String Function(int days) labelOf;
  final ValueChanged<int> onSelected;
  final ColorScheme color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: S.of(context).overviewPeriod,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: color.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final period in overviewPeriods)
              Semantics(
                selected: period == days,
                button: true,
                child: Material(
                  color: period == days ? color.surface : Colors.transparent,
                  elevation: period == days ? 1 : 0,
                  shadowColor: color.shadow.withValues(alpha: .4),
                  borderRadius: BorderRadius.circular(10),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('overview-period-$period'),
                    onTap: period == days ? null : () => onSelected(period),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 36),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        labelOf(period),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: period == days
                              ? color.onSurface
                              : color.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Lets the period of the figures be chosen from a menu, on a phone.
class _PeriodMenu extends StatelessWidget {
  const _PeriodMenu({
    required this.days,
    required this.label,
    required this.labelOf,
    required this.onSelected,
  });

  final int days;
  final String label;
  final String Function(int days) labelOf;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return PopupMenuButton<int>(
      key: const ValueKey('overview-period'),
      tooltip: S.of(context).overviewPeriod,
      initialValue: days,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final period in overviewPeriods)
          PopupMenuItem(
            key: ValueKey('overview-period-$period'),
            value: period,
            child: Text(labelOf(period)),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.fromLTRB(12, 0, 6, 0),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: theme.textTheme.labelLarge),
            const Icon(Icons.arrow_drop_down_rounded, size: 20),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ the staff --

/// Where the workers stand today, and how full each shift of today is.
class _StaffCard extends StatelessWidget {
  const _StaffCard({required this.today, this.compact = false});

  final OverviewToday today;

  /// On a phone: where the workers stand is told two to a line.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // Every line is there, people or not; somebody who did not come is a
    // line only when there is one. People on holiday are off as well.
    final parts = [
      (today.working, colors.primary, s.overviewAtWork),
      (today.sickLeave, _sickLeaveColor, s.sickLeave),
      if (today.noShow > 0) (today.noShow, colors.error, s.overviewNoShow),
      (today.off + today.vacation, colors.outlineVariant, s.m276),
    ];
    Widget line((int, Color, String) part) =>
        _Legend(color: part.$2, label: part.$3, value: '${part.$1}');
    // Two to a line where the words have room for it.
    final paired = compact && MediaQuery.textScalerOf(context).scale(1) <= 1.3;
    return _Section(
      key: const ValueKey('overview-staff'),
      title: s.overviewStaffToday,
      children: [
        _SplitBar(parts: [for (final part in parts) (part.$1, part.$2)]),
        const SizedBox(height: 12),
        if (paired)
          for (var first = 0; first < parts.length; first += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(child: line(parts[first])),
                  const SizedBox(width: 16),
                  Expanded(
                    child: first + 1 < parts.length
                        ? line(parts[first + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            )
        else
          for (final part in parts)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: line(part),
            ),
        if (today.shifts.isNotEmpty) ...[
          Divider(
            height: 18,
            color: colors.outlineVariant.withValues(alpha: .6),
          ),
          for (final shift in today.shifts)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${shift.name} ${shift.startTime}–${shift.endTime}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        s.overviewShiftLine(shift.working, shift.scheduled),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _Meter(
                    value: shift.scheduled == 0
                        ? 0
                        : shift.working / shift.scheduled,
                    color: colors.primary,
                    height: 5,
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

// -------------------------------------------------------- the transport --

/// The trips that leave today: where they stand, how full the fullest of
/// them are, and whether a commute needs a look.
class _TransportCard extends StatelessWidget {
  const _TransportCard({
    required this.trips,
    required this.issues,
    required this.onOpen,
  });

  final List<DriverAssignment> trips;

  /// Matters of the commute that need a look.
  final int issues;
  final VoidCallback onOpen;

  /// How many of the fullest trips are named.
  static const _shown = 4;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    int count(DriverAssignmentStatus status) =>
        trips.where((trip) => trip.status == status).length;
    const order = [
      DriverAssignmentStatus.completed,
      DriverAssignmentStatus.inProgress,
      DriverAssignmentStatus.scheduled,
      DriverAssignmentStatus.cancelled,
    ];
    double share(DriverAssignment trip) => trip.vehicleCapacity <= 0
        ? 0
        : trip.passengerCount / trip.vehicleCapacity;
    final fullest =
        trips
            .where((trip) => trip.status != DriverAssignmentStatus.cancelled)
            .toList()
          ..sort((a, b) => share(b).compareTo(share(a)));
    return _Section(
      key: const ValueKey('overview-transport'),
      title: s.overviewTransportToday,
      aside: s.tripCalendarTrips(trips.length),
      children: [
        if (trips.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(s.overviewNoTripsToday, style: muted),
          )
        else ...[
          _SplitBar(
            parts: [
              for (final status in order)
                (
                  count(status),
                  status == DriverAssignmentStatus.cancelled
                      ? tripStatusColor(status).withValues(alpha: .4)
                      : tripStatusColor(status),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 2,
            children: [
              for (final status in order)
                if (count(status) > 0)
                  Text('${status.label}: ${count(status)}', style: muted),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            s.overviewBusLoad,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          for (final trip in fullest.take(_shown))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  // As wide as the time itself: a fixed width let a wider
                  // font run it into the name. Tabular figures keep the
                  // rows in line.
                  Text(
                    trip.departureDateTime == null
                        ? '—'
                        : DateFormat('HH:mm').format(trip.departureDateTime!),
                    maxLines: 1,
                    softWrap: false,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          trip.routeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 3),
                        _Meter(
                          value: share(trip),
                          color: trip.passengerCount > trip.vehicleCapacity
                              ? colors.error
                              : colors.tertiary,
                          height: 5,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${trip.passengerCount} / ${trip.vehicleCapacity}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: trip.passengerCount > trip.vehicleCapacity
                          ? colors.error
                          : null,
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (issues > 0)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const ValueKey('overview-transport-issues'),
              onPressed: onOpen,
              style: TextButton.styleFrom(
                foregroundColor: colors.error,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(s.overviewTransportIssues(issues)),
            ),
          ),
      ],
    );
  }
}

// --------------------------------------------------------- the requests --

/// How many requests were made week by week, a colour a kind.
class _RequestsCard extends StatelessWidget {
  const _RequestsCard({required this.requests, this.compact = false});

  final OverviewRequests requests;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final kinds = [
      (_advanceRequestColor, s.advance, (OverviewWeek week) => week.advance),
      (
        _shiftRequestColor,
        s.tripColumnShift,
        (OverviewWeek week) => week.shift,
      ),
      (_overtimeColor, s.m218, (OverviewWeek week) => week.overtime),
      (_sickLeaveColor, s.sickLeave, (OverviewWeek week) => week.sickLeave),
    ];
    final height = compact ? 96.0 : 150.0;
    var most = 1;
    for (final week in requests.weekly) {
      if (week.total > most) most = week.total;
    }
    final small = theme.textTheme.labelSmall?.copyWith(
      fontSize: 10.5,
      color: colors.onSurfaceVariant,
    );
    final approved = requests.approvedPercent;
    return _Section(
      key: const ValueKey('overview-requests'),
      title: s.overviewRequestsByWeek,
      aside: s.overviewWeeksCount(requests.weekly.length),
      children: [
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final week in requests.weekly)
                Expanded(
                  child: Tooltip(
                    message: [
                      _dayLabel(week.weekStart),
                      for (final kind in kinds)
                        if (kind.$3(week) > 0) '${kind.$2} ${kind.$3(week)}',
                    ].join(' · '),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          // The first kind stands at the bottom.
                          children: [
                            for (final kind in kinds.reversed)
                              Container(
                                height: height * kind.$3(week) / most,
                                color: kind.$1,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Divider(height: 1, color: colors.outlineVariant),
        const SizedBox(height: 4),
        Row(
          children: [
            for (final week in requests.weekly)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(_dayLabel(week.weekStart), style: small),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            for (final kind in kinds) _Legend(color: kind.$1, label: kind.$2),
          ],
        ),
        if (approved != null) ...[
          const SizedBox(height: 8),
          Text(
            s.overviewApproved(approved),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------- workplaces, overtime --

/// One line of a list of figures: a name, what it amounts to, and a bar of
/// its share of the largest.
class _ShareLine extends StatelessWidget {
  const _ShareLine({
    required this.name,
    required this.value,
    required this.share,
    required this.color,
  });

  final String name, value;
  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * .62,
                  ),
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          _Meter(value: share, color: color, height: 8),
        ],
      ),
    );
  }
}

class _WorkplacesCard extends StatelessWidget {
  const _WorkplacesCard({required this.workplaces, required this.period});

  final List<OverviewWorkplace> workplaces;
  final String period;

  /// How many workplaces are named, the busiest first.
  static const _shown = 6;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    var most = 1;
    for (final place in workplaces) {
      if (place.workedMinutes > most) most = place.workedMinutes;
    }
    return _Section(
      key: const ValueKey('overview-workplaces'),
      title: s.overviewByWorkplace,
      aside: period,
      children: [
        if (workplaces.isEmpty)
          Text(
            s.overviewNoData,
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
        for (final place in workplaces.take(_shown))
          _ShareLine(
            name: place.name ?? s.overviewNoWorkplace,
            value: s.overviewWorkplaceLine(
              place.people,
              _hours(s, place.workedMinutes),
            ),
            share: place.workedMinutes / most,
            color: colors.tertiary,
          ),
      ],
    );
  }
}

class _OvertimeCard extends StatelessWidget {
  const _OvertimeCard({required this.people, required this.period});

  final List<OverviewOvertime> people;
  final String period;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    final most = people.isEmpty ? 1 : people.first.minutes;
    return _Section(
      key: const ValueKey('overview-overtime'),
      title: s.overviewOvertimeTop,
      aside: period,
      children: [
        if (people.isEmpty)
          Text(
            s.overviewNoOvertime,
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
        for (final person in people)
          _ShareLine(
            name: person.fullName,
            value: formatWorkedMinutes(person.minutes),
            share: most <= 0 ? 0 : person.minutes / most,
            color: _overtimeColor,
          ),
      ],
    );
  }
}

// -------------------------------------------------------- the attention --

/// What needs a look, each line leading to the page it is dealt with on.
class _AttentionCard extends StatelessWidget {
  const _AttentionCard({
    required this.controller,
    required this.overview,
    required this.onRequests,
    required this.onTransport,
    required this.onShifts,
  });

  final AppController controller;
  final AdminOverview? overview;
  final VoidCallback onRequests, onTransport, onShifts;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pending = controller.requestCounts.pending;
    final old = overview?.requests.olderThanTwoDays ?? 0;
    final issues = transportIssueCount(controller.transportIssues);
    final withoutStop = workersWithoutStop(controller.transportIssues);
    final noShows = overview?.today.noShow ?? 0;
    final items = [
      if (pending > 0)
        (
          id: 'requests',
          count: pending,
          title: s.overviewWaitingRequests,
          note: old > 0 ? s.overviewOlderThanTwoDays(old) : null,
          urgent: false,
          onTap: onRequests,
        ),
      if (issues > 0)
        (
          id: 'transport',
          count: issues,
          title: s.overviewCommuteIssues,
          note: null,
          urgent: true,
          onTap: onTransport,
        ),
      if (withoutStop > 0)
        (
          id: 'stops',
          count: withoutStop,
          title: s.overviewWithoutStop,
          note: s.overviewWithoutStopNote,
          urgent: false,
          onTap: onTransport,
        ),
      if (noShows > 0)
        (
          id: 'no-shows',
          count: noShows,
          title: s.overviewNoShowsToday,
          note: null,
          urgent: true,
          onTap: onShifts,
        ),
    ];
    final amber = statusTone(context, handChangedColor);
    return Card(
      key: const ValueKey('overview-attention'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.m11, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 6, 10, 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      color: colors.tertiary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.overviewAllClear,
                        key: const ValueKey('overview-all-clear'),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            for (final item in items) ...[
              Divider(
                height: 1,
                color: colors.outlineVariant.withValues(alpha: .6),
              ),
              InkWell(
                key: ValueKey('overview-attention-${item.id}'),
                onTap: item.onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 6, 4, 6),
                    child: Row(
                      children: [
                        Container(
                          constraints: const BoxConstraints(minWidth: 30),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (item.urgent ? colors.error : handChangedColor)
                                    .withValues(alpha: .13),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${item.count}',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: item.urgent ? colors.error : amber,
                              fontWeight: FontWeight.w700,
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
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (item.note case final note?)
                                Text(
                                  note,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colors.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
