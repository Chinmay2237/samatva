import 'dart:math';

import 'package:sqlite3/sqlite3.dart';

import 'auth.dart';
import 'db.dart';
import 'errors.dart';
import 'money.dart';

const supportedCurrencies = ['INR', 'USD', 'EUR', 'GBP', 'AED', 'SGD'];
const supportedCategories = [
  'food',
  'stay',
  'transport',
  'activities',
  'groceries',
  'shopping',
  'rent',
  'utilities',
  'household',
  'entertainment',
  'health',
  'other',
];

/// All business logic for Samatva. Keeps HTTP concerns in api.dart.
class Store {
  Store(this.database, this.auth);

  final SamatvaDatabase database;
  final AuthService auth;

  Database get db => database.db;

  // ---------------------------------------------------------------------------
  // Serialization helpers
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _user(Row r) => {
        'id': r['id'],
        'name': r['name'],
        'email': r['email'],
        'avatarColor': r['avatar_color'] ?? 0,
        'placeholder': ((r['is_placeholder'] ?? 0) as int) == 1,
      };

  Map<String, dynamic> _group(Row r) => {
        'id': r['id'],
        'name': r['name'],
        'emoji': r['emoji'],
        'cover': r['cover'],
        'currency': r['currency'],
        'budgetCents': r['budget_cents'],
        'inviteCode': r['invite_code'],
        'createdBy': r['created_by'],
        'createdAt': r['created_at'],
      };

  Map<String, dynamic>? _findUserById(String id) {
    final rows = db.select('SELECT * FROM users WHERE id = ?;', [id]);
    return rows.isEmpty ? null : _user(rows.first);
  }

  Map<String, dynamic>? _findUserByEmail(String email) {
    final rows = db.select('SELECT * FROM users WHERE email = ? COLLATE NOCASE;', [
      email.trim(),
    ]);
    return rows.isEmpty ? null : _user(rows.first);
  }

  // ---------------------------------------------------------------------------
  // Auth + profile
  // ---------------------------------------------------------------------------

  Map<String, dynamic> register({
    required String name,
    required String email,
    required String password,
  }) {
    name = name.trim();
    email = email.trim().toLowerCase();
    if (name.length < 2) {
      throw ApiError.badRequest('Please tell us your name.');
    }
    if (!_emailValid(email)) {
      throw ApiError.badRequest('That email address looks off.');
    }
    if (password.length < 6) {
      throw ApiError.badRequest('Use at least 6 characters for your password.');
    }

    final existing = db.select(
      'SELECT * FROM users WHERE email = ? COLLATE NOCASE;',
      [email],
    );
    if (existing.isNotEmpty) {
      final row = existing.first;
      final isPlaceholder = ((row['is_placeholder'] ?? 0) as int) == 1;
      if (!isPlaceholder) {
        throw ApiError.conflict('An account with this email already exists.');
      }
      // Claim a placeholder member created by a friend.
      db.execute(
        'UPDATE users SET name = ?, password = ?, is_placeholder = 0 WHERE id = ?;',
        [name, auth.hashPassword(password), row['id']],
      );
      return _findUserById(row['id'] as String)!;
    }

    final id = newId();
    db.execute(
      '''INSERT INTO users (id, name, email, password, avatar_color, is_placeholder, created_at)
         VALUES (?, ?, ?, ?, ?, 0, ?);''',
      [
        id,
        name,
        email,
        auth.hashPassword(password),
        Random.secure().nextInt(6),
        DateTime.now().toUtc().toIso8601String(),
      ],
    );
    return _findUserById(id)!;
  }

  Map<String, dynamic> login(String email, String password) {
    final rows = db.select(
      'SELECT * FROM users WHERE email = ? COLLATE NOCASE;',
      [email.trim()],
    );
    if (rows.isEmpty) {
      throw ApiError.unauthorized('No account found for that email.');
    }
    final row = rows.first;
    if (((row['is_placeholder'] ?? 0) as int) == 1 ||
        !auth.verifyPassword(password, row['password'] as String?)) {
      throw ApiError.unauthorized('That password does not match.');
    }
    return _user(row);
  }

