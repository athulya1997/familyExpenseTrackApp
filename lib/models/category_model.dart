import 'package:material_ui/material_ui.dart';

class ExpenseCategory {
  final String id;
  final String familyId;
  final String name;
  final String iconKey;
  final int colorValue;
  final bool isDefault;
  final String createdBy;
  final DateTime createdAt;

  const ExpenseCategory({
    required this.id,
    required this.familyId,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    this.isDefault = false,
    required this.createdBy,
    required this.createdAt,
  });

  Color get color => Color(colorValue);

  IconData get icon => iconForKey(iconKey);

  ExpenseCategory copyWith({
    String? name,
    String? iconKey,
    int? colorValue,
  }) {
    return ExpenseCategory(
      id: id,
      familyId: familyId,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault,
      createdBy: createdBy,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'familyId': familyId,
        'name': name,
        'iconKey': iconKey,
        'colorValue': colorValue,
        'isDefault': isDefault,
        'createdBy': createdBy,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ExpenseCategory.fromMap(Map<String, dynamic> map) {
    final rawDefault = map['isDefault'];
    final isDefault = rawDefault is bool
        ? rawDefault
        : (rawDefault is int ? rawDefault == 1 : false);
    return ExpenseCategory(
      id: map['id'] as String,
      familyId: map['familyId'] as String,
      name: map['name'] as String? ?? 'Other',
      iconKey: map['iconKey'] as String? ?? 'category',
      colorValue: map['colorValue'] as int? ?? 0xFF64748B,
      isDefault: isDefault,
      createdBy: map['createdBy'] as String? ?? '',
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  static IconData iconForKey(String key) {
    return availableIcons[key] ?? Icons.category_rounded;
  }

  static const Map<String, IconData> availableIcons = {
    'groceries': Icons.shopping_cart_rounded,
    'rent': Icons.home_rounded,
    'electricity': Icons.bolt_rounded,
    'water': Icons.water_drop_rounded,
    'internet': Icons.wifi_rounded,
    'medical': Icons.medical_services_rounded,
    'education': Icons.school_rounded,
    'shopping': Icons.shopping_bag_rounded,
    'transport': Icons.directions_car_rounded,
    'food': Icons.restaurant_rounded,
    'entertainment': Icons.movie_rounded,
    'travel': Icons.flight_takeoff_rounded,
    'other': Icons.receipt_long_rounded,
    'fitness': Icons.fitness_center_rounded,
    'gift': Icons.card_giftcard_rounded,
    'pet': Icons.pets_rounded,
    'repair': Icons.build_rounded,
    'savings': Icons.savings_rounded,
    'category': Icons.category_rounded,
  };
}
