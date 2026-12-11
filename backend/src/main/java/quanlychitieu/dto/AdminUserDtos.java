package quanlychitieu.dto;

import java.time.LocalDateTime;
import java.util.List;

import quanlychitieu.entity.User;
import quanlychitieu.enums.UserRole;
import quanlychitieu.enums.UserStatus;

public final class AdminUserDtos {
    private AdminUserDtos() {}

    public record UserStatusRequest(UserStatus status) {}

    public record AdminUserDto(
            Long userId,
            String nickname,
            String fullName,
            String email,
            String phone,
            UserStatus status,
            UserRole role,
            LocalDateTime createdAt
    ) {
        public static AdminUserDto from(User user) {
            return new AdminUserDto(
                    user.getUserId(), user.getNickname(), user.getFullName(),
                    user.getEmail(), user.getPhone(), user.getStatus(),
                    user.getRole(), user.getCreatedAt()
            );
        }
    }

    public record AdminUsersResponse(
            long totalUsers,
            long activeUsers,
            long lockedUsers,
            long disabledUsers,
            int page,
            int size,
            int totalPages,
            List<AdminUserDto> users
    ) {}
}
