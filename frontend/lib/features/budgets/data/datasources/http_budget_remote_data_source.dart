import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_category_icon.dart';
import '../../domain/entities/budget.dart';
import '../../domain/repositories/budget_repository.dart';
import '../models/budget_model.dart';
import 'budget_remote_data_source.dart';

/// HTTP implementation of [BudgetRemoteDataSource] backed by Spring Boot `/api/*` endpoints.
class HttpBudgetRemoteDataSource implements BudgetRemoteDataSource {
  HttpBudgetRemoteDataSource({required this.apiClient});

  final ApiClient apiClient;

  Map<String, BudgetCategory> _categoryCache = const {};

  @override
  Future<List<BudgetCategory>> fetchCategories() async {
    final decoded = await apiClient.get(
      '/api/categories',
      queryParameters: const {'type': 'EXPENSE'},
    );
    final list = _asJsonMapList(decoded);
    final categories = list.map(_mapCategory).toList();
    _categoryCache = {
      for (final category in categories) category.id: category,
    };
    return categories;
  }

  @override
  Future<List<BudgetWalletOption>> fetchWallets() async {
    final decoded = await apiClient.get('/api/wallets');
    // `origin/main` WalletController returns WalletListResponse `{ totalBalance, currency, wallets: [...] }`.
    final dynamic rawList =
        decoded is Map<String, dynamic> && decoded['wallets'] is List
            ? decoded['wallets']
            : decoded;
    final list = _asJsonMapList(rawList);
    return list.map(_mapWallet).toList();
  }

  @override
  Future<List<BudgetPeriodFilterOption>> fetchPeriodFilters() async {
    final decoded = await apiClient.get('/api/budgets/periods');
    final list = _asJsonMapList(decoded);
    return list.map(_mapPeriodFilter).toList();
  }

  @override
  Future<List<BudgetModel>> fetchBudgets({
    String? periodFilterId,
    String? walletId,
  }) async {
    final categoriesById = await _ensureCategoryCache();
    final decoded = await apiClient.get(
      '/api/budgets',
      queryParameters: {
        'periodFilterId': periodFilterId,
        'walletId': walletId,
      },
    );
    final list = _asJsonMapList(decoded);
    final now = DateTime.now();
    return list
        .map(
          (json) => BudgetModel.fromJson(
            json,
            category: _resolveCategory(json, categoriesById),
            referenceDate: now,
          ),
        )
        .toList();
  }

