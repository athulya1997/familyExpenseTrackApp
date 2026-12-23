import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/default_categories.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/invite_code_generator.dart';
import '../../models/category_model.dart';
import '../../models/expense_model.dart';
import '../../models/expense_split_model.dart';
import '../../models/family_member_model.dart';
import '../../models/family_model.dart';
import '../../models/notification_model.dart';
import '../../models/settlement_model.dart';
import '../../models/user_model.dart';
import 'app_repository.dart';

class FirebaseAppRepository implements AppRepository {
  FirebaseAppRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final _uuid = const Uuid();
  bool _googleInitialized = false;

  @override
  bool get isFirebaseBackend => true;

  CollectionReference<Map<String, dynamic>> get _usersCol =>
      _firestore.collection('users');
  CollectionReference<Map<String, dynamic>> get _familiesCol =>
      _firestore.collection('families');
  CollectionReference<Map<String, dynamic>> get _membersCol =>
      _firestore.collection('family_members');
  CollectionReference<Map<String, dynamic>> get _categoriesCol =>
      _firestore.collection('categories');
  CollectionReference<Map<String, dynamic>> get _expensesCol =>
      _firestore.collection('expenses');
  CollectionReference<Map<String, dynamic>> get _splitsCol =>
      _firestore.collection('expense_splits');
  CollectionReference<Map<String, dynamic>> get _settlementsCol =>
      _firestore.collection('settlements');
  CollectionReference<Map<String, dynamic>> get _notificationsCol =>
      _firestore.collection('notifications');

  String _memberDocId(String familyId, String userOrMemberId) =>
      '${familyId}_$userOrMemberId';

  Future<FamilyMember> _requireMember(String familyId, String userId) async {
    final doc = await _membersCol.doc(_memberDocId(familyId, userId)).get();
    if (!doc.exists || doc.data() == null) {
      throw const AppException('You are not a member of this family.');
    }
    return FamilyMember.fromMap(doc.data()!);
  }

  Future<void> _requireAdmin(String familyId, String userId) async {
    final member = await _requireMember(familyId, userId);
    if (!member.isAdmin) {
      throw const AppException('Only a Family Admin can perform this action.');
    }
  }

