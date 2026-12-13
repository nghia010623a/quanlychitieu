package quanlychitieu.controller;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.temporal.TemporalAdjusters;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import quanlychitieu.entity.Category;
import quanlychitieu.entity.FinanceGroup;
import quanlychitieu.entity.Transaction;
import quanlychitieu.enums.CategoryType;
import quanlychitieu.enums.GroupMemberStatus;
import quanlychitieu.enums.GroupStatus;
import quanlychitieu.enums.TransactionStatus;
import quanlychitieu.enums.TransactionType;
import quanlychitieu.enums.UserRole;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.enums.WithdrawalStatus;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.CategoryRepository;
import quanlychitieu.repository.FinanceGroupRepository;
import quanlychitieu.repository.GroupMemberRepository;
import quanlychitieu.repository.GroupWithdrawalRequestRepository;
import quanlychitieu.repository.TransactionRepository;
import quanlychitieu.repository.UserRepository;
import quanlychitieu.security.SecurityUtils;

@RestController
@RequestMapping("/api/admin")
public class AdminOperationsController {
    private final UserRepository users;
    private final CategoryRepository categories;
    private final TransactionRepository transactions;
    private final FinanceGroupRepository groups;
    private final GroupMemberRepository groupMembers;
    private final GroupWithdrawalRequestRepository withdrawals;

    public AdminOperationsController(
            UserRepository users,
            CategoryRepository categories,
            TransactionRepository transactions,
            FinanceGroupRepository groups,
            GroupMemberRepository groupMembers,
            GroupWithdrawalRequestRepository withdrawals
    ) {
        this.users = users;
        this.categories = categories;
        this.transactions = transactions;
        this.groups = groups;
        this.groupMembers = groupMembers;
        this.withdrawals = withdrawals;
    }

    @GetMapping("/overview")
    public Map<String, Object> overview() {
        SecurityUtils.requireAdminUserId();
        LocalDate thisMonthStartDate = LocalDate.now().withDayOfMonth(1);
        LocalDateTime thisMonthStart = thisMonthStartDate.atStartOfDay();
        LocalDateTime nextMonthStart = thisMonthStartDate.plusMonths(1).atStartOfDay();

        List<Map<String, Object>> monthlySeries = new ArrayList<>();
        LocalDate cursor = thisMonthStartDate.minusMonths(5);
        for (int i = 0; i < 6; i++) {
            LocalDateTime start = cursor.atStartOfDay();
            LocalDateTime end = cursor.plusMonths(1).atStartOfDay();
            monthlySeries.add(Map.of(
                    "month", cursor.toString().substring(0, 7),
                    "income", nonNull(transactions.sumAdminByTypeAndPeriod(TransactionType.INCOME, TransactionStatus.SUCCESS, start, end)),
                    "expense", nonNull(transactions.sumAdminByTypeAndPeriod(TransactionType.EXPENSE, TransactionStatus.SUCCESS, start, end))
            ));
            cursor = cursor.plusMonths(1);
        }

        List<Map<String, Object>> recentTransactions = transactions
                .findRecentAdminTransactions(PageRequest.of(0, 5))
                .stream()
                .map(this::transactionMap)
                .toList();

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("users", users.count());
        result.put("activeUsers", users.countByStatus(UserStatus.ACTIVE));
        result.put("lockedUsers", users.countByStatus(UserStatus.LOCKED));
        result.put("disabledUsers", users.countByStatus(UserStatus.DISABLED));
        result.put("adminUsers", users.countByRole(UserRole.ADMIN));
        result.put("categories", categories.count());
        result.put("transactions", transactions.count());
        result.put("activeTransactions", transactions.countByStatus(TransactionStatus.SUCCESS));
        result.put("totalIncome", sum(TransactionType.INCOME));
        result.put("totalExpense", sum(TransactionType.EXPENSE));
        result.put("thisMonthIncome", nonNull(transactions.sumAdminByTypeAndPeriod(
                TransactionType.INCOME, TransactionStatus.SUCCESS, thisMonthStart, nextMonthStart)));
        result.put("thisMonthExpense", nonNull(transactions.sumAdminByTypeAndPeriod(
                TransactionType.EXPENSE, TransactionStatus.SUCCESS, thisMonthStart, nextMonthStart)));
        result.put("groups", groups.count());
        result.put("activeGroups", groups.countByStatus(GroupStatus.ACTIVE));
        result.put("pendingWithdrawals", withdrawals.countByStatus(WithdrawalStatus.PENDING));
        result.put("pendingWithdrawalAmount", nonNull(withdrawals.sumAmountByStatus(WithdrawalStatus.PENDING)));
        result.put("monthlySeries", monthlySeries);
        result.put("recentTransactions", recentTransactions);
        return result;
    }

