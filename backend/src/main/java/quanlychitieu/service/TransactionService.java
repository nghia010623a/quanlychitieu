package quanlychitieu.service;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import quanlychitieu.dto.TransactionDtos;
import quanlychitieu.dto.TransactionDtos.CreateTransactionRequest;
import quanlychitieu.dto.TransactionDtos.TransactionDto;
import quanlychitieu.dto.TransactionDtos.TransactionListResponse;
import quanlychitieu.dto.TransactionDtos.UpdateTransactionRequest;
import quanlychitieu.entity.Category;
import quanlychitieu.entity.Transaction;
import quanlychitieu.entity.User;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.CategoryType;
import quanlychitieu.enums.TransactionSource;
import quanlychitieu.enums.TransactionStatus;
import quanlychitieu.enums.TransactionType;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.TransactionRepository;
import quanlychitieu.repository.UserRepository;
import quanlychitieu.repository.WalletRepository;

@Service
public class TransactionService {

    private static final DateTimeFormatter CODE_DATE_FORMAT = DateTimeFormatter.ofPattern("yyyyMMdd");

    private final TransactionRepository transactionRepository;
    private final WalletRepository walletRepository;
    private final UserRepository userRepo;
    private final WalletService walletService;
    private final CategoryService categoryService;
    private final AllocationRuleService allocationRuleService;

    public TransactionService(
            TransactionRepository transactionRepository,
            WalletRepository walletRepository,
            UserRepository userRepo,
            WalletService walletService,
            CategoryService categoryService
    ) {
        this(transactionRepository, walletRepository, userRepo, walletService, categoryService, null);
    }

    @Autowired
    public TransactionService(
            TransactionRepository transactionRepository,
            WalletRepository walletRepository,
            UserRepository userRepo,
            WalletService walletService,
            CategoryService categoryService,
            AllocationRuleService allocationRuleService
    ) {
        this.transactionRepository = transactionRepository;
        this.walletRepository = walletRepository;
        this.userRepo = userRepo;
        this.walletService = walletService;
        this.categoryService = categoryService;
        this.allocationRuleService = allocationRuleService;
    }

    @Transactional(readOnly = true)
    public TransactionListResponse getTransactions(
            Long userId,
            TransactionType type,
            Long categoryId,
            Long walletId,
            LocalDate startDate,
            LocalDate endDate,
            BigDecimal minAmount,
            BigDecimal maxAmount,
            String keyword
    ) {
        List<Transaction> all = transactionRepository.findAllByUserIdAndStatus(
                userId,
                TransactionStatus.SUCCESS
        );

        LocalDateTime startTime = startDate != null ? startDate.atStartOfDay() : null;
        LocalDateTime endTime = endDate != null ? endDate.atTime(LocalTime.MAX) : null;
        String cleanKeyword = keyword != null ? keyword.trim().toLowerCase(Locale.ROOT) : "";

        List<Transaction> filtered = all.stream()
                .filter(tx -> type == null || tx.getTransactionType() == type)
                .filter(tx -> categoryId == null
                        || (tx.getCategory() != null && tx.getCategory().getCategoryId().equals(categoryId)))
                .filter(tx -> walletId == null
                        || (tx.getSourceWallet() != null && tx.getSourceWallet().getWalletId().equals(walletId))
                        || (tx.getDestinationWallet() != null && tx.getDestinationWallet().getWalletId().equals(walletId)))
                .filter(tx -> startTime == null || !tx.getTransactionTime().isBefore(startTime))
                .filter(tx -> endTime == null || !tx.getTransactionTime().isAfter(endTime))
                .filter(tx -> minAmount == null || tx.getAmount().compareTo(minAmount) >= 0)
                .filter(tx -> maxAmount == null || tx.getAmount().compareTo(maxAmount) <= 0)
                .filter(tx -> cleanKeyword.isEmpty() || matchesKeyword(tx, cleanKeyword))
                .toList();

        BigDecimal totalIncome = BigDecimal.ZERO;
        BigDecimal totalExpense = BigDecimal.ZERO;
        for (Transaction tx : filtered) {
            if (isIncome(tx.getTransactionType())) {
                totalIncome = totalIncome.add(tx.getAmount());
            } else if (isExpense(tx.getTransactionType())) {
                totalExpense = totalExpense.add(tx.getAmount());
            }
        }

        return new TransactionListResponse(
                totalIncome,
                totalExpense,
                filtered.stream().map(TransactionDto::from).toList()
        );
    }

