enum SettlementStatus {
  pending,
  paid,
  confirmed;

  String get label {
    switch (this) {
      case SettlementStatus.pending:
        return 'Pending';
      case SettlementStatus.paid:
        return 'Paid (Awaiting Confirmation)';
      case SettlementStatus.confirmed:
        return 'Confirmed';
    }
  }

  static SettlementStatus fromString(String? value) {
    switch (value) {
      case 'paid':
        return SettlementStatus.paid;
      case 'confirmed':
        return SettlementStatus.confirmed;
      default:
        return SettlementStatus.pending;
    }
  }
}

class Settlement {
  final String id;
  final String familyId;
  final String fromMemberId;
  final String toMemberId;
  final int amountPaise;
  final SettlementStatus status;
  final String? note;
  final String? paymentMethod;
  final DateTime createdAt;
  final DateTime? paidAt;
  final DateTime? confirmedAt;
  final String? confirmedBy;

  const Settlement({
    required this.id,
    required this.familyId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountPaise,
    required this.status,
    this.note,
    this.paymentMethod,
    required this.createdAt,
    this.paidAt,
    this.confirmedAt,
    this.confirmedBy,
  });

  bool get isCompleted => status == SettlementStatus.confirmed;

  Settlement copyWith({
    SettlementStatus? status,
    String? note,
    String? paymentMethod,
    DateTime? paidAt,
    DateTime? confirmedAt,
    String? confirmedBy,
  }) {
    return Settlement(
      id: id,
      familyId: familyId,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      status: status ?? this.status,
      note: note ?? this.note,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      createdAt: createdAt,
      paidAt: paidAt ?? this.paidAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      confirmedBy: confirmedBy ?? this.confirmedBy,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'familyId': familyId,
        'fromMemberId': fromMemberId,
        'toMemberId': toMemberId,
        'amountPaise': amountPaise,
        'status': status.name,
        'note': note,
        'paymentMethod': paymentMethod,
        'createdAt': createdAt.toIso8601String(),
        'paidAt': paidAt?.toIso8601String(),
        'confirmedAt': confirmedAt?.toIso8601String(),
        'confirmedBy': confirmedBy,
      };

  factory Settlement.fromMap(Map<String, dynamic> map) => Settlement(
        id: map['id'] as String,
        familyId: map['familyId'] as String,
        fromMemberId: map['fromMemberId'] as String,
        toMemberId: map['toMemberId'] as String,
        amountPaise: (map['amountPaise'] as num?)?.toInt() ?? 0,
        status: SettlementStatus.fromString(map['status'] as String?),
        note: map['note'] as String?,
        paymentMethod: map['paymentMethod'] as String?,
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
        paidAt: map['paidAt'] != null
            ? DateTime.tryParse(map['paidAt'] as String)
            : null,
        confirmedAt: map['confirmedAt'] != null
            ? DateTime.tryParse(map['confirmedAt'] as String)
            : null,
        confirmedBy: map['confirmedBy'] as String?,
      );
}
