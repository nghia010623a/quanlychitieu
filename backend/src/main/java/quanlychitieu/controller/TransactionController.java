package quanlychitieu.controller;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.Map;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import quanlychitieu.dto.TransactionDtos.CreateTransactionRequest;
import quanlychitieu.dto.TransactionDtos.TransactionDto;
import quanlychitieu.dto.TransactionDtos.TransactionListResponse;
import quanlychitieu.dto.TransactionDtos.UpdateTransactionRequest;
import quanlychitieu.enums.TransactionType;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.TransactionService;

@RestController
@RequestMapping("/api/transactions")
public class TransactionController {

    private final TransactionService transactionService;

    public TransactionController(TransactionService transactionService) {
        this.transactionService = transactionService;
    }

    @GetMapping
    public ResponseEntity<TransactionListResponse> getTransactions(
            @RequestParam(required = false) TransactionType type,
            @RequestParam(required = false) Long categoryId,
            @RequestParam(required = false) Long walletId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(required = false) BigDecimal minAmount,
            @RequestParam(required = false) BigDecimal maxAmount,
            @RequestParam(required = false) String keyword
    ) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(transactionService.getTransactions(
                userId,
                type,
                categoryId,
                walletId,
                startDate,
                endDate,
                minAmount,
                maxAmount,
                keyword
        ));
    }

    @GetMapping("/{transactionId}")
    public ResponseEntity<TransactionDto> getTransactionDetail(@PathVariable Long transactionId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(transactionService.getTransactionDetail(userId, transactionId));
    }

    @PostMapping
    public ResponseEntity<TransactionDto> createTransaction(@RequestBody CreateTransactionRequest request) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(transactionService.createTransaction(userId, request));
    }

    @PutMapping("/{transactionId}")
    public ResponseEntity<TransactionDto> updateTransaction(
            @PathVariable Long transactionId,
            @RequestBody UpdateTransactionRequest request
    ) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(transactionService.updateTransaction(userId, transactionId, request));
    }

    @DeleteMapping("/{transactionId}")
    public ResponseEntity<Map<String, String>> deleteTransaction(@PathVariable Long transactionId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        transactionService.deleteTransaction(userId, transactionId);
        return ResponseEntity.ok(Map.of("message", "Đã hủy giao dịch thành công"));
    }
}