    @GetMapping("/categories")
    public List<Map<String, Object>> categories() {
        SecurityUtils.requireAdminUserId();
        Map<Long, Long> usageCounts = new HashMap<>();
        for (Object[] row : transactions.countTransactionsByCategory()) {
            if (row.length >= 2 && row[0] != null) {
                usageCounts.put(((Number) row[0]).longValue(), ((Number) row[1]).longValue());
            }
        }
        return categories.findAllByOrderByCategoryIdDesc().stream().map(c -> {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("id", c.getCategoryId());
            item.put("name", c.getCategoryName());
            item.put("type", c.getCategoryType().name());
            item.put("isDefault", Boolean.TRUE.equals(c.getIsDefault()));
            item.put("owner", c.getUser() == null ? "Hệ thống" : c.getUser().getNickname());
            item.put("usageCount", usageCounts.getOrDefault(c.getCategoryId(), 0L));
            item.put("createdAt", c.getCreatedAt() == null ? "" : c.getCreatedAt().toString());
            return item;
        }).toList();
    }

    @PostMapping("/categories")
    public ResponseEntity<Map<String, Object>> createCategory(@RequestBody Map<String, String> body) {
        Long adminId = SecurityUtils.requireAdminUserId();
        String name = body.getOrDefault("name", "").trim();
        if (name.isEmpty() || name.length() > 100) throw ApiException.badRequest("Tên danh mục từ 1 đến 100 ký tự");
        CategoryType type;
        try { type = CategoryType.valueOf(body.getOrDefault("type", "EXPENSE").toUpperCase()); }
        catch (IllegalArgumentException ex) { throw ApiException.badRequest("Loại danh mục không hợp lệ"); }
        if (categories.existsDuplicateName(adminId, name, type, null)) throw ApiException.badRequest("Danh mục cùng tên và loại đã tồn tại");
        Category saved = categories.save(Category.builder().categoryName(name).categoryType(type).isDefault(true).build());
        return ResponseEntity.status(HttpStatus.CREATED).body(Map.of(
                "id", saved.getCategoryId(),
                "name", name,
                "type", type.name(),
                "isDefault", true,
                "owner", "Hệ thống",
                "usageCount", 0L
        ));
    }

    @PutMapping("/categories/{id}")
    public Map<String, Object> updateCategory(@PathVariable Long id, @RequestBody Map<String, String> body) {
        Long adminId = SecurityUtils.requireAdminUserId();
        Category category = categories.findById(id).orElseThrow(() -> ApiException.notFound("Không tìm thấy danh mục"));
        String name = body.getOrDefault("name", "").trim();
        if (name.isEmpty() || name.length() > 100) throw ApiException.badRequest("Tên danh mục từ 1 đến 100 ký tự");
        CategoryType type;
        try { type = CategoryType.valueOf(body.getOrDefault("type", category.getCategoryType().name()).toUpperCase()); }
        catch (IllegalArgumentException ex) { throw ApiException.badRequest("Loại danh mục không hợp lệ"); }
        if (categories.existsDuplicateName(adminId, name, type, id)) throw ApiException.badRequest("Danh mục cùng tên và loại đã tồn tại");
        category.setCategoryName(name);
        category.setCategoryType(type);
        categories.save(category);
        return Map.of(
                "id", id,
                "name", name,
                "type", type.name(),
                "isDefault", Boolean.TRUE.equals(category.getIsDefault()),
                "owner", category.getUser() == null ? "Hệ thống" : category.getUser().getNickname()
        );
    }

    @DeleteMapping("/categories/{id}")
    public ResponseEntity<Map<String, String>> deleteCategory(@PathVariable Long id) {
        SecurityUtils.requireAdminUserId();
        Category category = categories.findById(id).orElseThrow(() -> ApiException.notFound("Không tìm thấy danh mục"));
        if (Boolean.TRUE.equals(category.getIsDefault())) throw ApiException.badRequest("Không thể xóa danh mục mặc định đang được ứng dụng sử dụng");
        transactions.clearCategory(id);
        categories.delete(category);
        return ResponseEntity.ok(Map.of("message", "Đã xóa danh mục"));
    }

