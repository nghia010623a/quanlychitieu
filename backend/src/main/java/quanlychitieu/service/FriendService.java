package quanlychitieu.service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import lombok.RequiredArgsConstructor;
import quanlychitieu.dto.FriendRequestResponse;
import quanlychitieu.dto.FriendUserResponse;
import quanlychitieu.entity.FriendRequest;
import quanlychitieu.entity.Friendship;
import quanlychitieu.entity.FriendshipId;
import quanlychitieu.entity.User;
import quanlychitieu.enums.FriendRequestStatus;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.FriendRequestRepository;
import quanlychitieu.repository.FriendshipRepository;
import quanlychitieu.repository.UserRepository;

@Service
@RequiredArgsConstructor
public class FriendService {

    private final UserRepository userRepo;
    private final FriendshipRepository friendshipRepo;
    private final FriendRequestRepository friendRequestRepo;

    @Transactional(readOnly = true)
    public List<FriendUserResponse> searchUsers(Long currentUserId, String keyword) {
        if (keyword == null || keyword.trim().isEmpty()) {
            return List.of();
        }

        List<User> users = userRepo.searchByPhoneOrEmail(currentUserId, keyword.trim());
        if(users.isEmpty()) {
            return List.of();
        }

        return users.stream().map(u -> {
            String relationStatus = "NONE";
            if(friendshipRepo.existsByIdUserIdAndIdFriendUserId(currentUserId, u.getUserId())) {
                relationStatus = "FRIEND";
            } else if(friendRequestRepo.findBySenderUserIdAndReceiverUserId(currentUserId, u.getUserId())
                    .filter(r -> r.getStatus() == FriendRequestStatus.PENDING).isPresent()) {
                relationStatus = "SENT";
            } else if(friendRequestRepo.findBySenderUserIdAndReceiverUserId(u.getUserId(), currentUserId).filter( r -> r.getStatus() == FriendRequestStatus.PENDING).isPresent()) {
                relationStatus = "RECEIVED";
            }

            return FriendUserResponse.builder()
                    .userId(u.getUserId())
                    .fullName(u.getFullName())
                    .nickname(u.getNickname())
                    .email(u.getEmail())
                    .phone(u.getPhone())
                    .relationStatus(relationStatus)
                    .build();
        }).toList();
    }

    @Transactional(readOnly = true)
    public List<FriendUserResponse> searchFriends(Long currentUserId, String phoneNumber) {
        return searchUsers(currentUserId, phoneNumber);
    }

    @Transactional
    public void sendRequest(Long currentUserId, Long receiverId) {
        if (receiverId == null || currentUserId.equals(receiverId)) {
            throw ApiException.badRequest("Người nhận không hợp lệ");
        }
        if (friendshipRepo.existsByIdUserIdAndIdFriendUserId(currentUserId, receiverId)) {
            throw ApiException.badRequest("Hai người đã là bạn bè");
        }

        boolean reversePending = friendRequestRepo.findBySenderUserIdAndReceiverUserId(receiverId, currentUserId)
                .filter(r -> r.getStatus() == FriendRequestStatus.PENDING)
                .isPresent();
        if (reversePending) {
            throw ApiException.badRequest("Người này đã gửi lời mời kết bạn cho bạn, vui lòng kiểm tra mục Lời mời đến");
        }

        User sender = userRepo.findById(currentUserId)
                .orElseThrow(() -> ApiException.unauthorized("Không tìm thấy người gửi"));
        User receiver = userRepo.findById(receiverId)
                .orElseThrow(() -> ApiException.badRequest("Không tìm thấy người nhận"));

        Optional<FriendRequest> existingOpt = friendRequestRepo.findBySenderUserIdAndReceiverUserId(currentUserId, receiverId);
        if (existingOpt.isPresent() && existingOpt.get().getStatus() == FriendRequestStatus.PENDING) {
            throw ApiException.badRequest("Lời mời kết bạn đã được gửi trước đó");
        }

        FriendRequest req = existingOpt.orElseGet(() -> FriendRequest.builder()
                .sender(sender)
                .receiver(receiver)
                .build());

        req.setStatus(FriendRequestStatus.PENDING);
        req.setRespondedAt(null);
        friendRequestRepo.save(req);
    }

