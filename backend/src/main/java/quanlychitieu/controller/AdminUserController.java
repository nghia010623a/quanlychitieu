package quanlychitieu.controller;

import java.util.Map;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import quanlychitieu.dto.AdminUserDtos.AdminUserDetailDto;
import quanlychitieu.dto.AdminUserDtos.AdminUserDto;
import quanlychitieu.dto.AdminUserDtos.AdminUsersResponse;
import quanlychitieu.dto.AdminUserDtos.UserRoleRequest;
import quanlychitieu.dto.AdminUserDtos.UserStatusRequest;
import quanlychitieu.enums.UserRole;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.AdminUserService;

@RestController
@RequestMapping("/api/admin")
public class AdminUserController {
    private final AdminUserService adminUserService;

    public AdminUserController(AdminUserService adminUserService) {
        this.adminUserService = adminUserService;
    }

    @GetMapping("/users")
    public ResponseEntity<AdminUsersResponse> getUsers(
            @RequestParam(required = false) String query,
            @RequestParam(required = false) UserStatus status,
            @RequestParam(required = false) UserRole role,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        SecurityUtils.requireAdminUserId();
        return ResponseEntity.ok(adminUserService.getUsers(query, status, role, page, size));
    }

    @GetMapping("/users/{userId}")
    public ResponseEntity<AdminUserDetailDto> getUserDetail(@PathVariable Long userId) {
        SecurityUtils.requireAdminUserId();
        return ResponseEntity.ok(adminUserService.getUserDetail(userId));
    }

    @PatchMapping("/users/{userId}/status")
    public ResponseEntity<AdminUserDto> updateUserStatus(
            @PathVariable Long userId,
            @RequestBody UserStatusRequest request
    ) {
        Long adminUserId = SecurityUtils.requireAdminUserId();
        return ResponseEntity.ok(adminUserService.updateUserStatus(
                adminUserId, userId, request == null ? null : request.status()
        ));
    }

    @PatchMapping("/users/{userId}/role")
    public ResponseEntity<AdminUserDto> updateUserRole(
            @PathVariable Long userId,
            @RequestBody UserRoleRequest request
    ) {
        Long adminUserId = SecurityUtils.requireAdminUserId();
        return ResponseEntity.ok(adminUserService.updateUserRole(
                adminUserId, userId, request == null ? null : request.role()
        ));
    }

    @PostMapping("/users/{userId}/revoke-sessions")
    public ResponseEntity<Map<String, Object>> revokeUserSessions(@PathVariable Long userId) {
        SecurityUtils.requireAdminUserId();
        int revokedCount = adminUserService.revokeUserSessions(userId);
        return ResponseEntity.ok(Map.of("revokedSessions", revokedCount));
    }
}