    @Transactional(readOnly = true)
    public TransactionDto getTransactionDetail(Long userId, Long transactionId) {
        Transaction tx = requireOwnedTransaction(userId, transactionId);
        return TransactionDto.from(tx);
    }

    @Transactional
    public TransactionDto createTransaction(Long userId, CreateTransactionRequest request) {
        if (request == null) {
            throw ApiException.badRequest("Thiếu thông tin giao dịch");
        }
        TransactionType type = request.transactionType();
        if (type != TransactionType.INCOME && type != TransactionType.EXPENSE) {
            throw ApiException.badRequest("Loại giao dịch chỉ hỗ trợ INCOME hoặc EXPENSE");
        }
        if (request.amount() == null || request.amount().compareTo(BigDecimal.ZERO) <= 0) {
            throw ApiException.badRequest("Số tiền giao dịch phải lớn hơn 0");
        }
        if (request.walletId() == null) {
            throw ApiException.badRequest("Vui lòng chọn ví cho giao dịch");
        }

        Wallet wallet = walletService.requireOwnedActiveWallet(userId, request.walletId());
        Category category = resolveAndValidateCategory(userId, request.categoryId(), type);
        User creator = userRepo.findById(userId)
                .orElseThrow(() -> ApiException.unauthorized("Không tìm thấy người dùng"));

        if (type == TransactionType.EXPENSE) {
            if (wallet.getBalance().compareTo(request.amount()) < 0) {
                throw ApiException.badRequest("Số dư ví không đủ để thực hiện chi tiêu");
            }
            wallet.setBalance(wallet.getBalance().subtract(request.amount()));
        } else {
            wallet.setBalance(wallet.getBalance().add(request.amount()));
        }
        walletRepository.save(wallet);

        LocalDateTime txTime = request.transactionTime() != null
                ? request.transactionTime()
                : LocalDateTime.now();

        Transaction transaction = Transaction.builder()
                .transactionCode(generateTransactionCode(txTime))
                .transactionType(type)
                .status(TransactionStatus.SUCCESS)
                .sourceWallet(type == TransactionType.EXPENSE ? wallet : null)
                .destinationWallet(type == TransactionType.INCOME ? wallet : null)
                .category(category)
                .createdBy(creator)
                .amount(request.amount())
                .description(TransactionDtos.encodeDescription(
                        request.title(),
                        request.note(),
                        request.description()
                ))
                .receiptImageUrl(cleanOptional(request.receiptImageUrl(), 500))
                .source(request.source() != null ? request.source() : TransactionSource.MANUAL)
                .metadata(cleanOptional(request.metadata(), 4000))
                .transactionTime(txTime)
                .build();

        Transaction saved = transactionRepository.save(transaction);

        if (type == TransactionType.INCOME && allocationRuleService != null) {
            allocationRuleService.applyRulesForIncome(creator, saved, wallet);
        }

        return TransactionDto.from(saved);
    }

    @Transactional
    public List<TransactionDto> createBatchTransactions(Long userId, List<CreateTransactionRequest> requests) {
        if (requests == null || requests.isEmpty()) {
            throw ApiException.badRequest("Danh sách giao dịch không được để trống");
        }
        if (requests.size() > 50) {
            throw ApiException.badRequest("Chỉ hỗ trợ lưu tối đa 50 giao dịch trong một lần xác nhận");
        }
        List<TransactionDto> results = new ArrayList<>(requests.size());
        for (CreateTransactionRequest req : requests) {
            results.add(createTransaction(userId, req));
        }
        return results;
    }

