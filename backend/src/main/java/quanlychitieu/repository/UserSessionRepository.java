package quanlychitieu.repository;

import java.time.LocalDateTime;
import java.util.Optional;
import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import quanlychitieu.entity.UserSession;

@Repository
public interface UserSessionRepository extends JpaRepository<UserSession, Long> {
    Optional<UserSession> findByRefreshTokenAndRevokedAtIsNull(String refreshToken);
    List<UserSession> findAllByUser_UserIdAndRevokedAtIsNull(Long userId);
    long countByUser_UserIdAndRevokedAtIsNullAndExpiresAtAfter(Long userId, LocalDateTime now);
}