  Map<String, dynamic> updateProfile(String uid, Map<String, dynamic> body) {
    final name = (body['name'] as String?)?.trim();
    final color = body['avatarColor'];
    if (name != null) {
      if (name.length < 2 || name.length > 60) {
        throw ApiError.badRequest('Names should be 2–60 characters.');
      }
      db.execute('UPDATE users SET name = ? WHERE id = ?;', [name, uid]);
    }
    if (color != null) {
      final value = _asInt(color, 'avatarColor');
      if (value < 0 || value > 7) {
        throw ApiError.badRequest('Unknown avatar colour.');
      }
      db.execute('UPDATE users SET avatar_color = ? WHERE id = ?;', [
        value,
        uid,
      ]);
    }
    return _findUserById(uid)!;
  }

  // ---------------------------------------------------------------------------
  // Groups
  // ---------------------------------------------------------------------------

  List<Map<String, dynamic>> groups(String uid) {
    final rows = db.select('''
      SELECT g.* FROM groups g
      JOIN group_members gm ON gm.group_id = g.id AND gm.user_id = ?
      ORDER BY g.created_at DESC;
    ''', [uid]);
    final result = rows.map((row) => _groupSummary(uid, row)).toList();
    result.sort((a, b) =>
        (b['lastActivityAt'] as String).compareTo(a['lastActivityAt'] as String));
    return result;
  }

  Map<String, dynamic> groupDetail(String uid, String gid) {
    final group = _requireMembership(uid, gid);
    final balances = _balances(gid);
    final myBalance = balances.firstWhere(
      (m) => m['id'] == uid,
      orElse: () => {'balanceCents': 0},
    )['balanceCents'] as int;

    final expenseRows = db.select('''
      SELECT e.*, u.name AS paid_name, u.avatar_color AS paid_color,
             u.is_placeholder AS paid_placeholder, u.email AS paid_email
      FROM expenses e
      JOIN users u ON u.id = e.paid_by
      WHERE e.group_id = ?
      ORDER BY e.spent_at DESC, e.created_at DESC;
    ''', [gid]);

    final splitStmt = db.prepare('''
      SELECT s.amount_cents, s.weight, u.id, u.name, u.email,
             u.avatar_color, u.is_placeholder
      FROM expense_splits s
      JOIN users u ON u.id = s.user_id
      WHERE s.expense_id = ?
      ORDER BY s.amount_cents DESC;
    ''');
    final expenses = expenseRows.map((e) {
      final splitRows = splitStmt.select([e['id']]);
      return {
        'id': e['id'],
        'groupId': e['group_id'],
        'description': e['description'],
        'amountCents': e['amount_cents'],
        'currency': e['currency'],
        'category': e['category'],
        'paidBy': {
          'id': e['paid_by'],
          'name': e['paid_name'],
          'email': e['paid_email'],
          'avatarColor': e['paid_color'],
          'placeholder': (e['paid_placeholder'] as int) == 1,
        },
        'splitType': e['split_type'],
        'notes': e['notes'],
        'spentAt': e['spent_at'],
        'createdAt': e['created_at'],
        'splits': splitRows
            .map((s) => {
                  'userId': s['id'],
                  'name': s['name'],
                  'email': s['email'],
                  'avatarColor': s['avatar_color'],
                  'placeholder': (s['is_placeholder'] as int) == 1,
                  'amountCents': s['amount_cents'],
                  'weight': s['weight'],
                })
            .toList(),
        'myShareCents': splitRows
            .where((s) => s['id'] == uid)
            .fold<int>(0, (sum, s) => sum + (s['amount_cents'] as int)),
      };
    }).toList();
    splitStmt.dispose();

    final settlementRows = db.select('''
      SELECT s.*, f.name AS from_name, f.avatar_color AS from_color,
             t.name AS to_name, t.avatar_color AS to_color
      FROM settlements s
      JOIN users f ON f.id = s.from_user
      JOIN users t ON t.id = s.to_user
      WHERE s.group_id = ?
      ORDER BY s.created_at DESC;
    ''', [gid]);
    final settlements = settlementRows
        .map((s) => {
              'id': s['id'],
              'groupId': s['group_id'],
              'from': {
                'id': s['from_user'],
                'name': s['from_name'],
                'avatarColor': s['from_color'],
              },
              'to': {
                'id': s['to_user'],
                'name': s['to_name'],
                'avatarColor': s['to_color'],
              },
              'amountCents': s['amount_cents'],
              'note': s['note'],
              'createdAt': s['created_at'],
            })
        .toList();

    final netByUser = {
      for (final m in balances) m['id'] as String: m['balanceCents'] as int,
    };
    final plan = simplifyDebts(netByUser)
        .map((edge) => {
              'from': balances.firstWhere((m) => m['id'] == edge.from),
              'to': balances.firstWhere((m) => m['id'] == edge.to),
              'amountCents': edge.amount,
            })
        .toList();

    final total = expenses.fold<int>(
      0,
      (sum, e) => sum + (e['amountCents'] as int),
    );
    final myShare = expenses.fold<int>(
      0,
      (sum, e) => sum + (e['myShareCents'] as int),
    );
    final categoryTotals = <String, int>{};
    for (final e in expenses) {
      final category = e['category'] as String;
      categoryTotals[category] =
          (categoryTotals[category] ?? 0) + (e['amountCents'] as int);
    }
    final perCategory = categoryTotals.entries
        .map((e) => {'category': e.key, 'amountCents': e.value})
        .toList()
      ..sort((a, b) => (b['amountCents'] as int) - (a['amountCents'] as int));

    return {
      'group': _group(group),
      'members': balances,
      'expenses': expenses,
      'settlements': settlements,
      'settlePlan': plan,
      'myBalanceCents': myBalance,
      'stats': {
        'totalCents': total,
        'myShareCents': myShare,
        'expenseCount': expenses.length,
        'perCategory': perCategory,
        'byMember': balances
            .map((m) => {
                  'userId': m['id'],
                  'name': m['name'],
                  'avatarColor': m['avatarColor'],
                  'paidCents': m['paidCents'],
                  'shareCents': m['shareCents'],
                })
            .toList(),
      },
    };
  }

