class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.entityId,
    required this.createdAt,
    this.readAt,
    this.subject,
    this.message,
    this.payload = const {},
  });
  final String id;
  final String kind;
  final String entityId;
  final DateTime createdAt;
  final DateTime? readAt;
  final String? subject;
  final String? message;
  final Map<String, dynamic> payload;
  bool get unread => readAt == null;
  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'].toString(),
        kind: json['kind'] as String,
        entityId: json['entityId'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        subject: json['subject'] as String?,
        message: json['message'] as String?,
        payload: Map<String, dynamic>.from(json['payload'] as Map? ?? {}),
        readAt: json['readAt'] == null
            ? null
            : DateTime.parse(json['readAt'] as String),
      );
  AppNotification asRead() => AppNotification(
    id: id,
    kind: kind,
    entityId: entityId,
    createdAt: createdAt,
    readAt: readAt ?? DateTime.now(),
    subject: subject,
    message: message,
    payload: payload,
  );
}

class NotificationFeed {
  const NotificationFeed({
    this.items = const [],
    this.unreadCount = 0,
    this.watermark,
    this.nextBefore,
  });
  final List<AppNotification> items;
  final int unreadCount;
  final String? watermark;
  final String? nextBefore;
  factory NotificationFeed.fromJson(Map<String, dynamic> json) =>
      NotificationFeed(
        items: (json['items'] as List)
            .map(
              (item) => AppNotification.fromJson(item as Map<String, dynamic>),
            )
            .toList(),
        unreadCount: json['unreadCount'] as int,
        watermark: json['watermark'] as String?,
        nextBefore: json['nextBefore'] as String?,
      );
}

abstract interface class NotificationsRepository {
  Future<NotificationFeed> getNotifications(String token, {String? before});
  Future<void> readNotification(String token, String id);
  Future<void> readAllNotifications(String token, String throughId);
  Future<void> clearNotifications(String token, String throughId);
}
