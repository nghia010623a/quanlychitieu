package quanlychitieu.controller;

import java.util.List;
import java.util.Map;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import lombok.RequiredArgsConstructor;
import quanlychitieu.dto.FriendRequestResponse;
import quanlychitieu.dto.FriendUserResponse;
import quanlychitieu.dto.SendFriendRequest;
import quanlychitieu.exception.ApiException;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.FriendService;

@RestController
@RequestMapping("/api/friends")
@RequiredArgsConstructor
public class FriendController {

    private final FriendService friendService;

    @GetMapping("/search")
    public ResponseEntity<List<FriendUserResponse>> search(
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) String phone) {
        Long userId = SecurityUtils.requireCurrentUserId();
        String query = (keyword != null && !keyword.isBlank()) ? keyword : phone;
        return ResponseEntity.ok(friendService.searchUsers(userId, query));
    }

    @PostMapping("/requests")
    public ResponseEntity sendRequest(@RequestBody SendFriendRequest request) {
        if (request == null || request.getReceiverId() == null) {
            throw ApiException.badRequest("Thiếu thông tin người nhận");
        }
        Long userId = SecurityUtils.requireCurrentUserId();
        friendService.sendRequest(userId, request.getReceiverId());
        return ResponseEntity.ok(Map.of("message", "Đã gửi lời mời kết bạn"));
    }

    @GetMapping("/requests/incoming")
    public ResponseEntity<List<FriendRequestResponse>> getIncoming() {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(friendService.getIncoming(userId));
    }

    @GetMapping("/requests/outgoing")
    public ResponseEntity<List<FriendRequestResponse>> getOutgoing() {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(friendService.getOutgoing(userId));
    }

    @PostMapping("/requests/{requestId}/accept")
    public ResponseEntity accept(@PathVariable Long requestId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        friendService.respondRequest(userId, requestId, true);
        return ResponseEntity.ok(Map.of("message", "Đã chấp nhận kết bạn"));
    }

    @PostMapping("/requests/{requestId}/decline")
    public ResponseEntity decline(@PathVariable Long requestId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        friendService.respondRequest(userId, requestId, false);
        return ResponseEntity.ok(Map.of("message", "Đã từ chối lời mời"));
    }

    @DeleteMapping("/requests/{requestId}")
    public ResponseEntity<Void> cancelOutgoing(@PathVariable Long requestId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        friendService.cancelOutgoing(userId, requestId);
        return ResponseEntity.noContent().build();
    }

    @GetMapping
    public ResponseEntity<List<FriendUserResponse>> getFriends() {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(friendService.getFriends(userId));
    }

    @DeleteMapping("/{friendUserId}")
    public ResponseEntity<Void> unfriend(@PathVariable Long friendUserId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        friendService.unfriend(userId, friendUserId);
        return ResponseEntity.noContent().build();
    }
}