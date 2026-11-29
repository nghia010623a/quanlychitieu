import '../../../../core/network/api_client.dart';
import '../../domain/entities/category.dart';
import '../models/category_model.dart';

/// Remote/mock data source contract for Categories.
abstract class CategoryRemoteDataSource {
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

class _CategoryLocalMeta {
  const _CategoryLocalMeta({this.visualPreset, this.description});

  final CategoryVisualPreset? visualPreset;
  final String? description;
}

/// Spring Boot API implementation calling `/api/categories` via [ApiClient].
class ApiCategoryRemoteDataSource implements CategoryRemoteDataSource {
  ApiCategoryRemoteDataSource({required this.apiClient});

  final ApiClient apiClient;
  final Map<int, _CategoryLocalMeta> _localMetadata = {};

  CategoryEntity _mapCategory(Map<String, dynamic> json) {
    final id = json['categoryId'] is int
        ? json['categoryId'] as int
        : int.tryParse(json['categoryId']?.toString() ?? '') ?? 0;
    final meta = _localMetadata[id];
    return CategoryModel.fromJson(
      json,
      visualOverride: meta?.visualPreset,
      descriptionOverride: meta?.description,
    );
  }

  Map<String, dynamic> _requireJsonMap(dynamic decoded, String fallback) {
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw ApiException(statusCode: 500, message: fallback);
  }

  @override
  Future<List<CategoryEntity>> fetchCategories({CategoryType? type}) async {
    final decoded = await apiClient.get(
      '/api/categories',
      queryParameters: {
        if (type != null) 'type': type.apiValue,
      },
    );
    if (decoded is List<dynamic>) {
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(_mapCategory)
          .toList();
    }
    throw const ApiException(
      statusCode: 500,
      message: 'Dữ liệu danh mục không đúng định dạng JSON Array',
    );
  }

  @override
  Future<CategoryEntity> createCategory({
    required String categoryName,
    required CategoryType categoryType,
    CategoryVisualPreset? visualPreset,
    String? description,
  }) async {
    final decoded = await apiClient.post(
      '/api/categories',
      body: {
        'categoryName': categoryName.trim(),
        'categoryType': categoryType.apiValue,
      },
    );
    final map = _requireJsonMap(
      decoded,
      'Dữ liệu tạo danh mục không đúng định dạng JSON Object',
    );
    final created = CategoryModel.fromJson(
      map,
      visualOverride: visualPreset,
      descriptionOverride: description?.trim(),
    );
    _localMetadata[created.id] = _CategoryLocalMeta(
      visualPreset: visualPreset,
      description: description?.trim(),
    );
    return created;
  }

  @override
  Future<CategoryEntity> updateCategory({
    required int categoryId,
    required String categoryName,
    required CategoryType categoryType,
    CategoryVisualPreset? visualPreset,
    String? description,
  }) async {
    final decoded = await apiClient.put(
      '/api/categories/$categoryId',
      body: {
        'categoryName': categoryName.trim(),
        'categoryType': categoryType.apiValue,
      },
    );
    final map = _requireJsonMap(
      decoded,
      'Dữ liệu cập nhật danh mục không đúng định dạng JSON Object',
    );
    final prev = _localMetadata[categoryId];
    final nextMeta = _CategoryLocalMeta(
      visualPreset: visualPreset ?? prev?.visualPreset,
      description: description != null ? description.trim() : prev?.description,
    );
    _localMetadata[categoryId] = nextMeta;
    return CategoryModel.fromJson(
      map,
      visualOverride: nextMeta.visualPreset,
      descriptionOverride: nextMeta.description,
    );
  }

  @override
  Future<void> deleteCategory(int categoryId) async {
    await apiClient.delete('/api/categories/$categoryId');
    _localMetadata.remove(categoryId);
  }
}

/// In-memory mock implementation matching `04`–`07` UI mockups & Backend rules.
class MockCategoryRemoteDataSource implements CategoryRemoteDataSource {
  MockCategoryRemoteDataSource() {
    _seed();
  }

  final List<CategoryEntity> _categories = [];
  int _nextId = 100;

