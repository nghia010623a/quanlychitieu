package quanlychitieu.controller;

import com.fasterxml.jackson.databind.node.ObjectNode;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import quanlychitieu.dto.GroupPaymentDtos.*;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.GroupPaymentService;

@RestController
@RequiredArgsConstructor
public class PayosController {
    private final GroupPaymentService groupPaymentService;

    @PostMapping("/api/groups/{groupId}/payments/payos")
    public ResponseEntity<PaymentQrResponse> createPayment(@PathVariable Long groupId,
            @RequestBody CreatePaymentRequest request) {
        return ResponseEntity.ok(groupPaymentService.createPayment(SecurityUtils.requireCurrentUserId(), groupId, request));
    }

    @GetMapping("/api/groups/{groupId}/payments/{paymentId}")
    public ResponseEntity<PaymentStatusResponse> getPaymentStatus(@PathVariable Long groupId, @PathVariable Long paymentId) {
        return ResponseEntity.ok(groupPaymentService.getStatus(SecurityUtils.requireCurrentUserId(), groupId, paymentId));
    }

    @PostMapping("/api/payments/payos/webhook")
    public ResponseEntity<String> webhook(@RequestBody ObjectNode body) {
        groupPaymentService.handleWebhook(body);
        return ResponseEntity.ok("OK");
    }
}
