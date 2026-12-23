import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const String _dbName = 'family_expense_sharing.db';
  static const int _dbVersion = 1;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    _db = await openDatabase(
      fullPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        fullName TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        phone TEXT,
        photoUrl TEXT,
        activeFamilyId TEXT,
        passwordHash TEXT NOT NULL,
        passwordSalt TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE families (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        inviteCode TEXT NOT NULL UNIQUE,
        createdBy TEXT NOT NULL,
        currencyCode TEXT NOT NULL DEFAULT 'INR',
        currencySymbol TEXT NOT NULL DEFAULT '₹',
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE family_members (
        id TEXT PRIMARY KEY,
        familyId TEXT NOT NULL,
        userId TEXT,
        displayName TEXT NOT NULL,
        email TEXT,
        relationLabel TEXT,
        role TEXT NOT NULL,
        avatarColorHex TEXT,
        isActive INTEGER NOT NULL DEFAULT 1,
        joinedAt TEXT NOT NULL,
        FOREIGN KEY (familyId) REFERENCES families(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        familyId TEXT NOT NULL,
        name TEXT NOT NULL,
        iconKey TEXT NOT NULL,
        colorValue INTEGER NOT NULL,
        isDefault INTEGER NOT NULL DEFAULT 0,
        createdBy TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (familyId) REFERENCES families(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        familyId TEXT NOT NULL,
        title TEXT NOT NULL,
        amountPaise INTEGER NOT NULL,
        categoryId TEXT NOT NULL,
        description TEXT,
        paidByMemberId TEXT NOT NULL,
        splitType TEXT NOT NULL,
        expenseDate TEXT NOT NULL,
        receiptPath TEXT,
        currencyCode TEXT NOT NULL DEFAULT 'INR',
        createdBy TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (familyId) REFERENCES families(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE expense_splits (
        id TEXT PRIMARY KEY,
        expenseId TEXT NOT NULL,
        familyId TEXT NOT NULL,
        memberId TEXT NOT NULL,
        amountPaise INTEGER NOT NULL,
        percentage REAL,
        FOREIGN KEY (expenseId) REFERENCES expenses(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE settlements (
        id TEXT PRIMARY KEY,
        familyId TEXT NOT NULL,
        fromMemberId TEXT NOT NULL,
        toMemberId TEXT NOT NULL,
        amountPaise INTEGER NOT NULL,
        status TEXT NOT NULL,
        note TEXT,
        paymentMethod TEXT,
        createdAt TEXT NOT NULL,
        paidAt TEXT,
        confirmedAt TEXT,
        confirmedBy TEXT,
        FOREIGN KEY (familyId) REFERENCES families(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE notifications (
        id TEXT PRIMARY KEY,
        familyId TEXT NOT NULL,
        recipientUserId TEXT,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        referenceId TEXT,
        isRead INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (familyId) REFERENCES families(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_members_family ON family_members(familyId)',
    );
    await db.execute(
      'CREATE INDEX idx_expenses_family_date ON expenses(familyId, expenseDate)',
    );
    await db.execute(
      'CREATE INDEX idx_splits_expense ON expense_splits(expenseId)',
    );
    await db.execute(
      'CREATE INDEX idx_settlements_family ON settlements(familyId)',
    );
    await db.execute(
      'CREATE INDEX idx_notifications_family ON notifications(familyId)',
    );
  }
}
