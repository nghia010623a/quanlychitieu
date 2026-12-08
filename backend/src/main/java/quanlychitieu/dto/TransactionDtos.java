package quanlychitieu.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

import quanlychitieu.entity.Category;
import quanlychitieu.entity.Transaction;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.CategoryType;
import quanlychitieu.enums.TransactionSource;
import quanlychitieu.enums.TransactionStatus;
import quanlychitieu.enums.TransactionType;

public final class TransactionDtos {

    private static final String DESCRIPTION_SEPARATOR = " | ";

    private TransactionDtos() {
    }

    public static String encodeDescription(String title, String note, String rawDescription) {
        String cleanTitle = title == null ? "" : title.trim();
        String cleanNote = note == null ? "" : note.trim();
        if (!cleanTitle.isEmpty() && !cleanNote.isEmpty()) {
            String combined = cleanTitle + DESCRIPTION_SEPARATOR + cleanNote;
            return combined.length() > 500 ? combined.substring(0, 500) : combined;
        }
        if (!cleanTitle.isEmpty()) {
            return cleanTitle.length() > 500 ? cleanTitle.substring(0, 500) : cleanTitle;
        }
        if (!cleanNote.isEmpty()) {
            return cleanNote.length() > 500 ? cleanNote.substring(0, 500) : cleanNote;
        }
        if (rawDescription != null && !rawDescription.isBlank()) {
            String cleanRaw = rawDescription.trim();
            return cleanRaw.length() > 500 ? cleanRaw.substring(0, 500) : cleanRaw;
        }
        return null;
    }

    public record TransactionDto(
            Long transactionId,
            String transactionCode,
            TransactionType transactionType,
            TransactionStatus status,
            BigDecimal amount,
            String title,
            String note,
            String description,
            LocalDateTime transactionTime,
            LocalDateTime createdAt,
            Long walletId,
            String walletName,
            Long categoryId,
            String categoryName,
            CategoryType categoryType,
            String receiptImageUrl,
            TransactionSource source,
            String metadata
    ) {
        public static TransactionDto from(Transaction tx) {
            Wallet wallet = tx.getTransactionType() == TransactionType.INCOME
                    || tx.getTransactionType() == TransactionType.DEPOSIT
                    ? (tx.getDestinationWallet() != null ? tx.getDestinationWallet() : tx.getSourceWallet())
                    : (tx.getSourceWallet() != null ? tx.getSourceWallet() : tx.getDestinationWallet());

            Category cat = tx.getCategory();
            String rawDesc = tx.getDescription() == null ? "" : tx.getDescription().trim();
            String parsedTitle = rawDesc;
            String parsedNote = "";
            int sepIdx = rawDesc.indexOf(DESCRIPTION_SEPARATOR);
            if (sepIdx >= 0) {
                parsedTitle = rawDesc.substring(0, sepIdx).trim();
                parsedNote = rawDesc.substring(sepIdx + DESCRIPTION_SEPARATOR.length()).trim();
            }
            if (parsedTitle.isEmpty()) {
                parsedTitle = cat != null ? cat.getCategoryName() : tx.getTransactionType().name();
            }

            return new TransactionDto(
                    tx.getTransactionId(),
                    tx.getTransactionCode(),
                    tx.getTransactionType(),
                    tx.getStatus(),
                    tx.getAmount(),
                    parsedTitle,
                    parsedNote,
                    rawDesc,
                    tx.getTransactionTime(),
                    tx.getCreatedAt(),
                    wallet != null ? wallet.getWalletId() : null,
                    wallet != null ? wallet.getWalletName() : null,
                    cat != null ? cat.getCategoryId() : null,
                    cat != null ? cat.getCategoryName() : null,
                    cat != null ? cat.getCategoryType() : null,
                    tx.getReceiptImageUrl(),
                    tx.getSource() != null ? tx.getSource() : TransactionSource.MANUAL,
                    tx.getMetadata()
            );
        }
    }

    public record TransactionListResponse(
            BigDecimal totalIncome,
            BigDecimal totalExpense,
            List<TransactionDto> transactions
    ) {
    }

    public record CreateTransactionRequest(
            TransactionType transactionType,
            Long walletId,
            Long categoryId,
            BigDecimal amount,
            String title,
            String note,
            String description,
            LocalDateTime transactionTime,
            String receiptImageUrl,
            TransactionSource source,
            String metadata
    ) {
        public CreateTransactionRequest(
                TransactionType transactionType,
                Long walletId,
                Long categoryId,
                BigDecimal amount,
                String title,
                String note,
                String description,
                LocalDateTime transactionTime
        ) {
            this(
                    transactionType,
                    walletId,
                    categoryId,
                    amount,
                    title,
                    note,
                    description,
                    transactionTime,
                    null,
                    TransactionSource.MANUAL,
                    null
            );
        }
    }

    public record UpdateTransactionRequest(
            TransactionType transactionType,
            Long walletId,
            Long categoryId,
            BigDecimal amount,
            String title,
            String note,
            String description,
            LocalDateTime transactionTime
    ) {
    }
}
