package quanlychitieu.controller;

import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import quanlychitieu.entity.GroupWithdrawalRequest;
import quanlychitieu.enums.WithdrawalStatus;
import quanlychitieu.exception.ApiException;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.GroupWithdrawalService;

@RestController
@RequestMapping("/api/admin/group-withdrawals")
@RequiredArgsConstructor
public class AdminGroupWithdrawalController {
    private final GroupWithdrawalService service;

    @GetMapping
    public ResponseEntity<?> list(@RequestParam(required = false) String status) {
        SecurityUtils.requireAdminUserId();
        WithdrawalStatus filterStatus = WithdrawalStatus.PENDING;
        if (status != null && !status.isBlank()) {
            if ("ALL".equalsIgnoreCase(status.trim())) {
                filterStatus = null;
            } else {
                try {
                    filterStatus = WithdrawalStatus.valueOf(status.trim().toUpperCase());
                } catch (IllegalArgumentException ex) {
                    throw ApiException.badRequest("Trạng thái rút quỹ không hợp lệ");
                }
            }
        }
        return ResponseEntity.ok(service.listForAdmin(filterStatus).stream().map(this::toResponse).toList());
    }

    @PatchMapping("/{requestId}")
    public ResponseEntity<?> decide(@PathVariable Long requestId, @RequestBody Map<String, Object> body) {
        Long adminId = SecurityUtils.requireAdminUserId();
        boolean approved = Boolean.TRUE.equals(body.get("approved"));
        String note = body.get("note") == null ? null : body.get("note").toString();
        return ResponseEntity.ok(toResponse(service.decide(adminId, requestId, approved, note)));
    }

    private Map<String, Object> toResponse(GroupWithdrawalRequest r) {
        Map<String, Object> map = new LinkedHashMap<>();
        map.put("withdrawalId", r.getWithdrawalId());
        map.put("groupId", r.getGroup().getGroupId());
        map.put("groupName", r.getGroup().getGroupName());
        map.put("groupBalance", r.getGroup().getWallet() == null ? BigDecimal.ZERO : r.getGroup().getWallet().getBalance());
        map.put("requestedByNickname", r.getRequestedBy() == null ? "" : r.getRequestedBy().getNickname());
        map.put("requestedByFullName", r.getRequestedBy() == null ? "" : r.getRequestedBy().getFullName());
        map.put("processedByNickname", r.getProcessedBy() == null ? "" : r.getProcessedBy().getNickname());
        map.put("processedAt", r.getProcessedAt() == null ? "" : r.getProcessedAt().toString());
        map.put("amount", r.getAmount());
        map.put("bankName", r.getBankName());
        map.put("accountNumber", r.getAccountNumber());
        map.put("accountName", r.getAccountName());
        map.put("status", r.getStatus().name());
        map.put("note", r.getNote() == null ? "" : r.getNote());
        map.put("adminNote", r.getAdminNote() == null ? "" : r.getAdminNote());
        map.put("createdAt", r.getCreatedAt() == null ? "" : r.getCreatedAt().toString());
        return map;
    }
}