  Map<String, dynamic> createGroup(String uid, Map<String, dynamic> body) {
    final name = _requireString(body['name'], 'name', max: 60);
    final emoji = (body['emoji'] as String?)?.trim() ?? '✈️';
    final cover = body['cover'] == null ? 0 : _asInt(body['cover'], 'cover');
    if (cover < 0 || cover > 7) {
      throw ApiError.badRequest('Unknown cover.');
    }
    final currency =
        ((body['currency'] as String?) ?? 'INR').toUpperCase();
    if (!supportedCurrencies.contains(currency)) {
      throw ApiError.badRequest('That currency is not supported yet.');
    }
    int? budget;
    if (body['budgetCents'] != null) {
      budget = _asInt(body['budgetCents'], 'budgetCents');
      if (budget < 0) throw ApiError.badRequest('Budget cannot be negative.');
    }

    final gid = newId();
    final now = DateTime.now().toUtc().toIso8601String();
    var invite = newInviteCode();
    while (db.select('SELECT 1 FROM groups WHERE invite_code = ?;', [invite])
        .isNotEmpty) {
      invite = newInviteCode();
    }

    _tx(() {
      db.execute('''
        INSERT INTO groups (id, name, emoji, cover, currency, budget_cents,
          invite_code, created_by, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
      ''', [gid, name, emoji, cover, currency, budget, invite, uid, now]);
      db.execute(
        'INSERT INTO group_members (group_id, user_id, joined_at) VALUES (?, ?, ?);',
        [gid, uid, now],
      );

      final emails = (body['memberEmails'] as List?) ?? const [];
      for (final raw in emails) {
        final email = raw.toString().trim().toLowerCase();
        if (email.isEmpty || !_emailValid(email)) continue;
        final member = _resolveOrCreateMember(email);
        if (member['id'] == uid) continue;
        db.execute(
          'INSERT OR IGNORE INTO group_members (group_id, user_id, joined_at) VALUES (?, ?, ?);',
          [gid, member['id'], now],
        );
      }
    });

    return groupDetail(uid, gid);
  }

  Map<String, dynamic> addMember(String uid, String gid, String email) {
    _requireMembership(uid, gid);
    email = email.trim().toLowerCase();
    if (!_emailValid(email)) {
      throw ApiError.badRequest('Enter a valid email address.');
    }
    final member = _resolveOrCreateMember(email);
    final exists = db.select(
      'SELECT 1 FROM group_members WHERE group_id = ? AND user_id = ?;',
      [gid, member['id']],
    );
    if (exists.isNotEmpty) {
      throw ApiError.conflict('${member['name']} is already in this group.');
    }
    db.execute(
      'INSERT INTO group_members (group_id, user_id, joined_at) VALUES (?, ?, ?);',
      [gid, member['id'], DateTime.now().toUtc().toIso8601String()],
    );
    return groupDetail(uid, gid);
  }

