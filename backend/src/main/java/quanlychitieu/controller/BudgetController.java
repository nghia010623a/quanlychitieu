package quanlychitieu.controller;

import java.time.LocalDate;
import java.util.List;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestMethod;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import lombok.RequiredArgsConstructor;
import quanlychitieu.dto.BudgetPeriodFilterDto;
import quanlychitieu.dto.BudgetProgressResponse;
import quanlychitieu.dto.BudgetRequest;
import quanlychitieu.dto.BudgetResponse;
import quanlychitieu.entity.User;
import quanlychitieu.enums.BudgetStatus;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.UserRepository;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.BudgetService;

@RestController
@RequestMapping("/api/budgets")
@RequiredArgsConstructor
public class BudgetController {

    private final BudgetService budgetService;
    private final UserRepository userRepo;

    @GetMapping("/periods")
    public ResponseEntity<List<BudgetPeriodFilterDto>> getPeriodFilters() {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(budgetService.getPeriodFilters(userId));
    }

    @GetMapping
    public ResponseEntity<List<BudgetResponse>> getBudgets(
            @RequestParam(required = false) String periodFilterId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(required = false) Long walletId,
            @RequestParam(required = false) BudgetStatus status) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(
                budgetService.getBudgets(userId, periodFilterId, startDate, endDate, walletId, status));
    }

    @GetMapping("/{budgetId}")
    public ResponseEntity<BudgetResponse> getBudgetById(@PathVariable Long budgetId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(budgetService.getBudgetById(userId, budgetId));
    }

    @GetMapping("/{budgetId}/progress")
    public ResponseEntity<BudgetProgressResponse> getBudgetProgress(
            @PathVariable Long budgetId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate referenceDate) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(budgetService.getBudgetProgress(userId, budgetId, referenceDate));
    }

    @PostMapping
    public ResponseEntity<BudgetResponse> createBudget(@RequestBody BudgetRequest request) {
        Long userId = SecurityUtils.requireCurrentUserId();
        User user = userRepo.findById(userId)
                .orElseThrow(() -> ApiException.unauthorized("Không tìm thấy người dùng hợp lệ"));
        if (user.getStatus() != UserStatus.ACTIVE) {
            throw ApiException.forbidden("Tài khoản người dùng hiện không hoạt động");
        }
        BudgetResponse created = budgetService.createBudget(user, request);
        return ResponseEntity.status(HttpStatus.CREATED).body(created);
    }

    @RequestMapping(value = "/{budgetId}", method = {RequestMethod.PUT, RequestMethod.PATCH})
    public ResponseEntity<BudgetResponse> updateBudget(
            @PathVariable Long budgetId,
            @RequestBody BudgetRequest request) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(budgetService.updateBudget(userId, budgetId, request));
    }

    @DeleteMapping("/{budgetId}")
    public ResponseEntity<Void> deleteBudget(@PathVariable Long budgetId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        budgetService.deleteBudget(userId, budgetId);
        return ResponseEntity.noContent().build();
    }
}
