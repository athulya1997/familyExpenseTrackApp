import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/default_categories.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/invite_code_generator.dart';
import '../../core/utils/password_hasher.dart';
import '../../models/category_model.dart';
import '../../models/expense_model.dart';
import '../../models/expense_split_model.dart';
import '../../models/family_member_model.dart';
import '../../models/family_model.dart';
import '../../models/notification_model.dart';
import '../../models/settlement_model.dart';
import '../../models/user_model.dart';
import '../local/app_database.dart';
import '../local/seed_data.dart';
import 'app_repository.dart';

class LocalAppRepository implements AppRepository {
  LocalAppRepository({
    AppDatabase? database,
    SharedPreferences? prefs,
  })  : _appDatabase = database ?? AppDatabase.instance,
        _prefsOverride = prefs;

  final AppDatabase _appDatabase;
  final SharedPreferences? _prefsOverride;
  final _uuid = const Uuid();

  static const _sessionUserIdKey = 'local_session_user_id';
  static const _seededKey = 'local_demo_seeded_v1';

  @override
  bool get isFirebaseBackend => false;

  Future<SharedPreferences> get _prefs async =>
      _prefsOverride ?? await SharedPreferences.getInstance();

  Future<Database> get _db async {
    final db = await _appDatabase.database;
    final prefs = await _prefs;
    if (!(prefs.getBool(_seededKey) ?? false)) {
      await DemoSeedData.seedIfNeeded(db);
      await prefs.setBool(_seededKey, true);
    }
    return db;
  }

  Future<void> _requireAdmin(Database db, String familyId, String userId) async {
    final rows = await db.query(
      'family_members',
      where: 'familyId = ? AND userId = ? AND isActive = 1',
      whereArgs: [familyId, userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AppException('You are not a member of this family.');
    }
    final member = FamilyMember.fromMap(rows.first);
    if (!member.isAdmin) {
      throw const AppException(
        'Only a Family Admin can perform this action.',
      );
    }
  }

  Future<FamilyMember> _requireMember(
    Database db,
    String familyId,
    String userId,
  ) async {
    final rows = await db.query(
      'family_members',
      where: 'familyId = ? AND userId = ? AND isActive = 1',
      whereArgs: [familyId, userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AppException('You do not have access to this family.');
    }
    return FamilyMember.fromMap(rows.first);
  }

  @override
  Future<AppUser?> restoreSession() async {
    final db = await _db;
    final prefs = await _prefs;
    final userId = prefs.getString(_sessionUserIdKey);
    if (userId == null) return null;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final db = await _db;
    final normalizedEmail = email.trim().toLowerCase();
    final rows = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AppException('No account found with this email.');
    }
    final row = rows.first;
    final salt = row['passwordSalt'] as String;
    final hash = row['passwordHash'] as String;
    if (!PasswordHasher.verify(password, salt, hash)) {
      throw const AppException('Incorrect password. Please try again.');
    }
    final prefs = await _prefs;
    await prefs.setString(_sessionUserIdKey, row['id'] as String);
    return AppUser.fromMap(row);
  }

  @override
  Future<AppUser> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    final db = await _db;
    final normalizedEmail = email.trim().toLowerCase();
    final existing = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw const AppException('An account already exists for this email.');
    }

    final now = DateTime.now();
    final userId = _uuid.v4();
    final salt = PasswordHasher.generateSalt();
    final hash = PasswordHasher.hashPassword(password, salt);

    final user = AppUser(
      id: userId,
      fullName: fullName.trim(),
      email: normalizedEmail,
      phone: phone?.trim().isEmpty == true ? null : phone?.trim(),
      createdAt: now,
      updatedAt: now,
    );

    final row = user.toMap();
    row['passwordHash'] = hash;
    row['passwordSalt'] = salt;
    await db.insert('users', row);