    @Transactional(readOnly = true)
    public List<FriendRequestResponse> getIncoming(Long currentUserId) {
        return friendRequestRepo
                .findByReceiverUserIdAndStatusOrderByCreatedAtDesc(currentUserId, FriendRequestStatus.PENDING)
                .stream()
                .map(r -> FriendRequestResponse.builder()
                        .requestId(r.getRequestId())
                        .userId(r.getSender().getUserId())
                        .fullName(r.getSender().getFullName())
                        .nickname(r.getSender().getNickname())
                        .status(r.getStatus().name())
                        .createdAt(r.getCreatedAt())
                        .build())
                .toList();
    }

    @Transactional(readOnly = true)
    public List<FriendRequestResponse> getOutgoing(Long currentUserId) {
        return friendRequestRepo
                .findBySenderUserIdAndStatusOrderByCreatedAtDesc(currentUserId, FriendRequestStatus.PENDING)
                .stream()
                .map(r -> FriendRequestResponse.builder()
                        .requestId(r.getRequestId())
                        .userId(r.getReceiver().getUserId())
                        .fullName(r.getReceiver().getFullName())
                        .nickname(r.getReceiver().getNickname())
                        .status(r.getStatus().name())
                        .createdAt(r.getCreatedAt())
                        .build())
                .toList();
    }

    @Transactional
    public void respondRequest(Long currentUserId, Long requestId, boolean accept) {
        FriendRequest req = friendRequestRepo.findById(requestId)
                .orElseThrow(() -> ApiException.badRequest("Không tìm thấy lời mời kết bạn"));
        if (!req.getReceiver().getUserId().equals(currentUserId) || req.getStatus() != FriendRequestStatus.PENDING) {
            throw ApiException.badRequest("Lời mời không hợp lệ hoặc đã được xử lý");
        }

        req.setRespondedAt(LocalDateTime.now());
        if (accept) {
            req.setStatus(FriendRequestStatus.ACCEPTED);
            User u1 = req.getSender();
            User u2 = req.getReceiver();

            friendshipRepo.save(Friendship.builder()
                    .id(new FriendshipId(u1.getUserId(), u2.getUserId()))
                    .user(u1)
                    .friendUser(u2)
                    .build());

            friendshipRepo.save(Friendship.builder()
                    .id(new FriendshipId(u2.getUserId(), u1.getUserId()))
                    .user(u2)
                    .friendUser(u1)
                    .build());
        } else {
            req.setStatus(FriendRequestStatus.DECLINED);
        }
        friendRequestRepo.save(req);
    }

    @Transactional
    public void cancelOutgoing(Long currentUserId, Long requestId) {
        FriendRequest req = friendRequestRepo.findById(requestId)
                .orElseThrow(() -> ApiException.badRequest("Không tìm thấy lời mời kết bạn"));
        if (!req.getSender().getUserId().equals(currentUserId) || req.getStatus() != FriendRequestStatus.PENDING) {
            throw ApiException.badRequest("Lời mời không tồn tại hoặc đã được phản hồi");
        }
        req.setStatus(FriendRequestStatus.CANCELLED);
        req.setRespondedAt(LocalDateTime.now());
        friendRequestRepo.save(req);
    }

    @Transactional(readOnly = true)
    public List<FriendUserResponse> getFriends(Long currentUserId) {
        return friendshipRepo.findByIdUserId(currentUserId).stream()
                .map(fs -> {
                    User f = fs.getFriendUser();
                    return FriendUserResponse.builder()
                            .userId(f.getUserId())
                            .fullName(f.getFullName())
                            .nickname(f.getNickname())
                            .email(f.getEmail())
                            .phone(f.getPhone())
                            .relationStatus("FRIEND")
                            .build();
                })
                .toList();
    }

    @Transactional
    public void unfriend(Long currentUserId, Long friendUserId) {
        if (friendUserId == null || currentUserId.equals(friendUserId)) {
            throw ApiException.badRequest("Người dùng cần hủy kết bạn không hợp lệ");
        }
        if (!userRepo.existsById(friendUserId)) {
            throw ApiException.badRequest("Không tìm thấy người dùng này");
        }
        if (!friendshipRepo.existsByIdUserIdAndIdFriendUserId(currentUserId, friendUserId)) {
            throw ApiException.badRequest("Hai người hiện không phải là bạn bè");
        }

        friendshipRepo.deleteByIdUserIdAndIdFriendUserId(currentUserId, friendUserId);
        friendshipRepo.deleteByIdUserIdAndIdFriendUserId(friendUserId, currentUserId);
    }
}