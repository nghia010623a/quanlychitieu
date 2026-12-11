package quanlychitieu.service;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import quanlychitieu.dto.AdminUserDtos.AdminUserDto;
import quanlychitieu.dto.AdminUserDtos.AdminUsersResponse;
import quanlychitieu.entity.User;
import quanlychitieu.enums.UserRole;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.UserRepository;

@Service
public class AdminUserService {
    private final UserRepository userRepository;

    public AdminUserService(UserRepository userRepository) {
        this.userRepository = userRepository;
    }

    @Transactional(readOnly = true)
    public AdminUsersResponse getUsers(String query, UserStatus status, int requestedPage, int requestedSize) {
        int pageIndex = Math.max(0, requestedPage);
        int pageSize = Math.max(1, Math.min(requestedSize, 100));
        String normalizedQuery = query == null || query.isBlank() ? null : query.trim();
        Page<User> page = userRepository.searchUsers(
                normalizedQuery,
                status,
                PageRequest.of(pageIndex, pageSize, Sort.by(Sort.Direction.DESC, "createdAt"))
        );
        return new AdminUsersResponse(
                userRepository.count(),
                userRepository.countByStatus(UserStatus.ACTIVE),
                userRepository.countByStatus(UserStatus.LOCKED),
                userRepository.countByStatus(UserStatus.DISABLED),
                pageIndex,
                pageSize,
                page.getTotalPages(),
                page.getContent().stream().map(AdminUserDto::from).toList()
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
        return AdminUserDto.from(userRepository.save(target));
    }
}
