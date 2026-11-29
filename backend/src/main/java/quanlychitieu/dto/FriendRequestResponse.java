package quanlychitieu.dto;

import lombok.Builder;
import lombok.Getter;

import java.time.LocalDateTime;

@Getter
@Builder
public class FriendRequestResponse {
    private Long requestId;
    private Long userId;
    private String fullName;
    private String nickname;
    private String status;
    private LocalDateTime createdAt;
}
