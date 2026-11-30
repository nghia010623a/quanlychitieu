package quanlychitieu.service;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.List;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import quanlychitieu.dto.TransactionDtos.TransactionDto;
import quanlychitieu.dto.WalletDtos.CreateWalletRequest;
import quanlychitieu.dto.WalletDtos.DashboardResponse;
import quanlychitieu.dto.WalletDtos.UpdateWalletRequest;
import quanlychitieu.dto.WalletDtos.WalletDetailResponse;
import quanlychitieu.dto.WalletDtos.WalletDto;
import quanlychitieu.dto.WalletDtos.WalletListResponse;
import quanlychitieu.entity.Transaction;
import quanlychitieu.entity.User;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.TransactionStatus;
import quanlychitieu.enums.TransactionType;
import quanlychitieu.enums.WalletStatus;
import quanlychitieu.enums.WalletType;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.TransactionRepository;
import quanlychitieu.repository.UserRepository;
import quanlychitieu.repository.WalletRepository;

@Service
public class WalletService {

    private static final int MAX_WALLET_NAME_LENGTH = 50;

    private final WalletRepository walletRepository;
    private final TransactionRepository transactionRepository;
    private final UserRepository userRepo;

    public WalletService(
            WalletRepository walletRepository,
            TransactionRepository transactionRepository,
            UserRepository userRepo
    ) {
        this.walletRepository = walletRepository;
        this.transactionRepository = transactionRepository;
        this.userRepo = userRepo;
    }

    @Transactional(readOnly = true)
    public DashboardResponse getDashboard(Long userId) {
        List<Wallet> wallets = walletRepository
                .findByUserUserIdAndWalletTypeAndStatusOrderByCreatedAtAsc(
                        userId,
                        WalletType.PERSONAL,
                        WalletStatus.ACTIVE
                );

        BigDecimal totalBalance = wallets.stream()
                .map(Wallet::getBalance)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        List<Transaction> allTransactions = transactionRepository
                .findAllByUserIdAndStatus(userId, TransactionStatus.SUCCESS);

        LocalDate now = LocalDate.now();
        LocalDateTime monthStart = now.withDayOfMonth(1).atStartOfDay();
        LocalDateTime monthEnd = now.withDayOfMonth(now.lengthOfMonth()).atTime(LocalTime.MAX);

        BigDecimal monthlyIncome = BigDecimal.ZERO;
        BigDecimal monthlyExpense = BigDecimal.ZERO;
        for (Transaction tx : allTransactions) {
            if (!tx.getTransactionTime().isBefore(monthStart) && !tx.getTransactionTime().isAfter(monthEnd)) {
                if (isIncomeType(tx.getTransactionType())) {
                    monthlyIncome = monthlyIncome.add(tx.getAmount());
                } else if (isExpenseType(tx.getTransactionType())) {
                    monthlyExpense = monthlyExpense.add(tx.getAmount());
                }
            }
        }

        List<WalletDto> walletDtos = wallets.stream().map(WalletDto::from).toList();
        List<TransactionDto> recentDtos = allTransactions.stream()
                .limit(5)
                .map(TransactionDto::from)
                .toList();

        return new DashboardResponse(
                totalBalance,
                "VND",
                monthlyIncome,
                monthlyExpense,
                walletDtos,
                recentDtos
        );
    }

    @Transactional(readOnly = true)
    public WalletListResponse getWallets(Long userId) {
        List<Wallet> wallets = walletRepository
                .findByUserUserIdAndWalletTypeAndStatusOrderByCreatedAtAsc(
                        userId,
                        WalletType.PERSONAL,
                        WalletStatus.ACTIVE
                );
        BigDecimal totalBalance = wallets.stream()
                .map(Wallet::getBalance)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        return new WalletListResponse(
                totalBalance,
                "VND",
                wallets.stream().map(WalletDto::from).toList()
        );
    }

