import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'models.dart';

/// App-wide session + data store. Simple ChangeNotifier so the whole app can
/// be driven from one predictable place without a state-management dependency.
class AppStore extends ChangeNotifier {
  AppStore() {
    api = Api(onUnauthorized: _handleUnauthorized);
  }

  late final Api api;
  SharedPreferences? _prefs;

  User? user;
  HomeData? home;
  bool booting = true;
  bool loadingHome = false;

  /// True only on the very first launch on a device: no saved session and
  /// no stored local identity yet. The name gate clears it.
  bool needsName = false;

  bool get isAuthed => api.token != null && user != null;

  Future<void> boot() async {
    _prefs = await SharedPreferences.getInstance();
    final storedUrl = _prefs!.getString('baseUrl');
    if (storedUrl != null && storedUrl.trim().isNotEmpty) {
      api.baseUrl = storedUrl;
    }
    final token = _prefs!.getString('token');
    if (token != null && token.isNotEmpty) {
      api.token = token;
      try {
        await loadHome(notify: false);
      } catch (_) {
        api.token = null;
        user = null;
        home = null;
        await _prefs!.remove('token');
      }
    }
    if (api.token == null) {
      // No password ever: each phone keeps its own local identity
      // (generated email + random password, stored on-device). First
      // launch asks only for a display name; later launches sign
      // straight back in. Silent if the server is unreachable.
      final email = _prefs!.getString('localEmail');
      final pass = _prefs!.getString('localPass');
      if (email != null && pass != null) {
        try {
          await login(email, pass).timeout(const Duration(seconds: 6));
        } catch (_) {}
      }
      if (email == null) needsName = true;
    }
    booting = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final data = await api.post('/api/auth/login', {
      'email': email.trim(),
      'password': password,
    });
    await _adoptSession(data);
  }

  Future<void> register(String name, String email, String password) async {
    final data = await api.post('/api/auth/register', {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
    });
    await _adoptSession(data);
  }

  /// One-tap local identity: the user picks only a display name. We
  /// generate a unique email + random password, register once, then keep
  /// the credentials on-device so every later launch is automatic.
  /// Each person in a shared trip gets their own account this way —
  /// no passwords to set, share or forget.
  Future<void> createIdentity(String rawName) async {
    final name = rawName.trim();
    if (name.length < 2) {
      throw ApiException('Tell us your name (2+ characters).');
    }
    final slug = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final base = slug.isEmpty ? 'friend' : slug;
    final rnd = Random.secure();
    final suffix = List.generate(6, (_) => rnd.nextInt(10)).join();
    final email = '$base.$suffix@samatva.app';
    const alphabet =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789';
    final pass =
        List.generate(18, (_) => alphabet[rnd.nextInt(alphabet.length)])
            .join();
    await register(name, email, pass);
    await _prefs?.setString('localEmail', email);
    await _prefs?.setString('localPass', pass);
    needsName = false;
    notifyListeners();
  }

  Future<void> demoLogin() =>
      login('aarav@demo.app', 'demo1234');

  Future<void> _adoptSession(Map<String, dynamic> data) async {
    final token = data['token']?.toString();
    if (token == null) {
      throw ApiException('The server did not return a session.');
    }
    api.token = token;
    user = User.fromJson(
      Map<String, dynamic>.from(data['user'] as Map? ?? const {}),
    );
    await _prefs?.setString('token', token);
    await loadHome();
  }

  Future<void> loadHome({bool notify = true}) async {
    if (api.token == null) return;
    loadingHome = true;
    if (notify) notifyListeners();
    try {
      final data = await api.get('/api/home');
      home = HomeData.fromJson(data);
      user = home!.user;
    } finally {
      loadingHome = false;
      if (notify) notifyListeners();
    }
  }

  Future<void> refreshHomeSilently() async {
    try {
      await loadHome(notify: false);
      notifyListeners();
    } catch (_) {
      // Keep the last good snapshot; the next explicit refresh will surface.
    }
  }

  Future<GroupDetail> fetchGroup(String id) async {
    final data = await api.get('/api/groups/$id');
    return GroupDetail.fromJson(data);
  }

  Future<GroupDetail> createGroup({
    required String name,
    required String emoji,
    required int cover,
    String currency = 'INR',
    int? budgetCents,
    List<String> memberEmails = const [],
  }) async {
    final data = await api.post('/api/groups', {
      'name': name,
      'emoji': emoji,
      'cover': cover,
      'currency': currency,
      'budgetCents': budgetCents,
      'memberEmails': memberEmails,
    });
    unawaited(refreshHomeSilently());
    return GroupDetail.fromJson(data);
  }

