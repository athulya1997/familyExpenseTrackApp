import 'package:sqflite/sqflite.dart';

import '../../core/constants/default_categories.dart';
import '../../core/utils/password_hasher.dart';
import '../../models/expense_model.dart';
import '../../models/family_member_model.dart';
import '../../models/family_model.dart';
import '../../models/notification_model.dart';
import '../../models/settlement_model.dart';

class DemoSeedData {
  DemoSeedData._();

  static const String demoEmail = 'rajesh.sharma@family.in';
  static const String demoPassword = 'Family@123';
  static const String demoFamilyId = 'fam_sharma_demo';

  static Future<void> seedIfNeeded(Database db) async {
    final existing = await db.query(
      'families',
      where: 'id = ?',
      whereArgs: [demoFamilyId],
      limit: 1,
    );
    if (existing.isNotEmpty) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 10, 30);

    // Demo users (Father, Mother, Son, Daughter)
    final demoUsers = [
      (
        id: 'usr_father',
        name: 'Rajesh Sharma',
        email: demoEmail,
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

    await db.transaction((txn) async {
      final family = FamilyGroup(
        id: demoFamilyId,
        name: 'Sharma Family',
        description: 'Monthly household, utilities, groceries & shared expenses',
        inviteCode: 'FAM-SHRM26',
        createdBy: 'usr_father',
        createdAt: now.subtract(const Duration(days: 60)),
      );
      await txn.insert('families', family.toMap());

      for (final u in demoUsers) {
        final salt = PasswordHasher.generateSalt();
        final hash = PasswordHasher.hashPassword(demoPassword, salt);
        await txn.insert('users', {
          'id': u.id,
          'fullName': u.name,
          'email': u.email,
          'phone': u.phone,
          'photoUrl': null,
          'activeFamilyId': demoFamilyId,
          'passwordHash': hash,
          'passwordSalt': salt,
          'createdAt': now.subtract(const Duration(days: 60)).toIso8601String(),
          'updatedAt': now.toIso8601String(),
        });

        final member = FamilyMember(
          id: u.memberId,
          familyId: demoFamilyId,
          userId: u.id,
          displayName: u.name,
          email: u.email,
          relationLabel: u.relation,
          role: u.role,
          avatarColorHex: u.color,
          isActive: true,
          joinedAt: now.subtract(const Duration(days: 60)),
        );
        final memberMap = member.toMap();
        memberMap['isActive'] = 1;
        await txn.insert('family_members', memberMap);
      }

      // 13 default categories
      final cats = DefaultCategories.buildForFamily(
        familyId: demoFamilyId,
        createdBy: 'usr_father',
        deterministicIds: true,
      );
      for (final c in cats) {
        final map = c.toMap();
        map['isDefault'] = c.isDefault ? 1 : 0;
        await txn.insert('categories', map);
      }

      final allMembers = ['mem_father', 'mem_mother', 'mem_son', 'mem_daughter'];

      Future<void> insertExpense({
        required String id,
        required String title,
        required int amountPaise,
        required String categorySlug,
        required String paidBy,
        required SplitType splitType,
        required DateTime date,
        required String description,
        required List<String> splitAmong,
      }) async {
        final exp = Expense(
          id: id,
          familyId: demoFamilyId,
          title: title,
          amountPaise: amountPaise,
          categoryId: '${demoFamilyId}_cat_$categorySlug',
          description: description,
          paidByMemberId: paidBy,
          splitType: splitType,
          expenseDate: date,
          createdBy: 'usr_father',
          createdAt: date,
          updatedAt: date,
        );
        await txn.insert('expenses', exp.toMap());

        final count = splitAmong.length;
        final base = amountPaise ~/ count;
        final rem = amountPaise % count;
        for (int i = 0; i < count; i++) {
          final share = base + (i < rem ? 1 : 0);
          await txn.insert('expense_splits', {
            'id': '${id}_sp_$i',
            'expenseId': id,
            'familyId': demoFamilyId,
            'memberId': splitAmong[i],
            'amountPaise': share,
            'percentage': 100.0 / count,
          });
        }
      }

      // Today's sample expense matching prompt example (₹4,000 split equally across 4 = ₹1,000 each)
      await insertExpense(
        id: 'exp_demo_1',
        title: 'Monthly Supermarket Groceries',
        amountPaise: 400000,
        categorySlug: 'groceries',
        paidBy: 'mem_father',
        splitType: SplitType.equal,
        date: today,
        description: 'Rice, dal, cooking oil, vegetables and pantry essentials',
        splitAmong: allMembers,
      );

      await insertExpense(
        id: 'exp_demo_2',
        title: 'House Rent - Current Month',
        amountPaise: 2400000,
        categorySlug: 'house_rent',
        paidBy: 'mem_father',
        splitType: SplitType.equal,
        date: DateTime(now.year, now.month, 2, 11, 15),
        description: 'Monthly 3BHK apartment rent transfer',
        splitAmong: allMembers,
      );

      await insertExpense(
        id: 'exp_demo_3',
        title: 'BESCOM Electricity Bill',
        amountPaise: 285000,
        categorySlug: 'electricity',
        paidBy: 'mem_mother',
        splitType: SplitType.equal,
        date: DateTime(now.year, now.month, 4, 16, 40),
        description: 'Monthly electricity bill paid via UPI',
        splitAmong: allMembers,
      );

      await insertExpense(
        id: 'exp_demo_4',
        title: 'Airtel Fiber Broadband',
        amountPaise: 119900,
        categorySlug: 'internet',
        paidBy: 'mem_son',
        splitType: SplitType.equal,
        date: DateTime(now.year, now.month, 5, 19, 20),
        description: '300 Mbps family Wi-Fi monthly plan',
        splitAmong: allMembers,
      );

      await insertExpense(
        id: 'exp_demo_5',
        title: 'Family Dinner at Dakshin',
        amountPaise: 260000,
        categorySlug: 'food',
        paidBy: 'mem_daughter',
        splitType: SplitType.equal,
        date: now.subtract(const Duration(days: 3)),
        description: 'Weekend family dinner celebration',
        splitAmong: allMembers,
      );

      await insertExpense(
        id: 'exp_demo_6',
        title: 'Apollo Pharmacy & Health Checkup',
        amountPaise: 320000,
        categorySlug: 'medical',
        paidBy: 'mem_mother',
        splitType: SplitType.equal,
        date: now.subtract(const Duration(days: 8)),
        description: 'Regular medicines and vitamin supplements',
        splitAmong: allMembers,
      );

      await insertExpense(
        id: 'exp_demo_7',
        title: 'Metro & Fuel Recharge',
        amountPaise: 240000,
        categorySlug: 'transportation',
        paidBy: 'mem_son',
        splitType: SplitType.equal,
        date: now.subtract(const Duration(days: 15)),
        description: 'Monthly commute and petrol',
        splitAmong: allMembers,
      );

      await insertExpense(
        id: 'exp_demo_8',
        title: 'Previous Month Groceries & Water',
        amountPaise: 650000,
        categorySlug: 'groceries',
        paidBy: 'mem_father',
        splitType: SplitType.equal,
        date: DateTime(now.year, now.month - 1, 14, 18, 0),
        description: 'Last month household supplies',
        splitAmong: allMembers,
      );

      await insertExpense(
        id: 'exp_demo_9',
        title: 'Previous Month Rent',
        amountPaise: 2400000,
        categorySlug: 'house_rent',
        paidBy: 'mem_father',
        splitType: SplitType.equal,
        date: DateTime(now.year, now.month - 1, 2, 10, 0),
        description: 'Previous month apartment rent',
        splitAmong: allMembers,
      );

      // Sample confirmed & pending settlements
      final confirmedSettlement = Settlement(
        id: 'stl_demo_1',
        familyId: demoFamilyId,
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
      );
      await txn.insert('settlements', confirmedSettlement.toMap());

      final pendingSettlement = Settlement(
        id: 'stl_demo_2',
        familyId: demoFamilyId,
        fromMemberId: 'mem_son',
        toMemberId: 'mem_father',
        amountPaise: 300000,
        status: SettlementStatus.paid,
        note: 'Transferred via Google Pay',
        paymentMethod: 'UPI',
        createdAt: now.subtract(const Duration(days: 1)),
        paidAt: now.subtract(const Duration(days: 1)),
      );
      await txn.insert('settlements', pendingSettlement.toMap());

      // Sample notifications
      final notifications = [
        AppNotification(
          id: 'notif_demo_1',
          familyId: demoFamilyId,
          type: NotificationType.newExpense,
          title: 'New Expense: Monthly Supermarket Groceries',
          body: 'Rajesh Sharma added ₹4,000.00 split equally among 4 members.',
          referenceId: 'exp_demo_1',
          isRead: false,
          createdAt: today,
        ),
        AppNotification(
          id: 'notif_demo_2',
          familyId: demoFamilyId,
          type: NotificationType.settlementReminder,
          title: 'Settlement Awaiting Confirmation',
          body: 'Aarav Sharma marked ₹3,000.00 as paid to Rajesh Sharma via UPI.',
          referenceId: 'stl_demo_2',
          isRead: false,
          createdAt: now.subtract(const Duration(hours: 6)),
        ),
        AppNotification(
          id: 'notif_demo_3',
          familyId: demoFamilyId,
          type: NotificationType.monthlySummary,
          title: 'Monthly Expense Summary Ready',
          body: 'View this month\'s category breakdown and export PDF/Excel reports.',
          isRead: true,
          createdAt: now.subtract(const Duration(days: 2)),
        ),
      ];

      for (final n in notifications) {
        final map = n.toMap();
        map['isRead'] = n.isRead ? 1 : 0;
        await txn.insert('notifications', map);
      }
    });
  }
}
