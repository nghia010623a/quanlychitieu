package quanlychitieu.controller;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import quanlychitieu.dto.AiDtos.BatchConfirmTransactionsRequest;
import quanlychitieu.dto.AiDtos.BatchConfirmTransactionsResponse;
import quanlychitieu.dto.AiDtos.NlpParseRequest;
import quanlychitieu.dto.AiDtos.NlpParseResponse;
import quanlychitieu.dto.AiDtos.ReceiptBase64Request;
import quanlychitieu.dto.AiDtos.ReceiptOcrResponse;
import quanlychitieu.exception.ApiException;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.AiTransactionService;
import quanlychitieu.service.TransactionService;

@RestController
@RequestMapping("/api/ai/transactions")
public class AiTransactionController {

    private final AiTransactionService aiTransactionService;
    private final TransactionService transactionService;

    public AiTransactionController(
            AiTransactionService aiTransactionService,
            TransactionService transactionService
    ) {
        this.aiTransactionService = aiTransactionService;
        this.transactionService = transactionService;
    }

    @PostMapping("/parse-text")
    public ResponseEntity<NlpParseResponse> parseText(@RequestBody NlpParseRequest request) {
        Long userId = SecurityUtils.requireCurrentUserId();
        String text = request == null ? null : request.text();
        return ResponseEntity.ok(aiTransactionService.parseNaturalLanguage(userId, text));
    }

    @PostMapping(value = "/parse-receipt", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<ReceiptOcrResponse> parseReceiptMultipart(
            @RequestParam("file") MultipartFile file
    ) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(aiTransactionService.extractReceipt(userId, file));
    }

    @PostMapping(value = "/parse-receipt-base64", consumes = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<ReceiptOcrResponse> parseReceiptBase64(
            @RequestBody ReceiptBase64Request request
    ) {
        Long userId = SecurityUtils.requireCurrentUserId();
        if (request == null) {
            throw ApiException.badRequest("Thiếu dữ liệu ảnh hóa đơn");
        }
        return ResponseEntity.ok(aiTransactionService.extractReceiptBase64(
                userId,
                request.imageBase64(),
                request.mimeType(),
                request.fileName()
        ));
    }

    @PostMapping("/confirm-batch")
    public ResponseEntity<BatchConfirmTransactionsResponse> confirmBatch(
            @RequestBody BatchConfirmTransactionsRequest request
    ) {
        Long userId = SecurityUtils.requireCurrentUserId();
        if (request == null || request.transactions() == null || request.transactions().isEmpty()) {
            throw ApiException.badRequest("Danh sách giao dịch xác nhận không được để trống");
        }
        var created = transactionService.createBatchTransactions(userId, request.transactions());
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(new BatchConfirmTransactionsResponse(created.size(), created));
    }
}
