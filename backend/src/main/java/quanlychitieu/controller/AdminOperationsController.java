package quanlychitieu.controller;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.temporal.TemporalAdjusters;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.RequestParam;

import quanlychitieu.entity.Category;
import quanlychitieu.entity.Transaction;
import quanlychitieu.enums.CategoryType;
import quanlychitieu.enums.TransactionStatus;
import quanlychitieu.enums.TransactionType;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.CategoryRepository;
import quanlychitieu.repository.TransactionRepository;
import quanlychitieu.repository.UserRepository;
import quanlychitieu.security.SecurityUtils;

@RestController
@RequestMapping("/api/admin")
public class AdminOperationsController {
    private final UserRepository users;
    private final CategoryRepository categories;
    private final TransactionRepository transactions;

    public AdminOperationsController(UserRepository users, CategoryRepository categories,
                                     TransactionRepository transactions) {
        this.users = users;
        this.categories = categories;
        this.transactions = transactions;
    }

    @GetMapping("/overview")
    public Map<String, Object> overview() {
        SecurityUtils.requireAdminUserId();
        return Map.of("users", users.count(), "categories", categories.count(),
                "transactions", transactions.count(),
                "activeTransactions", transactions.countByStatus(TransactionStatus.SUCCESS),
                "totalIncome", sum(TransactionType.INCOME), "totalExpense", sum(TransactionType.EXPENSE));
    }

    @GetMapping("/categories")
    public List<Map<String, Object>> categories() {
        SecurityUtils.requireAdminUserId();
        return categories.findAllByOrderByCategoryIdDesc().stream().map(c -> Map.<String, Object>of(
                "id", c.getCategoryId(), "name", c.getCategoryName(), "type", c.getCategoryType().name(),
                "isDefault", Boolean.TRUE.equals(c.getIsDefault()), "owner", c.getUser() == null ? "Hệ thống" : c.getUser().getNickname())).toList();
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
        return ResponseEntity.status(HttpStatus.CREATED).body(Map.of("id", saved.getCategoryId(), "name", name, "type", type.name(), "isDefault", true, "owner", "Hệ thống"));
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
        return Map.of("id", id, "name", name, "type", type.name(), "isDefault", Boolean.TRUE.equals(category.getIsDefault()), "owner", category.getUser() == null ? "Hệ thống" : category.getUser().getNickname());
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
    public Map<String, Object> transactions(@RequestParam(required = false) String query,
            @RequestParam(required = false) TransactionType type,
            @RequestParam(required = false) TransactionStatus status,
            @RequestParam(defaultValue = "0") int page, @RequestParam(defaultValue = "20") int size) {
        SecurityUtils.requireAdminUserId();
        Page<Transaction> result = transactions.searchAdminTransactions(query == null || query.isBlank() ? null : query.trim(),
                type, status, PageRequest.of(Math.max(0, page), Math.max(1, Math.min(size, 100)), Sort.by(Sort.Direction.DESC, "transactionTime")));
        return Map.of("page", result.getNumber(), "size", result.getSize(), "totalElements", result.getTotalElements(),
                "totalPages", result.getTotalPages(), "items", result.getContent().stream().map(this::transactionMap).toList());
    }

    @GetMapping("/reports")
    public Map<String, Object> reports(@RequestParam(required = false) LocalDate from,
            @RequestParam(required = false) LocalDate to) {
        SecurityUtils.requireAdminUserId();
        LocalDate startDate = from == null ? LocalDate.now().withDayOfMonth(1) : from;
        LocalDate endDate = to == null ? startDate.with(TemporalAdjusters.lastDayOfMonth()) : to;
        if (endDate.isBefore(startDate)) throw ApiException.badRequest("Ngày kết thúc phải sau ngày bắt đầu");
        if (endDate.isAfter(startDate.plusMonths(36))) throw ApiException.badRequest("Khoảng báo cáo tối đa là 36 tháng");
        LocalDateTime start = startDate.atStartOfDay();
        LocalDateTime end = endDate.plusDays(1).atStartOfDay();
        BigDecimal income = transactions.sumAdminByTypeAndPeriod(TransactionType.INCOME, TransactionStatus.SUCCESS, start, end);
        BigDecimal expense = transactions.sumAdminByTypeAndPeriod(TransactionType.EXPENSE, TransactionStatus.SUCCESS, start, end);
        long incomeCount = transactions.countByStatusAndTransactionTypeAndTransactionTimeGreaterThanEqualAndTransactionTimeLessThan(TransactionStatus.SUCCESS, TransactionType.INCOME, start, end);
        long expenseCount = transactions.countByStatusAndTransactionTypeAndTransactionTimeGreaterThanEqualAndTransactionTimeLessThan(TransactionStatus.SUCCESS, TransactionType.EXPENSE, start, end);
        List<Map<String, Object>> series = new java.util.ArrayList<>();
        LocalDate month = startDate.withDayOfMonth(1);
        while (!month.isAfter(endDate)) {
            LocalDateTime monthStart = month.atStartOfDay();
            LocalDateTime monthEnd = month.plusMonths(1).atStartOfDay();
            series.add(Map.of("month", month.toString().substring(0, 7),
                    "income", transactions.sumAdminByTypeAndPeriod(TransactionType.INCOME, TransactionStatus.SUCCESS, monthStart, monthEnd),
                    "expense", transactions.sumAdminByTypeAndPeriod(TransactionType.EXPENSE, TransactionStatus.SUCCESS, monthStart, monthEnd)));
            month = month.plusMonths(1);
        }
        return Map.of("from", startDate.toString(), "to", endDate.toString(), "transactions", incomeCount + expenseCount,
                "income", income, "expense", expense, "net", income.subtract(expense),
                "incomeCount", incomeCount, "expenseCount", expenseCount, "series", series);
    }

    private BigDecimal sum(TransactionType type) {
        return transactions.sumAdminByTypeAndPeriod(type, TransactionStatus.SUCCESS,
                LocalDate.of(1970, 1, 1).atStartOfDay(), LocalDate.of(9999, 12, 31).atStartOfDay());
    }

    private Map<String, Object> transactionMap(Transaction t) {
        return Map.of("id", t.getTransactionId(), "code", t.getTransactionCode(), "type", t.getTransactionType().name(),
                "amount", t.getAmount(), "description", t.getDescription() == null ? "" : t.getDescription(),
                "status", t.getStatus().name(), "time", t.getTransactionTime().toString(),
                "owner", t.getCreatedBy().getNickname(),
                "source", t.getSource() == null ? "MANUAL" : t.getSource().name(),
                "category", t.getCategory() == null ? "Chưa phân loại" : t.getCategory().getCategoryName());
    }
}
