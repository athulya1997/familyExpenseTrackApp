class AppUser {
  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String? photoUrl;
  final String? activeFamilyId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    this.photoUrl,
    this.activeFamilyId,
    required this.createdAt,
    required this.updatedAt,
  });

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  AppUser copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? photoUrl,
    String? activeFamilyId,
    bool clearActiveFamily = false,
    DateTime? updatedAt,
  }) {
    return AppUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      activeFamilyId:
          clearActiveFamily ? null : (activeFamilyId ?? this.activeFamilyId),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'photoUrl': photoUrl,
        'activeFamilyId': activeFamilyId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
        id: map['id'] as String,
        fullName: map['fullName'] as String? ?? 'User',
        email: map['email'] as String? ?? '',
        phone: map['phone'] as String?,
        photoUrl: map['photoUrl'] as String?,
        activeFamilyId: map['activeFamilyId'] as String?,
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
        updatedAt: DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
