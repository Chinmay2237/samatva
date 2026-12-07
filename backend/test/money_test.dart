import 'package:samatva_server/money.dart';
import 'package:test/test.dart';

void main() {
  group('divideEqual', () {
    test('splits evenly when divisible', () {
      expect(divideEqual(30000, 3), [10000, 10000, 10000]);
    });

    test('puts leftover minor units on the first people', () {
      expect(divideEqual(10000, 3), [3334, 3333, 3333]);
      expect(divideEqual(10000, 3).reduce((a, b) => a + b), 10000);
    });

    test('handles zero people and zero amounts', () {
      expect(divideEqual(1000, 0), isEmpty);
      expect(divideEqual(0, 4), [0, 0, 0, 0]);
    });
  });

  group('splitByWeights', () {
    test('splits by shares and keeps the exact total', () {
      final parts = splitByWeights(10000, [2, 1, 1]);
      expect(parts, [5000, 2500, 2500]);
      expect(parts.reduce((a, b) => a + b), 10000);
    });

    test('rounding drift lands on the last participant', () {
      final parts = splitByWeights(100, [1, 1, 1]);
      expect(parts.reduce((a, b) => a + b), 100);
      expect(parts.first, 33);
      expect(parts.last, 34);
    });

    test('zero weights and empty lists are safe', () {
      expect(splitByWeights(500, []), isEmpty);
      expect(splitByWeights(500, [0, 0]), [0, 0]);
    });
  });

  group('splitByPercent', () {
    test('percentages add up to the full amount', () {
      final parts = splitByPercent(99999, [33.33, 33.33, 33.34]);
      expect(parts.reduce((a, b) => a + b), 99999);
    });
  });

  group('simplifyDebts', () {
    test('settles a simple pair', () {
      final edges = simplifyDebts({'a': -5000, 'b': 5000});
      expect(edges, hasLength(1));
      expect(edges.single.from, 'a');
      expect(edges.single.to, 'b');
      expect(edges.single.amount, 5000);
    });

    test('collapses a chain into fewer payments', () {
      final edges = simplifyDebts({'a': -1000, 'b': 0, 'c': 1000});
      expect(edges, hasLength(1));
      expect(edges.single.amount, 1000);
    });

    test('produces at most n-1 edges for n people', () {
      final balances = {
        'a': -3000,
        'b': -2000,
        'c': 1500,
        'd': 1500,
        'e': 2000,
      };
      final edges = simplifyDebts(balances);
      expect(edges.length, lessThanOrEqualTo(balances.length - 1));
      final paid = <String, int>{};
      for (final edge in edges) {
        paid[edge.from] = (paid[edge.from] ?? 0) - edge.amount;
        paid[edge.to] = (paid[edge.to] ?? 0) + edge.amount;
      }
      expect(paid, balances);
    });

    test('an already settled set needs no payments', () {
      expect(simplifyDebts({'a': 0, 'b': 0}), isEmpty);
    });
  });
}
