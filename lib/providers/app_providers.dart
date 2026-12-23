import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../core/utils/settlement_calculator.dart';
import '../core/utils/split_calculator.dart';
import '../data/repositories/app_repository.dart';
import '../data/repositories/repository_factory.dart';
import '../models/category_model.dart';
import '../models/expense_model.dart';
import '../models/expense_split_model.dart';
import '../models/family_member_model.dart';
import '../models/family_model.dart';
import '../models/notification_model.dart';
import '../models/report_models.dart';
import '../models/settlement_model.dart';
import '../models/user_model.dart';
import '../services/receipt_storage_service.dart';

final repositoryProvider = Provider<AppRepository>((ref) {
  return RepositoryFactory.create();
});

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'app_theme_mode';

  @override
  ThemeMode build() {
    _load();
    return ThemeMode.light;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved == 'dark') {
      state = ThemeMode.dark;
    } else if (saved == 'system') {
      state = ThemeMode.system;
    } else {
      state = ThemeMode.light;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }

  Future<void> toggleDark(bool isDark) =>
      setThemeMode(isDark ? ThemeMode.dark : ThemeMode.light);
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class AuthState {
  final bool isInitializing;
  final bool isBusy;
  final AppUser? user;
  final String? error;

  const AuthState({
    this.isInitializing = false,
    this.isBusy = false,
    this.user,
    this.error,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    bool? isInitializing,
    bool? isBusy,
    AppUser? user,
    bool clearUser = false,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      isInitializing: isInitializing ?? this.isInitializing,
      isBusy: isBusy ?? this.isBusy,
      user: clearUser ? null : (user ?? this.user),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthController extends Notifier<AuthState> {
  AppRepository get _repo => ref.read(repositoryProvider);

  @override
  AuthState build() {
    return const AuthState(isInitializing: true);
  }

  Future<void> initialize() async {
    state = state.copyWith(isInitializing: true, clearError: true);
    try {
      final user = await _repo.restoreSession();
      state = AuthState(isInitializing: false, user: user);
      if (user != null) {
        await ref.read(familyWorkspaceProvider.notifier).loadForUser(user);
      }
    } catch (e) {
      state = AuthState(isInitializing: false, error: e.toString());
    }
  }

  Future<bool> signInWithEmail(String email, String password) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final user = await _repo.signInWithEmail(
        email: email,
        password: password,
      );
      state = AuthState(user: user);
      await ref.read(familyWorkspaceProvider.notifier).loadForUser(user);
      return true;
    } catch (e) {
      state = state.copyWith(isBusy: false, error: e.toString());
      return false;
    }
  }

  Future<bool> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final user = await _repo.registerWithEmail(
        fullName: fullName,
        email: email,
        password: password,
        phone: phone,
      );
      state = AuthState(user: user);
      await ref.read(familyWorkspaceProvider.notifier).loadForUser(user);
      return true;
    } catch (e) {
      state = state.copyWith(isBusy: false, error: e.toString());
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final user = await _repo.signInWithGoogle();
      state = AuthState(user: user);
      await ref.read(familyWorkspaceProvider.notifier).loadForUser(user);
      return true;
    } catch (e) {
      state = state.copyWith(isBusy: false, error: e.toString());
      return false;
    }
  }

  Future<void> sendPasswordReset(String email) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await _repo.sendPasswordReset(email: email);
      state = state.copyWith(isBusy: false);
    } catch (e) {
      state = state.copyWith(isBusy: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> updateProfile({
    required String fullName,
    String? phone,
  }) async {
    final current = state.user;
    if (current == null) return;
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final updated = await _repo.updateUserProfile(
        userId: current.id,
        fullName: fullName,
        phone: phone,
      );
      state = state.copyWith(isBusy: false, user: updated);
      await ref.read(familyWorkspaceProvider.notifier).refresh();
    } catch (e) {
      state = state.copyWith(isBusy: false, error: e.toString());
      rethrow;
    }
  }

  void updateLocalUser(AppUser user) {
    state = state.copyWith(user: user);
  }

  Future<void> signOut() async {
    await _repo.signOut();
    ref.read(familyWorkspaceProvider.notifier).reset();
    state = const AuthState(isInitializing: false);
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

class FamilyWorkspaceState {
  final bool isLoading;
  final String? error;
  final List<FamilyGroup> families;
  final FamilyGroup? activeFamily;
  final List<FamilyMember> members;
  final List<ExpenseCategory> categories;
  final List<Expense> expenses;
  final List<ExpenseSplit> splits;
  final List<Settlement> settlements;
  final List<AppNotification> notifications;

  const FamilyWorkspaceState({
    this.isLoading = false,
    this.error,
    this.families = const [],
    this.activeFamily,
    this.members = const [],
    this.categories = const [],
    this.expenses = const [],
    this.splits = const [],
    this.settlements = const [],
    this.notifications = const [],
  });

  FamilyMember? memberForUser(String? userId) {
    if (userId == null) return null;
    return members.where((m) => m.userId == userId).firstOrNull;
  }

  bool isUserAdmin(String? userId) {
    final m = memberForUser(userId);
    if (m != null) return m.isAdmin;
    return activeFamily?.createdBy == userId;
  }

  Map<String, FamilyMember> get memberMap => {
        for (final m in members) m.id: m,
      };

  Map<String, ExpenseCategory> get categoryMap => {
        for (final c in categories) c.id: c,
      };

  List<MemberBalance> get memberBalances =>
      SettlementCalculator.calculateMemberBalances(
        members: members,
        expenses: expenses,
        splits: splits,
        settlements: settlements,
      );

  List<DebtTransfer> get suggestedSettlements =>
      SettlementCalculator.simplifyDebts(memberBalances);

  int get totalExpensesPaise =>
      expenses.fold<int>(0, (sum, e) => sum + e.amountPaise);

  int get currentMonthExpensesPaise {
    final now = DateTime.now();
    return expenses
        .where(
          (e) =>
              e.expenseDate.year == now.year && e.expenseDate.month == now.month,
        )
        .fold<int>(0, (sum, e) => sum + e.amountPaise);
  }

  int get previousMonthExpensesPaise {
    final now = DateTime.now();
    final prevMonth = DateTime(now.year, now.month - 1);
    return expenses
        .where(
          (e) =>
              e.expenseDate.year == prevMonth.year &&
              e.expenseDate.month == prevMonth.month,
        )
        .fold<int>(0, (sum, e) => sum + e.amountPaise);
  }

  int get todayExpensesPaise {
    final now = DateTime.now();
    return expenses
        .where(
          (e) =>
              e.expenseDate.year == now.year &&
              e.expenseDate.month == now.month &&
              e.expenseDate.day == now.day,
        )
        .fold<int>(0, (sum, e) => sum + e.amountPaise);
  }

  int get pendingSettlementsPaise =>
      SettlementCalculator.totalOutstandingPaise(suggestedSettlements);

  int get unreadNotificationCount =>
      notifications.where((n) => !n.isRead).length;

  List<ExpenseSplit> splitsForExpense(String expenseId) =>
      splits.where((s) => s.expenseId == expenseId).toList();

  FamilyWorkspaceState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
    List<FamilyGroup>? families,
    FamilyGroup? activeFamily,
    bool clearActiveFamily = false,
    List<FamilyMember>? members,
    List<ExpenseCategory>? categories,
    List<Expense>? expenses,
    List<ExpenseSplit>? splits,
    List<Settlement>? settlements,
    List<AppNotification>? notifications,
  }) {
    return FamilyWorkspaceState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      families: families ?? this.families,
      activeFamily:
          clearActiveFamily ? null : (activeFamily ?? this.activeFamily),
      members: members ?? this.members,
      categories: categories ?? this.categories,
      expenses: expenses ?? this.expenses,
      splits: splits ?? this.splits,
      settlements: settlements ?? this.settlements,
      notifications: notifications ?? this.notifications,
    );
  }
}

