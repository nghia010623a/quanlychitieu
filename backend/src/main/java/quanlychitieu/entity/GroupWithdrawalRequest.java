package quanlychitieu.entity;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import lombok.*;
import quanlychitieu.enums.WithdrawalStatus;

@Entity
@Table(name = "group_withdrawal_requests")
@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
public class GroupWithdrawalRequest {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "withdrawal_id") private Long withdrawalId;
    @ManyToOne(fetch = FetchType.LAZY) @JoinColumn(name = "group_id", nullable = false)
    private FinanceGroup group;
    @ManyToOne(fetch = FetchType.LAZY) @JoinColumn(name = "requested_by", nullable = false)
    private User requestedBy;
    @ManyToOne(fetch = FetchType.LAZY) @JoinColumn(name = "processed_by")
    private User processedBy;
    @Column(name = "amount", precision = 18, scale = 2, nullable = false) private BigDecimal amount;
    @Column(name = "bank_name", length = 100, nullable = false) private String bankName;
    @Column(name = "account_number", length = 50, nullable = false) private String accountNumber;
    @Column(name = "account_name", length = 150, nullable = false) private String accountName;
    @Column(name = "note", length = 500) private String note;
    @Column(name = "admin_note", length = 500) private String adminNote;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false)
    @Builder.Default private WithdrawalStatus status = WithdrawalStatus.PENDING;
    @Column(name = "processed_at") private LocalDateTime processedAt;
    @CreationTimestamp @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
}
