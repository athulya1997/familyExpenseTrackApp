class ExpenseSplit {
  final String id;
  final String expenseId;
  final String familyId;
  final String memberId;
  final int amountPaise;
  final double? percentage;

  const ExpenseSplit({
    required this.id,
    required this.expenseId,
    required this.familyId,
    required this.memberId,
    required this.amountPaise,
    this.percentage,
  });

  double get amountRupees => amountPaise / 100.0;

  Map<String, dynamic> toMap() => {
        'id': id,
        'expenseId': expenseId,
        'familyId': familyId,
        'memberId': memberId,
        'amountPaise': amountPaise,
        'percentage': percentage,
      };

  factory ExpenseSplit.fromMap(Map<String, dynamic> map) => ExpenseSplit(
        id: map['id'] as String,
        expenseId: map['expenseId'] as String,
        familyId: map['familyId'] as String,
        memberId: map['memberId'] as String,
        amountPaise: (map['amountPaise'] as num?)?.toInt() ?? 0,
        percentage: (map['percentage'] as num?)?.toDouble(),
      );
}
