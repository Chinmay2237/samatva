// Pure money math used by the API, seeding and tests.
//
// All monetary values are integer minor units (paise / cents) so we never
// accumulate floating point drift.

/// Distributes [amount] across [count] people, putting the leftover minor
/// units on the first few people so the sum is always exact.
List<int> divideEqual(int amount, int count) {
  if (count <= 0) return const [];
  final base = amount ~/ count;
  final remainder = amount % count;
  return List<int>.generate(count, (i) => base + (i < remainder ? 1 : 0));
}

/// Splits by weights (shares) and fixes rounding on the last participant.
List<int> splitByWeights(int amount, List<num> weights) {
  if (weights.isEmpty) return const [];
  final total = weights.fold<num>(0, (a, b) => a + b);
  if (total <= 0) return List<int>.filled(weights.length, 0);
  final result = <int>[];
  var assigned = 0;
  for (var i = 0; i < weights.length; i++) {
    if (i == weights.length - 1) {
      result.add(amount - assigned);
    } else {
      final part = (amount * weights[i] / total).round();
      result.add(part);
      assigned += part;
    }
  }
  return result;
}

/// Splits by percentages that are expected to add up to 100.
List<int> splitByPercent(int amount, List<num> percents) {
  return splitByWeights(amount, percents);
}

class DebtEdge {
  final String from;
  final String to;
  final int amount;

  const DebtEdge({required this.from, required this.to, required this.amount});

  Map<String, dynamic> toJson() =>
      {'from': from, 'to': to, 'amountCents': amount};
}

/// Greedy debt simplification: turns any set of net balances into the
/// smallest practical set of payments.
///
/// Positive balances are people who are owed money, negative balances are
/// people who owe. The result always sums to zero overall.
List<DebtEdge> simplifyDebts(Map<String, int> netByUser) {
  final creditors = <MapEntry<String, int>>[];
  final debtors = <MapEntry<String, int>>[];
  netByUser.forEach((id, net) {
    if (net > 0) creditors.add(MapEntry(id, net));
    if (net < 0) debtors.add(MapEntry(id, -net));
  });
  creditors.sort((a, b) => b.value.compareTo(a.value));
  debtors.sort((a, b) => b.value.compareTo(a.value));

  final edges = <DebtEdge>[];
  var ci = 0;
  var di = 0;
  while (ci < creditors.length && di < debtors.length) {
    final credit = creditors[ci];
    final debt = debtors[di];
    final amount = credit.value < debt.value ? credit.value : debt.value;
    if (amount > 0) {
      edges.add(DebtEdge(from: debt.key, to: credit.key, amount: amount));
    }
    final creditLeft = credit.value - amount;
    final debtLeft = debt.value - amount;
    if (creditLeft == 0) {
      ci++;
    } else {
      creditors[ci] = MapEntry(credit.key, creditLeft);
    }
    if (debtLeft == 0) {
      di++;
    } else {
      debtors[di] = MapEntry(debt.key, debtLeft);
    }
  }
  return edges;
}
