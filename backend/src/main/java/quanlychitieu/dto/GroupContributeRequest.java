package quanlychitieu.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;

@Getter
@Setter
@JsonIgnoreProperties(ignoreUnknown = true)
public class GroupContributeRequest {
    private Long sourceWalletId;
    private BigDecimal amount;
    private String description;
}