    @GetMapping("/transactions")
    public Map<String, Object> transactions(
            @RequestParam(required = false) String query,
            @RequestParam(required = false) TransactionType type,
            @RequestParam(required = false) TransactionStatus status,
            @RequestParam(required = false) LocalDate from,
            @RequestParam(required = false) LocalDate to,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        SecurityUtils.requireAdminUserId();
        if (from != null && to != null && to.isBefore(from)) {
            throw ApiException.badRequest("Ngày kết thúc phải sau ngày bắt đầu");
        }
        LocalDateTime start = from == null ? null : from.atStartOfDay();
        LocalDateTime end = to == null ? null : to.plusDays(1).atStartOfDay();
        Page<Transaction> result = transactions.searchAdminTransactions(
                query == null || query.isBlank() ? null : query.trim(),
                type,
                status,
                start,
                end,
                PageRequest.of(Math.max(0, page), Math.max(1, Math.min(size, 100)), Sort.by(Sort.Direction.DESC, "transactionTime"))
        );
        return Map.of(
                "page", result.getNumber(),
                "size", result.getSize(),
                "totalElements", result.getTotalElements(),
                "totalPages", result.getTotalPages(),
                "items", result.getContent().stream().map(this::transactionMap).toList()
        );
    }

    @GetMapping("/reports")
    public Map<String, Object> reports(
            @RequestParam(required = false) LocalDate from,
            @RequestParam(required = false) LocalDate to
    ) {
        SecurityUtils.requireAdminUserId();
        LocalDate startDate = from == null ? LocalDate.now().withDayOfMonth(1) : from;
        LocalDate endDate = to == null ? startDate.with(TemporalAdjusters.lastDayOfMonth()) : to;
        if (endDate.isBefore(startDate)) throw ApiException.badRequest("Ngày kết thúc phải sau ngày bắt đầu");
        if (endDate.isAfter(startDate.plusMonths(36))) throw ApiException.badRequest("Khoảng báo cáo tối đa là 36 tháng");
        LocalDateTime start = startDate.atStartOfDay();
        LocalDateTime end = endDate.plusDays(1).atStartOfDay();
        BigDecimal income = nonNull(transactions.sumAdminByTypeAndPeriod(TransactionType.INCOME, TransactionStatus.SUCCESS, start, end));
        BigDecimal expense = nonNull(transactions.sumAdminByTypeAndPeriod(TransactionType.EXPENSE, TransactionStatus.SUCCESS, start, end));
        long incomeCount = transactions.countByStatusAndTransactionTypeAndTransactionTimeGreaterThanEqualAndTransactionTimeLessThan(
                TransactionStatus.SUCCESS, TransactionType.INCOME, start, end);
        long expenseCount = transactions.countByStatusAndTransactionTypeAndTransactionTimeGreaterThanEqualAndTransactionTimeLessThan(
                TransactionStatus.SUCCESS, TransactionType.EXPENSE, start, end);
        List<Map<String, Object>> series = new ArrayList<>();
        LocalDate month = startDate.withDayOfMonth(1);
        while (!month.isAfter(endDate)) {
            LocalDateTime monthStart = month.atStartOfDay();
            LocalDateTime monthEnd = month.plusMonths(1).atStartOfDay();
            series.add(Map.of(
                    "month", month.toString().substring(0, 7),
                    "income", nonNull(transactions.sumAdminByTypeAndPeriod(TransactionType.INCOME, TransactionStatus.SUCCESS, monthStart, monthEnd)),
                    "expense", nonNull(transactions.sumAdminByTypeAndPeriod(TransactionType.EXPENSE, TransactionStatus.SUCCESS, monthStart, monthEnd))
            ));
            month = month.plusMonths(1);
        }

        List<Map<String, Object>> topExpenseCategories = toCategoryBreakdown(
                transactions.sumAdminByCategoryAndPeriod(TransactionType.EXPENSE, TransactionStatus.SUCCESS, start, end));
        List<Map<String, Object>> topIncomeCategories = toCategoryBreakdown(
                transactions.sumAdminByCategoryAndPeriod(TransactionType.INCOME, TransactionStatus.SUCCESS, start, end));
        List<Map<String, Object>> sourceBreakdown = transactions
                .countAdminBySourceAndPeriod(TransactionStatus.SUCCESS, start, end)
                .stream()
                .map(row -> Map.<String, Object>of(
                        "source", row[0] == null ? "MANUAL" : row[0].toString(),
                        "amount", row[1] == null ? BigDecimal.ZERO : row[1],
                        "count", row[2] == null ? 0L : ((Number) row[2]).longValue()
                ))
                .toList();

        Map<String, Object> response = new LinkedHashMap<>();
        response.put("from", startDate.toString());
        response.put("to", endDate.toString());
        response.put("transactions", incomeCount + expenseCount);
        response.put("income", income);
        response.put("expense", expense);
        response.put("net", income.subtract(expense));
        response.put("incomeCount", incomeCount);
        response.put("expenseCount", expenseCount);
        response.put("series", series);
        response.put("topExpenseCategories", topExpenseCategories);
        response.put("topIncomeCategories", topIncomeCategories);
        response.put("sourceBreakdown", sourceBreakdown);
        return response;
    }

