enum NotificationType {
  newExpense,
  expenseUpdated,
  settlementReminder,
  memberJoined,
  monthlySummary;

  String get label {
    switch (this) {
      case NotificationType.newExpense:
        return 'New Expense';
      case NotificationType.expenseUpdated:
        return 'Expense Updated';
      case NotificationType.settlementReminder:
        return 'Settlement Reminder';
      case NotificationType.memberJoined:
        return 'Member Joined';
      case NotificationType.monthlySummary:
        return 'Monthly Summary';
    }
  }

  static NotificationType fromString(String? value) {
    switch (value) {
      case 'newExpense':
        return NotificationType.newExpense;
      case 'expenseUpdated':
        return NotificationType.expenseUpdated;
      case 'settlementReminder':
        return NotificationType.settlementReminder;
      case 'memberJoined':
        return NotificationType.memberJoined;
      case 'monthlySummary':
        return NotificationType.monthlySummary;
      default:
        return NotificationType.newExpense;
    }
  }
}

class AppNotification {
  final String id;
  final String familyId;
  final String? recipientUserId;
  final NotificationType type;
  final String title;
  final String body;
  final String? referenceId;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.familyId,
    this.recipientUserId,
    required this.type,
    required this.title,
    required this.body,
    this.referenceId,
    this.isRead = false,
    required this.createdAt,
  });

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      familyId: familyId,
      recipientUserId: recipientUserId,
      type: type,
      title: title,
      body: body,
      referenceId: referenceId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'familyId': familyId,
        'recipientUserId': recipientUserId,
        'type': type.name,
        'title': title,
        'body': body,
        'referenceId': referenceId,
        'isRead': isRead,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    final rawRead = map['isRead'];
    final isRead =
        rawRead is bool ? rawRead : (rawRead is int ? rawRead == 1 : false);
    return AppNotification(
      id: map['id'] as String,
      familyId: map['familyId'] as String,
      recipientUserId: map['recipientUserId'] as String?,
      type: NotificationType.fromString(map['type'] as String?),
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      referenceId: map['referenceId'] as String?,
      isRead: isRead,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