  Map<String, dynamic> joinGroup(String uid, String code) {
    final invite = code.trim().toUpperCase();
    final rows = db.select('SELECT * FROM groups WHERE invite_code = ?;', [
      invite,
    ]);
    if (rows.isEmpty) {
      throw ApiError.notFound('That invite code is not valid.');
    }
    final gid = rows.first['id'] as String;
    db.execute(
      'INSERT OR IGNORE INTO group_members (group_id, user_id, joined_at) VALUES (?, ?, ?);',
      [gid, uid, DateTime.now().toUtc().toIso8601String()],
    );
    return groupDetail(uid, gid);
  }

  Map<String, dynamic> updateGroup(
    String uid,
    String gid,
    Map<String, dynamic> body,
  ) {
    _requireMembership(uid, gid);
    if (body['name'] != null) {
      final name = _requireString(body['name'], 'name', max: 60);
      db.execute('UPDATE groups SET name = ? WHERE id = ?;', [name, gid]);
    }
    if (body['emoji'] != null) {
      db.execute('UPDATE groups SET emoji = ? WHERE id = ?;', [
        body['emoji'].toString(),
        gid,
      ]);
    }
    if (body['cover'] != null) {
      final cover = _asInt(body['cover'], 'cover');
      if (cover < 0 || cover > 7) {
        throw ApiError.badRequest('Unknown cover.');
      }
      db.execute('UPDATE groups SET cover = ? WHERE id = ?;', [cover, gid]);
    }
    if (body['budgetCents'] != null) {
      final budget = _asInt(body['budgetCents'], 'budgetCents');
      if (budget < 0) throw ApiError.badRequest('Budget cannot be negative.');
      db.execute('UPDATE groups SET budget_cents = ? WHERE id = ?;', [
        budget,
        gid,
      ]);
    }
    if (body['currency'] != null) {
      final currency = body['currency'].toString().toUpperCase();
      if (!supportedCurrencies.contains(currency)) {
        throw ApiError.badRequest('That currency is not supported yet.');
      }
      db.execute('UPDATE groups SET currency = ? WHERE id = ?;', [
        currency,
        gid,
      ]);
    }
    return groupDetail(uid, gid);
  }

  void leaveGroup(String uid, String gid, {bool hardDelete = false}) {
    final group = _requireMembership(uid, gid);
    final memberCount =
        db.select('SELECT COUNT(*) c FROM group_members WHERE group_id = ?;', [
      gid,
    ]).first['c'] as int;
    if (hardDelete) {
      if (group['created_by'] != uid) {
        throw ApiError.forbidden('Only the creator can delete this group.');
      }
      db.execute('DELETE FROM groups WHERE id = ?;', [gid]);
      return;
    }
    db.execute(
      'DELETE FROM group_members WHERE group_id = ? AND user_id = ?;',
      [gid, uid],
    );
    if (memberCount <= 1) {
      db.execute('DELETE FROM groups WHERE id = ?;', [gid]);
    }
  }

  // ---------------------------------------------------------------------------
  // Expenses + settlements
  // ---------------------------------------------------------------------------

