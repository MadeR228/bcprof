import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';
import '../models/models.dart';

String paymentMonthLabel(BuildContext context, String month) =>
    MaterialLocalizations.of(
      context,
    ).formatMonthYear(DateTime.parse('$month-01'));

Future<DateTime?> showPaymentMonthPicker(
  BuildContext context, {
  required DateTime initialMonth,
  required DateTime firstMonth,
  DateTime? lastMonth,
  String? title,
}) async {
  var year = initialMonth.year;
  return showDialog<DateTime>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(title ?? S.of(context).overtimePaymentMonth),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: S.of(context).m224,
                      onPressed: year > firstMonth.year
                          ? () => setState(() => year--)
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        '$year',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: S.of(context).m225,
                      onPressed: year < (lastMonth?.year ?? 2200)
                          ? () => setState(() => year++)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                for (var row = 0; row < 6; row++)
                  Row(
                    children: [
                      for (var column = 0; column < 2; column++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: OutlinedButton(
                              key: ValueKey(
                                'payment-month-$year-${row * 2 + column + 1}',
                              ),
                              onPressed:
                                  DateTime(year, row * 2 + column + 1).isBefore(
                                        DateTime(
                                          firstMonth.year,
                                          firstMonth.month,
                                        ),
                                      ) ||
                                      (lastMonth != null &&
                                          DateTime(
                                            year,
                                            row * 2 + column + 1,
                                          ).isAfter(
                                            DateTime(
                                              lastMonth.year,
                                              lastMonth.month,
                                            ),
                                          ))
                                  ? null
                                  : () => Navigator.pop(
                                      dialogContext,
                                      DateTime(year, row * 2 + column + 1),
                                    ),
                              child: Text(
                                MaterialLocalizations.of(
                                  context,
                                ).formatMonthYear(
                                  DateTime(year, row * 2 + column + 1),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context).m62),
          ),
        ],
      ),
    ),
  );
}

class DeferredOvertimeCard extends StatelessWidget {
  const DeferredOvertimeCard({super.key, required this.items});
  final List<DeferredOvertime> items;
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final s = S.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.savings_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.overtimeDeferredTitle,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              s.overtimeDeferredHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.overtimePaymentLabel(
                        paymentMonthLabel(context, item.paymentMonth),
                      ),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    Text(
                      '${formatKc(item.summary.workerGrossIncomeMinor)} Kč · ${formatWorkedMinutes(item.summary.minutes)}',
                    ),
                    if (item.summary.agencyGrossIncomeMinor != null)
                      Text(
                        '${s.m295}: ${formatKc(item.summary.agencyGrossIncomeMinor!)} Kč',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Employee screens show one payment date per month for the current workplace.
/// A workplace-specific date takes precedence over the common default.
List<SalaryPaymentDate> currentWorkplacePaymentDates(
  Iterable<SalaryPaymentDate> dates,
  String? workplaceId,
) {
  final byMonth = <String, SalaryPaymentDate>{};
  for (final date in dates) {
    if (workplaceId != null && date.workplaceId == workplaceId) {
      byMonth[date.salaryMonth] = date;
    } else if (date.workplaceId == null) {
      byMonth.putIfAbsent(date.salaryMonth, () => date);
    }
  }
  return byMonth.values.toList(growable: false);
}

class SalaryPaymentDatesCard extends StatelessWidget {
  const SalaryPaymentDatesCard({
    super.key,
    required this.dates,
    this.currentWorkplaceId,
    this.today,
  });
  final List<SalaryPaymentDate> dates;
  final String? currentWorkplaceId;
  final DateTime? today;
  @override
  Widget build(BuildContext context) {
    final currentDates = currentWorkplacePaymentDates(
      dates,
      currentWorkplaceId,
    );
    final next = nextSalaryPayment(currentDates, today ?? DateTime.now());
    return next == null
        ? const SizedBox.shrink()
        : Card(
            child: ListTile(
              leading: const Icon(Icons.event_available_outlined),
              title: Text(
                S
                    .of(context)
                    .salaryPaymentFor(
                      paymentMonthLabel(context, next.salaryMonth),
                    ),
              ),
              subtitle: Text(
                '${next.workplaceName == null ? '' : '${next.workplaceName} · '}${S.of(context).overtimePaymentLabel(MaterialLocalizations.of(context).formatMediumDate(DateTime.parse(next.paymentOn)))}',
              ),
            ),
          );
  }
}

/// The previous salary month remains visible through its scheduled payday.
/// This is a calendar display rule, not proof of an actual bank transfer.
SalaryPaymentDate? nextSalaryPayment(
  List<SalaryPaymentDate> dates,
  DateTime today,
) {
  final upcoming =
      dates
          .where((date) => date.paymentOn.compareTo(dateOnly(today)) >= 0)
          .toList()
        ..sort((a, b) {
          final order = a.paymentOn.compareTo(b.paymentOn);
          return order != 0 ? order : a.salaryMonth.compareTo(b.salaryMonth);
        });
  return upcoming.firstOrNull;
}
