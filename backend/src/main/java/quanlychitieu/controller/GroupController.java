package quanlychitieu.controller;

import java.util.List;
import java.util.Map;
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
import lombok.RequiredArgsConstructor;
import quanlychitieu.dto.*;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.GroupService;
import quanlychitieu.service.GroupPaymentService;
import quanlychitieu.service.GroupWithdrawalService;
import quanlychitieu.dto.GroupPaymentDtos.WithdrawalRequest;
import quanlychitieu.entity.GroupWithdrawalRequest;
import quanlychitieu.exception.ApiException;

@RestController
@RequestMapping("/api/groups")
@RequiredArgsConstructor
public class GroupController {

    private final GroupService groupService;
    private final GroupPaymentService groupPaymentService;
    private final GroupWithdrawalService groupWithdrawalService;

    @PostMapping
    public ResponseEntity<GroupResponse> createGroup(@RequestBody GroupCreateRequest request) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.status(HttpStatus.CREATED).body(groupService.createGroup(userId, request));
    }

    @GetMapping
    public ResponseEntity<List<GroupResponse>> getMyGroups() {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(groupService.getMyGroups(userId));
    }

    @GetMapping("/{groupId}")
    public ResponseEntity<GroupDetailResponse> getGroupDetail(@PathVariable Long groupId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(groupService.getGroupDetail(userId, groupId));
    }

    @GetMapping("/{groupId}/members")
    public ResponseEntity<GroupMemberListResponse> getGroupMembers(@PathVariable Long groupId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(groupService.getGroupMembers(userId, groupId));
    }

    @PostMapping("/{groupId}/members")
    public ResponseEntity inviteMembers(
            @PathVariable Long groupId,
            @RequestBody InviteMembersRequest request) {
        Long userId = SecurityUtils.requireCurrentUserId();
        int count = groupService.inviteMembers(userId, groupId, request == null ? null : request.getUserIds());
        return ResponseEntity.ok(Map.of("message", "Đã gửi lời mời tham gia quỹ tới " + count + " thành viên"));
    }

    @PostMapping("/{groupId}/invites/respond")
    public ResponseEntity respondInvite(
            @PathVariable Long groupId,
            @RequestBody GroupInviteRespondRequest request) {
        Long userId = SecurityUtils.requireCurrentUserId();
        boolean accepted = groupService.respondGroupInvite(
                userId, groupId, request == null ? null : request.getAccept());
        return ResponseEntity.ok(Map.of(
                "message", accepted ? "Đã tham gia quỹ nhóm" : "Đã từ chối lời mời tham gia quỹ nhóm"));
    }

    @DeleteMapping("/{groupId}/invites/{userId}")
    public ResponseEntity<Void> revokeInvite(
            @PathVariable Long groupId,
            @PathVariable Long userId) {
        Long currentUserId = SecurityUtils.requireCurrentUserId();
        groupService.revokeInvite(currentUserId, groupId, userId);
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/invites")
    public ResponseEntity<List<GroupInviteResponse>> getMyGroupInvites() {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(groupService.getMyGroupInvites(userId));
    }

    @PutMapping("/{groupId}/members/{userId}/role")
    public ResponseEntity updateRole(
            @PathVariable Long groupId,
            @PathVariable Long userId,
            @RequestBody UpdateMemberRoleRequest request) {
        Long currentUserId = SecurityUtils.requireCurrentUserId();
        groupService.updateMemberRole(currentUserId, groupId, userId, request == null ? null : request.getRole());
        return ResponseEntity.ok(Map.of("message", "Cập nhật vai trò thành công"));
    }

    @DeleteMapping("/{groupId}/members/{userId}")
    public ResponseEntity<Void> removeMember(
            @PathVariable Long groupId,
            @PathVariable Long userId) {
        Long currentUserId = SecurityUtils.requireCurrentUserId();
        groupService.removeMember(currentUserId, groupId, userId);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/{groupId}/leave")
    public ResponseEntity leaveGroup(@PathVariable Long groupId) {
        Long currentUserId = SecurityUtils.requireCurrentUserId();
        groupService.leaveGroup(currentUserId, groupId);
        return ResponseEntity.ok(Map.of("message", "Bạn đã rời khỏi quỹ nhóm"));
    }

    @PostMapping("/{groupId}/contribute")
    public ResponseEntity<GroupContributionResponse> contributeToGroup(
            @PathVariable Long groupId,
            @RequestBody GroupContributeRequest request) {
        throw ApiException.badRequest("Đóng góp quỹ chỉ được thực hiện bằng mã QR PayOS");
    }

    @GetMapping("/{groupId}/contributions")
    public ResponseEntity<List<GroupContributionResponse>> getGroupContributions(@PathVariable Long groupId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(groupService.getGroupContributions(userId, groupId));
    }

    @PostMapping("/{groupId}/withdrawals")
    public ResponseEntity<?> requestWithdrawal(@PathVariable Long groupId, @RequestBody WithdrawalRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(toWithdrawalResponse(groupWithdrawalService.request(SecurityUtils.requireCurrentUserId(), groupId, request)));
    }

    @GetMapping("/{groupId}/withdrawals")
    public ResponseEntity<?> getWithdrawals(@PathVariable Long groupId) {
        return ResponseEntity.ok(groupWithdrawalService.listForGroup(SecurityUtils.requireCurrentUserId(), groupId).stream().map(this::toWithdrawalResponse).toList());
    }

    private Map<String, Object> toWithdrawalResponse(GroupWithdrawalRequest r) {
        return Map.of("withdrawalId", r.getWithdrawalId(), "groupId", r.getGroup().getGroupId(), "amount", r.getAmount(),
                "bankName", r.getBankName(), "accountNumber", r.getAccountNumber(), "accountName", r.getAccountName(),
                "status", r.getStatus().name(), "note", r.getNote() == null ? "" : r.getNote(), "adminNote", r.getAdminNote() == null ? "" : r.getAdminNote(), "createdAt", r.getCreatedAt() == null ? "" : r.getCreatedAt().toString());
    }

    @PutMapping("/{groupId}")
    public ResponseEntity<GroupResponse> updateGroup(
            @PathVariable("groupId") Long groupId,
            @RequestBody GroupUpdateRequest request
    ) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(groupService.updateGroup(userId, groupId, request));
    }
}
