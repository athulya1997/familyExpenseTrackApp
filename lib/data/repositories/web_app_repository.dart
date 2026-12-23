import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/default_categories.dart';
import '../../core/constants/demo_constants.dart';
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
import 'app_repository.dart';

/// SharedPreferences-backed repository for Flutter Web / Chrome preview.
/// Mirrors all 8 database collections and RBAC rules without needing SQLite.
class WebAppRepository implements AppRepository {
  final _uuid = const Uuid();

  static const _storeKey = 'web_family_expense_store_v1';
  static const _sessionKey = 'web_session_user_id_v1';

  @override
  bool get isFirebaseBackend => false;

  Future<Map<String, dynamic>> _loadStore() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storeKey);
    if (raw != null) {
      return jsonDecode(raw) as Map<String, dynamic>;
    }
    final seeded = _buildSeedStore();
    await prefs.setString(_storeKey, jsonEncode(seeded));
    return seeded;
  }

  Future<void> _saveStore(Map<String, dynamic> store) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storeKey, jsonEncode(store));
  }

  List<Map<String, dynamic>> _list(Map<String, dynamic> store, String key) {
    final raw = (store[key] as List<dynamic>? ?? []);
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Map<String, dynamic> _buildSeedStore() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 10, 30);

    final users = <Map<String, dynamic>>[];
    final members = <Map<String, dynamic>>[];

    final demoUsers = [
      (
        id: 'usr_father',
        name: 'Rajesh Sharma',
        email: DemoConstants.demoEmail,
        phone: '+91 98765 43210',
        role: MemberRole.admin,
        relation: 'Father',
        color: '#0F2744',
        memberId: 'mem_father',
      ),
      (
        id: 'usr_mother',
        name: 'Sunita Sharma',
        email: 'sunita.sharma@family.in',
        phone: '+91 98765 43211',
        role: MemberRole.member,
        relation: 'Mother',
        color: '#0D9488',
        memberId: 'mem_mother',
      ),
      (
        id: 'usr_son',
        name: 'Aarav Sharma',
        email: 'aarav.sharma@family.in',
        phone: '+91 98765 43212',
        role: MemberRole.member,
        relation: 'Son',
        color: '#3B82F6',
        memberId: 'mem_son',
      ),
      (
        id: 'usr_daughter',
        name: 'Ananya Sharma',
        email: 'ananya.sharma@family.in',
        phone: '+91 98765 43213',
        role: MemberRole.member,
        relation: 'Daughter',
        color: '#8B5CF6',
        memberId: 'mem_daughter',
      ),
    ];

    final family = FamilyGroup(
      id: DemoConstants.demoFamilyId,
      name: 'Sharma Family',
      description: 'Monthly household, utilities, groceries & shared expenses',
      inviteCode: 'FAM-SHRM26',
      createdBy: 'usr_father',
      createdAt: now.subtract(const Duration(days: 60)),
    );

    for (final u in demoUsers) {
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword(DemoConstants.demoPassword, salt);
      users.add({
        'id': u.id,
        'fullName': u.name,
        'email': u.email,
        'phone': u.phone,
        'photoUrl': null,
        'activeFamilyId': DemoConstants.demoFamilyId,
        'passwordHash': hash,
        'passwordSalt': salt,
        'createdAt': now.subtract(const Duration(days: 60)).toIso8601String(),
        'updatedAt': now.toIso8601String(),
      });

      members.add(
        FamilyMember(
          id: u.memberId,
          familyId: DemoConstants.demoFamilyId,
          userId: u.id,
          displayName: u.name,
          email: u.email,
          relationLabel: u.relation,
          role: u.role,
          avatarColorHex: u.color,
          isActive: true,
          joinedAt: now.subtract(const Duration(days: 60)),
        ).toMap(),
      );
    }

    final categories = DefaultCategories.buildForFamily(
      familyId: DemoConstants.demoFamilyId,
      createdBy: 'usr_father',
      deterministicIds: true,
    ).map((c) => c.toMap()).toList();

    final expenses = <Map<String, dynamic>>[];
    final splits = <Map<String, dynamic>>[];
    final allMembers = ['mem_father', 'mem_mother', 'mem_son', 'mem_daughter'];

    void addSeedExp({
      required String id,
      required String title,
      required int amountPaise,
      required String categorySlug,
      required String paidBy,
      required DateTime date,
      required String desc,
    }) {
      expenses.add(
        Expense(
          id: id,
          familyId: DemoConstants.demoFamilyId,
          title: title,
          amountPaise: amountPaise,
          categoryId: '${DemoConstants.demoFamilyId}_cat_$categorySlug',
          description: desc,
          paidByMemberId: paidBy,
          splitType: SplitType.equal,
          expenseDate: date,
          createdBy: 'usr_father',
          createdAt: date,
          updatedAt: date,
        ).toMap(),
      );
      final base = amountPaise ~/ 4;
      final rem = amountPaise % 4;
      for (int i = 0; i < 4; i++) {
        splits.add(
          ExpenseSplit(
            id: '${id}_sp_$i',
            expenseId: id,
            familyId: DemoConstants.demoFamilyId,
            memberId: allMembers[i],
            amountPaise: base + (i < rem ? 1 : 0),
            percentage: 25.0,
          ).toMap(),
        );
      }
    }

    addSeedExp(
      id: 'exp_demo_1',
      title: 'Monthly Supermarket Groceries',
      amountPaise: 400000,
      categorySlug: 'groceries',
      paidBy: 'mem_father',
      date: today,
      desc: 'Rice, dal, cooking oil, vegetables and pantry essentials',
    );
    addSeedExp(
      id: 'exp_demo_2',
      title: 'House Rent - Current Month',
      amountPaise: 2400000,
      categorySlug: 'house_rent',
      paidBy: 'mem_father',
      date: DateTime(now.year, now.month, 2, 11, 15),
      desc: 'Monthly 3BHK apartment rent transfer',
    );
    addSeedExp(
      id: 'exp_demo_3',
      title: 'BESCOM Electricity Bill',
      amountPaise: 285000,
      categorySlug: 'electricity',
      paidBy: 'mem_mother',
      date: DateTime(now.year, now.month, 4, 16, 40),
      desc: 'Monthly electricity bill paid via UPI',
    );
    addSeedExp(
      id: 'exp_demo_4',
      title: 'Airtel Fiber Broadband',
      amountPaise: 119900,
      categorySlug: 'internet',
      paidBy: 'mem_son',
      date: DateTime(now.year, now.month, 5, 19, 20),
      desc: '300 Mbps family Wi-Fi monthly plan',
    );
    addSeedExp(
      id: 'exp_demo_5',
      title: 'Family Dinner at Dakshin',
      amountPaise: 260000,
      categorySlug: 'food',
      paidBy: 'mem_daughter',
      date: now.subtract(const Duration(days: 3)),
      desc: 'Weekend family dinner celebration',
    );
    addSeedExp(
      id: 'exp_demo_6',
      title: 'Apollo Pharmacy & Health Checkup',
      amountPaise: 320000,
      categorySlug: 'medical',
      paidBy: 'mem_mother',
      date: now.subtract(const Duration(days: 8)),
      desc: 'Regular medicines and vitamin supplements',
    );
    addSeedExp(
      id: 'exp_demo_8',
      title: 'Previous Month Groceries & Water',
      amountPaise: 650000,
      categorySlug: 'groceries',
      paidBy: 'mem_father',
      date: DateTime(now.year, now.month - 1, 14, 18, 0),
      desc: 'Last month household supplies',
    );

    final settlements = [
      Settlement(
        id: 'stl_demo_1',
        familyId: DemoConstants.demoFamilyId,
        fromMemberId: 'mem_mother',
        toMemberId: 'mem_father',
        amountPaise: 500000,
        status: SettlementStatus.confirmed,
        note: 'Part settlement for monthly rent & groceries',
        paymentMethod: 'UPI',
        createdAt: now.subtract(const Duration(days: 6)),
        paidAt: now.subtract(const Duration(days: 6)),
        confirmedAt: now.subtract(const Duration(days: 5)),
        confirmedBy: 'usr_father',
      ).toMap(),
      Settlement(
        id: 'stl_demo_2',
        familyId: DemoConstants.demoFamilyId,
        fromMemberId: 'mem_son',
        toMemberId: 'mem_father',
        amountPaise: 300000,
        status: SettlementStatus.paid,
        note: 'Transferred via Google Pay',
        paymentMethod: 'UPI',
        createdAt: now.subtract(const Duration(days: 1)),
        paidAt: now.subtract(const Duration(days: 1)),
      ).toMap(),
    ];

    final notifications = [
      AppNotification(
        id: 'notif_demo_1',
        familyId: DemoConstants.demoFamilyId,
        type: NotificationType.newExpense,
        title: 'New Expense: Monthly Supermarket Groceries',
        body: 'Rajesh Sharma added ₹4,000.00 split equally among 4 members.',
        referenceId: 'exp_demo_1',
        isRead: false,
        createdAt: today,
      ).toMap(),
      AppNotification(
        id: 'notif_demo_2',
        familyId: DemoConstants.demoFamilyId,
        type: NotificationType.settlementReminder,
        title: 'Settlement Awaiting Confirmation',
        body: 'Aarav Sharma marked ₹3,000.00 as paid to Rajesh Sharma via UPI.',
        referenceId: 'stl_demo_2',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 6)),
      ).toMap(),
    ];

    return {
      'users': users,
      'families': [family.toMap()],
      'family_members': members,
      'categories': categories,
      'expenses': expenses,
      'expense_splits': splits,
      'settlements': settlements,
      'notifications': notifications,
    };
  }

  FamilyMember _requireMember(
    Map<String, dynamic> store,
    String familyId,
    String userId,
  ) {
    final members = _list(store, 'family_members')
        .map(FamilyMember.fromMap)
        .where((m) => m.familyId == familyId && m.userId == userId && m.isActive)
        .toList();
    if (members.isEmpty) {
      throw const AppException('You are not a member of this family.');
    }
    return members.first;
  }

  void _requireAdmin(
    Map<String, dynamic> store,
    String familyId,
    String userId,
  ) {
    final m = _requireMember(store, familyId, userId);
    if (!m.isAdmin) {
      throw const AppException('Only a Family Admin can perform this action.');
    }
  }

  @override
  Future<AppUser?> restoreSession() async {
    await _loadStore();
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString(_sessionKey);
    if (uid == null) return null;
    final store = await _loadStore();
    final match = _list(store, 'users').where((u) => u['id'] == uid).firstOrNull;
    return match != null ? AppUser.fromMap(match) : null;
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final store = await _loadStore();
    final norm = email.trim().toLowerCase();
    final row = _list(store, 'users')
        .where((u) => (u['email'] as String).toLowerCase() == norm)
        .firstOrNull;
    if (row == null) {
      throw const AppException('No account found with this email.');
    }
    if (!PasswordHasher.verify(
      password,
      row['passwordSalt'] as String,
      row['passwordHash'] as String,
    )) {
      throw const AppException('Incorrect password. Please try again.');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, row['id'] as String);
    return AppUser.fromMap(row);
  }

  @override
  Future<AppUser> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    final store = await _loadStore();
    final norm = email.trim().toLowerCase();
    final users = _list(store, 'users');
    if (users.any((u) => (u['email'] as String).toLowerCase() == norm)) {
      throw const AppException('An account already exists for this email.');
    }
    final now = DateTime.now();
    final user = AppUser(
      id: _uuid.v4(),
      fullName: fullName.trim(),
      email: norm,
      phone: phone?.trim().isEmpty == true ? null : phone?.trim(),
      createdAt: now,
      updatedAt: now,
    );
    final salt = PasswordHasher.generateSalt();
    final row = user.toMap();
    row['passwordSalt'] = salt;
    row['passwordHash'] = PasswordHasher.hashPassword(password, salt);
    users.add(row);
    store['users'] = users;
    await _saveStore(store);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, user.id);
    return user;
  }

  @override
  Future<AppUser> signInWithGoogle() {
    return signInWithEmail(
      email: DemoConstants.demoEmail,
      password: DemoConstants.demoPassword,
    );
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    final store = await _loadStore();
    final norm = email.trim().toLowerCase();
    final exists = _list(store, 'users')
        .any((u) => (u['email'] as String).toLowerCase() == norm);
    if (!exists) {
      throw const AppException('No registered user found with this email.');
    }
  }

  @override
  Future<AppUser> updateUserProfile({
    required String userId,
    required String fullName,
    String? phone,
  }) async {
    final store = await _loadStore();
    final users = _list(store, 'users');
    final idx = users.indexWhere((u) => u['id'] == userId);
    if (idx >= 0) {
      users[idx]['fullName'] = fullName.trim();
      users[idx]['phone'] = phone?.trim().isEmpty == true ? null : phone?.trim();
      users[idx]['updatedAt'] = DateTime.now().toIso8601String();
    }
    final members = _list(store, 'family_members');
    for (final m in members) {
      if (m['userId'] == userId) {
        m['displayName'] = fullName.trim();
      }
    }
    store['users'] = users;
    store['family_members'] = members;
    await _saveStore(store);
    return AppUser.fromMap(users[idx]);
  }

  @override
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  @override
  Future<List<FamilyGroup>> getUserFamilies(String userId) async {
    final store = await _loadStore();
    final familyIds = _list(store, 'family_members')
        .map(FamilyMember.fromMap)
        .where((m) => m.userId == userId && m.isActive)
        .map((m) => m.familyId)
        .toSet();
    return _list(store, 'families')
        .map(FamilyGroup.fromMap)
        .where((f) => familyIds.contains(f.id))
        .toList();
  }

  @override
  Future<FamilyGroup?> getFamilyById(String familyId) async {
    final store = await _loadStore();
    final row = _list(store, 'families')
        .where((f) => f['id'] == familyId)
        .firstOrNull;
    return row != null ? FamilyGroup.fromMap(row) : null;
  }

  @override
  Future<FamilyGroup> createFamily({
    required AppUser user,
    required String name,
    String? description,
    String? relationLabel,
  }) async {
    final store = await _loadStore();
    final now = DateTime.now();
    final family = FamilyGroup(
      id: _uuid.v4(),
      name: name.trim(),
      description: description?.trim(),
      inviteCode: InviteCodeGenerator.generate(),
      createdBy: user.id,
      createdAt: now,
    );
    final families = _list(store, 'families')..add(family.toMap());
    final members = _list(store, 'family_members')
      ..add(
        FamilyMember(
          id: _uuid.v4(),
          familyId: family.id,
          userId: user.id,
          displayName: user.fullName,
          email: user.email,
          relationLabel: relationLabel ?? 'Admin',
          role: MemberRole.admin,
          avatarColorHex: '#0F2744',
          isActive: true,
          joinedAt: now,
        ).toMap(),
      );
    final cats = _list(store, 'categories')
      ..addAll(
        DefaultCategories.buildForFamily(
          familyId: family.id,
          createdBy: user.id,
        ).map((c) => c.toMap()),
      );
    final users = _list(store, 'users');
    for (final u in users) {
      if (u['id'] == user.id) u['activeFamilyId'] = family.id;
    }
    store['families'] = families;
    store['family_members'] = members;
    store['categories'] = cats;
    store['users'] = users;
    await _saveStore(store);
    return family;
  }

  @override
  Future<FamilyGroup> joinFamilyByInviteCode({
    required AppUser user,
    required String inviteCode,
    String? relationLabel,
  }) async {
    final store = await _loadStore();
    final norm = inviteCode.trim().toUpperCase();
    final famRow = _list(store, 'families')
        .where((f) => (f['inviteCode'] as String).toUpperCase() == norm)
        .firstOrNull;
    if (famRow == null) {
      throw const AppException('Invalid invitation code.');
    }
    final family = FamilyGroup.fromMap(famRow);
    final members = _list(store, 'family_members');
    final exists = members.any(
      (m) => m['familyId'] == family.id && m['userId'] == user.id && m['isActive'] == true,
    );
    if (!exists) {
      members.add(
        FamilyMember(
          id: _uuid.v4(),
          familyId: family.id,
          userId: user.id,
          displayName: user.fullName,
          email: user.email,
          relationLabel: relationLabel ?? 'Member',
          role: MemberRole.member,
          avatarColorHex: '#0D9488',
          isActive: true,
          joinedAt: DateTime.now(),
        ).toMap(),
      );
    }
    final users = _list(store, 'users');
    for (final u in users) {
      if (u['id'] == user.id) u['activeFamilyId'] = family.id;
    }
    store['family_members'] = members;
    store['users'] = users;
    await _saveStore(store);
    return family;
  }

  @override
  Future<AppUser> switchActiveFamily({
    required String userId,
    required String familyId,
  }) async {
    final store = await _loadStore();
    _requireMember(store, familyId, userId);
    final users = _list(store, 'users');
    final idx = users.indexWhere((u) => u['id'] == userId);
    users[idx]['activeFamilyId'] = familyId;
    store['users'] = users;
    await _saveStore(store);
    return AppUser.fromMap(users[idx]);
  }

  @override
  Future<List<FamilyMember>> getFamilyMembers(String familyId) async {
    final store = await _loadStore();
    final list = _list(store, 'family_members')
        .map(FamilyMember.fromMap)
        .where((m) => m.familyId == familyId && m.isActive)
        .toList();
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
    final store = await _loadStore();
    _requireAdmin(store, familyId, actorUserId);
    final members = _list(store, 'family_members');
    final color = AppColors.chartPalette[members.length % AppColors.chartPalette.length];
    final hex =
        '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
    final member = FamilyMember(
      id: _uuid.v4(),
      familyId: familyId,
      displayName: displayName.trim(),
      email: email?.trim(),
      relationLabel: relationLabel?.trim(),
      role: role,
      avatarColorHex: hex,
      isActive: true,
      joinedAt: DateTime.now(),
    );
    members.add(member.toMap());
    store['family_members'] = members;
    await _saveStore(store);
    return member;
  }

  @override
  Future<FamilyMember> updateFamilyMember({
    required String familyId,
    required String actorUserId,
    required FamilyMember member,
  }) async {
    final store = await _loadStore();
    _requireAdmin(store, familyId, actorUserId);
    final members = _list(store, 'family_members');
    final idx = members.indexWhere((m) => m['id'] == member.id);
    if (idx >= 0) members[idx] = member.toMap();
    store['family_members'] = members;
    await _saveStore(store);
    return member;
  }

  @override
  Future<void> removeFamilyMember({
    required String familyId,
    required String actorUserId,
    required String memberId,
  }) async {
    final store = await _loadStore();
    _requireAdmin(store, familyId, actorUserId);
    final members = _list(store, 'family_members');
    for (final m in members) {
      if (m['id'] == memberId) m['isActive'] = false;
    }
    store['family_members'] = members;
    await _saveStore(store);
  }

  @override
  Future<List<ExpenseCategory>> getCategories(String familyId) async {
    final store = await _loadStore();
    return _list(store, 'categories')
        .map(ExpenseCategory.fromMap)
        .where((c) => c.familyId == familyId)
        .toList();
  }

  @override
  Future<ExpenseCategory> createCategory({
    required String familyId,
    required String actorUserId,
    required String name,
    required String iconKey,
    required int colorValue,
  }) async {
    final store = await _loadStore();
    _requireAdmin(store, familyId, actorUserId);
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
    final cats = _list(store, 'categories')..add(cat.toMap());
    store['categories'] = cats;
    await _saveStore(store);
    return cat;
  }

  @override
  Future<ExpenseCategory> updateCategory({
    required String familyId,
    required String actorUserId,
    required ExpenseCategory category,
  }) async {
    final store = await _loadStore();
    _requireAdmin(store, familyId, actorUserId);
    final cats = _list(store, 'categories');
    final idx = cats.indexWhere((c) => c['id'] == category.id);
    if (idx >= 0) cats[idx] = category.toMap();
    store['categories'] = cats;
    await _saveStore(store);
    return category;
  }

  @override
  Future<void> deleteCategory({
    required String familyId,
    required String actorUserId,
    required String categoryId,
  }) async {
    final store = await _loadStore();
    _requireAdmin(store, familyId, actorUserId);
    final cats = _list(store, 'categories')
      ..removeWhere((c) => c['id'] == categoryId && c['isDefault'] != true);
    store['categories'] = cats;
    await _saveStore(store);
  }

  @override
  Future<List<Expense>> getExpenses(String familyId) async {
    final store = await _loadStore();
    final list = _list(store, 'expenses')
        .map(Expense.fromMap)
        .where((e) => e.familyId == familyId)
        .toList();
    list.sort((a, b) => b.expenseDate.compareTo(a.expenseDate));
    return list;
  }

  @override
  Future<List<ExpenseSplit>> getExpenseSplits(String familyId) async {
    final store = await _loadStore();
    return _list(store, 'expense_splits')
        .map(ExpenseSplit.fromMap)
        .where((s) => s.familyId == familyId)
        .toList();
  }

  @override
  Future<Expense> addExpense({
    required Expense expense,
    required List<ExpenseSplit> splits,
    required String actorName,
  }) async {
    final store = await _loadStore();
    final expenses = _list(store, 'expenses')..add(expense.toMap());
    final allSplits = _list(store, 'expense_splits')
      ..addAll(splits.map((s) => s.toMap()));
    final notifs = _list(store, 'notifications')
      ..insert(
        0,
        AppNotification(
          id: _uuid.v4(),
          familyId: expense.familyId,
          type: NotificationType.newExpense,
          title: 'New Expense: ${expense.title}',
          body:
              '$actorName recorded ${CurrencyFormatter.formatPaise(expense.amountPaise)}.',
          referenceId: expense.id,
          createdAt: DateTime.now(),
        ).toMap(),
      );
    store['expenses'] = expenses;
    store['expense_splits'] = allSplits;
    store['notifications'] = notifs;
    await _saveStore(store);
    return expense;
  }

  @override
  Future<Expense> updateExpense({
    required Expense expense,
    required List<ExpenseSplit> splits,
    required String actorUserId,
    required String actorName,
  }) async {
    final store = await _loadStore();
    final expenses = _list(store, 'expenses');
    final idx = expenses.indexWhere((e) => e['id'] == expense.id);
    if (idx >= 0) expenses[idx] = expense.toMap();
    final allSplits = _list(store, 'expense_splits')
      ..removeWhere((s) => s['expenseId'] == expense.id)
      ..addAll(splits.map((s) => s.toMap()));
    store['expenses'] = expenses;
    store['expense_splits'] = allSplits;
    await _saveStore(store);
    return expense;
  }

  @override
  Future<void> deleteExpense({
    required String familyId,
    required String expenseId,
    required String actorUserId,
  }) async {
    final store = await _loadStore();
    store['expenses'] = _list(store, 'expenses')
      ..removeWhere((e) => e['id'] == expenseId);
    store['expense_splits'] = _list(store, 'expense_splits')
      ..removeWhere((s) => s['expenseId'] == expenseId);
    await _saveStore(store);
  }

  @override
  Future<List<Settlement>> getSettlements(String familyId) async {
    final store = await _loadStore();
    final list = _list(store, 'settlements')
        .map(Settlement.fromMap)
        .where((s) => s.familyId == familyId)
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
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
    final store = await _loadStore();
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
    store['settlements'] = _list(store, 'settlements')..insert(0, s.toMap());
    await _saveStore(store);
    return s;
  }

  @override
  Future<Settlement> markSettlementPaid({
    required String familyId,
    required String settlementId,
    String? paymentMethod,
    String? note,
  }) async {
    final store = await _loadStore();
    final list = _list(store, 'settlements');
    final idx = list.indexWhere((s) => s['id'] == settlementId);
    final updated = Settlement.fromMap(list[idx]).copyWith(
      status: SettlementStatus.paid,
      paymentMethod: paymentMethod,
      note: note,
      paidAt: DateTime.now(),
    );
    list[idx] = updated.toMap();
    store['settlements'] = list;
    await _saveStore(store);
    return updated;
  }

  @override
  Future<Settlement> confirmSettlement({
    required String familyId,
    required String settlementId,
    required String confirmedByUserId,
  }) async {
    final store = await _loadStore();
    final list = _list(store, 'settlements');
    final idx = list.indexWhere((s) => s['id'] == settlementId);
    final now = DateTime.now();
    final updated = Settlement.fromMap(list[idx]).copyWith(
      status: SettlementStatus.confirmed,
      paidAt: now,
      confirmedAt: now,
      confirmedBy: confirmedByUserId,
    );
    list[idx] = updated.toMap();
    store['settlements'] = list;
    await _saveStore(store);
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
    final store = await _loadStore();
    final list = _list(store, 'notifications')
        .map(AppNotification.fromMap)
        .where((n) => n.familyId == familyId)
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> createNotification(AppNotification notification) async {
    final store = await _loadStore();
    store['notifications'] = _list(store, 'notifications')
      ..insert(0, notification.toMap());
    await _saveStore(store);
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    final store = await _loadStore();
    final list = _list(store, 'notifications');
    for (final n in list) {
      if (n['id'] == notificationId) n['isRead'] = true;
    }
    store['notifications'] = list;
    await _saveStore(store);
  }

  @override
  Future<void> markAllNotificationsRead(String familyId) async {
    final store = await _loadStore();
    final list = _list(store, 'notifications');
    for (final n in list) {
      if (n['familyId'] == familyId) n['isRead'] = true;
    }
    store['notifications'] = list;
    await _saveStore(store);
  }
}
