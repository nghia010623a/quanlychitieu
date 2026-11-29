package quanlychitieu.dto;

import lombok.Builder;
import lombok.Getter;

import java.time.LocalDateTime;

@Getter
@Builder
public class GroupMemberDto {
    private Long userId;
    private String fullName;
    private String nickname;
    private String phone;
    private String role;
    private String status;
    private LocalDateTime joinedAt;
}
