import '../../models/category_model.dart';
import '../../models/expense_model.dart';
import '../../models/expense_split_model.dart';
import '../../models/family_member_model.dart';
import '../../models/family_model.dart';
import '../../models/notification_model.dart';
import '../../models/settlement_model.dart';
import '../../models/user_model.dart';

class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

abstract class AppRepository {
  bool get isFirebaseBackend;

  // Authentication & Profile
  Future<AppUser?> restoreSession();

  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AppUser> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  });

  Future<AppUser> signInWithGoogle();

  Future<void> sendPasswordReset({required String email});

  Future<AppUser> updateUserProfile({
    required String userId,
    required String fullName,
    String? phone,
  });

  Future<void> signOut();

  // Family Management
  Future<List<FamilyGroup>> getUserFamilies(String userId);

  Future<FamilyGroup?> getFamilyById(String familyId);

  Future<FamilyGroup> createFamily({
    required AppUser user,
    required String name,
    String? description,
    String? relationLabel,
  });

  Future<FamilyGroup> joinFamilyByInviteCode({
    required AppUser user,
    required String inviteCode,
    String? relationLabel,
  });

  Future<AppUser> switchActiveFamily({
    required String userId,
    required String familyId,
  });

  Future<List<FamilyMember>> getFamilyMembers(String familyId);

  Future<FamilyMember> addFamilyMember({
    required String familyId,
    required String actorUserId,
    required String displayName,
    String? email,
    String? relationLabel,
    required MemberRole role,
  });

  Future<FamilyMember> updateFamilyMember({
    required String familyId,
    required String actorUserId,
    required FamilyMember member,
  });

  Future<void> removeFamilyMember({
    required String familyId,
    required String actorUserId,
    required String memberId,
  });

  // Categories
  Future<List<ExpenseCategory>> getCategories(String familyId);

  Future<ExpenseCategory> createCategory({
    required String familyId,
    required String actorUserId,
    required String name,
    required String iconKey,
    required int colorValue,
  });

  Future<ExpenseCategory> updateCategory({
    required String familyId,
    required String actorUserId,
    required ExpenseCategory category,
  });

  Future<void> deleteCategory({
    required String familyId,
    required String actorUserId,
    required String categoryId,
  });

  // Expenses & Splits
  Future<List<Expense>> getExpenses(String familyId);

  Future<List<ExpenseSplit>> getExpenseSplits(String familyId);

  Future<Expense> addExpense({
    required Expense expense,
    required List<ExpenseSplit> splits,
    required String actorName,
  });

  Future<Expense> updateExpense({
    required Expense expense,
    required List<ExpenseSplit> splits,
    required String actorUserId,
    required String actorName,
  });

  Future<void> deleteExpense({
    required String familyId,
    required String expenseId,
    required String actorUserId,
  });

  // Settlements
  Future<List<Settlement>> getSettlements(String familyId);

  Future<Settlement> createSettlement({
    required String familyId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    required SettlementStatus status,
    String? note,
    String? paymentMethod,
    String? confirmedByUserId,
  });

  Future<Settlement> markSettlementPaid({
    required String familyId,
    required String settlementId,
    String? paymentMethod,
    String? note,
  });

  Future<Settlement> confirmSettlement({
    required String familyId,
    required String settlementId,
    required String confirmedByUserId,
  });

  Future<void> sendSettlementReminder({
    required String familyId,
    required String fromMemberName,
    required String toMemberName,
    required int amountPaise,
    String? recipientUserId,
  });

  // Notifications
  Future<List<AppNotification>> getNotifications(String familyId);

  Future<void> createNotification(AppNotification notification);

  Future<void> markNotificationRead(String notificationId);

  Future<void> markAllNotificationsRead(String familyId);
}
