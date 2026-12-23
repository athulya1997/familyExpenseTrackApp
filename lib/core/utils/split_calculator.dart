import '../../models/expense_model.dart';
import '../../models/expense_split_model.dart';

class SplitCalculationException implements Exception {
  final String message;
  const SplitCalculationException(this.message);

  @override
  String toString() => message;
}

class SplitCalculator {
  SplitCalculator._();

  /// Computes exact integer paise shares for each participating member.
  /// Guarantees sum(shares) == [totalPaise] with zero paise drift.
  static Map<String, int> calculatePaiseSplits({
    required int totalPaise,
    required SplitType splitType,
    required List<String> memberIds,
    Map<String, int> customAmountsPaise = const {},
    Map<String, double> percentages = const {},
  }) {
    if (totalPaise <= 0) {
      throw const SplitCalculationException('Amount must be greater than ₹0.');
    }
    if (memberIds.isEmpty) {
      throw const SplitCalculationException(
        'Select at least one family member to split with.',
      );
    }

    final uniqueIds = memberIds.toSet().toList();

    switch (splitType) {
      case SplitType.equal:
        return _splitEqual(totalPaise, uniqueIds);
      case SplitType.custom:
        return _splitCustom(totalPaise, uniqueIds, customAmountsPaise);
      case SplitType.percentage:
        return _splitPercentage(totalPaise, uniqueIds, percentages);
    }
  }

  static Map<String, int> _splitEqual(int totalPaise, List<String> memberIds) {
    final count = memberIds.length;
    final baseShare = totalPaise ~/ count;
    final remainder = totalPaise % count;

    final result = <String, int>{};
    for (int i = 0; i < count; i++) {
      result[memberIds[i]] = baseShare + (i < remainder ? 1 : 0);
    }
    return result;
  }

  static Map<String, int> _splitCustom(
    int totalPaise,
    List<String> memberIds,
    Map<String, int> customAmountsPaise,
  ) {
    int sum = 0;
    final result = <String, int>{};
    for (final id in memberIds) {
      final share = customAmountsPaise[id] ?? 0;
      if (share < 0) {
        throw const SplitCalculationException(
          'Split amounts cannot be negative.',
        );
      }
      result[id] = share;
      sum += share;
    }
    if (sum != totalPaise) {
      final diff = (totalPaise - sum).abs() / 100.0;
      throw SplitCalculationException(
        'Custom split amounts must equal the total expense (difference: ₹${diff.toStringAsFixed(2)}).',
      );
    }
    return result;
  }

  static Map<String, int> _splitPercentage(
    int totalPaise,
    List<String> memberIds,
    Map<String, double> percentages,
  ) {
    double totalPct = 0.0;
    for (final id in memberIds) {
      final pct = percentages[id] ?? 0.0;
      if (pct < 0) {
        throw const SplitCalculationException(
          'Percentages cannot be negative.',
        );
      }
      totalPct += pct;
    }

    if ((totalPct - 100.0).abs() > 0.05) {
      throw SplitCalculationException(
        'Percentages must add up to 100% (currently ${totalPct.toStringAsFixed(2)}%).',
      );
    }

    // Hamilton / largest-remainder method in exact paise
    final floors = <String, int>{};
    final remainders = <({String id, double rem})>[];
    int allocated = 0;

    for (final id in memberIds) {
      final pct = percentages[id] ?? 0.0;
      final exact = totalPaise * (pct / totalPct);
      final floored = exact.floor();
      floors[id] = floored;
      allocated += floored;
      remainders.add((id: id, rem: exact - floored));
    }

    final remainingPaise = totalPaise - allocated;
    remainders.sort((a, b) => b.rem.compareTo(a.rem));

    for (int i = 0; i < remainingPaise && i < remainders.length; i++) {
      final id = remainders[i].id;
      floors[id] = (floors[id] ?? 0) + 1;
    }

    return floors;
  }

  /// Builds [ExpenseSplit] rows ready for database persistence.
  static List<ExpenseSplit> buildSplitModels({
    required String expenseId,
    required String familyId,
    required int totalPaise,
    required SplitType splitType,
    required List<String> memberIds,
    Map<String, int> customAmountsPaise = const {},
    Map<String, double> percentages = const {},
    required String Function() idGenerator,
  }) {
    final map = calculatePaiseSplits(
      totalPaise: totalPaise,
      splitType: splitType,
      memberIds: memberIds,
      customAmountsPaise: customAmountsPaise,
      percentages: percentages,
    );

    return map.entries.map((entry) {
      final pct = splitType == SplitType.percentage
          ? percentages[entry.key]
          : (entry.value * 100.0 / totalPaise);
      return ExpenseSplit(
        id: idGenerator(),
        expenseId: expenseId,
        familyId: familyId,
        memberId: entry.key,
        amountPaise: entry.value,
        percentage: pct,
      );
    }).toList();
  }
}