class FamilyWorkspaceNotifier extends Notifier<FamilyWorkspaceState> {
  final _uuid = const Uuid();
  AppRepository get _repo => ref.read(repositoryProvider);
  AppUser? get _currentUser => ref.read(authControllerProvider).user;

  @override
  FamilyWorkspaceState build() => const FamilyWorkspaceState();

  void reset() {
    state = const FamilyWorkspaceState();
  }

  Future<void> loadForUser(AppUser user) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final families = await _repo.getUserFamilies(user.id);
      if (families.isEmpty) {
        state = const FamilyWorkspaceState(isLoading: false);
        return;
      }

      FamilyGroup active = families.first;
      if (user.activeFamilyId != null) {
        final match = families.where((f) => f.id == user.activeFamilyId);
        if (match.isNotEmpty) active = match.first;
      }

      await _loadFamilyData(families: families, activeFamily: active);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refresh() async {
    final user = _currentUser;
    if (user == null) return;
    await loadForUser(user);
  }

  Future<void> _loadFamilyData({
    required List<FamilyGroup> families,
    required FamilyGroup activeFamily,
  }) async {
    final results = await Future.wait([
      _repo.getFamilyMembers(activeFamily.id),
      _repo.getCategories(activeFamily.id),
      _repo.getExpenses(activeFamily.id),
      _repo.getExpenseSplits(activeFamily.id),
      _repo.getSettlements(activeFamily.id),
      _repo.getNotifications(activeFamily.id),
    ]);

    state = FamilyWorkspaceState(
      isLoading: false,
      families: families,
      activeFamily: activeFamily,
      members: results[0] as List<FamilyMember>,
      categories: results[1] as List<ExpenseCategory>,
      expenses: results[2] as List<Expense>,
      splits: results[3] as List<ExpenseSplit>,
      settlements: results[4] as List<Settlement>,
      notifications: results[5] as List<AppNotification>,
    );
  }

