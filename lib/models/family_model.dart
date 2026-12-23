class FamilyGroup {
  final String id;
  final String name;
  final String? description;
  final String inviteCode;
  final String createdBy;
  final String currencyCode;
  final String currencySymbol;
  final DateTime createdAt;

  const FamilyGroup({
    required this.id,
    required this.name,
    this.description,
    required this.inviteCode,
    required this.createdBy,
    this.currencyCode = 'INR',
    this.currencySymbol = '₹',
    required this.createdAt,
  });

  FamilyGroup copyWith({
    String? name,
    String? description,
    String? inviteCode,
  }) {
    return FamilyGroup(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      inviteCode: inviteCode ?? this.inviteCode,
      createdBy: createdBy,
      currencyCode: currencyCode,
      currencySymbol: currencySymbol,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'inviteCode': inviteCode,
        'createdBy': createdBy,
        'currencyCode': currencyCode,
        'currencySymbol': currencySymbol,
        'createdAt': createdAt.toIso8601String(),
      };

  factory FamilyGroup.fromMap(Map<String, dynamic> map) => FamilyGroup(
        id: map['id'] as String,
        name: map['name'] as String? ?? 'My Family',
        description: map['description'] as String?,
        inviteCode: map['inviteCode'] as String? ?? '',
        createdBy: map['createdBy'] as String? ?? '',
        currencyCode: map['currencyCode'] as String? ?? 'INR',
        currencySymbol: map['currencySymbol'] as String? ?? '₹',
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
