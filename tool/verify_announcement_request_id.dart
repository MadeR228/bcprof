import 'package:bcprof/src/notifications/announcement_request_id.dart';

void main() {
  // Run both on Dart VM and compiled JavaScript: the failure is web-specific.
  final ids = <String>{};
  for (var i = 0; i < 1000; i++) {
    final id = newAnnouncementRequestId();
    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(id) || !ids.add(id)) {
      throw StateError('Invalid or repeated announcement request ID');
    }
  }
  // CLI verification output, also used when the script runs as JavaScript.
  // ignore: avoid_print
  print('PASS: announcement request ID');
}
