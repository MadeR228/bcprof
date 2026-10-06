import 'dart:async';

import 'transport_models.dart';

/// Keeps what was read from the server under the question that was asked,
/// so that the same question is not asked again while its answer is current.
///
/// The same question asked twice at once is one request. Nothing expires by
/// itself: whoever changes the data marks what it touched as stale with
/// [markStale], and a stale answer is read again the next time it is wanted.
/// After [clear] - another account has signed in - answers still on their
/// way are dropped.
class AnswerCache<K, V> {
  final _kept = <K, _Kept<V>>{};
  final _pending = <K, Future<V>>{};
  int _epoch = 0;
  int _staleness = 0;

  /// The kept answer to [key], current or stale; null when there is none.
  V? peek(K key) => _kept[key]?.value;

  /// Whether the kept answer to [key] can be shown without asking again.
  bool isCurrent(K key) => _kept[key]?.stale == false;

  /// The answer to [key]: the kept one while it is current, otherwise what
  /// [load] brings. [refresh] asks again whatever is kept.
  Future<V> read(K key, Future<V> Function() load, {bool refresh = false}) {
    final kept = _kept[key];
    if (!refresh && kept != null && !kept.stale) {
      return Future<V>.value(kept.value);
    }
    final pending = _pending[key];
    if (pending != null) return pending;
    final epoch = _epoch;
    final staleness = _staleness;
    late final Future<V> request;
    request = load()
        .then((value) {
          // Marked stale while it was on its way: it may be older than the
          // change, so it is shown but read again when next wanted.
          if (epoch == _epoch) {
            _kept[key] = _Kept(value, stale: staleness != _staleness);
          }
          return value;
        })
        .whenComplete(() {
          if (identical(_pending[key], request)) _pending.remove(key);
        });
    _pending[key] = request;
    return request;
  }

  /// Replaces every kept answer by what [change] makes of it; null leaves
  /// the answer as it is. Whether an answer is stale does not change.
  void update(V? Function(K key, V value) change) {
    for (final entry in _kept.entries.toList()) {
      final changed = change(entry.key, entry.value.value);
      if (changed != null) {
        _kept[entry.key] = _Kept(changed, stale: entry.value.stale);
      }
    }
  }

  /// Marks the answers [where] chooses - all of them when omitted - as
  /// stale: they are read again the next time they are wanted.
  void markStale([bool Function(K key)? where]) {
    _staleness += 1;
    for (final entry in _kept.entries) {
      if (where == null || where(entry.key)) entry.value.stale = true;
    }
  }

  /// Forgets everything; answers still on their way are dropped.
  void clear() {
    _epoch += 1;
    _kept.clear();
    _pending.clear();
  }
}

class _Kept<V> {
  _Kept(this.value, {this.stale = false});

  final V value;
  bool stale;
}

/// Which trips of one date are asked for, and by which account.
class TripDayKey {
  const TripDayKey({
    required this.account,
    required this.date,
    this.scope,
    this.driverUserId,
  });

  /// The account the answer belongs to.
  final String account;

  /// The day the trips leave on, `YYYY-MM-DD`.
  final String date;

  /// Only the days of one standing trip or one commute by schedule.
  final TripScope? scope;

  /// Only the trips of one driver.
  final String? driverUserId;

  @override
  bool operator ==(Object other) =>
      other is TripDayKey &&
      other.account == account &&
      other.date == date &&
      other.scope == scope &&
      other.driverUserId == driverUserId;

  @override
  int get hashCode => Object.hash(account, date, scope, driverUserId);
}

/// Which days of a standing trip's calendar are asked for.
class TripCalendarKey {
  const TripCalendarKey({
    required this.account,
    required this.scope,
    required this.from,
    required this.to,
  });

  final String account;
  final TripScope scope;
  final String from;
  final String to;

  @override
  bool operator ==(Object other) =>
      other is TripCalendarKey &&
      other.account == account &&
      other.scope == scope &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(account, scope, from, to);
}
