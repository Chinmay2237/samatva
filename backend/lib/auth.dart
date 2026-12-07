import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Random URL-safe identifier, 24 hex chars.
String newId([int bytes = 12]) {
  final rnd = Random.secure();
  return List<String>.generate(
    bytes,
    (_) => rnd.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

String newInviteCode() {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rnd = Random.secure();
  return List<String>.generate(
    6,
    (_) => alphabet[rnd.nextInt(alphabet.length)],
  ).join();
}

class AuthService {
  AuthService({required this.secret, this.passwordIterations = 60000});

  final String secret;
  final int passwordIterations;

  String hashPassword(String password, {String? salt}) {
    final s = salt ?? base64UrlEncode(_randomBytes(16));
    final digest = _pbkdf2(
      utf8.encode(password),
      utf8.encode(s),
      passwordIterations,
      32,
    );
    return 'pbkdf2\$$passwordIterations\$$s\$${base64UrlEncode(digest)}';
  }

  bool verifyPassword(String password, String? stored) {
    if (stored == null) return false;
    final parts = stored.split(r'$');
    if (parts.length != 4 || parts[0] != 'pbkdf2') return false;
    final iterations = int.tryParse(parts[1]);
    if (iterations == null) return false;
    final digest = _pbkdf2(
      utf8.encode(password),
      utf8.encode(parts[2]),
      iterations,
      32,
    );
    return _constantTimeEquals(base64UrlEncode(digest), parts[3]);
  }

  String createToken(String userId, {Duration? lifetime}) {
    final now = DateTime.now().toUtc();
    final payload = {
      'sub': userId,
      'iat': now.millisecondsSinceEpoch ~/ 1000,
      'exp': now
              .add(lifetime ?? const Duration(days: 30))
              .millisecondsSinceEpoch ~/
          1000,
    };
    final header = base64UrlEncode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
    final body = base64UrlEncode(utf8.encode(jsonEncode(payload)));
    final signature = _sign('$header.$body');
    return '$header.$body.$signature';
  }

  /// Returns the user id when the token is valid, otherwise null.
  String? verifyToken(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    final expected = _sign('${parts[0]}.${parts[1]}');
    if (!_constantTimeEquals(expected, parts[2])) return null;
    try {
      final payload =
          jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))
              as Map<String, dynamic>;
      final exp = (payload['exp'] as num?)?.toInt() ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      if (exp < now) return null;
      return payload['sub'] as String?;
    } catch (_) {
      return null;
    }
  }

  String _sign(String input) {
    final hmac = Hmac(sha256, utf8.encode(secret));
    return base64UrlEncode(hmac.convert(utf8.encode(input)).bytes);
  }

  static Uint8List _randomBytes(int length) {
    final rnd = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => rnd.nextInt(256)),
    );
  }

  static Uint8List _pbkdf2(
    List<int> password,
    List<int> salt,
    int iterations,
    int length,
  ) {
    final hmac = Hmac(sha256, password);
    const blockSize = 32;
    final blocks = (length / blockSize).ceil();
    final builder = BytesBuilder(copy: false);
    for (var block = 1; block <= blocks; block++) {
      final first = Uint8List.fromList([
        ...salt,
        (block >> 24) & 0xff,
        (block >> 16) & 0xff,
        (block >> 8) & 0xff,
        block & 0xff,
      ]);
      var u = Uint8List.fromList(hmac.convert(first).bytes);
      final t = Uint8List.fromList(u);
      for (var i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < t.length; j++) {
          t[j] ^= u[j];
        }
      }
      builder.add(t);
    }
    return Uint8List.sublistView(builder.toBytes(), 0, length);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
