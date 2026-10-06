/// The smallest advance that can be requested: 2 000 Kč, in hellers.
const minAdvanceMinor = 200000;

/// The most that can be taken as advances from one month's salary: 10 000 Kč.
const maxAdvanceMinor = 1000000;

/// Advances are whole thousands of crowns.
const advanceStepMinor = 100000;

/// Why an advance cannot be requested; values are the API error codes.
enum AdvanceProblem {
  notRound('advance_not_round'),
  belowMinimum('advance_below_minimum'),
  aboveMaximum('advance_above_maximum'),
  notEarned('advance_not_earned'),
  limitReached('advance_limit_reached'),
  exceedsEarned('advance_exceeds_earned');

  const AdvanceProblem(this.code);
  final String code;
}

/// `YYYY-MM` of the month before [month].
String previousSalaryMonth(String month) {
  final year = int.parse(month.substring(0, 4));
  final index = int.parse(month.substring(5, 7));
  final previous = index == 1 ? (year - 1, 12) : (year, index - 1);
  return '${previous.$1.toString().padLeft(4, '0')}-${previous.$2.toString().padLeft(2, '0')}';
}

/// The salaries (`YYYY-MM`) an advance can be taken from on [today]
/// (`YYYY-MM-DD`), the older first. Last month's salary is earned in full and
/// still owed until the day it is paid, so until then an advance comes out
/// of it; this month's is always there with what has been earned so far.
/// While no payment day is set for last month, nothing says it is unpaid.
List<String> advanceSalaryMonths(String today, String? previousPaymentOn) {
  final current = today.substring(0, 7);
  return previousPaymentOn != null && today.compareTo(previousPaymentOn) < 0
      ? [previousSalaryMonth(current), current]
      : [current];
}

/// Picks the salary the next advance is taken from: the oldest of
/// [candidates] that still has the minimum to give. When none has, it is the
/// newest, whose balance then tells why nothing can be requested.
AdvanceBalance openAdvanceSalary(List<AdvanceBalance> candidates) =>
    candidates.where((balance) => balance.closedBy == null).firstOrNull ??
    candidates.last;

/// A worker's figures for the salary of one month, in hellers. Mirrors
/// `server/src/advance.ts`.
class AdvanceBalance {
  const AdvanceBalance({
    required this.payableMinor,
    this.approvedMinor = 0,
    this.pendingMinor = 0,
    this.salaryMonth,
    this.paymentOn,
  });

  /// Earned and payable; approved advances are already deducted from it.
  final int payableMinor;

  /// Advances approved from this salary.
  final int approvedMinor;

  /// Requests for this salary that still wait for a decision.
  final int pendingMinor;

  /// The month whose salary this is, `YYYY-MM`; the current month when the
  /// figures were counted here rather than by the server.
  final String? salaryMonth;

  /// The day this salary is paid, `YYYY-MM-DD`, when it is last month's and
  /// still unpaid: until then advances are taken from it.
  final String? paymentOn;

  factory AdvanceBalance.fromJson(Map<String, dynamic> json) => AdvanceBalance(
    payableMinor: (json['payableMinor'] as num?)?.toInt() ?? 0,
    approvedMinor: (json['approvedMinor'] as num?)?.toInt() ?? 0,
    pendingMinor: (json['pendingMinor'] as num?)?.toInt() ?? 0,
    salaryMonth: json['salaryMonth'] as String?,
    paymentOn: json['paymentOn'] as String?,
  );

  /// What is earned and not yet asked for.
  int get earnedLeftMinor => payableMinor - pendingMinor;

  /// What is left of the limit of this salary.
  int get limitLeftMinor => maxAdvanceMinor - approvedMinor - pendingMinor;

  /// What can still be requested from this salary: within what is earned
  /// and within its limit.
  int get availableMinor {
    final available = earnedLeftMinor < limitLeftMinor
        ? earnedLeftMinor
        : limitLeftMinor;
    return available < 0 ? 0 : available;
  }

  /// The largest whole-thousand amount that can be requested.
  int get availableRoundMinor =>
      availableMinor - availableMinor % advanceStepMinor;

  /// Why nothing can be requested at all, or null when something can.
  AdvanceProblem? get closedBy {
    if (earnedLeftMinor < minAdvanceMinor) return AdvanceProblem.notEarned;
    if (limitLeftMinor < minAdvanceMinor) return AdvanceProblem.limitReached;
    return null;
  }

  /// Why [amountMinor] cannot be requested, or null when it can.
  AdvanceProblem? problemFor(int amountMinor) {
    if (amountMinor % advanceStepMinor != 0) return AdvanceProblem.notRound;
    if (amountMinor < minAdvanceMinor) return AdvanceProblem.belowMinimum;
    if (amountMinor > maxAdvanceMinor) return AdvanceProblem.aboveMaximum;
    if (closedBy case final closed?) return closed;
    if (amountMinor > availableMinor) return AdvanceProblem.exceedsEarned;
    return null;
  }
}
