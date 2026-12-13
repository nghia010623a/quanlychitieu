package quanlychitieu.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

import quanlychitieu.entity.Transaction;
import quanlychitieu.entity.User;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.UserRole;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.enums.WalletStatus;
import quanlychitieu.enums.WalletType;

public final class AdminUserDtos {
    private AdminUserDtos() {}

    public record UserStatusRequest(UserStatus status) {}

    public record UserRoleRequest(UserRole role) {}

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
            long adminUsers,
            int page,
            int size,
            int totalPages,
            List<AdminUserDto> users
    ) {}

    public record AdminUserWalletDto(
            Long walletId,
            String walletName,
            WalletType walletType,
            BigDecimal balance,
            String currency,
            WalletStatus status
    ) {
        public static AdminUserWalletDto from(Wallet wallet) {
            return new AdminUserWalletDto(
                    wallet.getWalletId(),
                    wallet.getWalletName(),
                    wallet.getWalletType(),
                    wallet.getBalance(),
                    wallet.getCurrency(),
                    wallet.getStatus()
            );
        }
    }

    public record AdminUserTransactionSummaryDto(
            Long transactionId,
            String transactionCode,
            String transactionType,
            String status,
            BigDecimal amount,
            String description,
            String categoryName,
            LocalDateTime transactionTime
    ) {
        public static AdminUserTransactionSummaryDto from(Transaction tx) {
            return new AdminUserTransactionSummaryDto(
                    tx.getTransactionId(),
                    tx.getTransactionCode(),
                    tx.getTransactionType().name(),
                    tx.getStatus().name(),
                    tx.getAmount(),
                    tx.getDescription() == null ? "" : tx.getDescription(),
                    tx.getCategory() == null ? "Chưa phân loại" : tx.getCategory().getCategoryName(),
                    tx.getTransactionTime()
            );
        }
    }

    public record AdminUserDetailDto(
            Long userId,
            String nickname,
            String fullName,
            String email,
            String phone,
            UserStatus status,
            UserRole role,
            LocalDateTime createdAt,
            LocalDateTime updatedAt,
            long activeSessions,
            long transactionCount,
            BigDecimal totalBalance,
            List<AdminUserWalletDto> wallets,
            List<AdminUserTransactionSummaryDto> recentTransactions
    ) {}
}
