package quanlychitieu.dto;

import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Getter
@Builder
public class GroupResponse {
    private Long groupId;
    private Long walletId;
    private String groupName;
    private String purpose;
    private BigDecimal balance;
    private String currency;
    private long memberCount;
    private String myRole;
    private LocalDateTime createdAt;
}
