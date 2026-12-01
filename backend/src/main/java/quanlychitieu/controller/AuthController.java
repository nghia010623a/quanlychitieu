package quanlychitieu.controller;

import java.util.Map;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RestController;

import quanlychitieu.dto.AuthDtos.AuthResponse;
import quanlychitieu.dto.AuthDtos.LoginRequest;
import quanlychitieu.dto.AuthDtos.RefreshTokenRequest;
import quanlychitieu.dto.AuthDtos.RegisterRequest;
import quanlychitieu.dto.AuthDtos.ChangePasswordRequest;
import quanlychitieu.dto.AuthDtos.UpdateProfileRequest;
import quanlychitieu.dto.AuthDtos.UserSummaryDto;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.AuthService;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
    }

    @PostMapping("/login")
    public ResponseEntity<AuthResponse> login(@RequestBody LoginRequest request) {
        return ResponseEntity.ok(authService.login(request));
    }

    @PostMapping("/register")
    public ResponseEntity<AuthResponse> register(@RequestBody RegisterRequest request) {
        return ResponseEntity.ok(authService.register(request));
    }

    @PostMapping("/refresh")
    public ResponseEntity<AuthResponse> refresh(@RequestBody RefreshTokenRequest request) {
        return ResponseEntity.ok(authService.refreshAccessToken(
                request == null ? null : request.refreshToken()
        ));
    }

    @PostMapping("/logout")
    public ResponseEntity<Map<String, String>> logout(@RequestBody(required = false) RefreshTokenRequest request) {
        authService.logout(request == null ? null : request.refreshToken());
        return ResponseEntity.ok(Map.of("message", "Đăng xuất thành công"));
    }

    @GetMapping("/me")
    public ResponseEntity<UserSummaryDto> currentUser() {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(authService.getCurrentUser(userId));
    }

    @PostMapping("/change-password")
    public ResponseEntity<AuthResponse> changePassword(@RequestBody ChangePasswordRequest request) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(authService.changePassword(userId, request));
    }

    @PutMapping("/me")
    public ResponseEntity<UserSummaryDto> updateCurrentUser(@RequestBody UpdateProfileRequest request) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(authService.updateCurrentUser(userId, request));
    }
}
