import 'package:flutter/foundation.dart';

/// Whether this is the application installed on a phone or a tablet, and
/// not a page in a browser or a program on a desktop: it has the keyboard of
/// the screen, can be turned, and may go on working in the background.
bool get isMobileApp =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);
