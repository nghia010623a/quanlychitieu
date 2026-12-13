package quanlychitieu.service;

import com.fasterxml.jackson.databind.node.ObjectNode;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import vn.payos.PayOS;
import vn.payos.model.v2.paymentRequests.CreatePaymentLinkRequest;
import vn.payos.model.v2.paymentRequests.CreatePaymentLinkResponse;
import vn.payos.model.webhooks.WebhookData;
import quanlychitieu.dto.GroupPaymentDtos.CreatePaymentRequest;
import quanlychitieu.dto.GroupPaymentDtos.PaymentQrResponse;
import quanlychitieu.dto.GroupPaymentDtos.PaymentStatusResponse;
import quanlychitieu.entity.*;
import quanlychitieu.enums.*;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.*;

@Service
@RequiredArgsConstructor
public class GroupPaymentService {
    private final PayOS payOS;
    private final FinanceGroupRepository groups;
    private final GroupMemberRepository members;
    private final GroupPaymentRepository payments;
    private final WalletRepository wallets;
    private final TransactionRepository transactions;
    @Value("${app.payos.return-url}") private String returnUrl;
    @Value("${app.payos.cancel-url}") private String cancelUrl;

    @Transactional
    public PaymentQrResponse createPayment(Long userId, Long groupId, CreatePaymentRequest request) {
        GroupMember member = members.findByIdGroupIdAndIdUserId(groupId, userId)
                .filter(m -> m.getStatus() == GroupMemberStatus.ACTIVE)
                .orElseThrow(() -> ApiException.forbidden("Bạn không thuộc quỹ nhóm này"));
        if (request == null || request.amount() == null || request.amount().compareTo(BigDecimal.valueOf(1000)) < 0) {
            throw ApiException.badRequest("Số tiền đóng góp tối thiểu là 1.000 VND");
        }
        FinanceGroup group = groups.findById(groupId).orElseThrow(() -> ApiException.notFound("Không tìm thấy quỹ nhóm"));
        long orderCode = System.currentTimeMillis();
        String description = request.description() == null || request.description().isBlank()
                ? "Gop quy " + groupId + " " + UUID.randomUUID().toString().substring(0, 6) : request.description().trim();
        GroupPayment payment = payments.save(GroupPayment.builder().group(group).contributor(member.getUser())
                .orderCode(orderCode).amount(request.amount()).description(description).status(GroupPaymentStatus.PENDING).build());
        CreatePaymentLinkRequest payosRequest = CreatePaymentLinkRequest.builder().orderCode(orderCode)
                .amount(request.amount().longValueExact()).description(description.length() > 25 ? description.substring(0, 25) : description)
                .cancelUrl(cancelUrl).returnUrl(returnUrl).build();
        try {
            CreatePaymentLinkResponse response = payOS.paymentRequests().create(payosRequest);
            payment.setPaymentLinkId(response.getPaymentLinkId());
            payment.setCheckoutUrl(response.getCheckoutUrl());
            payment.setQrCode(response.getQrCode());
            payments.save(payment);
            return new PaymentQrResponse(payment.getPaymentId(), orderCode, payment.getAmount(), payment.getStatus().name(),
                    response.getCheckoutUrl(), response.getQrCode(), payment.getCreatedAt());
        } catch (Exception ex) {
            payment.setStatus(GroupPaymentStatus.FAILED);
            payments.save(payment);
            throw ApiException.badRequest("Không tạo được mã QR PayOS: " + ex.getMessage());
        }
    }

    @Transactional(readOnly = true)
    public PaymentStatusResponse getStatus(Long userId, Long groupId, Long paymentId) {
        GroupPayment p = payments.findById(paymentId).orElseThrow(() -> ApiException.notFound("Không tìm thấy phiên thanh toán"));
        if (!p.getGroup().getGroupId().equals(groupId) || members.findByIdGroupIdAndIdUserId(groupId, userId)
                .filter(m -> m.getStatus() == GroupMemberStatus.ACTIVE).isEmpty()) {
            throw ApiException.forbidden("Bạn không có quyền xem phiên thanh toán này");
        }
        return new PaymentStatusResponse(p.getPaymentId(), p.getOrderCode(), p.getAmount(), p.getStatus().name(), p.getPaidAt());
    }

    @Transactional
    public void handleWebhook(ObjectNode body) {
        WebhookData webhook = payOS.webhooks().verify(body);
        // PayOS sends a signed sample webhook when the merchant configures a
        // webhook URL. Its orderCode is not one of our locally-created
        // payments; acknowledge it so PayOS can finish endpoint verification.
        GroupPayment payment = payments.findByOrderCode(webhook.getOrderCode()).orElse(null);
        if (payment == null) return;
        if (payment.getStatus() == GroupPaymentStatus.PAID) return;
        if (webhook.getAmount() != payment.getAmount().longValueExact()) throw ApiException.badRequest("Số tiền webhook không khớp");
        if (!"00".equals(webhook.getCode())) {
            payment.setStatus(GroupPaymentStatus.FAILED);
            payments.save(payment);
            return;
        }
        Wallet groupWallet = payment.getGroup().getWallet();
        if (groupWallet == null || groupWallet.getStatus() != WalletStatus.ACTIVE) throw ApiException.badRequest("Ví nhóm không khả dụng");
        groupWallet.setBalance(groupWallet.getBalance().add(payment.getAmount()));
        wallets.save(groupWallet);
        transactions.save(Transaction.builder().transactionCode("PAYOS-" + payment.getOrderCode())
                .transactionType(TransactionType.GROUP_CONTRIBUTION).status(TransactionStatus.SUCCESS)
                .destinationWallet(groupWallet).createdBy(payment.getContributor()).amount(payment.getAmount())
                .description("Nạp quỹ nhóm qua PayOS").source(TransactionSource.PAYOS).metadata(body.toString()).build());
        payment.setStatus(GroupPaymentStatus.PAID);
        payment.setPaidAt(LocalDateTime.now());
        payment.setWebhookPayload(body.toString());
        payments.save(payment);
    }
}
