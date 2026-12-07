import 'dart:ffi';
import 'dart:io';

import 'package:sqlite3/open.dart' as sqlite_open;
import 'package:sqlite3/sqlite3.dart';

import 'auth.dart';
import 'money.dart';

/// Owns the SQLite connection, schema and demo seed data.
class SamatvaDatabase {
  SamatvaDatabase._(this.db);

  final Database db;

  static SamatvaDatabase open(String path, {AuthService? auth}) {
    _ensureSqliteLoader();
    final database = sqlite3.open(path);
    final store = SamatvaDatabase._(database);
    store._configure();
    store._migrate();
    store._seed(auth ?? AuthService(secret: 'seed'));
    return store;
  }

  /// Ubuntu ships sqlite as `libsqlite3.so.0` without the `-dev` symlink.
  static void _ensureSqliteLoader() {
    if (!Platform.isLinux) return;
    sqlite_open.open.overrideFor(
      sqlite_open.OperatingSystem.linux,
      () => DynamicLibrary.open('libsqlite3.so.0'),
    );
  }

  void close() => db.dispose();

  void _configure() {
    db.execute('PRAGMA foreign_keys = ON;');
    db.execute('PRAGMA journal_mode = WAL;');
    db.execute('PRAGMA busy_timeout = 5000;');
  }

