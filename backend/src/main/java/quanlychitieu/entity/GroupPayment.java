package quanlychitieu.entity;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import lombok.*;
import quanlychitieu.enums.GroupPaymentStatus;

@Entity
@Table(name = "group_payments", uniqueConstraints = {
        @UniqueConstraint(name = "uk_group_payment_order_code", columnNames = "order_code")
})
@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
public class GroupPayment {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "payment_id") private Long paymentId;
    @ManyToOne(fetch = FetchType.LAZY) @JoinColumn(name = "group_id", nullable = false)
    private FinanceGroup group;
    @ManyToOne(fetch = FetchType.LAZY) @JoinColumn(name = "contributor_id", nullable = false)
    private User contributor;
    @Column(name = "order_code", nullable = false) private Long orderCode;
    @Column(name = "amount", precision = 18, scale = 2, nullable = false) private BigDecimal amount;
    @Column(name = "description", length = 255) private String description;
    @Column(name = "payment_link_id", length = 100) private String paymentLinkId;
    @Column(name = "checkout_url", length = 500) private String checkoutUrl;
    @Column(name = "qr_code", columnDefinition = "TEXT") private String qrCode;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false)
    @Builder.Default private GroupPaymentStatus status = GroupPaymentStatus.PENDING;
    @Column(name = "webhook_payload", columnDefinition = "json") private String webhookPayload;
    @Column(name = "paid_at") private LocalDateTime paidAt;
    @CreationTimestamp @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
}