  Future<void> createFamily({
    required String name,
    String? description,
    String? relationLabel,
  }) async {
    final user = _currentUser;
    if (user == null) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final family = await _repo.createFamily(
        user: user,
        name: name,
        description: description,
        relationLabel: relationLabel,
      );
      ref
          .read(authControllerProvider.notifier)
          .updateLocalUser(user.copyWith(activeFamilyId: family.id));
      final families = await _repo.getUserFamilies(user.id);
      await _loadFamilyData(families: families, activeFamily: family);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> joinFamily({
    required String inviteCode,
    String? relationLabel,
  }) async {
    final user = _currentUser;
    if (user == null) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final family = await _repo.joinFamilyByInviteCode(
        user: user,
        inviteCode: inviteCode,
        relationLabel: relationLabel,
      );
      ref
          .read(authControllerProvider.notifier)
          .updateLocalUser(user.copyWith(activeFamilyId: family.id));
      final families = await _repo.getUserFamilies(user.id);
      await _loadFamilyData(families: families, activeFamily: family);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> switchFamily(String familyId) async {
    final user = _currentUser;
    if (user == null) return;
    state = state.copyWith(isLoading: true);
    final updated = await _repo.switchActiveFamily(
      userId: user.id,
      familyId: familyId,
    );
    ref.read(authControllerProvider.notifier).updateLocalUser(updated);
    await loadForUser(updated);
  }

  Future<void> addMember({
    required String displayName,
    String? email,
    String? relationLabel,
    required MemberRole role,
  }) async {
    final user = _currentUser;
    final family = state.activeFamily;
    if (user == null || family == null) return;
    await _repo.addFamilyMember(
      familyId: family.id,
      actorUserId: user.id,
      displayName: displayName,
      email: email,
      relationLabel: relationLabel,
      role: role,
    );
    await refresh();
  }

  Future<void> updateMember(FamilyMember member) async {
    final user = _currentUser;
    final family = state.activeFamily;
    if (user == null || family == null) return;
    await _repo.updateFamilyMember(
      familyId: family.id,
      actorUserId: user.id,
      member: member,
    );
    await refresh();
  }

  Future<void> removeMember(String memberId) async {
    final user = _currentUser;
    final family = state.activeFamily;
    if (user == null || family == null) return;
    await _repo.removeFamilyMember(
      familyId: family.id,
      actorUserId: user.id,
      memberId: memberId,
    );
    await refresh();
  }

  Future<void> createCategory({
    required String name,
    required String iconKey,
    required int colorValue,
  }) async {
    final user = _currentUser;
    final family = state.activeFamily;
    if (user == null || family == null) return;
    await _repo.createCategory(
      familyId: family.id,
      actorUserId: user.id,
      name: name,
      iconKey: iconKey,
      colorValue: colorValue,
    );
    await refresh();
  }

  Future<void> deleteCategory(String categoryId) async {
    final user = _currentUser;
    final family = state.activeFamily;
    if (user == null || family == null) return;
    await _repo.deleteCategory(
      familyId: family.id,
      actorUserId: user.id,
      categoryId: categoryId,
    );
    await refresh();
  }

  Future<void> saveExpense({
    Expense? existing,
    required String title,
    required int amountPaise,
    required String categoryId,
    String? description,
    required String paidByMemberId,
    required SplitType splitType,
    required List<String> splitMemberIds,
    Map<String, int> customAmountsPaise = const {},
    Map<String, double> percentages = const {},
    required DateTime expenseDate,
    String? receiptSourcePath,
  }) async {
    final user = _currentUser;
    final family = state.activeFamily;
    if (user == null || family == null) return;

    final now = DateTime.now();
    final expenseId = existing?.id ?? _uuid.v4();

    String? finalReceiptPath = existing?.receiptPath;
    if (receiptSourcePath != null &&
        receiptSourcePath != existing?.receiptPath) {
      finalReceiptPath = await ReceiptStorageService.saveReceipt(
        sourcePath: receiptSourcePath,
        familyId: family.id,
        expenseId: expenseId,
        useFirebaseStorage: _repo.isFirebaseBackend,
      );
    }

    final splits = SplitCalculator.buildSplitModels(
      expenseId: expenseId,
      familyId: family.id,
      totalPaise: amountPaise,
      splitType: splitType,
      memberIds: splitMemberIds,
      customAmountsPaise: customAmountsPaise,
      percentages: percentages,
      idGenerator: _uuid.v4,
    );

    final expense = Expense(
      id: expenseId,
      familyId: family.id,
      title: title.trim(),
      amountPaise: amountPaise,
      categoryId: categoryId,
      description:
          description?.trim().isEmpty == true ? null : description?.trim(),
      paidByMemberId: paidByMemberId,
      splitType: splitType,
      expenseDate: expenseDate,
      receiptPath: finalReceiptPath,
      currencyCode: 'INR',
      createdBy: existing?.createdBy ?? user.id,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    if (existing == null) {
      await _repo.addExpense(
        expense: expense,
        splits: splits,
        actorName: user.fullName,
      );
    } else {
      await _repo.updateExpense(
        expense: expense,
        splits: splits,
        actorUserId: user.id,
        actorName: user.fullName,
      );
    }
    await refresh();
  }

  Future<void> deleteExpense(String expenseId) async {
    final user = _currentUser;
    final family = state.activeFamily;
    if (user == null || family == null) return;
    await _repo.deleteExpense(
      familyId: family.id,
      expenseId: expenseId,
      actorUserId: user.id,
    );
    await refresh();
  }

  Future<void> recordSettlement({
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    required SettlementStatus status,
    String? paymentMethod,
    String? note,
  }) async {
    final user = _currentUser;
    final family = state.activeFamily;
    if (user == null || family == null) return;
    await _repo.createSettlement(
      familyId: family.id,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      status: status,
      paymentMethod: paymentMethod,
      note: note,
      confirmedByUserId:
          status == SettlementStatus.confirmed ? user.id : null,
    );
    await refresh();
  }

  Future<void> markSettlementPaid(
    String settlementId, {
    String? paymentMethod,
    String? note,
  }) async {
    final family = state.activeFamily;
    if (family == null) return;
    await _repo.markSettlementPaid(
      familyId: family.id,
      settlementId: settlementId,
      paymentMethod: paymentMethod,
      note: note,
    );
    await refresh();
  }

  Future<void> confirmSettlement(String settlementId) async {
    final user = _currentUser;
    final family = state.activeFamily;
    if (user == null || family == null) return;
    await _repo.confirmSettlement(
      familyId: family.id,
      settlementId: settlementId,
      confirmedByUserId: user.id,
    );
    await refresh();
  }

  Future<void> sendSettlementReminder(DebtTransfer transfer) async {
    final family = state.activeFamily;
    if (family == null) return;
    await _repo.sendSettlementReminder(
      familyId: family.id,
      fromMemberName: transfer.fromMember.displayName,
      toMemberName: transfer.toMember.displayName,
      amountPaise: transfer.amountPaise,
      recipientUserId: transfer.fromMember.userId,
    );
    await refresh();
  }

  Future<void> markNotificationRead(String id) async {
    await _repo.markNotificationRead(id);
    await refresh();
  }

  Future<void> markAllNotificationsRead() async {
    final family = state.activeFamily;
    if (family == null) return;
    await _repo.markAllNotificationsRead(family.id);
    await refresh();
  }
}

final familyWorkspaceProvider =
    NotifierProvider<FamilyWorkspaceNotifier, FamilyWorkspaceState>(
  FamilyWorkspaceNotifier.new,
);
