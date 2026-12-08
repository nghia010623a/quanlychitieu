package quanlychitieu.controller;

import java.util.List;
import java.util.Map;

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
import org.springframework.web.bind.annotation.RestController;

import quanlychitieu.dto.AllocationDtos.AllocationLogDto;
import quanlychitieu.dto.AllocationDtos.AllocationRuleDto;
import quanlychitieu.dto.AllocationDtos.TargetFundOptionDto;
import quanlychitieu.dto.AllocationDtos.ToggleAllocationRuleRequest;
import quanlychitieu.dto.AllocationDtos.UpsertAllocationRuleRequest;
import quanlychitieu.exception.ApiException;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.AllocationRuleService;

@RestController
@RequestMapping("/api/allocation-rules")
public class AllocationRuleController {

    private final AllocationRuleService allocationRuleService;

    public AllocationRuleController(AllocationRuleService allocationRuleService) {
        this.allocationRuleService = allocationRuleService;
    }

    @GetMapping
    public ResponseEntity<List<AllocationRuleDto>> getRules() {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(allocationRuleService.getRules(userId));
    }

    @GetMapping("/target-funds")
    public ResponseEntity<List<TargetFundOptionDto>> getTargetFunds() {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(allocationRuleService.getAvailableTargetFunds(userId));
    }

    @GetMapping("/logs")
    public ResponseEntity<List<AllocationLogDto>> getLogs() {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(allocationRuleService.getLogs(userId));
    }

    @PostMapping
    public ResponseEntity<AllocationRuleDto> createRule(@RequestBody UpsertAllocationRuleRequest request) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(allocationRuleService.createRule(userId, request));
    }

    @PutMapping("/{ruleId}")
    public ResponseEntity<AllocationRuleDto> updateRule(
            @PathVariable Long ruleId,
            @RequestBody UpsertAllocationRuleRequest request
    ) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(allocationRuleService.updateRule(userId, ruleId, request));
    }

    @PatchMapping("/{ruleId}/toggle")
    public ResponseEntity<AllocationRuleDto> toggleRule(
            @PathVariable Long ruleId,
            @RequestBody ToggleAllocationRuleRequest request
    ) {
        if (request == null || request.isActive() == null) {
            throw ApiException.badRequest("Thiếu trạng thái bật/tắt quy tắc");
        }
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(allocationRuleService.toggleRule(userId, ruleId, request.isActive()));
    }

    @DeleteMapping("/{ruleId}")
    public ResponseEntity<Map<String, String>> deleteRule(@PathVariable Long ruleId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        allocationRuleService.deleteRule(userId, ruleId);
        return ResponseEntity.ok(Map.of("message", "Đã xóa quy tắc phân bổ thành công"));
    }
}
