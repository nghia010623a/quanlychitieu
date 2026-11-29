package quanlychitieu.dto;

import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

@Getter
@Builder
public class GroupDetailResponse {
    private Long groupId;
    private Long walletId;
    private String groupName;
    private String purpose;
    private BigDecimal balance;
    private String currency;
    private String myRole;
    private int memberCount;
    private List<GroupMemberDto> members;
    private LocalDateTime createdAt;
}
