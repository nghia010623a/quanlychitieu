package quanlychitieu.repository;

import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import quanlychitieu.entity.User;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.enums.UserRole;

@Repository
public interface UserRepository extends JpaRepository<User, Long> {

    @Query(value = "SELECT * FROM users WHERE (nickname = :nickname AND password_hash = :password) AND status = 'ACTIVE'", nativeQuery = true)
    User findByNickname(@Param("nickname") String nickname, @Param("password") String password);

    Optional<User> findByNickname(String nickname);

    Optional<User> findByEmail(String email);

    @Query("SELECT u FROM User u WHERE u.nickname = :identifier OR u.email = :identifier")
    Optional<User> findByNicknameOrEmail(@Param("identifier") String identifier);

    Optional<User> findFirstByStatusOrderByUserIdAsc(UserStatus status);

    Optional<User> findByPhone(String phone);

    @Query("""
        SELECT u FROM User u
        WHERE u.userId <> :currentUserId
          AND u.status = quanlychitieu.enums.UserStatus.ACTIVE
          AND (u.phone = :keyword OR LOWER(u.email) = LOWER(:keyword))
    """)
    List<User> searchByPhoneOrEmail(
            @Param("currentUserId") Long currentUserId,
            @Param("keyword") String keyword
    );

    @Query("""
            SELECT u FROM User u
            WHERE (:query IS NULL OR LOWER(u.nickname) LIKE LOWER(CONCAT('%', :query, '%'))
                OR LOWER(COALESCE(u.fullName, '')) LIKE LOWER(CONCAT('%', :query, '%'))
                OR LOWER(COALESCE(u.email, '')) LIKE LOWER(CONCAT('%', :query, '%'))
                OR LOWER(COALESCE(u.phone, '')) LIKE LOWER(CONCAT('%', :query, '%')))
              AND (:status IS NULL OR u.status = :status)
              AND (:role IS NULL OR u.role = :role)
            """)
    Page<User> searchUsers(@Param("query") String query,
                           @Param("status") UserStatus status,
                           @Param("role") UserRole role,
                           Pageable pageable);

    long countByStatus(UserStatus status);

    long countByRole(UserRole role);

    long countByRoleAndStatus(UserRole role, UserStatus status);
}
