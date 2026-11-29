import '../entities/category.dart';

/// Repository contract for managing income and expense categories.
abstract class CategoryRepository {
  Future<List<CategoryEntity>> fetchCategories({CategoryType? type});

  Future<CategoryEntity> createCategory({
    required String categoryName,
    required CategoryType categoryType,
    CategoryVisualPreset? visualPreset,
    String? description,
  });

  Future<CategoryEntity> updateCategory({
    required int categoryId,
    required String categoryName,
    required CategoryType categoryType,
    CategoryVisualPreset? visualPreset,
    String? description,
  });

  Future<void> deleteCategory(int categoryId);
}