  void _seed() {
    _categories
      ..clear()
      ..addAll(const [
        CategoryEntity(
          id: 1,
          name: 'Ăn uống',
          type: CategoryType.expense,
          isDefault: true,
          editable: false,
          visualPreset: CategoryVisualPreset.food,
        ),
        CategoryEntity(
          id: 2,
          name: 'Mua sắm',
          type: CategoryType.expense,
          isDefault: true,
          editable: false,
          visualPreset: CategoryVisualPreset.shopping,
        ),
        CategoryEntity(
          id: 3,
          name: 'Đi lại',
          type: CategoryType.expense,
          isDefault: true,
          editable: false,
          visualPreset: CategoryVisualPreset.travel,
        ),
        CategoryEntity(
          id: 4,
          name: 'Học tập',
          type: CategoryType.expense,
          isDefault: true,
          editable: false,
          visualPreset: CategoryVisualPreset.study,
        ),
        CategoryEntity(
          id: 5,
          name: 'Giải trí',
          type: CategoryType.expense,
          isDefault: true,
          editable: false,
          visualPreset: CategoryVisualPreset.entertainment,
        ),
        CategoryEntity(
          id: 6,
          name: 'Tiền nhà',
          type: CategoryType.expense,
          isDefault: true,
          editable: false,
          visualPreset: CategoryVisualPreset.home,
        ),
        CategoryEntity(
          id: 7,
          name: 'Hóa đơn',
          type: CategoryType.expense,
          isDefault: true,
          editable: false,
          visualPreset: CategoryVisualPreset.wallet,
        ),
        CategoryEntity(
          id: 8,
          name: 'Sức khỏe',
          type: CategoryType.expense,
          isDefault: true,
          editable: false,
          visualPreset: CategoryVisualPreset.health,
        ),
        CategoryEntity(
          id: 9,
          name: 'Khác',
          type: CategoryType.expense,
          isDefault: true,
          editable: false,
          visualPreset: CategoryVisualPreset.other,
        ),
        CategoryEntity(
          id: 10,
          name: 'Cà phê',
          type: CategoryType.expense,
          isDefault: false,
          editable: true,
          visualPreset: CategoryVisualPreset.food,
          description: 'Đồ uống khi làm việc, gặp bạn',
        ),
        CategoryEntity(
          id: 11,
          name: 'Lương',
          type: CategoryType.income,
          isDefault: true,
          editable: false,
          visualPreset: CategoryVisualPreset.wallet,
        ),
        CategoryEntity(
          id: 12,
          name: 'Thưởng',
          type: CategoryType.income,
          isDefault: true,
          editable: false,
          visualPreset: CategoryVisualPreset.gift,
        ),
        CategoryEntity(
          id: 13,
          name: 'Thu nhập khác',
          type: CategoryType.income,
          isDefault: true,
          editable: false,
          visualPreset: CategoryVisualPreset.other,
        ),
      ]);
  }

  @override
  Future<List<CategoryEntity>> fetchCategories({CategoryType? type}) async {
    if (type == null) return List<CategoryEntity>.from(_categories);
    return _categories.where((c) => c.type == type).toList();
  }

  @override
  Future<CategoryEntity> createCategory({
    required String categoryName,
    required CategoryType categoryType,
    CategoryVisualPreset? visualPreset,
    String? description,
  }) async {
    final cleanName = categoryName.trim();
    if (cleanName.isEmpty) {
      throw const ApiException(
        statusCode: 400,
        message: 'Tên danh mục không được để trống',
      );
    }
    final duplicate = _categories.any(
      (c) =>
          c.type == categoryType &&
          c.name.trim().toLowerCase() == cleanName.toLowerCase(),
    );
    if (duplicate) {
      throw const ApiException(
        statusCode: 400,
        message: 'Danh mục đã tồn tại',
      );
    }

    _nextId++;
    final created = CategoryEntity(
      id: _nextId,
      name: cleanName,
      type: categoryType,
      isDefault: false,
      editable: true,
      visualPreset: visualPreset,
      description: description?.trim(),
      createdAt: DateTime.now(),
    );
    _categories.add(created);
    return created;
  }

  @override
  Future<CategoryEntity> updateCategory({
    required int categoryId,
    required String categoryName,
    required CategoryType categoryType,
    CategoryVisualPreset? visualPreset,
    String? description,
  }) async {
    final index = _categories.indexWhere((c) => c.id == categoryId);
    if (index == -1) {
      throw const ApiException(
        statusCode: 404,
        message: 'Không tìm thấy danh mục',
      );
    }
    final current = _categories[index];
    if (current.isDefault || !current.editable) {
      throw const ApiException(
        statusCode: 403,
        message: 'Không thể sửa hoặc xóa danh mục mặc định của hệ thống',
      );
    }
    final cleanName = categoryName.trim();
    if (cleanName.isEmpty) {
      throw const ApiException(
        statusCode: 400,
        message: 'Tên danh mục không được để trống',
      );
    }
    final duplicate = _categories.any(
      (c) =>
          c.id != categoryId &&
          c.type == categoryType &&
          c.name.trim().toLowerCase() == cleanName.toLowerCase(),
    );
    if (duplicate) {
      throw const ApiException(
        statusCode: 400,
        message: 'Tên danh mục đã tồn tại',
      );
    }

    final updated = current.copyWith(
      name: cleanName,
      type: categoryType,
      visualPreset: visualPreset,
      description: description?.trim(),
    );
    _categories[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteCategory(int categoryId) async {
    final index = _categories.indexWhere((c) => c.id == categoryId);
    if (index == -1) {
      throw const ApiException(
        statusCode: 404,
        message: 'Không tìm thấy danh mục',
      );
    }
    final current = _categories[index];
    if (current.isDefault || !current.editable) {
      throw const ApiException(
        statusCode: 403,
        message: 'Không thể sửa hoặc xóa danh mục mặc định của hệ thống',
      );
    }
    _categories.removeAt(index);
  }

  CategoryEntity? findByIdSync(int categoryId) {
    for (final category in _categories) {
      if (category.id == categoryId) return category;
    }
    return null;
  }
}