    @GetMapping("/groups")
    public List<Map<String, Object>> listGroups(
            @RequestParam(required = false) String query,
            @RequestParam(required = false) GroupStatus status
    ) {
        SecurityUtils.requireAdminUserId();
        String keyword = query == null || query.isBlank() ? null : query.trim();
        return groups.searchAdminGroups(keyword, status).stream().map(this::groupMap).toList();
    }

    @PatchMapping("/groups/{groupId}/status")
    public Map<String, Object> updateGroupStatus(
            @PathVariable Long groupId,
            @RequestBody Map<String, String> body
    ) {
        SecurityUtils.requireAdminUserId();
        FinanceGroup group = groups.findById(groupId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy quỹ nhóm"));
        String rawStatus = body == null ? null : body.get("status");
        if (rawStatus == null || rawStatus.isBlank()) {
            throw ApiException.badRequest("Thiếu trạng thái quỹ nhóm");
        }
        GroupStatus nextStatus;
        try {
            nextStatus = GroupStatus.valueOf(rawStatus.trim().toUpperCase());
        } catch (IllegalArgumentException ex) {
            throw ApiException.badRequest("Trạng thái quỹ nhóm không hợp lệ");
        }
        group.setStatus(nextStatus);
        return groupMap(groups.save(group));
    }

    private BigDecimal sum(TransactionType type) {
        return nonNull(transactions.sumAdminByTypeAndPeriod(type, TransactionStatus.SUCCESS,
                LocalDate.of(1970, 1, 1).atStartOfDay(), LocalDate.of(9999, 12, 31).atStartOfDay()));
    }

    private BigDecimal nonNull(BigDecimal value) {
        return value == null ? BigDecimal.ZERO : value;
    }

    private List<Map<String, Object>> toCategoryBreakdown(List<Object[]> rows) {
        return rows.stream()
                .limit(6)
                .map(row -> Map.<String, Object>of(
                        "categoryName", row[0] == null ? "Chưa phân loại" : row[0].toString(),
                        "amount", row[1] == null ? BigDecimal.ZERO : row[1],
                        "count", row[2] == null ? 0L : ((Number) row[2]).longValue()
                ))
                .toList();
    }

    private Map<String, Object> groupMap(FinanceGroup g) {
        Map<String, Object> map = new LinkedHashMap<>();
        map.put("groupId", g.getGroupId());
        map.put("groupName", g.getGroupName());
        map.put("purpose", g.getPurpose() == null ? "" : g.getPurpose());
        map.put("status", g.getStatus().name());
        map.put("ownerNickname", g.getCreatedBy() == null ? "" : g.getCreatedBy().getNickname());
        map.put("ownerFullName", g.getCreatedBy() == null ? "" : g.getCreatedBy().getFullName());
        map.put("memberCount", groupMembers.countByIdGroupIdAndStatus(g.getGroupId(), GroupMemberStatus.ACTIVE));
        map.put("balance", g.getWallet() == null ? BigDecimal.ZERO : g.getWallet().getBalance());
        map.put("currency", g.getWallet() == null ? "VND" : g.getWallet().getCurrency());
        map.put("createdAt", g.getCreatedAt() == null ? "" : g.getCreatedAt().toString());
        return map;
    }

    private Map<String, Object> transactionMap(Transaction t) {
        Map<String, Object> map = new LinkedHashMap<>();
        map.put("id", t.getTransactionId());
        map.put("code", t.getTransactionCode());
        map.put("type", t.getTransactionType().name());
        map.put("amount", t.getAmount());
        map.put("description", t.getDescription() == null ? "" : t.getDescription());
        map.put("status", t.getStatus().name());
        map.put("time", t.getTransactionTime() == null ? "" : t.getTransactionTime().toString());
        map.put("owner", t.getCreatedBy() == null ? "" : t.getCreatedBy().getNickname());
        map.put("ownerFullName", t.getCreatedBy() == null ? "" : t.getCreatedBy().getFullName());
        map.put("source", t.getSource() == null ? "MANUAL" : t.getSource().name());
        map.put("category", t.getCategory() == null ? "Chưa phân loại" : t.getCategory().getCategoryName());
        map.put("sourceWallet", t.getSourceWallet() == null ? "" : t.getSourceWallet().getWalletName());
        map.put("destinationWallet", t.getDestinationWallet() == null ? "" : t.getDestinationWallet().getWalletName());
        map.put("receiptImageUrl", t.getReceiptImageUrl() == null ? "" : t.getReceiptImageUrl());
        return map;
    }
}
