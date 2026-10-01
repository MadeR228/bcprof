import 'dart:math';

/// 128 random bits. Byte-sized bounds work on both Dart VM and JavaScript;
/// `1 << 32` becomes zero in JavaScript and breaks Random.nextInt.
String newAnnouncementRequestId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