  Future<GroupDetail> updateGroup(
    String groupId,
    Map<String, dynamic> changes,
  ) async {
    final data = await api.patch('/api/groups/$groupId', changes);
    unawaited(refreshHomeSilently());
    return GroupDetail.fromJson(data);
  }

  Future<GroupDetail> addMember(String groupId, String email) async {
    final data = await api.post('/api/groups/$groupId/members', {
      'email': email,
    });
    unawaited(refreshHomeSilently());
    return GroupDetail.fromJson(data);
  }

  Future<GroupDetail> joinGroup(String code) async {
    final data = await api.post('/api/groups/join', {'code': code});
    unawaited(refreshHomeSilently());
    return GroupDetail.fromJson(data);
  }

  Future<void> leaveGroup(String groupId, {bool delete = false}) async {
    await api.delete(
      '/api/groups/$groupId',
      query: delete ? {'hard': '1'} : null,
    );
    await refreshHomeSilently();
  }

  Future<GroupDetail> addExpense(
    String groupId, {
    required String description,
    required int amountCents,
    required String category,
    required String paidBy,
    required String splitType,
    required List<Map<String, dynamic>> participants,
    String? notes,
    DateTime? spentAt,
  }) async {
    final data = await api.post('/api/groups/$groupId/expenses', {
      'description': description,
      'amountCents': amountCents,
      'category': category,
      'paidBy': paidBy,
      'splitType': splitType,
      'participants': participants,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      if (spentAt != null) 'spentAt': spentAt.toUtc().toIso8601String(),
    });
    unawaited(refreshHomeSilently());
    return GroupDetail.fromJson(data);
  }

  Future<GroupDetail> deleteExpense(String expenseId) async {
    final data = await api.delete('/api/expenses/$expenseId');
    unawaited(refreshHomeSilently());
    return GroupDetail.fromJson(data);
  }

  Future<GroupDetail> settle(
    String groupId, {
    required String fromUserId,
    required String toUserId,
    required int amountCents,
    String? note,
  }) async {
    final data = await api.post('/api/groups/$groupId/settlements', {
      'fromUserId': fromUserId,
      'toUserId': toUserId,
      'amountCents': amountCents,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    });
    unawaited(refreshHomeSilently());
    return GroupDetail.fromJson(data);
  }

  Future<User> updateProfile({String? name, int? avatarColor}) async {
    final data = await api.patch('/api/me', {
      'name': ?name,
      'avatarColor': ?avatarColor,
    });
    final updated = User.fromJson(
      Map<String, dynamic>.from(data['user'] as Map? ?? const {}),
    );
    user = updated;
    if (home != null) {
      home = HomeData(
        user: updated,
        youOweCents: home!.youOweCents,
        youAreOwedCents: home!.youAreOwedCents,
        netCents: home!.netCents,
        groups: home!.groups,
        activity: home!.activity,
        spent30Cents: home!.spent30Cents,
        byCategory: home!.byCategory,
        daily: home!.daily,
        groupCount: home!.groupCount,
        expensesAdded: home!.expensesAdded,
        settlementsMade: home!.settlementsMade,
      );
    }
    notifyListeners();
    return updated;
  }

  Future<List<ActivityItem>> fetchActivity({int limit = 40}) async {
    final data = await api.get('/api/activity', query: {'limit': '$limit'});
    return (data['activity'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => ActivityItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<SearchHit>> search(String query) async {
    if (query.trim().length < 2) return const [];
    final data = await api.get('/api/search', query: {'q': query.trim()});
    return (data['results'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => SearchHit.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> changeServer(String rawUrl) async {
    var url = rawUrl.trim();
    if (url.isEmpty) return;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    url = url.replaceAll(RegExp(r'/+$'), '');
    final probe = Api(baseUrl: url);
    final ok = await probe.ping();
    if (!ok) {
      throw ApiException('No Samatva server answered at that address.');
    }
    api.baseUrl = url;
    await _prefs?.setString('baseUrl', url);
    notifyListeners();
  }

  Future<void> logout() async {
    await _prefs?.remove('token');
    _clearSession();
  }

  void _handleUnauthorized() {
    if (api.token != null) _clearSession();
  }

  void _clearSession() {
    api.token = null;
    user = null;
    home = null;
    notifyListeners();
  }
}
