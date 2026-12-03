import '../../../../core/network/api_client.dart';
import '../models/allocation_models.dart';

/// Contract for Auto-Allocation Rules CRUD & Allocation History Logs.
abstract class AllocationRuleDataSource {
  Future<List<AllocationRuleModel>> fetchRules();
  Future<List<TargetFundOptionModel>> fetchTargetFunds();
  Future<List<AllocationLogModel>> fetchLogs();
  Future<AllocationRuleModel> createRule(UpsertAllocationRuleInput input);
  Future<AllocationRuleModel> updateRule(
    int ruleId,
    UpsertAllocationRuleInput input,
  );
  Future<AllocationRuleModel> toggleRule(int ruleId, bool isActive);
  Future<void> deleteRule(int ruleId);
}

/// Real REST implementation backed by Spring Boot `/api/allocation-rules/*`.
class ApiAllocationRuleDataSource implements AllocationRuleDataSource {
  ApiAllocationRuleDataSource({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<List<AllocationRuleModel>> fetchRules() async {
    final decoded = await apiClient.get('/api/allocation-rules');
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(AllocationRuleModel.fromJson)
        .toList();
  }

  @override
  Future<List<TargetFundOptionModel>> fetchTargetFunds() async {
    final decoded = await apiClient.get('/api/allocation-rules/target-funds');
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(TargetFundOptionModel.fromJson)
        .toList();
  }

  @override
  Future<List<AllocationLogModel>> fetchLogs() async {
    final decoded = await apiClient.get('/api/allocation-rules/logs');
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(AllocationLogModel.fromJson)
        .toList();
  }

  @override
  Future<AllocationRuleModel> createRule(UpsertAllocationRuleInput input) async {
    final decoded = await apiClient.post(
      '/api/allocation-rules',
      body: input.toJson(),
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Không thể tạo quy tắc phân bổ',
      );
    }
    return AllocationRuleModel.fromJson(decoded);
  }

  @override
  Future<AllocationRuleModel> updateRule(
    int ruleId,
    UpsertAllocationRuleInput input,
  ) async {
    final decoded = await apiClient.put(
      '/api/allocation-rules/$ruleId',
      body: input.toJson(),
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Không thể cập nhật quy tắc phân bổ',
      );
    }
    return AllocationRuleModel.fromJson(decoded);
  }

  @override
  Future<AllocationRuleModel> toggleRule(int ruleId, bool isActive) async {
    final decoded = await apiClient.patch(
      '/api/allocation-rules/$ruleId/toggle',
      body: <String, dynamic>{'isActive': isActive},
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Không thể thay đổi trạng thái quy tắc',
      );
    }
    return AllocationRuleModel.fromJson(decoded);
  }

  @override
  Future<void> deleteRule(int ruleId) async {
    await apiClient.delete('/api/allocation-rules/$ruleId');
  }
}

