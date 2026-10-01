import 'notification_models.dart';

/// Delivery is optional: denying OS permission never disables the server inbox.
abstract class NotificationDevice {
  void Function(String userId)? onTap;
  String? pendingTapUserId;
  Future<void> initialize() async {}
  Future<bool> requestPermission() async => false;
  Future<bool> isAllowed() async => false;
  Future<String?> readCursor(String userId) async => null;
  Future<void> writeCursor(String userId, String id) async {}
  Future<void> show(
    String userId,
    AppNotification item,
    String title,
    String body,
  ) async {}
  Future<void> clear() async {}
}

class NoopNotificationDevice extends NotificationDevice {}