  @override
  Future<BudgetModel?> fetchBudgetById(String budgetId) async {
    final categoriesById = await _ensureCategoryCache();
    try {
      final decoded = await apiClient.get('/api/budgets/$budgetId');
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return BudgetModel.fromJson(
        decoded,
        category: _resolveCategory(decoded, categoriesById),
        referenceDate: DateTime.now(),
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<BudgetProgressData?> fetchBudgetProgress(String budgetId) async {
    try {
      final decoded = await apiClient.get('/api/budgets/$budgetId/progress');
      if (decoded is! Map<String, dynamic>) {
        return null;
      }

      final dailySeries = (decoded['dailySeries'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(
            (pt) => BudgetDailyPoint(
              date: DateTime.parse(pt['date'] as String),
              dailyAmount: (pt['dailyAmount'] as num? ?? 0).toDouble(),
              cumulativeAmount:
                  (pt['cumulativeAmount'] as num? ?? 0).toDouble(),
            ),
          )
          .toList();

      final milestones = (decoded['milestones'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(
            (m) => BudgetMilestone(
              percent: (m['percent'] as num? ?? 0).round(),
              targetAmount: (m['targetAmount'] as num? ?? 0).toDouble(),
              achievedDate: m['achievedDate'] is String
                  ? DateTime.parse(m['achievedDate'] as String)
                  : null,
              projectedDate: m['projectedDate'] is String
                  ? DateTime.parse(m['projectedDate'] as String)
                  : null,
            ),
          )
          .toList();

      return BudgetProgressData(
        dailySeries: dailySeries,
        milestones: milestones,
        spentAmount: (decoded['spentAmount'] as num? ?? 0).toDouble(),
        limitAmount: (decoded['limitAmount'] as num? ?? 0).toDouble(),
        remainingAmount: (decoded['remainingAmount'] as num? ?? 0).toDouble(),
        overLimitAmount: (decoded['overLimitAmount'] as num? ?? 0).toDouble(),
        dailyAverage: (decoded['dailyAverage'] as num? ?? 0).toDouble(),
        dailySuggested: (decoded['dailySuggested'] as num? ?? 0).toDouble(),
        totalDays: (decoded['totalDays'] as num? ?? 1).round(),
        elapsedDays: (decoded['elapsedDays'] as num? ?? 1).round(),
        remainingDays: (decoded['remainingDays'] as num? ?? 0).round(),
        projectedExhaustionDate: decoded['projectedExhaustionDate'] is String
            ? DateTime.parse(decoded['projectedExhaustionDate'] as String)
            : null,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<BudgetModel> createBudget({
    required BudgetCategory category,
    required double limitAmount,
    required BudgetPeriodType periodType,
    required DateTime startDate,
    required DateTime endDate,
    required List<String> walletIds,
    required int alertPercent,
    required bool repeatMonthly,
  }) async {
    final payload = BudgetModel(
      id: '',
      category: category,
      limitAmount: limitAmount,
      spentAmount: 0,
      periodType: periodType,
      startDate: startDate,
      endDate: endDate,
      walletIds: walletIds,
      alertPercent: alertPercent,
      repeatMonthly: repeatMonthly,
      budgetName: category.name,
    ).toJson()
      ..remove('budgetId');

    final decoded = await apiClient.post('/api/budgets', body: payload);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Phản hồi tạo ngân sách từ máy chủ không hợp lệ',
      );
    }
    return BudgetModel.fromJson(
      decoded,
      category: category,
      referenceDate: DateTime.now(),
    );
  }

  @override
  Future<BudgetModel> updateBudget(BudgetEntity budget) async {
    final model = BudgetModel.fromEntity(budget);
    final decoded = await apiClient.put(
      '/api/budgets/${budget.id}',
      body: model.toJson(),
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Phản hồi cập nhật ngân sách từ máy chủ không hợp lệ',
      );
    }
    return BudgetModel.fromJson(
      decoded,
      category: budget.category,
      referenceDate: DateTime.now(),
    );
  }

  @override
  Future<void> deleteBudget(String budgetId) async {
    await apiClient.delete('/api/budgets/$budgetId');
  }

  Future<Map<String, BudgetCategory>> _ensureCategoryCache() async {
    if (_categoryCache.isNotEmpty) {
      return _categoryCache;
    }
    await fetchCategories();
    return _categoryCache;
  }

  List<Map<String, dynamic>> _asJsonMapList(dynamic decoded) {
    if (decoded is! List) {
      return const [];
    }
    return decoded.whereType<Map<String, dynamic>>().toList();
  }

  BudgetCategory _mapCategory(Map<String, dynamic> json) {
    final id = (json['categoryId'] ?? json['id']).toString();
    final name = (json['categoryName'] ?? json['name'] ?? 'Danh mục').toString();
    final visuals = _resolveCategoryVisuals(name);
    return BudgetCategory(
      id: id,
      name: name,
      icon: visuals.$1,
      tone: visuals.$2,
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }

  BudgetWalletOption _mapWallet(Map<String, dynamic> json) {
    return BudgetWalletOption(
      id: (json['walletId'] ?? json['id']).toString(),
      name: (json['walletName'] ?? json['name'] ?? 'Ví').toString(),
      balance: (json['balance'] as num? ?? 0).toDouble(),
      currency: (json['currency'] as String?) ?? 'VND',
    );
  }

  BudgetPeriodFilterOption _mapPeriodFilter(Map<String, dynamic> json) {
    return BudgetPeriodFilterOption(
      id: json['id'].toString(),
      label: json['label'].toString(),
      summaryHeading: json['summaryHeading'].toString(),
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
    );
  }

  BudgetCategory _resolveCategory(
    Map<String, dynamic> json,
    Map<String, BudgetCategory> categoriesById,
  ) {
    final rawCategoryId = json['categoryId'];
    if (rawCategoryId != null) {
      final cached = categoriesById[rawCategoryId.toString()];
      if (cached != null) {
        return cached;
      }
    }
    final fallbackName =
        (json['categoryName'] ?? json['budgetName'] ?? 'Khác').toString();
    final visuals = _resolveCategoryVisuals(fallbackName);
    return BudgetCategory(
      id: rawCategoryId?.toString() ?? 'other',
      name: fallbackName,
      icon: visuals.$1,
      tone: visuals.$2,
    );
  }

  (IconData, AppCategoryTone) _resolveCategoryVisuals(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('ăn') || lower.contains('uống') || lower.contains('food')) {
      return (Icons.restaurant_rounded, AppCategoryTone.food);
    }
    if (lower.contains('đi lại') ||
        lower.contains('di chuyển') ||
        lower.contains('xăng') ||
        lower.contains('xe')) {
      return (Icons.directions_car_outlined, AppCategoryTone.travel);
    }
    if (lower.contains('mua') || lower.contains('shop')) {
      return (Icons.shopping_bag_outlined, AppCategoryTone.shopping);
    }
    if (lower.contains('nhà') || lower.contains('thuê') || lower.contains('điện')) {
      return (Icons.home_outlined, AppCategoryTone.neutral);
    }
    if (lower.contains('giải trí') || lower.contains('phim') || lower.contains('game')) {
      return (Icons.sports_esports_outlined, AppCategoryTone.food);
    }
    if (lower.contains('sức khỏe') || lower.contains('y tế') || lower.contains('thuốc')) {
      return (Icons.favorite_border_rounded, AppCategoryTone.shopping);
    }
    if (lower.contains('học') || lower.contains('giáo dục')) {
      return (Icons.school_outlined, AppCategoryTone.travel);
    }
    if (lower.contains('hóa đơn') || lower.contains('tiện ích')) {
      return (Icons.receipt_long_outlined, AppCategoryTone.neutral);
    }
    return (Icons.grid_view_rounded, AppCategoryTone.neutral);
  }
}
