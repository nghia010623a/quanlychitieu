package quanlychitieu.controller;

import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.GroupWithdrawalService;
import quanlychitieu.entity.GroupWithdrawalRequest;

@RestController @RequestMapping("/api/admin/group-withdrawals") @RequiredArgsConstructor
public class AdminGroupWithdrawalController {
    private final GroupWithdrawalService service;

    @GetMapping
    public ResponseEntity<?> pending() {
        SecurityUtils.requireAdminUserId();
        return ResponseEntity.ok(service.pendingForAdmin().stream().map(this::toResponse).toList());
    }

    @PatchMapping("/{requestId}")
    public ResponseEntity<?> decide(@PathVariable Long requestId, @RequestBody Map<String, Object> body) {
        Long adminId = SecurityUtils.requireAdminUserId();
        boolean approved = Boolean.TRUE.equals(body.get("approved"));
        String note = body.get("note") == null ? null : body.get("note").toString();
        return ResponseEntity.ok(toResponse(service.decide(adminId, requestId, approved, note)));
    }

    private Map<String, Object> toResponse(GroupWithdrawalRequest r) {
        return Map.of("withdrawalId", r.getWithdrawalId(), "groupId", r.getGroup().getGroupId(), "amount", r.getAmount(),
                "bankName", r.getBankName(), "accountNumber", r.getAccountNumber(), "accountName", r.getAccountName(),
                "status", r.getStatus().name(), "note", r.getNote() == null ? "" : r.getNote(), "adminNote", r.getAdminNote() == null ? "" : r.getAdminNote(), "createdAt", r.getCreatedAt() == null ? "" : r.getCreatedAt().toString());
    }
}