    final prefs = await _prefs;
    await prefs.setString(_sessionUserIdKey, userId);
    return user;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    // In local SQLite mode (before Firebase project is connected), sign in or
    // provision the demo Google-linked account smoothly.
    final db = await _db;
    const googleEmail = 'rajesh.sharma@family.in';
    final rows = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [googleEmail],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      final prefs = await _prefs;
      await prefs.setString(_sessionUserIdKey, rows.first['id'] as String);
      return AppUser.fromMap(rows.first);
    }
    return registerWithEmail(
      fullName: 'Google Family User',
      email: 'family.user@gmail.com',
      password: _uuid.v4(),
    );
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    final db = await _db;
    final rows = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AppException('No registered user found with this email.');
    }
  }

  @override
  Future<AppUser> updateUserProfile({
    required String userId,
    required String fullName,
    String? phone,
  }) async {
    final db = await _db;
    final now = DateTime.now();
    await db.update(
      'users',
      {
        'fullName': fullName.trim(),
        'phone': phone?.trim().isEmpty == true ? null : phone?.trim(),
        'updatedAt': now.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [userId],
    );
    await db.update(
      'family_members',
      {'displayName': fullName.trim()},
      where: 'userId = ?',
      whereArgs: [userId],
    );
    final rows = await db.query('users', where: 'id = ?', whereArgs: [userId]);
    return AppUser.fromMap(rows.first);
  }

  @override
  Future<void> signOut() async {
    final prefs = await _prefs;
    await prefs.remove(_sessionUserIdKey);
  }

  @override
  Future<List<FamilyGroup>> getUserFamilies(String userId) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''
      SELECT f.* FROM families f
      INNER JOIN family_members fm ON fm.familyId = f.id
      WHERE fm.userId = ? AND fm.isActive = 1
      ORDER BY f.createdAt DESC
      ''',
      [userId],
    );
    return rows.map(FamilyGroup.fromMap).toList();
  }

  @override
  Future<FamilyGroup?> getFamilyById(String familyId) async {
    final db = await _db;
    final rows = await db.query(
      'families',
      where: 'id = ?',
      whereArgs: [familyId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FamilyGroup.fromMap(rows.first);
  }

  @override
  Future<FamilyGroup> createFamily({
    required AppUser user,
    required String name,
    String? description,
    String? relationLabel,
  }) async {
    final db = await _db;
    final now = DateTime.now();
    final familyId = _uuid.v4();
    final inviteCode = InviteCodeGenerator.generate();

    final family = FamilyGroup(
      id: familyId,
      name: name.trim(),
      description:
          description?.trim().isEmpty == true ? null : description?.trim(),
      inviteCode: inviteCode,
      createdBy: user.id,
      currencyCode: 'INR',
      currencySymbol: '₹',
      createdAt: now,
    );

    await db.transaction((txn) async {
      await txn.insert('families', family.toMap());

      final member = FamilyMember(
        id: _uuid.v4(),
        familyId: familyId,
        userId: user.id,
        displayName: user.fullName,
        email: user.email,
        relationLabel: relationLabel?.trim().isNotEmpty == true
            ? relationLabel!.trim()
            : 'Admin',
        role: MemberRole.admin,
        avatarColorHex: '#0F2744',
        isActive: true,
        joinedAt: now,
      );
      final memberMap = member.toMap();
      memberMap['isActive'] = 1;
      await txn.insert('family_members', memberMap);

      final categories = DefaultCategories.buildForFamily(
        familyId: familyId,
        createdBy: user.id,
      );
      for (final cat in categories) {
        final catMap = cat.toMap();
        catMap['isDefault'] = cat.isDefault ? 1 : 0;
        await txn.insert('categories', catMap);
      }

      await txn.update(
        'users',
        {
          'activeFamilyId': familyId,
          'updatedAt': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [user.id],
      );
    });

    return family;
  }

  @override
  Future<FamilyGroup> joinFamilyByInviteCode({
    required AppUser user,
    required String inviteCode,
    String? relationLabel,
  }) async {
    final db = await _db;
    final normalized = inviteCode.trim().toUpperCase();
    final families = await db.query(
      'families',
      where: 'UPPER(inviteCode) = ?',
      whereArgs: [normalized],
      limit: 1,
    );
    if (families.isEmpty) {
      throw const AppException(
        'Invalid invitation code. Please check and try again.',
      );
    }

    final family = FamilyGroup.fromMap(families.first);
    final now = DateTime.now();

    final existingMember = await db.query(
      'family_members',
      where: 'familyId = ? AND userId = ? AND isActive = 1',
      whereArgs: [family.id, user.id],
      limit: 1,
    );

    if (existingMember.isEmpty) {
      final memberCountRows = await db.query(
        'family_members',
        where: 'familyId = ?',
        whereArgs: [family.id],
      );
      final color = AppColors
          .chartPalette[memberCountRows.length % AppColors.chartPalette.length];
      final hex =
          '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';

      final member = FamilyMember(
        id: _uuid.v4(),
        familyId: family.id,
        userId: user.id,
        displayName: user.fullName,
        email: user.email,
        relationLabel: relationLabel?.trim().isNotEmpty == true
            ? relationLabel!.trim()
            : 'Member',
        role: MemberRole.member,
        avatarColorHex: hex,
        isActive: true,
        joinedAt: now,
      );
      final map = member.toMap();
      map['isActive'] = 1;
      await db.insert('family_members', map);

      await createNotification(
        AppNotification(
          id: _uuid.v4(),
          familyId: family.id,
          type: NotificationType.memberJoined,
          title: 'New Family Member Joined',
          body: '${user.fullName} joined ${family.name}.',
          referenceId: member.id,
          createdAt: now,
        ),
      );
    }

    await db.update(
      'users',
      {
        'activeFamilyId': family.id,
        'updatedAt': now.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [user.id],
    );

    return family;
  }

  @override
  Future<AppUser> switchActiveFamily({
    required String userId,
    required String familyId,
  }) async {
    final db = await _db;
    await _requireMember(db, familyId, userId);
    await db.update(
      'users',
      {
        'activeFamilyId': familyId,
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [userId],
    );
    final rows = await db.query('users', where: 'id = ?', whereArgs: [userId]);
    return AppUser.fromMap(rows.first);
  }

  @override
  Future<List<FamilyMember>> getFamilyMembers(String familyId) async {
    final db = await _db;
    final rows = await db.query(
      'family_members',
      where: 'familyId = ? AND isActive = 1',
      whereArgs: [familyId],
      orderBy: 'joinedAt ASC',
    );
    return rows.map(FamilyMember.fromMap).toList();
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
    final db = await _db;
    await _requireAdmin(db, familyId, actorUserId);
    final now = DateTime.now();

    final existingCount = (await getFamilyMembers(familyId)).length;
    final color =
        AppColors.chartPalette[existingCount % AppColors.chartPalette.length];
    final hex =
        '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';

    final member = FamilyMember(
      id: _uuid.v4(),
      familyId: familyId,
      userId: null,
      displayName: displayName.trim(),
      email: email?.trim().isEmpty == true ? null : email?.trim(),
      relationLabel:
          relationLabel?.trim().isEmpty == true ? null : relationLabel?.trim(),
      role: role,
      avatarColorHex: hex,
      isActive: true,
      joinedAt: now,
    );
    final map = member.toMap();
    map['isActive'] = 1;
    await db.insert('family_members', map);

    await createNotification(
      AppNotification(
        id: _uuid.v4(),
        familyId: familyId,
        type: NotificationType.memberJoined,
        title: 'Family Member Added',
        body: '${member.displayName} was added to the family (${role.label}).',
        referenceId: member.id,
        createdAt: now,
      ),
    );
    return member;
  }

  @override
  Future<FamilyMember> updateFamilyMember({
    required String familyId,
    required String actorUserId,
    required FamilyMember member,
  }) async {
    final db = await _db;
    await _requireAdmin(db, familyId, actorUserId);

    // Ensure at least one Admin remains
    if (member.role == MemberRole.member) {
      final members = await getFamilyMembers(familyId);
      final otherAdmins =
          members.where((m) => m.id != member.id && m.isAdmin).length;
      if (otherAdmins == 0) {
        throw const AppException(
          'At least one Family Admin must remain in the group.',
        );
      }
    }

    final map = member.toMap();
    map['isActive'] = member.isActive ? 1 : 0;
    await db.update(
      'family_members',
      map,
      where: 'id = ? AND familyId = ?',
      whereArgs: [member.id, familyId],
    );
    return member;
  }

  @override
  Future<void> removeFamilyMember({
    required String familyId,
    required String actorUserId,
    required String memberId,
  }) async {
    final db = await _db;
    await _requireAdmin(db, familyId, actorUserId);
    final members = await getFamilyMembers(familyId);
    final target = members.where((m) => m.id == memberId).firstOrNull;
    if (target == null) return;
    if (target.isAdmin) {
      final otherAdmins =
          members.where((m) => m.id != memberId && m.isAdmin).length;
      if (otherAdmins == 0) {
        throw const AppException('Cannot remove the only Family Admin.');
      }
    }
    await db.update(
      'family_members',
      {'isActive': 0},
      where: 'id = ? AND familyId = ?',
      whereArgs: [memberId, familyId],
    );
  }

  @override
  Future<List<ExpenseCategory>> getCategories(String familyId) async {
    final db = await _db;
    final rows = await db.query(
      'categories',
      where: 'familyId = ?',
      whereArgs: [familyId],
      orderBy: 'isDefault DESC, name ASC',
    );
    return rows.map(ExpenseCategory.fromMap).toList();
  }

  @override
  Future<ExpenseCategory> createCategory({
    required String familyId,
    required String actorUserId,
    required String name,
    required String iconKey,
    required int colorValue,
  }) async {
    final db = await _db;
    await _requireAdmin(db, familyId, actorUserId);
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
    final map = cat.toMap();
    map['isDefault'] = 0;
    await db.insert('categories', map);
    return cat;
  }

  @override
  Future<ExpenseCategory> updateCategory({
    required String familyId,
    required String actorUserId,
    required ExpenseCategory category,
  }) async {
    final db = await _db;
    await _requireAdmin(db, familyId, actorUserId);
    final map = category.toMap();
    map['isDefault'] = category.isDefault ? 1 : 0;
    await db.update(
      'categories',
      map,
      where: 'id = ? AND familyId = ?',
      whereArgs: [category.id, familyId],
    );
    return category;
  }

  @override
  Future<void> deleteCategory({
    required String familyId,
    required String actorUserId,
    required String categoryId,
  }) async {
    final db = await _db;
    await _requireAdmin(db, familyId, actorUserId);
    await db.delete(
      'categories',
      where: 'id = ? AND familyId = ? AND isDefault = 0',
      whereArgs: [categoryId, familyId],
    );
  }

  @override
  Future<List<Expense>> getExpenses(String familyId) async {
    final db = await _db;
    final rows = await db.query(
      'expenses',
      where: 'familyId = ?',
      whereArgs: [familyId],
      orderBy: 'expenseDate DESC, createdAt DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  @override
  Future<List<ExpenseSplit>> getExpenseSplits(String familyId) async {
    final db = await _db;
    final rows = await db.query(
      'expense_splits',
      where: 'familyId = ?',
      whereArgs: [familyId],
    );
    return rows.map(ExpenseSplit.fromMap).toList();
  }

  @override
  Future<Expense> addExpense({
    required Expense expense,
    required List<ExpenseSplit> splits,
    required String actorName,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert('expenses', expense.toMap());
      for (final split in splits) {
        await txn.insert('expense_splits', split.toMap());
      }
    });

    await createNotification(
      AppNotification(
        id: _uuid.v4(),
        familyId: expense.familyId,
        type: NotificationType.newExpense,
        title: 'New Expense: ${expense.title}',
        body:
            '$actorName recorded ${CurrencyFormatter.formatPaise(expense.amountPaise)} (${expense.splitType.label} split).',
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
    final db = await _db;
    final member = await _requireMember(db, expense.familyId, actorUserId);
    if (!member.isAdmin && expense.createdBy != actorUserId) {
      throw const AppException(
        'Only the creator or a Family Admin can edit this expense.',
      );
    }

    await db.transaction((txn) async {
      await txn.update(
        'expenses',
        expense.toMap(),
        where: 'id = ? AND familyId = ?',
        whereArgs: [expense.id, expense.familyId],
      );
      await txn.delete(
        'expense_splits',
        where: 'expenseId = ?',
        whereArgs: [expense.id],
      );
      for (final split in splits) {
        await txn.insert('expense_splits', split.toMap());
      }
    });

    await createNotification(
      AppNotification(
        id: _uuid.v4(),
        familyId: expense.familyId,
        type: NotificationType.expenseUpdated,
        title: 'Expense Updated: ${expense.title}',
        body:
            '$actorName updated amount to ${CurrencyFormatter.formatPaise(expense.amountPaise)}.',
        referenceId: expense.id,
        createdAt: DateTime.now(),
      ),
    );
    return expense;
  }

  @override
  Future<void> deleteExpense({
    required String familyId,
    required String expenseId,
    required String actorUserId,
  }) async {
    final db = await _db;
    final member = await _requireMember(db, familyId, actorUserId);
    final rows = await db.query(
      'expenses',
      where: 'id = ? AND familyId = ?',
      whereArgs: [expenseId, familyId],
      limit: 1,
    );
    if (rows.isEmpty) return;
    final exp = Expense.fromMap(rows.first);
    if (!member.isAdmin && exp.createdBy != actorUserId) {
      throw const AppException(
        'Only the creator or a Family Admin can delete this expense.',
      );
    }

    await db.transaction((txn) async {
      await txn.delete(
        'expense_splits',
        where: 'expenseId = ?',
        whereArgs: [expenseId],
      );
      await txn.delete(
        'expenses',
        where: 'id = ? AND familyId = ?',
        whereArgs: [expenseId, familyId],
      );
    });
  }

  @override
  Future<List<Settlement>> getSettlements(String familyId) async {
    final db = await _db;
    final rows = await db.query(
      'settlements',
      where: 'familyId = ?',
      whereArgs: [familyId],
      orderBy: 'createdAt DESC',
    );
    return rows.map(Settlement.fromMap).toList();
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
    final db = await _db;
    final now = DateTime.now();
    final settlement = Settlement(
      id: _uuid.v4(),
      familyId: familyId,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      status: status,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      paymentMethod: paymentMethod,
      createdAt: now,
      paidAt: status != SettlementStatus.pending ? now : null,
      confirmedAt: status == SettlementStatus.confirmed ? now : null,
      confirmedBy:
          status == SettlementStatus.confirmed ? confirmedByUserId : null,
    );
    await db.insert('settlements', settlement.toMap());

    await createNotification(
      AppNotification(
        id: _uuid.v4(),
        familyId: familyId,
        type: NotificationType.settlementReminder,
        title: status == SettlementStatus.confirmed
            ? 'Settlement Confirmed'
            : 'Payment Recorded',
        body:
            'Settlement of ${CurrencyFormatter.formatPaise(amountPaise)} (${status.label}).',
        referenceId: settlement.id,
        createdAt: now,
      ),
    );
    return settlement;
  }

  @override
  Future<Settlement> markSettlementPaid({
    required String familyId,
    required String settlementId,
    String? paymentMethod,
    String? note,
  }) async {
    final db = await _db;
    final now = DateTime.now();
    final rows = await db.query(
      'settlements',
      where: 'id = ? AND familyId = ?',
      whereArgs: [settlementId, familyId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AppException('Settlement record not found.');
    }
    final existing = Settlement.fromMap(rows.first);
    final updated = existing.copyWith(
      status: SettlementStatus.paid,
      paymentMethod: paymentMethod ?? existing.paymentMethod,
      note: note ?? existing.note,
      paidAt: now,
    );
    await db.update(
      'settlements',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [settlementId],
    );
    return updated;
  }

  @override
  Future<Settlement> confirmSettlement({
    required String familyId,
    required String settlementId,
    required String confirmedByUserId,
  }) async {
    final db = await _db;
    final now = DateTime.now();
    final rows = await db.query(
      'settlements',
      where: 'id = ? AND familyId = ?',
      whereArgs: [settlementId, familyId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AppException('Settlement record not found.');
    }
    final existing = Settlement.fromMap(rows.first);
    final updated = existing.copyWith(
      status: SettlementStatus.confirmed,
      paidAt: existing.paidAt ?? now,
      confirmedAt: now,
      confirmedBy: confirmedByUserId,
    );
    await db.update(
      'settlements',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [settlementId],
    );

    await createNotification(
      AppNotification(
        id: _uuid.v4(),
        familyId: familyId,
        type: NotificationType.settlementReminder,
        title: 'Settlement Confirmed',
        body:
            'Payment of ${CurrencyFormatter.formatPaise(existing.amountPaise)} has been confirmed.',
        referenceId: settlementId,
        createdAt: now,
      ),
    );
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
    final db = await _db;
    final rows = await db.query(
      'notifications',
      where: 'familyId = ?',
      whereArgs: [familyId],
      orderBy: 'createdAt DESC',
    );
    return rows.map(AppNotification.fromMap).toList();
  }

  @override
  Future<void> createNotification(AppNotification notification) async {
    final db = await _db;
    final map = notification.toMap();
    map['isRead'] = notification.isRead ? 1 : 0;
    await db.insert('notifications', map);
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    final db = await _db;
    await db.update(
      'notifications',
      {'isRead': 1},
      where: 'id = ?',
      whereArgs: [notificationId],
    );
  }

  @override
  Future<void> markAllNotificationsRead(String familyId) async {
    final db = await _db;
    await db.update(
      'notifications',
      {'isRead': 1},
      where: 'familyId = ?',
      whereArgs: [familyId],
    );
  }
}
