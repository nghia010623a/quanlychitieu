import 'package:flutter/material.dart';

import '../../../../core/widgets/app_category_icon.dart';

/// Matches backend `quanlychitieu.enums.CategoryType`.
enum CategoryType {
  expense('EXPENSE', 'Chi tiêu'),
  income('INCOME', 'Thu nhập');

  const CategoryType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static CategoryType fromApi(String? raw) {
    return raw?.toUpperCase() == 'INCOME'
        ? CategoryType.income
        : CategoryType.expense;
  }
}

/// Visual icon presets shown in `05 — Thêm danh mục.png` & `06 — Chỉnh sửa danh mục.png`.
enum CategoryVisualPreset {
  food(Icons.restaurant_rounded, AppCategoryTone.food),
  travel(Icons.directions_car_outlined, AppCategoryTone.travel),
  shopping(Icons.shopping_bag_outlined, AppCategoryTone.shopping),
  home(Icons.home_outlined, AppCategoryTone.neutral),
  wallet(Icons.account_balance_wallet_outlined, AppCategoryTone.neutral),
  study(Icons.menu_book_outlined, AppCategoryTone.neutral),
  entertainment(Icons.sports_esports_outlined, AppCategoryTone.food),
  health(Icons.favorite_border_rounded, AppCategoryTone.shopping),
  gift(Icons.card_giftcard_outlined, AppCategoryTone.neutral),
  other(Icons.more_horiz_rounded, AppCategoryTone.neutral);

  const CategoryVisualPreset(this.icon, this.tone);

  final IconData icon;
  final AppCategoryTone tone;

  static const List<CategoryVisualPreset> selectablePresets = [
    CategoryVisualPreset.food,
    CategoryVisualPreset.travel,
    CategoryVisualPreset.shopping,
    CategoryVisualPreset.home,
    CategoryVisualPreset.wallet,
  ];

  static CategoryVisualPreset inferFromName(String name, CategoryType type) {
    final lower = name.toLowerCase();
    if (lower.contains('ăn') ||
        lower.contains('cà phê') ||
        lower.contains('cafe') ||
        lower.contains('uống')) {
      return CategoryVisualPreset.food;
    }
    if (lower.contains('mua') || lower.contains('sắm')) {
      return CategoryVisualPreset.shopping;
    }
    if (lower.contains('đi') ||
        lower.contains('xe') ||
        lower.contains('xăng')) {
      return CategoryVisualPreset.travel;
    }
    if (lower.contains('học') || lower.contains('sách')) {
      return CategoryVisualPreset.study;
    }
    if (lower.contains('giải trí') || lower.contains('game')) {
      return CategoryVisualPreset.entertainment;
    }
    if (lower.contains('nhà') || lower.contains('thuê')) {
      return CategoryVisualPreset.home;
    }
    if (lower.contains('sức khỏe') || lower.contains('thuốc')) {
      return CategoryVisualPreset.health;
    }
    if (lower.contains('khác')) {
      return CategoryVisualPreset.other;
    }
    if (lower.contains('thưởng') ||
        lower.contains('tặng') ||
        lower.contains('được cho')) {
      return CategoryVisualPreset.gift;
    }
    if (type == CategoryType.income ||
        lower.contains('lương') ||
        lower.contains('hóa đơn')) {
      return CategoryVisualPreset.wallet;
    }
    return CategoryVisualPreset.wallet;
  }
}

/// Domain entity representing a transaction category (`CategoryDtos.CategoryDto`).
class CategoryEntity {
  const CategoryEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.isDefault,
    required this.editable,
    this.visualPreset,
    this.description,
    this.createdAt,
  });

  final int id;
  final String name;
  final CategoryType type;
  final bool isDefault;
  final bool editable;
  final CategoryVisualPreset? visualPreset;
  final String? description;
  final DateTime? createdAt;

  CategoryVisualPreset get resolvedVisual =>
      visualPreset ?? CategoryVisualPreset.inferFromName(name, type);

  IconData get icon => resolvedVisual.icon;
  AppCategoryTone get tone => resolvedVisual.tone;

  CategoryEntity copyWith({
    int? id,
    String? name,
    CategoryType? type,
    bool? isDefault,
    bool? editable,
    CategoryVisualPreset? visualPreset,
    String? description,
    DateTime? createdAt,
  }) {
    return CategoryEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      isDefault: isDefault ?? this.isDefault,
      editable: editable ?? this.editable,
      visualPreset: visualPreset ?? this.visualPreset,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
