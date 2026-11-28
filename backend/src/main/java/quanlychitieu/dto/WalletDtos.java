package quanlychitieu.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

import quanlychitieu.dto.TransactionDtos.TransactionDto;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.WalletStatus;
import quanlychitieu.enums.WalletType;

public final class WalletDtos {

    private WalletDtos() {
    }

    public record WalletDto(
            Long walletId,
            WalletType walletType,
            String walletName,
            BigDecimal balance,
            String currency,
            WalletStatus status,
            LocalDateTime createdAt
    ) {
        public static WalletDto from(Wallet wallet) {
            return new WalletDto(
                    wallet.getWalletId(),
                    wallet.getWalletType(),
                    wallet.getWalletName(),
                    wallet.getBalance(),
                    wallet.getCurrency(),
                    wallet.getStatus(),
                    wallet.getCreatedAt()
            );
        }
    }

    public record WalletListResponse(
            BigDecimal totalBalance,
            String currency,
            List<WalletDto> wallets
    ) {
    }

    public record WalletDetailResponse(
            WalletDto wallet,
            BigDecimal monthlyIncome,
            BigDecimal monthlyExpense,
            List<TransactionDto> transactions
    ) {
    }

    public record CreateWalletRequest(
            String walletName,
            BigDecimal initialBalance,
            String currency
    ) {
    }

    public record UpdateWalletRequest(
            String walletName
    ) {
    }

    public record DashboardResponse(
            BigDecimal totalBalance,
            String currency,
            BigDecimal monthlyIncome,
            BigDecimal monthlyExpense,
            List<WalletDto> wallets,
            List<TransactionDto> recentTransactions
    ) {
    }
}
