import '../../domain/entities/category.dart';

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  return DateTime.tryParse(value.toString());
}

/// JSON deserializer matching backend `CategoryDtos.CategoryDto`.
class CategoryModel extends CategoryEntity {
  const CategoryModel({
    required super.id,
    required super.name,
    required super.type,
    required super.isDefault,
    required super.editable,
    super.visualPreset,
    super.description,
    super.createdAt,
  });

  factory CategoryModel.fromJson(
    Map<String, dynamic> json, {
    CategoryVisualPreset? visualOverride,
    String? descriptionOverride,
  }) {
    final name = (json['categoryName'] ?? '').toString();
    final type = CategoryType.fromApi(json['categoryType']?.toString());
    final isDefault = json['isDefault'] == true;
    final editable = json['editable'] is bool
        ? json['editable'] as bool
        : !isDefault;

    return CategoryModel(
      id: _parseInt(json['categoryId']),
      name: name,
      type: type,
      isDefault: isDefault,
      editable: editable,
      visualPreset: visualOverride,
      description: descriptionOverride,
      createdAt: _parseDateTime(json['createdAt']),
    );
  }
}
