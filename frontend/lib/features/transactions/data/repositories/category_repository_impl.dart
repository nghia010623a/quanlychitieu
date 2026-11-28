import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';
import '../datasources/category_remote_data_source.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  CategoryRepositoryImpl({required this.remoteDataSource});

  final CategoryRemoteDataSource remoteDataSource;

  @override
  Future<List<CategoryEntity>> fetchCategories({CategoryType? type}) {
    return remoteDataSource.fetchCategories(type: type);
  }

  @override
  Future<CategoryEntity> createCategory({
    required String categoryName,
    required CategoryType categoryType,
    CategoryVisualPreset? visualPreset,
    String? description,
  }) {
    return remoteDataSource.createCategory(
      categoryName: categoryName,
      categoryType: categoryType,
      visualPreset: visualPreset,
      description: description,
    );
  }

  @override
  Future<CategoryEntity> updateCategory({
    required int categoryId,
    required String categoryName,
    required CategoryType categoryType,
    CategoryVisualPreset? visualPreset,
    String? description,
  }) {
    return remoteDataSource.updateCategory(
      categoryId: categoryId,
      categoryName: categoryName,
      categoryType: categoryType,
      visualPreset: visualPreset,
      description: description,
    );
  }

  @override
  Future<void> deleteCategory(int categoryId) {
    return remoteDataSource.deleteCategory(categoryId);
  }
}
