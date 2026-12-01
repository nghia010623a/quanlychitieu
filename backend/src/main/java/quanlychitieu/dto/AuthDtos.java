package quanlychitieu.dto;

import quanlychitieu.entity.User;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.enums.UserRole;
import java.time.LocalDateTime;

public final class AuthDtos {

    private AuthDtos() {
    }

    public record LoginRequest(
            String identifier,
            String nickname,
            String email,
            String password,
            String passwordHash,
            String deviceName
    ) {
        public String resolveIdentifier() {
            if (identifier != null && !identifier.isBlank()) {
                return identifier.trim();
            }
            if (nickname != null && !nickname.isBlank()) {
                return nickname.trim();
            }
            if (email != null && !email.isBlank()) {
                return email.trim();
            }
            return "";
        }

        public String resolvePassword() {
            if (password != null && !password.isEmpty()) {
                return password;
            }
            return passwordHash == null ? "" : passwordHash;
        }
    }

    public record RefreshTokenRequest(String refreshToken) {
    }

    public record RegisterRequest(
            String nickname,
            String email,
            String fullName,
            String password,
            String deviceName
    ) {
    }

    public record ChangePasswordRequest(String currentPassword, String newPassword) {
    }

    public record UpdateProfileRequest(String fullName, String email, String phone) {
    }

    public record UserSummaryDto(
            Long userId,
            String nickname,
            String fullName,
            String email,
            String phone,
            UserStatus status,
            UserRole role,
            LocalDateTime createdAt
    ) {
        public static UserSummaryDto from(User user) {
            return new UserSummaryDto(
                    user.getUserId(),
                    user.getNickname(),
                    user.getFullName(),
                    user.getEmail(),
                    user.getPhone(),
                    user.getStatus(),
                    user.getRole(),
                    user.getCreatedAt()
            );
        }
    }

    public record AuthResponse(
            String accessToken,
            String refreshToken,
            String tokenType,
            long expiresIn,
            Long userId,
            String nickname,
            String fullName,
            String email,
            String phone,
            UserStatus status,
            UserSummaryDto user
    ) {
        public static AuthResponse of(
                String accessToken,
                String refreshToken,
                long expiresIn,
                User user
        ) {
            UserSummaryDto summary = UserSummaryDto.from(user);
            return new AuthResponse(
                    accessToken,
                    refreshToken,
                    "Bearer",
                    expiresIn,
                    user.getUserId(),
                    user.getNickname(),
                    user.getFullName(),
                    user.getEmail(),
                    user.getPhone(),
                    user.getStatus(),
                    summary
            );
        }
    }
}
