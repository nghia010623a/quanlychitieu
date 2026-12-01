package quanlychitieu.repository;

import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import quanlychitieu.entity.User;
import quanlychitieu.enums.UserStatus;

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
}
