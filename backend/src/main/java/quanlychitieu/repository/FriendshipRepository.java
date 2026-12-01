package quanlychitieu.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import quanlychitieu.entity.Friendship;
import quanlychitieu.entity.FriendshipId;

import java.util.List;

@Repository
public interface FriendshipRepository extends JpaRepository<Friendship, FriendshipId>{
    boolean existsByIdUserIdAndIdFriendUserId(Long userId, Long friendUserId);
    List<Friendship> findByIdUserId(Long userId);
    void deleteByIdUserIdAndIdFriendUserId(Long userId, Long friendUserId);
}
