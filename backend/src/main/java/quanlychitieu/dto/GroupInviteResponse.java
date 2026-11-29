package quanlychitieu.dto;

import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Getter
@Builder
public class GroupInviteResponse {
    private Long groupId;
    private String groupName;
    private String purpose;
    private BigDecimal balance;
    private String currency;
    private long memberCount;
    private Long invitedByUserId;
    private String invitedByName;
    private String invitedByNickname;
    private LocalDateTime invitedAt;
}
