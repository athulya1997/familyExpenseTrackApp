enum MemberRole {
  admin,
  member;

  String get label => this == MemberRole.admin ? 'Admin' : 'Member';

  static MemberRole fromString(String? value) {
    return value == 'admin' ? MemberRole.admin : MemberRole.member;
  }
}

class FamilyMember {
  final String id;
  final String familyId;
  final String? userId;
  final String displayName;
  final String? email;
  final String? relationLabel;
  final MemberRole role;
  final String? avatarColorHex;
  final bool isActive;
  final DateTime joinedAt;

  const FamilyMember({
    required this.id,
    required this.familyId,
    this.userId,
    required this.displayName,
    this.email,
    this.relationLabel,
    required this.role,
    this.avatarColorHex,
    this.isActive = true,
    required this.joinedAt,
  });

  bool get isAdmin => role == MemberRole.admin;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'M';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  FamilyMember copyWith({
    String? userId,
    String? displayName,
    String? email,
    String? relationLabel,
    MemberRole? role,
    String? avatarColorHex,
    bool? isActive,
  }) {
    return FamilyMember(
      id: id,
      familyId: familyId,
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      relationLabel: relationLabel ?? this.relationLabel,
      role: role ?? this.role,
      avatarColorHex: avatarColorHex ?? this.avatarColorHex,
      isActive: isActive ?? this.isActive,
      joinedAt: joinedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'familyId': familyId,
        'userId': userId,
        'displayName': displayName,
        'email': email,
        'relationLabel': relationLabel,
        'role': role.name,
        'avatarColorHex': avatarColorHex,
        'isActive': isActive,
        'joinedAt': joinedAt.toIso8601String(),
      };

  factory FamilyMember.fromMap(Map<String, dynamic> map) {
    final rawActive = map['isActive'];
    final isActive = rawActive is bool
        ? rawActive
        : (rawActive is int ? rawActive == 1 : true);
    return FamilyMember(
      id: map['id'] as String,
      familyId: map['familyId'] as String,
      userId: map['userId'] as String?,
      displayName: map['displayName'] as String? ?? 'Member',
      email: map['email'] as String?,
      relationLabel: map['relationLabel'] as String?,
      role: MemberRole.fromString(map['role'] as String?),
      avatarColorHex: map['avatarColorHex'] as String?,
      isActive: isActive,
      joinedAt: DateTime.tryParse(map['joinedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