  Map<String, dynamic> addExpense(
    String uid,
    String gid,
    Map<String, dynamic> body,
  ) {
    final group = _requireMembership(uid, gid);
    final description = _requireString(body['description'], 'description',
        max: 120);
    final amount = _asInt(body['amountCents'], 'amountCents');
    if (amount <= 0) {
      throw ApiError.badRequest('The amount must be greater than zero.');
    }
    if (amount > 100000000000) {
      throw ApiError.badRequest('That amount is too large.');
    }
    final paidBy = (body['paidBy'] as String?) ?? uid;
    final memberIds =
        _balances(gid).map((m) => m['id'] as String).toSet();
    if (!memberIds.contains(paidBy)) {
      throw ApiError.badRequest('The payer must be in this group.');
    }
    final category = (body['category'] as String?) ?? 'other';
    if (!supportedCategories.contains(category)) {
      throw ApiError.badRequest('Unknown category.');
    }
    final splitType = (body['splitType'] as String?) ?? 'equal';
    if (!['equal', 'exact', 'percent', 'shares'].contains(splitType)) {
      throw ApiError.badRequest('Unknown split type.');
    }

    final rawParticipants = (body['participants'] as List?) ?? const [];
    final participants = <String, Map<String, dynamic>>{};
    for (final raw in rawParticipants) {
      if (raw is! Map) continue;
      final id = raw['userId']?.toString();
      if (id == null || !memberIds.contains(id)) {
        throw ApiError.badRequest('Everyone in the split must be in the group.');
      }
      participants[id] = Map<String, dynamic>.from(raw);
    }
    if (participants.isEmpty) {
      for (final id in memberIds) {
        participants[id] = {'userId': id};
      }
    }

    final order = participants.keys.toList();
    List<int> splitAmounts;
    List<double?> weights = List<double?>.filled(order.length, null);

    switch (splitType) {
      case 'exact':
        splitAmounts = order.map((id) {
          final value = _asInt(
            participants[id]!['amountCents'] ?? 0,
            'amountCents',
          );
          if (value < 0) throw ApiError.badRequest('Shares cannot be negative.');
          return value;
        }).toList();
        final sum = splitAmounts.fold<int>(0, (a, b) => a + b);
        if (sum != amount) {
          throw ApiError.badRequest(
            'Exact shares must add up to the total amount.',
          );
        }
        break;
      case 'percent':
        final percents = order.map((id) {
          final value = (participants[id]!['percent'] as num?)?.toDouble() ?? 0;
          if (value < 0) throw ApiError.badRequest('Percentages cannot be negative.');
          return value;
        }).toList();
        final sum = percents.fold<double>(0, (a, b) => a + b);
        if ((sum - 100).abs() > 0.15) {
          throw ApiError.badRequest('Percentages must add up to 100%.');
        }
        splitAmounts = splitByPercent(amount, percents);
        weights = percents;
        break;
      case 'shares':
        final shares = order.map((id) {
          final value = (participants[id]!['shares'] as num?)?.toDouble() ?? 0;
          if (value < 0) throw ApiError.badRequest('Shares cannot be negative.');
          return value;
        }).toList();
        if (shares.fold<double>(0, (a, b) => a + b) <= 0) {
          throw ApiError.badRequest('Give at least one person a share.');
        }
        splitAmounts = splitByWeights(amount, shares);
        weights = shares;
        break;
      default:
        splitAmounts = divideEqual(amount, order.length);
    }

    final notes = (body['notes'] as String?)?.trim();
    final spentAt = body['spentAt'] != null
        ? DateTime.tryParse(body['spentAt'].toString())?.toUtc().toIso8601String()
        : null;
    final eid = newId();
    final now = DateTime.now().toUtc().toIso8601String();

    _tx(() {
      db.execute('''
        INSERT INTO expenses (id, group_id, description, amount_cents, currency,
          category, paid_by, split_type, notes, spent_at, created_by, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
      ''', [
        eid,
        gid,
        description,
        amount,
        group['currency'],
        category,
        paidBy,
        splitType,
        notes == null || notes.isEmpty ? null : notes,
        spentAt ?? now,
        uid,
        now,
      ]);
      for (var i = 0; i < order.length; i++) {
        db.execute('''
          INSERT INTO expense_splits (expense_id, user_id, amount_cents, weight)
          VALUES (?, ?, ?, ?);
        ''', [eid, order[i], splitAmounts[i], weights[i]]);
      }
    });

    return groupDetail(uid, gid);
  }

  Map<String, dynamic> deleteExpense(String uid, String eid) {
    final rows = db.select(
      'SELECT group_id FROM expenses WHERE id = ?;',
      [eid],
    );
    if (rows.isEmpty) throw ApiError.notFound('That expense is already gone.');
    final gid = rows.first['group_id'] as String;
    _requireMembership(uid, gid);
    db.execute('DELETE FROM expenses WHERE id = ?;', [eid]);
    return groupDetail(uid, gid);
  }

  Map<String, dynamic> addSettlement(
    String uid,
    String gid,
    Map<String, dynamic> body,
  ) {
    _requireMembership(uid, gid);
    final memberIds = _balances(gid).map((m) => m['id'] as String).toSet();
    final from = (body['fromUserId'] as String?) ?? uid;
    final to = body['toUserId'] as String?;
    final amount = _asInt(body['amountCents'], 'amountCents');
    if (to == null || !memberIds.contains(to)) {
      throw ApiError.badRequest('Choose someone in this group.');
    }
    if (!memberIds.contains(from)) {
      throw ApiError.badRequest('The payer must be in this group.');
    }
    if (from == to) {
      throw ApiError.badRequest('You cannot settle up with yourself.');
    }
    if (amount <= 0) {
      throw ApiError.badRequest('The amount must be greater than zero.');
    }
    final note = (body['note'] as String?)?.trim();
    db.execute('''
      INSERT INTO settlements (id, group_id, from_user, to_user, amount_cents,
        note, created_by, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?);
    ''', [
      newId(),
      gid,
      from,
      to,
      amount,
      note == null || note.isEmpty ? null : note,
      uid,
      DateTime.now().toUtc().toIso8601String(),
    ]);
    return groupDetail(uid, gid);
  }

