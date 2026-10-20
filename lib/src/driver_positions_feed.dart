import 'package:flutter/foundation.dart';

import 'models/models.dart';

/// The buses on the map, kept apart from the rest of the application: a
/// position that changes rebuilds the map that listens here and nothing
/// else.
class DriverPositionsFeed extends ChangeNotifier {
  final _items = <String, DriverLocation>{};
  List<DriverLocation> _sorted = const [];

  /// How old a position may be and still be shown, in seconds.
  int freshnessSeconds = 300;

  /// Whether the buses have been heard of at least once since the map
  /// opened.
  bool loaded = false;
  bool loading = false;

  /// Why the buses could not be read; null when they could.
  String? error;

  /// The buses, by the name of their driver.
  List<DriverLocation> get items => _sorted;

  /// Replaces every bus with [items]: what the server says the map shows.
  void replaceAll(Iterable<DriverLocation> items, {int? freshnessSeconds}) {
    _items
      ..clear()
      ..addEntries(items.map((item) => MapEntry(item.driverId, item)));
    if (freshnessSeconds != null && freshnessSeconds > 0) {
      this.freshnessSeconds = freshnessSeconds;
    }
    loaded = true;
    loading = false;
    error = null;
    _changed();
  }

  /// Applies the changes of some buses and removes the ones that left.
  /// Answers false when a change names a bus that is not known here and
  /// says too little to show it: the whole map should be asked for again.
  bool apply(List<Map<String, dynamic>> changes, List<String> removed) {
    var complete = true;
    for (final change in changes) {
      final driverId = '${change['driverId'] ?? ''}';
      if (driverId.isEmpty) continue;
      final known = _items[driverId];
      if (known != null) {
        _items[driverId] = known.mergedWith(change);
      } else if (change.containsKey('driverName')) {
        _items[driverId] = DriverLocation.fromJson(change);
      } else {
        complete = false;
      }
    }
    for (final driverId in removed) {
      _items.remove(driverId);
    }
    if (changes.isNotEmpty || removed.isNotEmpty) _changed();
    return complete;
  }

  void clear() {
    if (_items.isEmpty && !loaded && error == null && !loading) return;
    _items.clear();
    loaded = false;
    loading = false;
    error = null;
    _changed();
  }

  void setLoading(bool value) {
    if (loading == value) return;
    loading = value;
    notifyListeners();
  }

  void setError(String? value) {
    if (error == value) return;
    error = value;
    notifyListeners();
  }

  void _changed() {
    _sorted = _items.values.toList(growable: false)
      ..sort(
        (a, b) => a.displayName.compareTo(b.displayName) != 0
            ? a.displayName.compareTo(b.displayName)
            : a.driverId.compareTo(b.driverId),
      );
    notifyListeners();
  }
}
