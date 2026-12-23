import 'package:uuid/uuid.dart';
import '../../models/category_model.dart';

class DefaultCategories {
  DefaultCategories._();

  static const _uuid = Uuid();

  static const List<({String name, String iconKey, int colorValue})> items = [
    (name: 'Groceries', iconKey: 'groceries', colorValue: 0xFF0D9488),
    (name: 'House Rent', iconKey: 'rent', colorValue: 0xFF0F2744),
    (name: 'Electricity', iconKey: 'electricity', colorValue: 0xFFF59E0B),
    (name: 'Water Bill', iconKey: 'water', colorValue: 0xFF06B6D4),
    (name: 'Internet', iconKey: 'internet', colorValue: 0xFF3B82F6),
    (name: 'Medical', iconKey: 'medical', colorValue: 0xFFEF4444),
    (name: 'Education', iconKey: 'education', colorValue: 0xFF6366F1),
    (name: 'Shopping', iconKey: 'shopping', colorValue: 0xFFEC4899),
    (name: 'Transportation', iconKey: 'transport', colorValue: 0xFF8B5CF6),
    (name: 'Food', iconKey: 'food', colorValue: 0xFFF97316),
    (name: 'Entertainment', iconKey: 'entertainment', colorValue: 0xFF14B8A6),
    (name: 'Travel', iconKey: 'travel', colorValue: 0xFF10B981),
    (name: 'Other', iconKey: 'other', colorValue: 0xFF64748B),
  ];

  static List<ExpenseCategory> buildForFamily({
    required String familyId,
    required String createdBy,
    bool deterministicIds = false,
  }) {
    final now = DateTime.now();
    return List.generate(items.length, (index) {
      final item = items[index];
      final slug = item.name.toLowerCase().replaceAll(' ', '_');
      return ExpenseCategory(
        id: deterministicIds ? '${familyId}_cat_$slug' : _uuid.v4(),
        familyId: familyId,
        name: item.name,
        iconKey: item.iconKey,
        colorValue: item.colorValue,
        isDefault: true,
        createdBy: createdBy,
        createdAt: now.add(Duration(milliseconds: index)),
      );
    });
  }
}