    @Transactional(readOnly = true)
    public WalletDetailResponse getWalletDetail(
            Long userId,
            Long walletId,
            TransactionType type,
            Integer month,
            Integer year
    ) {
        Wallet wallet = requireOwnedActiveWallet(userId, walletId);

        LocalDateTime startTime = null;
        LocalDateTime endTime = null;
        if (month != null || year != null) {
            if (month == null || year == null || month < 1 || month > 12 || year < 1900 || year > 2100) {
                throw ApiException.badRequest("Tháng hoặc năm lọc không hợp lệ");
            }
            LocalDate firstDay = LocalDate.of(year, month, 1);
            startTime = firstDay.atStartOfDay();
            endTime = firstDay.withDayOfMonth(firstDay.lengthOfMonth()).atTime(LocalTime.MAX);
        }

        List<Transaction> walletTransactions = transactionRepository.findByUserIdAndWalletId(
                userId,
                walletId,
                TransactionStatus.SUCCESS,
                startTime,
                endTime
        );

        BigDecimal monthlyIncome = BigDecimal.ZERO;
        BigDecimal monthlyExpense = BigDecimal.ZERO;
        for (Transaction tx : walletTransactions) {
            if (isIncomeType(tx.getTransactionType())) {
                monthlyIncome = monthlyIncome.add(tx.getAmount());
            } else if (isExpenseType(tx.getTransactionType())) {
                monthlyExpense = monthlyExpense.add(tx.getAmount());
            }
        }

        List<TransactionDto> filteredDtos = walletTransactions.stream()
                .filter(tx -> type == null || tx.getTransactionType() == type)
                .map(TransactionDto::from)
                .toList();

        return new WalletDetailResponse(
                WalletDto.from(wallet),
                monthlyIncome,
                monthlyExpense,
                filteredDtos
        );
    }

    @Transactional
    public WalletDto createWallet(Long userId, CreateWalletRequest request) {
        if (request == null || request.walletName() == null || request.walletName().isBlank()) {
            throw ApiException.badRequest("Tên ví không được để trống");
        }
        String cleanName = request.walletName().trim();
        if (cleanName.length() > MAX_WALLET_NAME_LENGTH) {
            throw ApiException.badRequest("Tên ví tối đa 50 ký tự");
        }

        BigDecimal initialBalance = request.initialBalance() != null
                ? request.initialBalance()
                : BigDecimal.ZERO;
        if (initialBalance.compareTo(BigDecimal.ZERO) < 0) {
            throw ApiException.badRequest("Số dư ban đầu phải lớn hơn hoặc bằng 0");
        }

        String currency = (request.currency() != null && !request.currency().isBlank())
                ? request.currency().trim().toUpperCase()
                : "VND";

        User owner = userRepo.findById(userId)
                .orElseThrow(() -> ApiException.unauthorized("Không tìm thấy người dùng"));

        Wallet wallet = Wallet.builder()
                .walletType(WalletType.PERSONAL)
                .user(owner)
                .walletName(cleanName)
                .balance(initialBalance)
                .currency(currency)
                .status(WalletStatus.ACTIVE)
                .build();

        return WalletDto.from(walletRepository.save(wallet));
    }

    @Transactional
    public WalletDto updateWallet(Long userId, Long walletId, UpdateWalletRequest request) {
        Wallet wallet = requireOwnedActiveWallet(userId, walletId);

        if (request == null || request.walletName() == null || request.walletName().isBlank()) {
            throw ApiException.badRequest("Tên ví không được để trống");
        }
        String cleanName = request.walletName().trim();
        if (cleanName.length() > MAX_WALLET_NAME_LENGTH) {
            throw ApiException.badRequest("Tên ví tối đa 50 ký tự");
        }

        wallet.setWalletName(cleanName);
        return WalletDto.from(walletRepository.save(wallet));
    }

    @Transactional
    public void deleteWallet(Long userId, Long walletId) {
        Wallet wallet = requireOwnedActiveWallet(userId, walletId);
        wallet.setStatus(WalletStatus.CLOSED);
        walletRepository.save(wallet);
    }

    public Wallet requireOwnedActiveWallet(Long userId, Long walletId) {
        Wallet wallet = walletRepository.findById(walletId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy ví"));

        if (wallet.getUser() == null || !wallet.getUser().getUserId().equals(userId)) {
            throw ApiException.forbidden("Bạn không có quyền truy cập ví này");
        }
        if (wallet.getStatus() != WalletStatus.ACTIVE) {
            throw ApiException.notFound("Ví không còn hoạt động");
        }
        return wallet;
    }

    private boolean isIncomeType(TransactionType type) {
        return type == TransactionType.INCOME || type == TransactionType.DEPOSIT;
    }

    private boolean isExpenseType(TransactionType type) {
        return type == TransactionType.EXPENSE
                || type == TransactionType.WITHDRAW
                || type == TransactionType.GROUP_CONTRIBUTION;
    }
}
