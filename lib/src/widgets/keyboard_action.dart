import 'package:flutter/services.dart';

import '../platform.dart';

/// The key a field of several lines shows on the keyboard of a phone:
/// «Готово», which closes the keyboard, in place of the one that starts a new
/// line - that keyboard has no other way to go away and covers the buttons
/// under the field. With a real keyboard, in a browser or on a desktop,
/// Enter goes on starting a new line.
TextInputAction? get multilineInputAction =>
    isMobileApp ? TextInputAction.done : null;

/// Goes with [multilineInputAction]: a keyboard told that the field has
/// several lines may keep its new-line key whatever action is asked for.
TextInputType? get multilineKeyboardType =>
    isMobileApp ? TextInputType.text : null;
