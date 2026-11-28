package quanlychitieu.entity;

import java.io.Serializable;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import lombok.AllArgsConstructor;
import lombok.EqualsAndHashCode;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Embeddable
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@EqualsAndHashCode
public class BudgetWalletId implements Serializable {

    @Column(name = "budget_id", length = 100, nullable = false)
    private String budgetId;

    // Khớp đúng tên cột `wallet_it` trong bảng `budget_wallets` (db_schema.txt).
    @Column(name = "wallet_it", length = 100, nullable = false)
    private String walletId;
}