  // ---------------------------------------------------------------------------
  // Home + activity
  // ---------------------------------------------------------------------------

  Map<String, dynamic> home(String uid) {
    final user = _findUserById(uid);
    if (user == null) throw ApiError.unauthorized();

    final groupList = groups(uid);
    var youOwe = 0;
    var youAreOwed = 0;
    for (final g in groupList) {
      final balance = g['myBalanceCents'] as int;
      if (balance < 0) youOwe -= balance;
      if (balance > 0) youAreOwed += balance;
    }

    final since = DateTime.now()
        .toUtc()
        .subtract(const Duration(days: 30))
        .toIso8601String();
    final shareRows = db.select('''
      SELECT e.category, e.spent_at, s.amount_cents
      FROM expense_splits s
      JOIN expenses e ON e.id = s.expense_id
      JOIN group_members gm ON gm.group_id = e.group_id AND gm.user_id = ?
      WHERE s.user_id = ? AND e.spent_at >= ?
      ORDER BY e.spent_at ASC;
    ''', [uid, uid, since]);

    var spent30 = 0;
    final byCategory = <String, int>{};
    final byDay = <String, int>{};
    for (final row in shareRows) {
      final cents = row['amount_cents'] as int;
      spent30 += cents;
      final category = row['category'] as String;
      byCategory[category] = (byCategory[category] ?? 0) + cents;
      final date = (row['spent_at'] as String).substring(0, 10);
      byDay[date] = (byDay[date] ?? 0) + cents;
    }

    final now = DateTime.now().toUtc();
    final daily = <Map<String, dynamic>>[];
    for (var i = 13; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final key =
          '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      daily.add({'date': key, 'amountCents': byDay[key] ?? 0});
    }

    final categories = byCategory.entries
        .map((e) => {'category': e.key, 'amountCents': e.value})
        .toList()
      ..sort((a, b) => (b['amountCents'] as int) - (a['amountCents'] as int));

    final expensesAdded = db.select(
      'SELECT COUNT(*) c FROM expenses WHERE created_by = ?;',
      [uid],
    ).first['c'] as int;
    final settlementsMade = db.select(
      'SELECT COUNT(*) c FROM settlements WHERE from_user = ?;',
      [uid],
    ).first['c'] as int;

    return {
      'user': user,
      'totals': {
        'youOweCents': youOwe,
        'youAreOwedCents': youAreOwed,
        'netCents': youAreOwed - youOwe,
      },
      'groups': groupList,
      'activity': activity(uid, limit: 12),
      'spending': {
        'windowDays': 30,
        'spentCents': spent30,
        'byCategory': categories,
        'daily': daily,
      },
      'counts': {
        'groups': groupList.length,
        'expensesAdded': expensesAdded,
        'settlements': settlementsMade,
      },
    };
  }

