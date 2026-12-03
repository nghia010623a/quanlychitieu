package quanlychitieu.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

import quanlychitieu.dto.TransactionDtos.CreateTransactionRequest;
import quanlychitieu.dto.TransactionDtos.TransactionDto;
import quanlychitieu.enums.TransactionSource;
import quanlychitieu.enums.TransactionType;

public final class AiDtos {

    private AiDtos() {
    }

    public record NlpParseRequest(String text) {
    }

    public record ReceiptBase64Request(
            String imageBase64,
            String mimeType,
            String fileName
    ) {
    }

    public record ParsedTransactionDraft(
            TransactionType transactionType,
            BigDecimal amount,
            String title,
            String note,
            Long walletId,
            String walletName,
            Long categoryId,
            String categoryName,
            LocalDateTime transactionTime,
            TransactionSource source,
            String receiptImageUrl,
            String metadata,
            Double confidence
    ) {
    }

    public record NlpParseResponse(
            String originalText,
            List<ParsedTransactionDraft> drafts,
            String warning
    ) {
    }

    public record ReceiptLineItemDto(
            String name,
            Integer quantity,
            BigDecimal amount
    ) {
    }

    public record ReceiptOcrResponse(
            String merchantName,
            BigDecimal totalAmount,
            LocalDateTime transactionDate,
            String receiptImageUrl,
            List<ReceiptLineItemDto> items,
            ParsedTransactionDraft draft,
            String warning
    ) {
    }

    public record BatchConfirmTransactionsRequest(
            List<CreateTransactionRequest> transactions
    ) {
    }

    public record BatchConfirmTransactionsResponse(
            int createdCount,
            List<TransactionDto> transactions
    ) {
    }
}