/// In-memory mock implementation for `AppDependencies.mock()` and widget tests.
class MockAllocationRuleDataSource implements AllocationRuleDataSource {
  MockAllocationRuleDataSource() {
    _funds.addAll(const [
      TargetFundOptionModel(
        walletId: 1,
        walletName: 'Ví tiền mặt',
        walletType: 'PERSONAL',
        balance: 2500000,
      ),
      TargetFundOptionModel(
        walletId: 2,
        walletName: 'Quỹ Tiết Kiệm',
        walletType: 'PERSONAL',
        balance: 8400000,
      ),
      TargetFundOptionModel(
        walletId: 3,
        walletName: 'Quỹ Gia Đình',
        walletType: 'GROUP',
        balance: 4200000,
      ),
    ]);
    _rules.add(
      AllocationRuleModel(
        ruleId: 1,
        ruleName: 'Phân bổ lương hàng tháng',
        sourceWalletId: 1,
        sourceWalletName: 'Ví tiền mặt',
        isActive: true,
        totalPercentage: 30,
        items: const [
          AllocationRuleItemModel(
            itemId: 1,
            targetWalletId: 2,
            targetWalletName: 'Quỹ Tiết Kiệm',
            targetWalletType: 'PERSONAL',
            targetBalance: 8400000,
            percentage: 20,
          ),
          AllocationRuleItemModel(
            itemId: 2,
            targetWalletId: 3,
            targetWalletName: 'Quỹ Gia Đình',
            targetWalletType: 'GROUP',
            targetBalance: 4200000,
            percentage: 10,
          ),
        ],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    _logs.add(
      AllocationLogModel(
        logId: 1,
        ruleId: 1,
        ruleName: 'Phân bổ lương hàng tháng',
        sourceTransactionId: 101,
        generatedTransactionId: 102,
        sourceWalletId: 1,
        sourceWalletName: 'Ví tiền mặt',
        targetWalletId: 2,
        targetWalletName: 'Quỹ Tiết Kiệm',
        percentage: 20,
        allocatedAmount: 2000000,
        status: 'APPLIED',
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    );
  }

  final List<TargetFundOptionModel> _funds = [];
  final List<AllocationRuleModel> _rules = [];
  final List<AllocationLogModel> _logs = [];
  int _nextRuleId = 2;

  @override
  Future<List<AllocationRuleModel>> fetchRules() async =>
      List<AllocationRuleModel>.unmodifiable(_rules);

  @override
  Future<List<TargetFundOptionModel>> fetchTargetFunds() async =>
      List<TargetFundOptionModel>.unmodifiable(_funds);

  @override
  Future<List<AllocationLogModel>> fetchLogs() async =>
      List<AllocationLogModel>.unmodifiable(_logs);

  @override
  Future<AllocationRuleModel> createRule(UpsertAllocationRuleInput input) async {
    _validate(input);
    final rule = _buildRule(_nextRuleId++, input);
    _rules.insert(0, rule);
    return rule;
  }

  @override
  Future<AllocationRuleModel> updateRule(
    int ruleId,
    UpsertAllocationRuleInput input,
  ) async {
    _validate(input);
    final idx = _rules.indexWhere((r) => r.ruleId == ruleId);
    if (idx < 0) throw Exception('Không tìm thấy quy tắc phân bổ');
    final updated = _buildRule(ruleId, input);
    _rules[idx] = updated;
    return updated;
  }

  @override
  Future<AllocationRuleModel> toggleRule(int ruleId, bool isActive) async {
    final idx = _rules.indexWhere((r) => r.ruleId == ruleId);
    if (idx < 0) throw Exception('Không tìm thấy quy tắc phân bổ');
    final old = _rules[idx];
    final updated = AllocationRuleModel(
      ruleId: old.ruleId,
      ruleName: old.ruleName,
      sourceWalletId: old.sourceWalletId,
      sourceWalletName: old.sourceWalletName,
      isActive: isActive,
      totalPercentage: old.totalPercentage,
      items: old.items,
      createdAt: old.createdAt,
      updatedAt: DateTime.now(),
    );
    _rules[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteRule(int ruleId) async {
    _rules.removeWhere((r) => r.ruleId == ruleId);
  }

  void _validate(UpsertAllocationRuleInput input) {
    if (input.items.isEmpty) {
      throw Exception('Quy tắc phân bổ cần ít nhất 1 quỹ/ví đích');
    }
    final seen = <int>{};
    double total = 0;
    for (final item in input.items) {
      if (input.sourceWalletId != null &&
          item.targetWalletId == input.sourceWalletId) {
        throw Exception('Quỹ/ví đích không được trùng với ví nguồn');
      }
      if (!seen.add(item.targetWalletId)) {
        throw Exception('Không được chọn trùng lặp cùng một quỹ/ví đích');
      }
      if (item.percentage <= 0 || item.percentage > 100) {
        throw Exception('Tỷ lệ phân bổ phải trong khoảng 1% - 100%');
      }
      total += item.percentage;
    }
    if (total > 100.0001) {
      throw Exception('Tổng tỷ lệ phân bổ không được vượt quá 100%');
    }
  }

  AllocationRuleModel _buildRule(int id, UpsertAllocationRuleInput input) {
    final sourceFund = input.sourceWalletId == null
        ? null
        : _funds.where((f) => f.walletId == input.sourceWalletId).firstOrNull;
    final items = <AllocationRuleItemModel>[];
    double total = 0;
    for (var i = 0; i < input.items.length; i++) {
      final item = input.items[i];
      final fund = _funds
          .where((f) => f.walletId == item.targetWalletId)
          .firstOrNull;
      total += item.percentage;
      items.add(
        AllocationRuleItemModel(
          itemId: i + 1,
          targetWalletId: item.targetWalletId,
          targetWalletName: fund?.walletName ?? 'Quỹ #${item.targetWalletId}',
          targetWalletType: fund?.walletType ?? 'PERSONAL',
          targetBalance: fund?.balance ?? 0,
          percentage: item.percentage,
        ),
      );
    }
    return AllocationRuleModel(
      ruleId: id,
      ruleName: input.ruleName.trim().isEmpty
          ? 'Phân bổ thu nhập tự động'
          : input.ruleName.trim(),
      sourceWalletId: input.sourceWalletId,
      sourceWalletName: sourceFund?.walletName ?? 'Mọi ví nhận thu nhập',
      isActive: input.isActive,
      totalPercentage: total,
      items: items,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }
}