  void _migrate() {
    db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE COLLATE NOCASE,
        password TEXT,
        avatar_color INTEGER NOT NULL DEFAULT 0,
        is_placeholder INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      );
    ''');
    db.execute('''
      CREATE TABLE IF NOT EXISTS groups (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        emoji TEXT NOT NULL DEFAULT '✈️',
        cover INTEGER NOT NULL DEFAULT 0,
        currency TEXT NOT NULL DEFAULT 'INR',
        budget_cents INTEGER,
        invite_code TEXT NOT NULL UNIQUE,
        created_by TEXT NOT NULL REFERENCES users(id),
        created_at TEXT NOT NULL
      );
    ''');
    db.execute('''
      CREATE TABLE IF NOT EXISTS group_members (
        group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        joined_at TEXT NOT NULL,
        PRIMARY KEY (group_id, user_id)
      );
    ''');
    db.execute('''
      CREATE TABLE IF NOT EXISTS expenses (
        id TEXT PRIMARY KEY,
        group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
        description TEXT NOT NULL,
        amount_cents INTEGER NOT NULL,
        currency TEXT NOT NULL,
        category TEXT NOT NULL,
        paid_by TEXT NOT NULL REFERENCES users(id),
        split_type TEXT NOT NULL,
        notes TEXT,
        spent_at TEXT NOT NULL,
        created_by TEXT NOT NULL REFERENCES users(id),
        created_at TEXT NOT NULL
      );
    ''');
    db.execute('''
      CREATE TABLE IF NOT EXISTS expense_splits (
        expense_id TEXT NOT NULL REFERENCES expenses(id) ON DELETE CASCADE,
        user_id TEXT NOT NULL REFERENCES users(id),
        amount_cents INTEGER NOT NULL,
        weight REAL,
        PRIMARY KEY (expense_id, user_id)
      );
    ''');
    db.execute('''
      CREATE TABLE IF NOT EXISTS settlements (
        id TEXT PRIMARY KEY,
        group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
        from_user TEXT NOT NULL REFERENCES users(id),
        to_user TEXT NOT NULL REFERENCES users(id),
        amount_cents INTEGER NOT NULL,
        note TEXT,
        created_by TEXT NOT NULL REFERENCES users(id),
        created_at TEXT NOT NULL
      );
    ''');
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_expenses_group ON expenses(group_id, spent_at DESC);',
    );
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_splits_user ON expense_splits(user_id);',
    );
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_settlements_group ON settlements(group_id, created_at DESC);',
    );
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_members_user ON group_members(user_id);',
    );
  }

  // ---------------------------------------------------------------------------
  // Demo seed
  // ---------------------------------------------------------------------------

  void _seed(AuthService auth) {
    final count = db.select('SELECT COUNT(*) AS c FROM users;').first['c'] as int;
    if (count > 0) return;

    final now = DateTime.now().toUtc();
    String ago(int days, [int hours = 0]) => now
        .subtract(Duration(days: days, hours: hours))
        .toIso8601String();

    final hash = auth.hashPassword('demo1234');

    final users = <String, Map<String, Object?>>{
      'aarav': {
        'name': 'Aarav Shah',
        'email': 'aarav@demo.app',
        'color': 0,
      },
      'meera': {
        'name': 'Meera Iyer',
        'email': 'meera@demo.app',
        'color': 2,
      },
      'rohan': {
        'name': 'Rohan Verma',
        'email': 'rohan@demo.app',
        'color': 3,
      },
      'isha': {
        'name': 'Isha Nair',
        'email': 'isha@demo.app',
        'color': 1,
      },
      'kabir': {
        'name': 'Kabir Rao',
        'email': 'kabir@demo.app',
        'color': 4,
      },
    };

    final ids = <String, String>{};
    final insertUser = db.prepare('''
      INSERT INTO users (id, name, email, password, avatar_color, is_placeholder, created_at)
      VALUES (?, ?, ?, ?, ?, 0, ?);
    ''');
    users.forEach((key, value) {
      final id = 'u_$key';
      ids[key] = id;
      insertUser.execute([
        id,
        value['name'],
        value['email'],
        hash,
        value['color'],
        ago(90),
      ]);
    });
    insertUser.dispose();

    // A placeholder member: lives in the group but has not signed up yet.
    final placeholderId = 'u_ananya';
    db.execute('''
      INSERT INTO users (id, name, email, password, avatar_color, is_placeholder, created_at)
      VALUES (?, ?, ?, NULL, 5, 1, ?);
    ''', [placeholderId, 'Ananya Desai', 'ananya@demo.app', ago(30)]);
    ids['ananya'] = placeholderId;

    final insertGroup = db.prepare('''
      INSERT INTO groups (id, name, emoji, cover, currency, budget_cents, invite_code, created_by, created_at)
      VALUES (?, ?, ?, ?, 'INR', ?, ?, ?, ?);
    ''');
    insertGroup.execute([
      'g_goa',
      'Goa Trip \'26',
      '🏝️',
      1,
      6000000,
      'GOA26X',
      ids['aarav'],
      ago(20),
    ]);
    insertGroup.execute([
      'g_flat',
      'Flat 4B',
      '🏡',
      2,
      3500000,
      'FLAT4B',
      ids['aarav'],
      ago(75),
    ]);
    insertGroup.execute([
      'g_brunch',
      'Sunday Brunch Club',
      '🥂',
      3,
      1200000,
      'BRNCH7',
      ids['meera'],
      ago(40),
    ]);
    insertGroup.dispose();

    final insertMember = db.prepare('''
      INSERT INTO group_members (group_id, user_id, joined_at) VALUES (?, ?, ?);
    ''');
    void addMembers(String groupId, List<String> keys, int daysAgo) {
      for (final key in keys) {
        insertMember.execute([groupId, ids[key], ago(daysAgo)]);
      }
    }

    addMembers('g_goa', ['aarav', 'meera', 'rohan', 'isha', 'kabir'], 20);
    addMembers('g_flat', ['aarav', 'rohan', 'isha'], 75);
    addMembers('g_brunch', ['aarav', 'meera', 'kabir'], 40);
    insertMember.dispose();

    final insertExpense = db.prepare('''
      INSERT INTO expenses (id, group_id, description, amount_cents, currency, category,
        paid_by, split_type, notes, spent_at, created_by, created_at)
      VALUES (?, ?, ?, ?, 'INR', ?, ?, ?, ?, ?, ?, ?);
    ''');
    final insertSplit = db.prepare('''
      INSERT INTO expense_splits (expense_id, user_id, amount_cents, weight)
      VALUES (?, ?, ?, ?);
    ''');

    var expenseSeq = 0;
    void seedExpense({
      required String groupId,
      required String description,
      required int amount,
      required String category,
      required String paidBy,
      required List<String> participants,
      required int daysAgo,
      String splitType = 'equal',
      List<num>? weights,
      Map<String, int>? exact,
      String? notes,
    }) {
      expenseSeq++;
      final id = 'e_seed_$expenseSeq';
      final createdAt = ago(daysAgo, 2);
      insertExpense.execute([
        id,
        groupId,
        description,
        amount,
        category,
        ids[paidBy],
        splitType,
        notes,
        createdAt,
        ids[paidBy],
        createdAt,
      ]);

      if (splitType == 'exact' && exact != null) {
        exact.forEach((key, cents) {
          insertSplit.execute([id, ids[key], cents, null]);
        });
        return;
      }
      if (splitType == 'shares' && weights != null) {
        final parts = splitByWeights(amount, weights);
        for (var i = 0; i < participants.length; i++) {
          insertSplit.execute([
            id,
            ids[participants[i]],
            parts[i],
            weights[i],
          ]);
        }
        return;
      }
      if (splitType == 'percent' && weights != null) {
        final parts = splitByPercent(amount, weights);
        for (var i = 0; i < participants.length; i++) {
          insertSplit.execute([id, ids[participants[i]], parts[i], weights[i]]);
        }
        return;
      }
      final parts = divideEqual(amount, participants.length);
      for (var i = 0; i < participants.length; i++) {
        insertSplit.execute([id, ids[participants[i]], parts[i], null]);
      }
    }

    const all = ['aarav', 'meera', 'rohan', 'isha', 'kabir'];

    seedExpense(
      groupId: 'g_goa',
      description: 'Beach shack dinner',
      amount: 485000,
      category: 'food',
      paidBy: 'aarav',
      participants: all,
      daysAgo: 12,
      notes: 'Sunset table at Curlies',
    );
    seedExpense(
      groupId: 'g_goa',
      description: 'Villa booking',
      amount: 1800000,
      category: 'stay',
      paidBy: 'meera',
      participants: all,
      daysAgo: 18,
      notes: '3 nights, Assagao',
    );
    seedExpense(
      groupId: 'g_goa',
      description: 'Scooter rentals',
      amount: 360000,
      category: 'transport',
      paidBy: 'rohan',
      participants: all,
      daysAgo: 10,
    );
    seedExpense(
      groupId: 'g_goa',
      description: 'Water sports',
      amount: 750000,
      category: 'activities',
      paidBy: 'isha',
      participants: all,
      daysAgo: 8,
    );
    seedExpense(
      groupId: 'g_goa',
      description: 'Groceries & drinks',
      amount: 294000,
      category: 'groceries',
      paidBy: 'kabir',
      participants: all,
      daysAgo: 6,
    );
    seedExpense(
      groupId: 'g_goa',
      description: 'Fuel top-up',
      amount: 120000,
      category: 'transport',
      paidBy: 'aarav',
      participants: all,
      daysAgo: 5,
    );
    seedExpense(
      groupId: 'g_goa',
      description: 'Sunburn tickets',
      amount: 900000,
      category: 'activities',
      paidBy: 'meera',
      participants: all,
      daysAgo: 4,
      splitType: 'percent',
      weights: [25, 25, 20, 15, 15],
    );
    seedExpense(
      groupId: 'g_goa',
      description: 'Café brunch',
      amount: 225000,
      category: 'food',
      paidBy: 'isha',
      participants: ['aarav', 'meera', 'rohan', 'isha'],
      daysAgo: 3,
    );
    seedExpense(
      groupId: 'g_goa',
      description: 'Late-night taxi',
      amount: 68000,
      category: 'transport',
      paidBy: 'rohan',
      participants: ['aarav', 'rohan', 'isha'],
      daysAgo: 2,
      splitType: 'shares',
      weights: [1, 1, 1],
    );
    seedExpense(
      groupId: 'g_goa',
      description: 'Souvenirs',
      amount: 145000,
      category: 'shopping',
      paidBy: 'kabir',
      participants: ['kabir', 'meera'],
      daysAgo: 2,
      splitType: 'exact',
      exact: {'kabir': 90000, 'meera': 55000},
    );

    seedExpense(
      groupId: 'g_flat',
      description: 'November rent',
      amount: 3000000,
      category: 'rent',
      paidBy: 'aarav',
      participants: ['aarav', 'rohan', 'isha'],
      daysAgo: 20,
    );
    seedExpense(
      groupId: 'g_flat',
      description: 'Electricity bill',
      amount: 234000,
      category: 'utilities',
      paidBy: 'isha',
      participants: ['aarav', 'rohan', 'isha'],
      daysAgo: 15,
    );
    seedExpense(
      groupId: 'g_flat',
      description: 'Wifi renewal',
      amount: 99900,
      category: 'utilities',
      paidBy: 'rohan',
      participants: ['aarav', 'rohan', 'isha'],
      daysAgo: 12,
    );
    seedExpense(
      groupId: 'g_flat',
      description: 'Groceries run',
      amount: 342000,
      category: 'groceries',
      paidBy: 'aarav',
      participants: ['aarav', 'rohan', 'isha'],
      daysAgo: 9,
      splitType: 'shares',
      weights: [2, 1, 1],
    );
    seedExpense(
      groupId: 'g_flat',
      description: 'House help',
      amount: 300000,
      category: 'household',
      paidBy: 'rohan',
      participants: ['aarav', 'rohan', 'isha'],
      daysAgo: 5,
    );
    seedExpense(
      groupId: 'g_flat',
      description: 'Movie night',
      amount: 105000,
      category: 'entertainment',
      paidBy: 'isha',
      participants: ['aarav', 'rohan', 'isha'],
      daysAgo: 3,
    );

    seedExpense(
      groupId: 'g_brunch',
      description: 'Brunch at Toast & Tonic',
      amount: 276000,
      category: 'food',
      paidBy: 'meera',
      participants: ['aarav', 'meera', 'kabir'],
      daysAgo: 14,
    );
    seedExpense(
      groupId: 'g_brunch',
      description: 'Coffee run',
      amount: 54000,
      category: 'food',
      paidBy: 'aarav',
      participants: ['aarav', 'meera', 'kabir'],
      daysAgo: 7,
    );
    seedExpense(
      groupId: 'g_brunch',
      description: 'Bakery box',
      amount: 88000,
      category: 'food',
      paidBy: 'kabir',
      participants: ['aarav', 'meera', 'kabir'],
      daysAgo: 2,
    );

    insertExpense.dispose();
    insertSplit.dispose();

    db.execute('''
      INSERT INTO settlements (id, group_id, from_user, to_user, amount_cents, note, created_by, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?);
    ''', [
      's_seed_1',
      'g_goa',
      ids['rohan'],
      ids['meera'],
      50000,
      'Scooter share',
      ids['rohan'],
      ago(2, 5),
    ]);
    db.execute('''
      INSERT INTO settlements (id, group_id, from_user, to_user, amount_cents, note, created_by, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?);
    ''', [
      's_seed_2',
      'g_flat',
      ids['aarav'],
      ids['isha'],
      80000,
      'Electricity share',
      ids['aarav'],
      ago(1, 3),
    ]);
  }
}
