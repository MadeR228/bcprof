import 'package:flutter/foundation.dart';

import '../../app_controller.dart';
import '../../models/user_list.dart';
import '../debounce.dart';

/// Finds the accounts a typed text refers to, on the server.
///
/// A report that is already on screen names its people but knows nothing
/// else about them. With this it can still be narrowed by a login, a phone
/// or a workplace without the page holding every account in memory: the
/// report keeps the rows whose person is among [ids].
class AccountMatcher {
  AccountMatcher(this.controller, {required this.onChanged});

  final AppController controller;

  /// Called when [ids] changed for the text searched last.
  final VoidCallback onChanged;
  late final _debounce = Debounce(controller.searchDelay);
  int _generation = 0;

  /// The accounts matching the text given to [search] last.
  Set<String> ids = const {};

  void search(String text) {
    final generation = ++_generation;
    if (text.trim().isEmpty) {
      _debounce.cancel();
      ids = const {};
      return;
    }
    _debounce.run(() async {
      final found = await controller.findUsers(
        text,
        // A report also lists people who have left since.
        active: null,
        limit: maxPeoplePageSize,
      );
      // An answer to an older text must not replace a newer one.
      if (generation != _generation) return;
      ids = {for (final user in found.items) user.id};
      onChanged();
    });
  }

  void dispose() {
    _generation += 1;
    _debounce.cancel();
  }
}