    @Transactional
    public TransactionDto updateTransaction(
            Long userId,
            Long transactionId,
            UpdateTransactionRequest request
    ) {
        if (request == null) {
            throw ApiException.badRequest("Thiếu thông tin cập nhật giao dịch");
        }
        Transaction tx = requireOwnedTransaction(userId, transactionId);
        if (tx.getSource() == TransactionSource.AUTO_RULE) {
            throw ApiException.badRequest("Không thể chỉnh sửa trực tiếp giao dịch phân bổ tự động");
        }
        if (tx.getStatus() != TransactionStatus.SUCCESS) {
            throw ApiException.badRequest("Chỉ có thể chỉnh sửa giao dịch đang ở trạng thái thành công");
        }
        if (tx.getTransactionType() != TransactionType.INCOME
                && tx.getTransactionType() != TransactionType.EXPENSE) {
            throw ApiException.badRequest("Không hỗ trợ chỉnh sửa loại giao dịch này");
        }

        TransactionType newType = request.transactionType() != null
                ? request.transactionType()
                : tx.getTransactionType();
        if (newType != TransactionType.INCOME && newType != TransactionType.EXPENSE) {
            throw ApiException.badRequest("Loại giao dịch chỉ hỗ trợ INCOME hoặc EXPENSE");
        }

        BigDecimal newAmount = request.amount() != null ? request.amount() : tx.getAmount();
        if (newAmount.compareTo(BigDecimal.ZERO) <= 0) {
            throw ApiException.badRequest("Số tiền giao dịch phải lớn hơn 0");
        }

        // 1. Reverse old balance effect on old wallet
        Wallet oldWallet = tx.getTransactionType() == TransactionType.EXPENSE
                ? tx.getSourceWallet()
                : tx.getDestinationWallet();
        if (oldWallet != null) {
            if (tx.getTransactionType() == TransactionType.EXPENSE) {
                oldWallet.setBalance(oldWallet.getBalance().add(tx.getAmount()));
            } else {
                oldWallet.setBalance(oldWallet.getBalance().subtract(tx.getAmount()));
            }
            walletRepository.save(oldWallet);
        }

        // 2. Determine target wallet and apply new balance effect
        Long targetWalletId = request.walletId() != null
                ? request.walletId()
                : (oldWallet != null ? oldWallet.getWalletId() : null);
        if (targetWalletId == null) {
            throw ApiException.badRequest("Thiếu ví cho giao dịch");
        }
        Wallet newWallet = walletService.requireOwnedActiveWallet(userId, targetWalletId);

        if (newType == TransactionType.EXPENSE) {
            if (newWallet.getBalance().compareTo(newAmount) < 0) {
                throw ApiException.badRequest("Số dư ví không đủ để thực hiện chi tiêu");
            }
            newWallet.setBalance(newWallet.getBalance().subtract(newAmount));
        } else {
            newWallet.setBalance(newWallet.getBalance().add(newAmount));
        }
        walletRepository.save(newWallet);

        Category newCategory = request.categoryId() != null
                ? resolveAndValidateCategory(userId, request.categoryId(), newType)
                : tx.getCategory();
        if (newCategory != null && !matchesCategoryType(newCategory, newType)) {
            throw ApiException.badRequest("Danh mục không khớp với loại giao dịch");
        }

        tx.setTransactionType(newType);
        tx.setAmount(newAmount);
        tx.setSourceWallet(newType == TransactionType.EXPENSE ? newWallet : null);
        tx.setDestinationWallet(newType == TransactionType.INCOME ? newWallet : null);
        tx.setCategory(newCategory);
        if (request.transactionTime() != null) {
            tx.setTransactionTime(request.transactionTime());
        }
        if (request.title() != null || request.note() != null || request.description() != null) {
            tx.setDescription(TransactionDtos.encodeDescription(
                    request.title(),
                    request.note(),
                    request.description()
            ));
        }

        return TransactionDto.from(transactionRepository.save(tx));
    }