  @override
  Future<AppUser?> restoreSession() async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) return null;
    final doc = await _usersCol.doc(fbUser.uid).get();
    if (doc.exists && doc.data() != null) {
      return AppUser.fromMap(doc.data()!);
    }
    final now = DateTime.now();
    final appUser = AppUser(
      id: fbUser.uid,
      fullName: fbUser.displayName ?? 'Family User',
      email: fbUser.email ?? '',
      phone: fbUser.phoneNumber,
      photoUrl: fbUser.photoURL,
      createdAt: now,
      updatedAt: now,
    );
    await _usersCol.doc(fbUser.uid).set(appUser.toMap());
    return appUser;
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user!.uid;
      final doc = await _usersCol.doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return AppUser.fromMap(doc.data()!);
      }
      final now = DateTime.now();
      final user = AppUser(
        id: uid,
        fullName: cred.user?.displayName ?? 'User',
        email: email.trim().toLowerCase(),
        createdAt: now,
        updatedAt: now,
      );
      await _usersCol.doc(uid).set(user.toMap());
      return user;
    } on FirebaseAuthException catch (e) {
      throw AppException(e.message ?? 'Authentication failed.');
    }
  }

  @override
  Future<AppUser> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await cred.user?.updateDisplayName(fullName.trim());
      final now = DateTime.now();
      final user = AppUser(
        id: cred.user!.uid,
        fullName: fullName.trim(),
        email: email.trim().toLowerCase(),
        phone: phone?.trim().isEmpty == true ? null : phone?.trim(),
        createdAt: now,
        updatedAt: now,
      );
      await _usersCol.doc(user.id).set(user.toMap());
      return user;
    } on FirebaseAuthException catch (e) {
      throw AppException(e.message ?? 'Registration failed.');
    }
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    try {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize();
        _googleInitialized = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      final authz = await account.authorizationClient
          .authorizationForScopes(['email', 'profile']);
      final credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: authz?.accessToken,
      );
      final userCred = await _auth.signInWithCredential(credential);
      final fbUser = userCred.user!;
      final doc = await _usersCol.doc(fbUser.uid).get();
      if (doc.exists && doc.data() != null) {
        return AppUser.fromMap(doc.data()!);
      }
      final now = DateTime.now();
      final user = AppUser(
        id: fbUser.uid,
        fullName: fbUser.displayName ?? account.displayName ?? 'Google User',
        email: fbUser.email ?? account.email,
        photoUrl: fbUser.photoURL ?? account.photoUrl,
        createdAt: now,
        updatedAt: now,
      );
      await _usersCol.doc(user.id).set(user.toMap());
      return user;
    } catch (e) {
      throw AppException('Google Sign-In failed: $e');
    }
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AppException(e.message ?? 'Could not send password reset email.');
    }
  }

  @override
  Future<AppUser> updateUserProfile({
    required String userId,
    required String fullName,
    String? phone,
  }) async {
    final now = DateTime.now();
    await _usersCol.doc(userId).update({
      'fullName': fullName.trim(),
      'phone': phone?.trim().isEmpty == true ? null : phone?.trim(),
      'updatedAt': now.toIso8601String(),
    });
    final doc = await _usersCol.doc(userId).get();
    return AppUser.fromMap(doc.data()!);
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    if (_googleInitialized) {
      await GoogleSignIn.instance.signOut();
    }
  }

  @override
  Future<List<FamilyGroup>> getUserFamilies(String userId) async {
    final memberSnap = await _membersCol
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .get();
    final familyIds = memberSnap.docs
        .map((d) => d.data()['familyId'] as String?)
        .whereType<String>()
        .toSet()
        .toList();
    if (familyIds.isEmpty) return [];
    final families = <FamilyGroup>[];
    for (final fid in familyIds) {
      final fam = await getFamilyById(fid);
      if (fam != null) families.add(fam);
    }
    families.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return families;
  }

  @override
  Future<FamilyGroup?> getFamilyById(String familyId) async {
    final doc = await _familiesCol.doc(familyId).get();
    if (!doc.exists || doc.data() == null) return null;
    return FamilyGroup.fromMap(doc.data()!);
  }

  @override
  Future<FamilyGroup> createFamily({
    required AppUser user,
    required String name,
    String? description,
    String? relationLabel,
  }) async {
    final now = DateTime.now();
    final familyId = _uuid.v4();
    final family = FamilyGroup(
      id: familyId,
      name: name.trim(),
      description:
          description?.trim().isEmpty == true ? null : description?.trim(),
      inviteCode: InviteCodeGenerator.generate(),
      createdBy: user.id,
      createdAt: now,
    );

    final batch = _firestore.batch();
    batch.set(_familiesCol.doc(familyId), family.toMap());

    final memberId = _memberDocId(familyId, user.id);
    final member = FamilyMember(
      id: memberId,
      familyId: familyId,
      userId: user.id,
      displayName: user.fullName,
      email: user.email,
      relationLabel: relationLabel ?? 'Admin',
      role: MemberRole.admin,
      avatarColorHex: '#0F2744',
      isActive: true,
      joinedAt: now,
    );
    batch.set(_membersCol.doc(memberId), member.toMap());

    for (final cat in DefaultCategories.buildForFamily(
      familyId: familyId,
      createdBy: user.id,
    )) {
      batch.set(_categoriesCol.doc(cat.id), cat.toMap());
    }

    batch.update(_usersCol.doc(user.id), {
      'activeFamilyId': familyId,
      'updatedAt': now.toIso8601String(),
    });
    await batch.commit();
    return family;
  }

  @override
  Future<FamilyGroup> joinFamilyByInviteCode({
    required AppUser user,
    required String inviteCode,
    String? relationLabel,
  }) async {
    final snap = await _familiesCol
        .where('inviteCode', isEqualTo: inviteCode.trim().toUpperCase())
        .limit(1)
        .get();
    if (snap.docs.isEmpty) {
      throw const AppException('Invalid invitation code.');
    }
    final family = FamilyGroup.fromMap(snap.docs.first.data());
    final memberDocId = _memberDocId(family.id, user.id);
    final existing = await _membersCol.doc(memberDocId).get();
    final now = DateTime.now();

    if (!existing.exists) {
      final member = FamilyMember(
        id: memberDocId,
        familyId: family.id,
        userId: user.id,
        displayName: user.fullName,
        email: user.email,
        relationLabel: relationLabel ?? 'Member',
        role: MemberRole.member,
        avatarColorHex: '#0D9488',
        isActive: true,
        joinedAt: now,
      );
      await _membersCol.doc(memberDocId).set(member.toMap());
      await createNotification(
        AppNotification(
          id: _uuid.v4(),
          familyId: family.id,
          type: NotificationType.memberJoined,
          title: 'New Family Member Joined',
          body: '${user.fullName} joined ${family.name}.',
          referenceId: memberDocId,
          createdAt: now,
        ),
      );
    }

    await _usersCol.doc(user.id).update({
      'activeFamilyId': family.id,
      'updatedAt': now.toIso8601String(),
    });
    return family;
  }

  @override
  Future<AppUser> switchActiveFamily({
    required String userId,
    required String familyId,
  }) async {
    await _requireMember(familyId, userId);
    await _usersCol.doc(userId).update({
      'activeFamilyId': familyId,
      'updatedAt': DateTime.now().toIso8601String(),
    });
    final doc = await _usersCol.doc(userId).get();
    return AppUser.fromMap(doc.data()!);
  }

  @override
  Future<List<FamilyMember>> getFamilyMembers(String familyId) async {
    final snap = await _membersCol
        .where('familyId', isEqualTo: familyId)
        .where('isActive', isEqualTo: true)
        .get();
    final list = snap.docs.map((d) => FamilyMember.fromMap(d.data())).toList();
    list.sort((a, b) => a.joinedAt.compareTo(b.joinedAt));
    return list;
  }

  @override
  Future<FamilyMember> addFamilyMember({
    required String familyId,
    required String actorUserId,
    required String displayName,
    String? email,
    String? relationLabel,
    required MemberRole role,
  }) async {
    await _requireAdmin(familyId, actorUserId);
    final memberId = _uuid.v4();
    final color = AppColors.chartPalette[memberId.hashCode % AppColors.chartPalette.length];
    final hex =
        '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
    final member = FamilyMember(
      id: memberId,
      familyId: familyId,
      displayName: displayName.trim(),
      email: email?.trim(),
      relationLabel: relationLabel?.trim(),
      role: role,
      avatarColorHex: hex,
      isActive: true,
      joinedAt: DateTime.now(),
    );
    await _membersCol.doc(_memberDocId(familyId, memberId)).set(member.toMap());
    return member;
  }

  @override
  Future<FamilyMember> updateFamilyMember({
    required String familyId,
    required String actorUserId,
    required FamilyMember member,
  }) async {
    await _requireAdmin(familyId, actorUserId);
    final docId = member.userId != null
        ? _memberDocId(familyId, member.userId!)
        : _memberDocId(familyId, member.id);
    await _membersCol.doc(docId).set(member.toMap(), SetOptions(merge: true));
    return member;
  }

  @override
  Future<void> removeFamilyMember({
    required String familyId,
    required String actorUserId,
    required String memberId,
  }) async {
    await _requireAdmin(familyId, actorUserId);
    final snap = await _membersCol
        .where('familyId', isEqualTo: familyId)
        .where('id', isEqualTo: memberId)
        .limit(1)
        .get();
    if (snap.docs.isNotEmpty) {
      await snap.docs.first.reference.update({'isActive': false});
    }
  }

  @override
  Future<List<ExpenseCategory>> getCategories(String familyId) async {
    final snap =
        await _categoriesCol.where('familyId', isEqualTo: familyId).get();
    final list =
        snap.docs.map((d) => ExpenseCategory.fromMap(d.data())).toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  @override
  Future<ExpenseCategory> createCategory({
    required String familyId,
    required String actorUserId,
    required String name,
    required String iconKey,
    required int colorValue,
  }) async {
    await _requireAdmin(familyId, actorUserId);
    final cat = ExpenseCategory(
      id: _uuid.v4(),
      familyId: familyId,
      name: name.trim(),
      iconKey: iconKey,
      colorValue: colorValue,
      isDefault: false,
      createdBy: actorUserId,
      createdAt: DateTime.now(),
    );
    await _categoriesCol.doc(cat.id).set(cat.toMap());
    return cat;
  }

  @override
  Future<ExpenseCategory> updateCategory({
    required String familyId,
    required String actorUserId,
    required ExpenseCategory category,
  }) async {
    await _requireAdmin(familyId, actorUserId);
    await _categoriesCol.doc(category.id).set(category.toMap());
    return category;
  }

  @override
  Future<void> deleteCategory({
    required String familyId,
    required String actorUserId,
    required String categoryId,
  }) async {
    await _requireAdmin(familyId, actorUserId);
    await _categoriesCol.doc(categoryId).delete();
  }

  @override
  Future<List<Expense>> getExpenses(String familyId) async {
    final snap = await _expensesCol
        .where('familyId', isEqualTo: familyId)
        .orderBy('expenseDate', descending: true)
        .get();
    return snap.docs.map((d) => Expense.fromMap(d.data())).toList();
  }

  @override
  Future<List<ExpenseSplit>> getExpenseSplits(String familyId) async {
    final snap = await _splitsCol.where('familyId', isEqualTo: familyId).get();
    return snap.docs.map((d) => ExpenseSplit.fromMap(d.data())).toList();
  }

  @override
  Future<Expense> addExpense({
    required Expense expense,
    required List<ExpenseSplit> splits,
    required String actorName,
  }) async {
    final batch = _firestore.batch();
    batch.set(_expensesCol.doc(expense.id), expense.toMap());
    for (final s in splits) {
      batch.set(_splitsCol.doc(s.id), s.toMap());
    }
    await batch.commit();

    await createNotification(
      AppNotification(
        id: _uuid.v4(),
        familyId: expense.familyId,
        type: NotificationType.newExpense,
        title: 'New Expense: ${expense.title}',
        body:
            '$actorName added ${CurrencyFormatter.formatPaise(expense.amountPaise)}.',
        referenceId: expense.id,
        createdAt: DateTime.now(),
      ),
    );
    return expense;
  }

  @override
  Future<Expense> updateExpense({
    required Expense expense,
    required List<ExpenseSplit> splits,
    required String actorUserId,
    required String actorName,
  }) async {
    final member = await _requireMember(expense.familyId, actorUserId);
    if (!member.isAdmin && expense.createdBy != actorUserId) {
      throw const AppException(
        'Only the creator or a Family Admin can edit this expense.',
      );
    }

    final oldSplits = await _splitsCol
        .where('familyId', isEqualTo: expense.familyId)
        .where('expenseId', isEqualTo: expense.id)
        .get();

    final batch = _firestore.batch();
    batch.set(_expensesCol.doc(expense.id), expense.toMap());
    for (final doc in oldSplits.docs) {
      batch.delete(doc.reference);
    }
    for (final s in splits) {
      batch.set(_splitsCol.doc(s.id), s.toMap());
    }
    await batch.commit();
    return expense;
  }

  @override
  Future<void> deleteExpense({
    required String familyId,
    required String expenseId,
    required String actorUserId,
  }) async {
    final member = await _requireMember(familyId, actorUserId);
    final doc = await _expensesCol.doc(expenseId).get();
    if (!doc.exists) return;
    final exp = Expense.fromMap(doc.data()!);
    if (!member.isAdmin && exp.createdBy != actorUserId) {
      throw const AppException(
        'Only the creator or a Family Admin can delete this expense.',
      );
    }
    final oldSplits = await _splitsCol
        .where('familyId', isEqualTo: familyId)
        .where('expenseId', isEqualTo: expenseId)
        .get();
    final batch = _firestore.batch();
    for (final s in oldSplits.docs) {
      batch.delete(s.reference);
    }
    batch.delete(_expensesCol.doc(expenseId));
    await batch.commit();
  }

  @override
  Future<List<Settlement>> getSettlements(String familyId) async {
    final snap = await _settlementsCol
        .where('familyId', isEqualTo: familyId)
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs.map((d) => Settlement.fromMap(d.data())).toList();
  }

  @override
  Future<Settlement> createSettlement({
    required String familyId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    required SettlementStatus status,
    String? note,
    String? paymentMethod,
    String? confirmedByUserId,
  }) async {
    final now = DateTime.now();
    final s = Settlement(
      id: _uuid.v4(),
      familyId: familyId,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      status: status,
      note: note,
      paymentMethod: paymentMethod,
      createdAt: now,
      paidAt: status != SettlementStatus.pending ? now : null,
      confirmedAt: status == SettlementStatus.confirmed ? now : null,
      confirmedBy:
          status == SettlementStatus.confirmed ? confirmedByUserId : null,
    );
    await _settlementsCol.doc(s.id).set(s.toMap());
    return s;
  }

  @override
  Future<Settlement> markSettlementPaid({
    required String familyId,
    required String settlementId,
    String? paymentMethod,
    String? note,
  }) async {
    final doc = await _settlementsCol.doc(settlementId).get();
    final existing = Settlement.fromMap(doc.data()!);
    final updated = existing.copyWith(
      status: SettlementStatus.paid,
      paymentMethod: paymentMethod ?? existing.paymentMethod,
      note: note ?? existing.note,
      paidAt: DateTime.now(),
    );
    await _settlementsCol.doc(settlementId).set(updated.toMap());
    return updated;
  }

  @override
  Future<Settlement> confirmSettlement({
    required String familyId,
    required String settlementId,
    required String confirmedByUserId,
  }) async {
    final doc = await _settlementsCol.doc(settlementId).get();
    final existing = Settlement.fromMap(doc.data()!);
    final now = DateTime.now();
    final updated = existing.copyWith(
      status: SettlementStatus.confirmed,
      paidAt: existing.paidAt ?? now,
      confirmedAt: now,
      confirmedBy: confirmedByUserId,
    );
    await _settlementsCol.doc(settlementId).set(updated.toMap());
    return updated;
  }

  @override
  Future<void> sendSettlementReminder({
    required String familyId,
    required String fromMemberName,
    required String toMemberName,
    required int amountPaise,
    String? recipientUserId,
  }) async {
    await createNotification(
      AppNotification(
        id: _uuid.v4(),
        familyId: familyId,
        recipientUserId: recipientUserId,
        type: NotificationType.settlementReminder,
        title: 'Settlement Reminder',
        body:
            'Reminder: $fromMemberName owes $toMemberName ${CurrencyFormatter.formatPaise(amountPaise)}.',
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<List<AppNotification>> getNotifications(String familyId) async {
    final snap = await _notificationsCol
        .where('familyId', isEqualTo: familyId)
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs.map((d) => AppNotification.fromMap(d.data())).toList();
  }

  @override
  Future<void> createNotification(AppNotification notification) async {
    await _notificationsCol.doc(notification.id).set(notification.toMap());
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    await _notificationsCol.doc(notificationId).update({'isRead': true});
  }

  @override
  Future<void> markAllNotificationsRead(String familyId) async {
    final snap = await _notificationsCol
        .where('familyId', isEqualTo: familyId)
        .where('isRead', isEqualTo: false)
        .get();
    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }
}
