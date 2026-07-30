/// One row of the owner's in-app inbox (`user/notifications`).
///
/// Records are bilingual: the backend stores both languages side by side and
/// leaves the choice to the client. The body field is `message`, not `body`.
class OwnerNotification {
  const OwnerNotification({
    required this.id,
    required this.type,
    this.title,
    this.titleAr,
    this.message,
    this.messageAr,
    this.isRead = false,
    this.metadata = const {},
    this.createdAt,
    this.readAt,
  });

  final int id;

  /// One of `subscription_created`, `subscription_expiring_5d`,
  /// `subscription_expiring_1d`, `downgraded_to_free`. Anything else is
  /// rendered generically rather than dropped.
  final String type;

  final String? title;
  final String? titleAr;
  final String? message;
  final String? messageAr;
  final bool isRead;
  final Map<String, dynamic> metadata;
  final DateTime? createdAt;
  final DateTime? readAt;

  String titleFor(String locale) =>
      _pick(locale == 'ar' ? titleAr : title, locale == 'ar' ? title : titleAr);

  String messageFor(String locale) => _pick(
    locale == 'ar' ? messageAr : message,
    locale == 'ar' ? message : messageAr,
  );

  OwnerNotification copyWith({bool? isRead, DateTime? readAt}) {
    return OwnerNotification(
      id: id,
      type: type,
      title: title,
      titleAr: titleAr,
      message: message,
      messageAr: messageAr,
      isRead: isRead ?? this.isRead,
      metadata: metadata,
      createdAt: createdAt,
      readAt: readAt ?? this.readAt,
    );
  }

  static String _pick(String? preferred, String? fallback) {
    final first = preferred?.trim();
    if (first != null && first.isNotEmpty) return first;
    return fallback?.trim() ?? '';
  }

  static OwnerNotification? fromJson(Map<String, dynamic> json) {
    final id = int.tryParse(json['id']?.toString() ?? '') ?? 0;
    if (id <= 0) return null;
    final metadata = json['metadata'];
    return OwnerNotification(
      id: id,
      type: json['type']?.toString().trim() ?? '',
      title: json['title']?.toString(),
      titleAr: json['titleAr']?.toString(),
      message: json['message']?.toString(),
      messageAr: json['messageAr']?.toString(),
      isRead: json['isRead'] == true || json['isRead'] == 1,
      metadata: metadata is Map
          ? Map<String, dynamic>.from(metadata)
          : const {},
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '')
          ?.toLocal(),
      readAt: DateTime.tryParse(json['readAt']?.toString() ?? '')?.toLocal(),
    );
  }
}

/// The inbox as the backend returns it: a capped list plus the true unread
/// count, which can exceed the number of rows in [notifications].
class OwnerNotificationInbox {
  const OwnerNotificationInbox({
    this.notifications = const [],
    this.unreadCount = 0,
  });

  final List<OwnerNotification> notifications;
  final int unreadCount;
}
