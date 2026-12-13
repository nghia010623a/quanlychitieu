package quanlychitieu.dto;

import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Getter
@Builder
public class GroupContributionResponse {
    private Long transactionId;
    private String transactionCode;
    private Long userId;
    private String contributorName;
    private String nickname;
    private BigDecimal amount;
    private String description;
    private String status;
    private String transactionType;
    private BigDecimal newPersonalBalance;
    private BigDecimal newGroupBalance;
    private LocalDateTime transactionTime;
}
