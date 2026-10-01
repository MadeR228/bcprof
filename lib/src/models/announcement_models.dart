class AnnouncementAudience {
  const AnnouncementAudience({
    required this.mode,
    this.workplaceId,
    this.shiftTypeId,
    this.date,
    this.userIds = const [],
  });
  final String mode;
  final String? workplaceId, shiftTypeId, date;
  final List<String> userIds;
  Map<String, dynamic> toJson() => {
    'mode': mode,
    if (workplaceId != null) 'workplaceId': workplaceId,
    if (shiftTypeId != null) 'shiftTypeId': shiftTypeId,
    if (date != null) 'date': date,
    if (userIds.isNotEmpty) 'userIds': userIds,
  };
}

class AnnouncementRecipient {
  const AnnouncementRecipient({
    required this.id,
    required this.fullName,
    required this.login,
    this.workplaceName,
  });
  final String id, fullName, login;
  final String? workplaceName;
  factory AnnouncementRecipient.fromJson(Map<String, dynamic> json) =>
      AnnouncementRecipient(
        id: json['id'] as String,
        fullName: json['fullName'] as String,
        login: json['login'] as String,
        workplaceName: json['workplaceName'] as String?,
      );
}

class AnnouncementPreview {
  const AnnouncementPreview({
    required this.items,
    required this.recipientRevision,
  });
  final List<AnnouncementRecipient> items;
  final String recipientRevision;
  factory AnnouncementPreview.fromJson(Map<String, dynamic> json) =>
      AnnouncementPreview(
        items: (json['items'] as List)
            .map(
              (item) => AnnouncementRecipient.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList(),
        recipientRevision: json['recipientRevision'] as String,
      );
}

class AdminAnnouncement {
  const AdminAnnouncement({
    required this.id,
    required this.message,
    required this.recipientCount,
    required this.createdAt,
    this.senderName,
  });
  final String id, message;
  final int recipientCount;
  final DateTime createdAt;
  final String? senderName;
  factory AdminAnnouncement.fromJson(Map<String, dynamic> json) =>
      AdminAnnouncement(
        id: json['id'] as String,
        message: json['message'] as String,
        recipientCount: json['recipientCount'] as int,
        createdAt: DateTime.parse(json['createdAt'] as String),
        senderName: json['senderName'] as String?,
      );
}
