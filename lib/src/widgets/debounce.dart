import 'dart:async';

import 'package:flutter/foundation.dart';

/// Runs only the latest action once typing has paused for [delay], so a
/// search field asks the server once per word instead of once per letter.
class Debounce {
  Debounce(this.delay);

  /// Zero runs every action at once.
  final Duration delay;
  Timer? _timer;

  void run(VoidCallback action) {
    _timer?.cancel();
    if (delay == Duration.zero) {
      action();
    } else {
      _timer = Timer(delay, action);
    }
  }

  void cancel() => _timer?.cancel();
}
