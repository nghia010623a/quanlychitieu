package quanlychitieu.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public final class GroupPaymentDtos {
    private GroupPaymentDtos() {}
    public record CreatePaymentRequest(BigDecimal amount, String description) {}
    public record PaymentQrResponse(Long paymentId, Long orderCode, BigDecimal amount,
            String status, String checkoutUrl, String qrCode, LocalDateTime createdAt) {}
    public record PaymentStatusResponse(Long paymentId, Long orderCode, BigDecimal amount,
            String status, LocalDateTime paidAt) {}
    public record WithdrawalRequest(BigDecimal amount, String bankName, String accountNumber,
            String accountName, String note) {}
}