    @Transactional
    public void deleteTransaction(Long userId, Long transactionId) {
        Transaction tx = requireOwnedTransaction(userId, transactionId);
        if (tx.getSource() == TransactionSource.AUTO_RULE) {
            throw ApiException.badRequest(
                    "Đây là giao dịch phân bổ tự động. Hãy xóa giao dịch thu nhập gốc để hoàn tác tự động."
            );
        }
        if (tx.getStatus() == TransactionStatus.CANCELLED || tx.getStatus() == TransactionStatus.REVERSED) {
            return;
        }
        if (tx.getStatus() == TransactionStatus.SUCCESS) {
            if (isIncome(tx.getTransactionType()) && allocationRuleService != null) {
                allocationRuleService.rollbackAllocationsForIncome(tx);
            }
            Wallet wallet = isExpense(tx.getTransactionType())
                    ? tx.getSourceWallet()
                    : tx.getDestinationWallet();
            if (wallet != null) {
                if (isExpense(tx.getTransactionType())) {
                    wallet.setBalance(wallet.getBalance().add(tx.getAmount()));
                } else if (isIncome(tx.getTransactionType())) {
                    wallet.setBalance(wallet.getBalance().subtract(tx.getAmount()));
                }
                walletRepository.save(wallet);
            }
        }
        tx.setStatus(TransactionStatus.CANCELLED);
        transactionRepository.save(tx);
    }

    private Transaction requireOwnedTransaction(Long userId, Long transactionId) {
        Transaction tx = transactionRepository.findById(transactionId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy giao dịch"));
        if (tx.getCreatedBy() == null || !tx.getCreatedBy().getUserId().equals(userId)) {
            throw ApiException.forbidden("Bạn không có quyền truy cập giao dịch này");
        }
        return tx;
    }

    private Category resolveAndValidateCategory(Long userId, Long categoryId, TransactionType txType) {
        if (categoryId == null) {
            return null;
        }
        Category category = categoryService.requireVisibleCategory(userId, categoryId);
        if (!matchesCategoryType(category, txType)) {
            throw ApiException.badRequest("Danh mục không khớp với loại giao dịch");
        }
        return category;
    }

    private boolean matchesCategoryType(Category category, TransactionType txType) {
        if (txType == TransactionType.INCOME) {
            return category.getCategoryType() == CategoryType.INCOME;
        }
        if (txType == TransactionType.EXPENSE) {
            return category.getCategoryType() == CategoryType.EXPENSE;
        }
        return true;
    }

    private boolean matchesKeyword(Transaction tx, String keyword) {
        if (tx.getDescription() != null && tx.getDescription().toLowerCase(Locale.ROOT).contains(keyword)) {
            return true;
        }
        if (tx.getTransactionCode() != null && tx.getTransactionCode().toLowerCase(Locale.ROOT).contains(keyword)) {
            return true;
        }
        if (tx.getCategory() != null && tx.getCategory().getCategoryName() != null
                && tx.getCategory().getCategoryName().toLowerCase(Locale.ROOT).contains(keyword)) {
            return true;
        }
        if (tx.getSourceWallet() != null && tx.getSourceWallet().getWalletName() != null
                && tx.getSourceWallet().getWalletName().toLowerCase(Locale.ROOT).contains(keyword)) {
            return true;
        }
        return tx.getDestinationWallet() != null && tx.getDestinationWallet().getWalletName() != null
                && tx.getDestinationWallet().getWalletName().toLowerCase(Locale.ROOT).contains(keyword);
    }

    private String generateTransactionCode(LocalDateTime txTime) {
        String datePart = txTime.format(CODE_DATE_FORMAT);
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 6).toUpperCase(Locale.ROOT);
        return "GD" + datePart + "-" + suffix;
    }

    private String cleanOptional(String value, int maxLen) {
        if (value == null) {
            return null;
        }
        String trimmed = value.trim();
        if (trimmed.isEmpty()) {
            return null;
        }
        return trimmed.length() > maxLen ? trimmed.substring(0, maxLen) : trimmed;
    }

    private boolean isIncome(TransactionType type) {
        return type == TransactionType.INCOME || type == TransactionType.DEPOSIT;
    }

    private boolean isExpense(TransactionType type) {
        return type == TransactionType.EXPENSE
                || type == TransactionType.WITHDRAW
                || type == TransactionType.GROUP_CONTRIBUTION;
    }
}
