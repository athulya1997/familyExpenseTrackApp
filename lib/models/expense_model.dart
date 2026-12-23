enum SplitType {
  equal,
  custom,
  percentage;

  String get label {
    switch (this) {
      case SplitType.equal:
        return 'Equal';
      case SplitType.custom:
        return 'Custom Amount';
      case SplitType.percentage:
        return 'Percentage';
    }
  }

  static SplitType fromString(String? value) {
    switch (value) {
      case 'custom':
        return SplitType.custom;
      case 'percentage':
        return SplitType.percentage;
      default:
        return SplitType.equal;
    }
  }
}

class Expense {
  final String id;
  final String familyId;
  final String title;
  final int amountPaise;
  final String categoryId;
  final String? description;
  final String paidByMemberId;
  final SplitType splitType;
  final DateTime expenseDate;
  final String? receiptPath;
  final String currencyCode;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Expense({
    required this.id,
    required this.familyId,
    required this.title,
    required this.amountPaise,
    required this.categoryId,
    this.description,
    required this.paidByMemberId,
    required this.splitType,
    required this.expenseDate,
    this.receiptPath,
    this.currencyCode = 'INR',
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  double get amountRupees => amountPaise / 100.0;

  Expense copyWith({
    String? title,
    int? amountPaise,
    String? categoryId,
    String? description,
    String? paidByMemberId,
    SplitType? splitType,
    DateTime? expenseDate,
    String? receiptPath,
    bool clearReceipt = false,
    DateTime? updatedAt,
  }) {
    return Expense(
      id: id,
      familyId: familyId,
      title: title ?? this.title,
      amountPaise: amountPaise ?? this.amountPaise,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      paidByMemberId: paidByMemberId ?? this.paidByMemberId,
      splitType: splitType ?? this.splitType,
      expenseDate: expenseDate ?? this.expenseDate,
      receiptPath: clearReceipt ? null : (receiptPath ?? this.receiptPath),
      currencyCode: currencyCode,
      createdBy: createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'familyId': familyId,
        'title': title,
        'amountPaise': amountPaise,
        'categoryId': categoryId,
        'description': description,
        'paidByMemberId': paidByMemberId,
        'splitType': splitType.name,
        'expenseDate': expenseDate.toIso8601String(),
        'receiptPath': receiptPath,
        'currencyCode': currencyCode,
        'createdBy': createdBy,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Expense.fromMap(Map<String, dynamic> map) => Expense(
        id: map['id'] as String,
        familyId: map['familyId'] as String,
        title: map['title'] as String? ?? '',
        amountPaise: (map['amountPaise'] as num?)?.toInt() ?? 0,
        categoryId: map['categoryId'] as String? ?? '',
        description: map['description'] as String?,
        paidByMemberId: map['paidByMemberId'] as String? ?? '',
        splitType: SplitType.fromString(map['splitType'] as String?),
        expenseDate: DateTime.tryParse(map['expenseDate'] as String? ?? '') ??
            DateTime.now(),
        receiptPath: map['receiptPath'] as String?,
        currencyCode: map['currencyCode'] as String? ?? 'INR',
        createdBy: map['createdBy'] as String? ?? '',
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
        updatedAt: DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
