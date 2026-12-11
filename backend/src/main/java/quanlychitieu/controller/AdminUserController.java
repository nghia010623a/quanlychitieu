package quanlychitieu.controller;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import quanlychitieu.dto.AdminUserDtos.AdminUserDto;
import quanlychitieu.dto.AdminUserDtos.AdminUsersResponse;
import quanlychitieu.dto.AdminUserDtos.UserStatusRequest;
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
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        SecurityUtils.requireAdminUserId();
        return ResponseEntity.ok(adminUserService.getUsers(query, status, page, size));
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
}