  List<Map<String, dynamic>> activity(String uid, {int limit = 40}) {
    final items = <Map<String, dynamic>>[];

    final expenseRows = db.select('''
      SELECT e.id, e.description, e.amount_cents, e.currency, e.category,
             e.created_at,
             g.id AS group_id, g.name AS group_name, g.emoji, g.cover,
             u.id AS actor_id, u.name AS actor_name, u.avatar_color AS actor_color
      FROM expenses e
      JOIN groups g ON g.id = e.group_id
      JOIN group_members gm ON gm.group_id = g.id AND gm.user_id = ?
      JOIN users u ON u.id = e.paid_by
      ORDER BY e.created_at DESC
      LIMIT ?;
    ''', [uid, limit]);
    for (final r in expenseRows) {
      items.add({
        'id': r['id'],
        'type': 'expense',
        'title': '${r['actor_name']} added “${r['description']}”',
        'category': r['category'],
        'amountCents': r['amount_cents'],
        'currency': r['currency'],
        'groupId': r['group_id'],
        'groupName': r['group_name'],
        'emoji': r['emoji'],
        'cover': r['cover'],
        'actor': {
          'id': r['actor_id'],
          'name': r['actor_name'],
          'avatarColor': r['actor_color'],
        },
        'createdAt': r['created_at'],
      });
    }

    final settlementRows = db.select('''
      SELECT s.id, s.amount_cents, s.created_at,
             g.id AS group_id, g.name AS group_name, g.emoji, g.cover,
             g.currency,
             f.id AS from_id, f.name AS from_name, f.avatar_color AS from_color,
             t.id AS to_id, t.name AS to_name, t.avatar_color AS to_color
      FROM settlements s
      JOIN groups g ON g.id = s.group_id
      JOIN group_members gm ON gm.group_id = g.id AND gm.user_id = ?
      JOIN users f ON f.id = s.from_user
      JOIN users t ON t.id = s.to_user
      ORDER BY s.created_at DESC
      LIMIT ?;
    ''', [uid, limit]);
    for (final r in settlementRows) {
      items.add({
        'id': r['id'],
        'type': 'settlement',
        'title': '${r['from_name']} paid ${r['to_name']}',
        'amountCents': r['amount_cents'],
        'currency': r['currency'],
        'groupId': r['group_id'],
        'groupName': r['group_name'],
        'emoji': r['emoji'],
        'cover': r['cover'],
        'actor': {
          'id': r['from_id'],
          'name': r['from_name'],
          'avatarColor': r['from_color'],
        },
        'createdAt': r['created_at'],
      });
    }

    final joinRows = db.select('''
      SELECT gm.joined_at, g.id AS group_id, g.name AS group_name, g.emoji,
             g.cover, u.id AS actor_id, u.name AS actor_name,
             u.avatar_color AS actor_color
      FROM group_members gm
      JOIN groups g ON g.id = gm.group_id
      JOIN group_members me ON me.group_id = gm.group_id AND me.user_id = ?
      JOIN users u ON u.id = gm.user_id
      WHERE gm.user_id != ?
      ORDER BY gm.joined_at DESC
      LIMIT 15;
    ''', [uid, uid]);
    for (final r in joinRows) {
      items.add({
        'id': 'join_${r['group_id']}_${r['actor_id']}',
        'type': 'join',
        'title': '${r['actor_name']} joined ${r['group_name']}',
        'groupId': r['group_id'],
        'groupName': r['group_name'],
        'emoji': r['emoji'],
        'cover': r['cover'],
        'actor': {
          'id': r['actor_id'],
          'name': r['actor_name'],
          'avatarColor': r['actor_color'],
        },
        'createdAt': r['joined_at'],
      });
    }

    items.sort((a, b) =>
        (b['createdAt'] as String).compareTo(a['createdAt'] as String));
    return items.take(limit).toList();
  }

