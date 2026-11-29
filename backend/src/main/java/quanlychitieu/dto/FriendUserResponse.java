package quanlychitieu.dto;

import lombok.Builder;
import lombok.Getter;

@Getter
@Builder
public class FriendUserResponse {
    private Long userId;
    private String fullName;
    private String nickname;
    private String email;
    private String phone;
    private String relationStatus; // NONE, FRIEND, SENT, RECEIVED
}
