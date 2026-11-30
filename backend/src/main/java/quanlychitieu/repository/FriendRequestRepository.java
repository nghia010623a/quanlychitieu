package quanlychitieu.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import quanlychitieu.entity.FriendRequest;
import quanlychitieu.enums.FriendRequestStatus;
import java.util.List;
import java.util.Optional;

@Repository
public interface FriendRequestRepository extends JpaRepository<FriendRequest, Long> {
    List<FriendRequest> findByReceiverUserIdAndStatusOrderByCreatedAtDesc(Long receiverId, FriendRequestStatus status);
    List<FriendRequest> findBySenderUserIdAndStatusOrderByCreatedAtDesc(Long senderId, FriendRequestStatus status);
    Optional<FriendRequest> findBySenderUserIdAndReceiverUserId(Long senderId, Long receiverId);
}
