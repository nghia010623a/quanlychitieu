package quanlychitieu.service;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import quanlychitieu.dto.AdminUserDtos.AdminUserDetailDto;
import quanlychitieu.dto.AdminUserDtos.AdminUserDto;
import quanlychitieu.dto.AdminUserDtos.AdminUserTransactionSummaryDto;
import quanlychitieu.dto.AdminUserDtos.AdminUserWalletDto;
import quanlychitieu.dto.AdminUserDtos.AdminUsersResponse;
import quanlychitieu.entity.User;
import quanlychitieu.entity.UserSession;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.UserRole;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.TransactionRepository;
import quanlychitieu.repository.UserRepository;
import quanlychitieu.repository.UserSessionRepository;
import quanlychitieu.repository.WalletRepository;

@Service
public class AdminUserService {
    private final UserRepository userRepository;
    private final WalletRepository walletRepository;
    private final TransactionRepository transactionRepository;
    private final UserSessionRepository userSessionRepository;

    public AdminUserService(
            UserRepository userRepository,
            WalletRepository walletRepository,
            TransactionRepository transactionRepository,
            UserSessionRepository userSessionRepository
    ) {
        this.userRepository = userRepository;
        this.walletRepository = walletRepository;
        this.transactionRepository = transactionRepository;
        this.userSessionRepository = userSessionRepository;
    }

    @Transactional(readOnly = true)
    public AdminUsersResponse getUsers(
            String query,
            UserStatus status,
            UserRole role,
            int requestedPage,
            int requestedSize
    ) {
        int pageIndex = Math.max(0, requestedPage);
        int pageSize = Math.max(1, Math.min(requestedSize, 100));
        String normalizedQuery = query == null || query.isBlank() ? null : query.trim();
        Page<User> page = userRepository.searchUsers(
                normalizedQuery,
                status,
                role,
                PageRequest.of(pageIndex, pageSize, Sort.by(Sort.Direction.DESC, "createdAt"))
        );
        return new AdminUsersResponse(
                userRepository.count(),
                userRepository.countByStatus(UserStatus.ACTIVE),
                userRepository.countByStatus(UserStatus.LOCKED),
                userRepository.countByStatus(UserStatus.DISABLED),
                userRepository.countByRole(UserRole.ADMIN),
                pageIndex,
                pageSize,
                page.getTotalPages(),
                page.getContent().stream().map(AdminUserDto::from).toList()
        );
    }

    @Transactional(readOnly = true)
    public AdminUserDetailDto getUserDetail(Long targetUserId) {
        User target = userRepository.findById(targetUserId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy tài khoản"));
        List<Wallet> wallets = walletRepository.findByUserUserIdOrderByCreatedAtAsc(targetUserId);
        BigDecimal totalBalance = wallets.stream()
                .map(Wallet::getBalance)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        long transactionCount = transactionRepository.countByCreatedByUserId(targetUserId);
        long activeSessions = userSessionRepository.countByUser_UserIdAndRevokedAtIsNullAndExpiresAtAfter(
                targetUserId, LocalDateTime.now());
        List<AdminUserTransactionSummaryDto> recentTransactions = transactionRepository
                .findRecentByUserId(targetUserId, PageRequest.of(0, 6))
                .stream()
                .map(AdminUserTransactionSummaryDto::from)
                .toList();
        return new AdminUserDetailDto(
                target.getUserId(),
                target.getNickname(),
                target.getFullName(),
                target.getEmail(),
                target.getPhone(),
                target.getStatus(),
                target.getRole(),
                target.getCreatedAt(),
                target.getUpdatedAt(),
                activeSessions,
                transactionCount,
                totalBalance,
                wallets.stream().map(AdminUserWalletDto::from).toList(),
                recentTransactions
        );
    }

    @Transactional
    public AdminUserDto updateUserStatus(Long adminUserId, Long targetUserId, UserStatus nextStatus) {
        if (nextStatus == null) throw ApiException.badRequest("Thiếu trạng thái tài khoản");
        User target = userRepository.findById(targetUserId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy tài khoản"));
        if (adminUserId.equals(targetUserId)) {
            throw ApiException.badRequest("Quản trị viên không thể tự khóa hoặc vô hiệu hóa tài khoản của mình");
        }
        if (target.getRole() == UserRole.ADMIN
                && target.getStatus() == UserStatus.ACTIVE
                && nextStatus != UserStatus.ACTIVE
                && userRepository.countByRoleAndStatus(UserRole.ADMIN, UserStatus.ACTIVE) <= 1) {
            throw ApiException.badRequest("Không thể khóa quản trị viên đang hoạt động cuối cùng");
        }
        target.setStatus(nextStatus);
        User saved = userRepository.save(target);
        if (nextStatus != UserStatus.ACTIVE) {
            revokeAllActiveSessions(targetUserId);
        }
        return AdminUserDto.from(saved);
    }

    @Transactional
    public AdminUserDto updateUserRole(Long adminUserId, Long targetUserId, UserRole nextRole) {
        if (nextRole == null) throw ApiException.badRequest("Thiếu vai trò tài khoản");
        User target = userRepository.findById(targetUserId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy tài khoản"));
        if (adminUserId.equals(targetUserId) && nextRole != UserRole.ADMIN) {
            throw ApiException.badRequest("Quản trị viên không thể tự hạ quyền tài khoản của mình");
        }
        if (target.getRole() == UserRole.ADMIN
                && target.getStatus() == UserStatus.ACTIVE
                && nextRole != UserRole.ADMIN
                && userRepository.countByRoleAndStatus(UserRole.ADMIN, UserStatus.ACTIVE) <= 1) {
            throw ApiException.badRequest("Không thể hạ quyền quản trị viên đang hoạt động cuối cùng");
        }
        target.setRole(nextRole);
        return AdminUserDto.from(userRepository.save(target));
    }

    @Transactional
    public int revokeUserSessions(Long targetUserId) {
        if (!userRepository.existsById(targetUserId)) {
            throw ApiException.notFound("Không tìm thấy tài khoản");
        }
        return revokeAllActiveSessions(targetUserId);
    }

    private int revokeAllActiveSessions(Long targetUserId) {
        LocalDateTime now = LocalDateTime.now();
        List<UserSession> activeSessions = userSessionRepository.findAllByUser_UserIdAndRevokedAtIsNull(targetUserId);
        for (UserSession session : activeSessions) {
            session.setRevokedAt(now);
        }
        userSessionRepository.saveAll(activeSessions);
        return activeSessions.size();
    }
}
