package quanlychitieu.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

import quanlychitieu.entity.AllocationLog;
import quanlychitieu.entity.AllocationRule;
import quanlychitieu.entity.AllocationRuleItem;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.AllocationLogStatus;
import quanlychitieu.enums.WalletType;

public final class AllocationDtos {

    private AllocationDtos() {
    }

    public record AllocationRuleItemRequest(
            Long targetWalletId,
            BigDecimal percentage
    ) {
    }

    public record UpsertAllocationRuleRequest(
            String ruleName,
            Long sourceWalletId,
            Boolean isActive,
            List<AllocationRuleItemRequest> items
    ) {
    }

    public record ToggleAllocationRuleRequest(Boolean isActive) {
    }

    public record AllocationRuleItemDto(
            Long itemId,
            Long targetWalletId,
            String targetWalletName,
            WalletType targetWalletType,
            BigDecimal targetBalance,
            BigDecimal percentage
    ) {
        public static AllocationRuleItemDto from(AllocationRuleItem item) {
            Wallet target = item.getTargetWallet();
            return new AllocationRuleItemDto(
                    item.getItemId(),
                    target != null ? target.getWalletId() : null,
                    target != null ? target.getWalletName() : null,
                    target != null ? target.getWalletType() : null,
                    target != null ? target.getBalance() : BigDecimal.ZERO,
                    item.getPercentage()
            );
        }
    }

    public record AllocationRuleDto(
            Long ruleId,
            String ruleName,
            Long sourceWalletId,
            String sourceWalletName,
            boolean isActive,
            BigDecimal totalPercentage,
            List<AllocationRuleItemDto> items,
            LocalDateTime createdAt,
            LocalDateTime updatedAt
    ) {
        public static AllocationRuleDto from(AllocationRule rule) {
            List<AllocationRuleItemDto> itemDtos = rule.getItems() == null
                    ? List.of()
                    : rule.getItems().stream().map(AllocationRuleItemDto::from).toList();
            BigDecimal total = itemDtos.stream()
                    .map(AllocationRuleItemDto::percentage)
                    .reduce(BigDecimal.ZERO, BigDecimal::add);
            Wallet source = rule.getSourceWallet();
            return new AllocationRuleDto(
                    rule.getRuleId(),
                    rule.getRuleName(),
                    source != null ? source.getWalletId() : null,
                    source != null ? source.getWalletName() : "Mọi ví nhận thu nhập",
                    Boolean.TRUE.equals(rule.getIsActive()),
                    total,
                    itemDtos,
                    rule.getCreatedAt(),
                    rule.getUpdatedAt()
            );
        }
    }

    public record AllocationLogDto(
            Long logId,
            Long ruleId,
            String ruleName,
            Long sourceTransactionId,
            Long generatedTransactionId,
            Long sourceWalletId,
            String sourceWalletName,
            Long targetWalletId,
            String targetWalletName,
            BigDecimal percentage,
            BigDecimal allocatedAmount,
            AllocationLogStatus status,
            LocalDateTime createdAt,
            LocalDateTime reversedAt
    ) {
        public static AllocationLogDto from(AllocationLog log) {
            return new AllocationLogDto(
                    log.getLogId(),
                    log.getRule() != null ? log.getRule().getRuleId() : null,
                    log.getRule() != null ? log.getRule().getRuleName() : "Quy tắc đã xóa",
                    log.getSourceTransaction() != null ? log.getSourceTransaction().getTransactionId() : null,
                    log.getGeneratedTransaction() != null ? log.getGeneratedTransaction().getTransactionId() : null,
                    log.getSourceWallet() != null ? log.getSourceWallet().getWalletId() : null,
                    log.getSourceWallet() != null ? log.getSourceWallet().getWalletName() : null,
                    log.getTargetWallet() != null ? log.getTargetWallet().getWalletId() : null,
                    log.getTargetWallet() != null ? log.getTargetWallet().getWalletName() : null,
                    log.getPercentage(),
                    log.getAllocatedAmount(),
                    log.getStatus(),
                    log.getCreatedAt(),
                    log.getReversedAt()
            );
        }
    }

    public record TargetFundOptionDto(
            Long walletId,
            String walletName,
            WalletType walletType,
            BigDecimal balance,
            String currency
    ) {
        public static TargetFundOptionDto from(Wallet wallet) {
            return new TargetFundOptionDto(
                    wallet.getWalletId(),
                    wallet.getWalletName(),
                    wallet.getWalletType(),
                    wallet.getBalance(),
                    wallet.getCurrency()
            );
        }
    }
}
