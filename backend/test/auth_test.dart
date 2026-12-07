import 'package:samatva_server/auth.dart';
import 'package:test/test.dart';

void main() {
  final auth = AuthService(secret: 'test-secret', passwordIterations: 200);

  group('password hashing', () {
    test('verifies the original password', () {
      final stored = auth.hashPassword('demo1234');
      expect(stored, startsWith('pbkdf2\$200\$'));
      expect(auth.verifyPassword('demo1234', stored), isTrue);
    });

    test('rejects a wrong password', () {
      final stored = auth.hashPassword('demo1234');
      expect(auth.verifyPassword('demo1235', stored), isFalse);
    });

    test('uses a fresh salt per hash', () {
      expect(auth.hashPassword('same'), isNot(auth.hashPassword('same')));
    });

    test('rejects malformed and missing hashes', () {
      expect(auth.verifyPassword('x', null), isFalse);
      expect(auth.verifyPassword('x', 'plaintext'), isFalse);
      expect(auth.verifyPassword('x', r'pbkdf2$abc$salt$digest'), isFalse);
    });
  });

  group('tokens', () {
    test('round-trips a user id', () {
      final token = auth.createToken('user-123');
      expect(token.split('.'), hasLength(3));
      expect(auth.verifyToken(token), 'user-123');
    });

    test('rejects tampered payloads', () {
      final token = auth.createToken('user-123');
      final parts = token.split('.');
      final tampered = '${parts[0]}.${parts[1]}.${parts[2].substring(0, 4)}';
      expect(auth.verifyToken(tampered), isNull);
    });

    test('rejects tokens from another secret', () {
      final other = AuthService(secret: 'other-secret', passwordIterations: 10);
      final token = other.createToken('user-123');
      expect(auth.verifyToken(token), isNull);
    });

    test('rejects expired tokens', () {
      final token = auth.createToken(
        'user-123',
        lifetime: const Duration(seconds: -5),
      );
      expect(auth.verifyToken(token), isNull);
    });

    test('rejects garbage', () {
      expect(auth.verifyToken('not-a-token'), isNull);
      expect(auth.verifyToken('a.b.c'), isNull);
    });
  });

  test('ids and invite codes look right', () {
    expect(newId(), hasLength(24));
    expect(newId(), isNot(newId()));
    expect(newInviteCode(), hasLength(6));
    expect(RegExp(r'^[A-Z2-9]+$').hasMatch(newInviteCode()), isTrue);
  });
}