  List<Map<String, dynamic>> search(String uid, String query) {
    final q = query.trim();
    if (q.length < 2) return const [];
    final rows = db.select('''
      SELECT e.id, e.description, e.amount_cents, e.currency, e.category,
             e.spent_at,
             g.id AS group_id, g.name AS group_name, g.emoji, g.cover
      FROM expenses e
      JOIN groups g ON g.id = e.group_id
      JOIN group_members gm ON gm.group_id = g.id AND gm.user_id = ?
      WHERE e.description LIKE ?
      ORDER BY e.spent_at DESC
      LIMIT 25;
    ''', [uid, '%$q%']);
    return rows
        .map((r) => {
              'id': r['id'],
              'description': r['description'],
              'amountCents': r['amount_cents'],
              'currency': r['currency'],
              'category': r['category'],
              'spentAt': r['spent_at'],
              'groupId': r['group_id'],
              'groupName': r['group_name'],
              'emoji': r['emoji'],
              'cover': r['cover'],
            })
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  Row _requireMembership(String uid, String gid) {
    final rows = db.select('SELECT * FROM groups WHERE id = ?;', [gid]);
    if (rows.isEmpty) throw ApiError.notFound('That group no longer exists.');
    final member = db.select(
      'SELECT 1 FROM group_members WHERE group_id = ? AND user_id = ?;',
      [gid, uid],
    );
    if (member.isEmpty) {
      throw ApiError.forbidden('You are not a member of this group.');
    }
    return rows.first;
  }

  Map<String, dynamic> _groupSummary(String uid, Row group) {
    final gid = group['id'] as String;
    final balances = _balances(gid);
    final mine = balances.where((m) => m['id'] == uid).toList();
    final myBalance = mine.isEmpty ? 0 : mine.first['balanceCents'] as int;
    final total = db.select(
      'SELECT COALESCE(SUM(amount_cents), 0) t FROM expenses WHERE group_id = ?;',
      [gid],
    ).first['t'] as int;
    final expenseCount = db.select(
      'SELECT COUNT(*) c FROM expenses WHERE group_id = ?;',
      [gid],
    ).first['c'] as int;
    final lastExpense = db.select('''
      SELECT description, spent_at, created_at FROM expenses
      WHERE group_id = ? ORDER BY created_at DESC LIMIT 1;
    ''', [gid]);
    final lastSettlement = db.select('''
      SELECT created_at FROM settlements
      WHERE group_id = ? ORDER BY created_at DESC LIMIT 1;
    ''', [gid]);
    final times = <String>[
      group['created_at'] as String,
      if (lastExpense.isNotEmpty) lastExpense.first['created_at'] as String,
      if (lastSettlement.isNotEmpty)
        lastSettlement.first['created_at'] as String,
    ]..sort();
    final last = times.last;

    return {
      ...(_group(group)),
      'memberCount': balances.length,
      'membersPreview': balances.take(4).map((m) => {
            'id': m['id'],
            'name': m['name'],
            'avatarColor': m['avatarColor'],
            'placeholder': m['placeholder'],
          }).toList(),
      'totalCents': total,
      'expenseCount': expenseCount,
      'myBalanceCents': myBalance,
      'lastActivityAt': last,
      'lastExpense':
          lastExpense.isEmpty ? null : lastExpense.first['description'],
    };
  }

  List<Map<String, dynamic>> _balances(String gid) {
    final rows = db.select('''
      SELECT u.id, u.name, u.email, u.avatar_color, u.is_placeholder,
             COALESCE(p.total, 0) AS paid,
             COALESCE(sh.total, 0) AS share,
             COALESCE(se.total, 0) AS sent,
             COALESCE(re.total, 0) AS received
      FROM group_members gm
      JOIN users u ON u.id = gm.user_id
      LEFT JOIN (
        SELECT paid_by, SUM(amount_cents) total FROM expenses
        WHERE group_id = ? GROUP BY paid_by
      ) p ON p.paid_by = u.id
      LEFT JOIN (
        SELECT s.user_id, SUM(s.amount_cents) total
        FROM expense_splits s JOIN expenses e ON e.id = s.expense_id
        WHERE e.group_id = ? GROUP BY s.user_id
      ) sh ON sh.user_id = u.id
      LEFT JOIN (
        SELECT from_user, SUM(amount_cents) total FROM settlements
        WHERE group_id = ? GROUP BY from_user
      ) se ON se.from_user = u.id
      LEFT JOIN (
        SELECT to_user, SUM(amount_cents) total FROM settlements
        WHERE group_id = ? GROUP BY to_user
      ) re ON re.to_user = u.id
      WHERE gm.group_id = ?
      ORDER BY gm.joined_at ASC;
    ''', [gid, gid, gid, gid, gid]);

    return rows.map((r) {
      final paid = r['paid'] as int;
      final share = r['share'] as int;
      final sent = r['sent'] as int;
      final received = r['received'] as int;
      return {
        'id': r['id'],
        'name': r['name'],
        'email': r['email'],
        'avatarColor': r['avatar_color'],
        'placeholder': (r['is_placeholder'] as int) == 1,
        'paidCents': paid,
        'shareCents': share,
        'balanceCents': paid - share - sent + received,
      };
    }).toList();
  }

  Map<String, dynamic> _resolveOrCreateMember(String email) {
    final existing = _findUserByEmail(email);
    if (existing != null) return existing;
    final local = email.split('@').first;
    final name = local
        .split(RegExp(r'[._\-+]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
    final id = newId();
    db.execute('''
      INSERT INTO users (id, name, email, password, avatar_color, is_placeholder, created_at)
      VALUES (?, ?, ?, NULL, ?, 1, ?);
    ''', [
      id,
      name.isEmpty ? 'New friend' : name,
      email,
      Random.secure().nextInt(6),
      DateTime.now().toUtc().toIso8601String(),
    ]);
    return _findUserById(id)!;
  }

  void _tx(void Function() body) {
    db.execute('BEGIN IMMEDIATE;');
    try {
      body();
      db.execute('COMMIT;');
    } catch (_) {
      db.execute('ROLLBACK;');
      rethrow;
    }
  }

  static bool _emailValid(String email) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

  static String _requireString(dynamic value, String field, {int max = 200}) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) throw ApiError.badRequest('Please add a $field.');
    if (text.length > max) {
      throw ApiError.badRequest('That $field is too long.');
    }
    return text;
  }

  static int _asInt(dynamic value, String field) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw ApiError.badRequest('$field must be a whole number.');
  }
}
