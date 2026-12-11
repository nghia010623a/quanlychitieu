package quanlychitieu.service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import quanlychitieu.dto.AllocationDtos.AllocationLogDto;
import quanlychitieu.dto.AllocationDtos.AllocationRuleDto;
import quanlychitieu.dto.AllocationDtos.AllocationRuleItemRequest;
import quanlychitieu.dto.AllocationDtos.TargetFundOptionDto;
import quanlychitieu.dto.AllocationDtos.UpsertAllocationRuleRequest;
import quanlychitieu.entity.AllocationLog;
import quanlychitieu.entity.AllocationRule;
import quanlychitieu.entity.AllocationRuleItem;
import quanlychitieu.entity.Transaction;
import quanlychitieu.entity.User;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.AllocationLogStatus;
import quanlychitieu.enums.TransactionSource;
import quanlychitieu.enums.TransactionStatus;
import quanlychitieu.enums.TransactionType;
import quanlychitieu.enums.WalletStatus;
import quanlychitieu.enums.WalletType;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.AllocationLogRepository;
import quanlychitieu.repository.AllocationRuleRepository;
import quanlychitieu.repository.TransactionRepository;
import quanlychitieu.repository.UserRepository;
import quanlychitieu.repository.WalletRepository;

@Service
public class AllocationRuleService {

    private static final BigDecimal ONE_HUNDRED = new BigDecimal("100.00");
    private static final DateTimeFormatter CODE_DATE_FORMAT = DateTimeFormatter.ofPattern("yyyyMMdd");

    private final AllocationRuleRepository ruleRepository;
    private final AllocationLogRepository logRepository;
    private final WalletRepository walletRepository;
    private final TransactionRepository transactionRepository;
    private final UserRepository userRepository;
    private final WalletService walletService;

    public AllocationRuleService(
            AllocationRuleRepository ruleRepository,
            AllocationLogRepository logRepository,
            WalletRepository walletRepository,
            TransactionRepository transactionRepository,
            UserRepository userRepository,
            WalletService walletService
    ) {
        this.ruleRepository = ruleRepository;
        this.logRepository = logRepository;
        this.walletRepository = walletRepository;
        this.transactionRepository = transactionRepository;
        this.userRepository = userRepository;
        this.walletService = walletService;
    }

    @Transactional(readOnly = true)
    public List<AllocationRuleDto> getRules(Long userId) {
        return ruleRepository.findAllByUserIdWithDetails(userId)
                .stream()
                .map(AllocationRuleDto::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<TargetFundOptionDto> getAvailableTargetFunds(Long userId) {
        return walletRepository.findAccessibleWallets(userId, WalletStatus.ACTIVE)
                .stream()
                .map(TargetFundOptionDto::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<AllocationLogDto> getLogs(Long userId) {
        return logRepository.findAllByUserIdOrderByCreatedAtDesc(userId)
                .stream()
                .map(AllocationLogDto::from)
                .toList();
    }

    @Transactional
    public AllocationRuleDto createRule(Long userId, UpsertAllocationRuleRequest request) {
        validateRequest(request);
        User user = userRepository.findById(userId)
                .orElseThrow(() -> ApiException.unauthorized("Không tìm thấy người dùng"));

        Wallet sourceWallet = resolveSourceWallet(userId, request.sourceWalletId());
        String ruleName = resolveRuleName(request.ruleName(), sourceWallet);

        AllocationRule rule = AllocationRule.builder()
                .user(user)
                .ruleName(ruleName)
                .sourceWallet(sourceWallet)
                .isActive(request.isActive() == null || request.isActive())
                .items(new ArrayList<>())
                .build();

        List<AllocationRuleItem> validatedItems = buildValidatedItems(userId, rule, sourceWallet, request.items());
        rule.getItems().addAll(validatedItems);

        return AllocationRuleDto.from(ruleRepository.save(rule));
    }

    @Transactional
    public AllocationRuleDto updateRule(Long userId, Long ruleId, UpsertAllocationRuleRequest request) {
        validateRequest(request);
        AllocationRule rule = ruleRepository.findByIdAndUserIdWithDetails(ruleId, userId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy quy tắc phân bổ"));

        Wallet sourceWallet = resolveSourceWallet(userId, request.sourceWalletId());
        rule.setRuleName(resolveRuleName(request.ruleName(), sourceWallet));
        rule.setSourceWallet(sourceWallet);
        if (request.isActive() != null) {
            rule.setIsActive(request.isActive());
        }

        List<AllocationRuleItem> validatedItems = buildValidatedItems(userId, rule, sourceWallet, request.items());
        rule.getItems().clear();
        rule.getItems().addAll(validatedItems);

        return AllocationRuleDto.from(ruleRepository.save(rule));
    }

    @Transactional
    public AllocationRuleDto toggleRule(Long userId, Long ruleId, boolean active) {
        AllocationRule rule = ruleRepository.findByIdAndUserIdWithDetails(ruleId, userId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy quy tắc phân bổ"));
        rule.setIsActive(active);
        return AllocationRuleDto.from(ruleRepository.save(rule));
    }

    @Transactional
    public void deleteRule(Long userId, Long ruleId) {
        AllocationRule rule = ruleRepository.findByIdAndUserIdWithDetails(ruleId, userId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy quy tắc phân bổ"));
        ruleRepository.delete(rule);
    }

    /**
     * Runs inside the same ACID database transaction as creating an INCOME transaction.
     * Deducts configured percentages from the income wallet and credits each target fund/wallet,
     * creating traceable AUTO_RULE transactions and AllocationLogs.
     */
    @Transactional
    public List<AllocationLog> applyRulesForIncome(User user, Transaction incomeTx, Wallet incomeWallet) {
        if (incomeTx == null || incomeWallet == null
                || incomeTx.getTransactionType() != TransactionType.INCOME
                || incomeTx.getStatus() != TransactionStatus.SUCCESS
                || incomeTx.getAmount() == null
                || incomeTx.getAmount().compareTo(BigDecimal.ZERO) <= 0) {
            return List.of();
        }

        List<AllocationRule> matchingRules = ruleRepository.findActiveMatchingRules(
                user.getUserId(),
                incomeWallet.getWalletId()
        );
        if (matchingRules.isEmpty()) {
            return List.of();
        }

        // Priority: wallet-specific rule first, otherwise fallback to wildcard rule (sourceWallet == null).
        AllocationRule rule = matchingRules.get(0);
        if (rule.getItems() == null || rule.getItems().isEmpty()) {
            return List.of();
        }

        List<AllocationLog> createdLogs = new ArrayList<>();
        BigDecimal incomeAmount = incomeTx.getAmount();

        for (AllocationRuleItem item : rule.getItems()) {
            Wallet targetWallet = item.getTargetWallet();
            if (targetWallet == null || targetWallet.getStatus() != WalletStatus.ACTIVE) {
                continue;
            }
            // Skip self-transfer when a wildcard rule points to the same wallet that received income.
            if (targetWallet.getWalletId().equals(incomeWallet.getWalletId())) {
                continue;
            }

            BigDecimal allocatedAmount = incomeAmount
                    .multiply(item.getPercentage())
                    .divide(ONE_HUNDRED, 2, RoundingMode.HALF_UP);
            if (allocatedAmount.compareTo(BigDecimal.ZERO) <= 0) {
                continue;
            }
            if (incomeWallet.getBalance().compareTo(allocatedAmount) < 0) {
                throw ApiException.badRequest(
                        "Số dư ví nguồn không đủ để tự động phân bổ sang quỹ \"" + targetWallet.getWalletName() + "\""
                );
            }

            incomeWallet.setBalance(incomeWallet.getBalance().subtract(allocatedAmount));
            targetWallet.setBalance(targetWallet.getBalance().add(allocatedAmount));
            walletRepository.save(incomeWallet);
            walletRepository.save(targetWallet);

            TransactionType childType = targetWallet.getWalletType() == WalletType.GROUP
                    ? TransactionType.GROUP_CONTRIBUTION
                    : TransactionType.TRANSFER;

            String pctLabel = item.getPercentage().stripTrailingZeros().toPlainString() + "%";
            String desc = "Phân bổ tự động (" + pctLabel + ") sang " + targetWallet.getWalletName()
                    + " | Quy tắc: " + rule.getRuleName();
            if (desc.length() > 500) {
                desc = desc.substring(0, 500);
            }

            String metadata = String.format(
                    Locale.ROOT,
                    "{\"ruleId\":%d,\"sourceTransactionId\":%d,\"percentage\":%s}",
                    rule.getRuleId(),
                    incomeTx.getTransactionId(),
                    item.getPercentage().toPlainString()
            );

            LocalDateTime txTime = incomeTx.getTransactionTime() != null
                    ? incomeTx.getTransactionTime()
                    : LocalDateTime.now();

            Transaction childTx = Transaction.builder()
                    .transactionCode(generateAutoCode(txTime))
                    .transactionType(childType)
                    .status(TransactionStatus.SUCCESS)
                    .sourceWallet(incomeWallet)
                    .destinationWallet(targetWallet)
                    .createdBy(user)
                    .amount(allocatedAmount)
                    .description(desc)
                    .source(TransactionSource.AUTO_RULE)
                    .metadata(metadata)
                    .transactionTime(txTime)
                    .build();

            Transaction savedChild = transactionRepository.save(childTx);

            AllocationLog log = AllocationLog.builder()
                    .user(user)
                    .rule(rule)
                    .sourceTransaction(incomeTx)
                    .generatedTransaction(savedChild)
                    .sourceWallet(incomeWallet)
                    .targetWallet(targetWallet)
                    .percentage(item.getPercentage())
                    .allocatedAmount(allocatedAmount)
                    .status(AllocationLogStatus.APPLIED)
                    .build();

            createdLogs.add(logRepository.save(log));
        }

        return createdLogs;
    }

    /**
     * Atomically rolls back all applied allocations when the original INCOME transaction is deleted.
     */
    @Transactional
    public void rollbackAllocationsForIncome(Transaction incomeTx) {
        if (incomeTx == null || incomeTx.getTransactionId() == null) {
            return;
        }
        List<AllocationLog> appliedLogs = logRepository.findBySourceTransactionIdAndStatus(
                incomeTx.getTransactionId(),
                AllocationLogStatus.APPLIED
        );
        if (appliedLogs.isEmpty()) {
            return;
        }

        LocalDateTime now = LocalDateTime.now();
        for (AllocationLog log : appliedLogs) {
            Wallet sourceWallet = log.getSourceWallet();
            Wallet targetWallet = log.getTargetWallet();
            BigDecimal amount = log.getAllocatedAmount();

            if (targetWallet.getBalance().compareTo(amount) < 0) {
                throw ApiException.badRequest(
                        "Không thể xóa giao dịch thu nhập gốc vì quỹ \"" + targetWallet.getWalletName()
                                + "\" không đủ số dư để hoàn tác " + amount.stripTrailingZeros().toPlainString() + " ₫"
                );
            }

            targetWallet.setBalance(targetWallet.getBalance().subtract(amount));
            sourceWallet.setBalance(sourceWallet.getBalance().add(amount));
            walletRepository.save(targetWallet);
            walletRepository.save(sourceWallet);

            Transaction childTx = log.getGeneratedTransaction();
            if (childTx != null && childTx.getStatus() == TransactionStatus.SUCCESS) {
                childTx.setStatus(TransactionStatus.REVERSED);
                transactionRepository.save(childTx);
            }

            log.setStatus(AllocationLogStatus.REVERSED);
            log.setReversedAt(now);
            logRepository.save(log);
        }
    }

    private void validateRequest(UpsertAllocationRuleRequest request) {
        if (request == null) {
            throw ApiException.badRequest("Thiếu dữ liệu quy tắc phân bổ");
        }
        if (request.items() == null || request.items().isEmpty()) {
            throw ApiException.badRequest("Quy tắc phân bổ cần ít nhất 1 quỹ/ví đích");
        }
    }

    private Wallet resolveSourceWallet(Long userId, Long sourceWalletId) {
        if (sourceWalletId == null) {
            return null;
        }
        return walletService.requireOwnedActiveWallet(userId, sourceWalletId);
    }

    private String resolveRuleName(String requestedName, Wallet sourceWallet) {
        if (requestedName != null && !requestedName.trim().isEmpty()) {
            String trimmed = requestedName.trim();
            return trimmed.length() > 120 ? trimmed.substring(0, 120) : trimmed;
        }
        if (sourceWallet != null) {
            return "Phân bổ từ " + sourceWallet.getWalletName();
        }
        return "Phân bổ thu nhập tự động";
    }

    private List<AllocationRuleItem> buildValidatedItems(
            Long userId,
            AllocationRule rule,
            Wallet sourceWallet,
            List<AllocationRuleItemRequest> itemRequests
    ) {
        Set<Long> seenTargetIds = new HashSet<>();
        BigDecimal totalPercentage = BigDecimal.ZERO;
        List<AllocationRuleItem> items = new ArrayList<>();

        for (AllocationRuleItemRequest itemReq : itemRequests) {
            if (itemReq == null || itemReq.targetWalletId() == null) {
                throw ApiException.badRequest("Vui lòng chọn quỹ/ví đích hợp lệ");
            }
            Long targetId = itemReq.targetWalletId();
            if (sourceWallet != null && sourceWallet.getWalletId().equals(targetId)) {
                throw ApiException.badRequest("Quỹ/ví đích không được trùng với ví nguồn nhận thu nhập");
            }
            if (!seenTargetIds.add(targetId)) {
                throw ApiException.badRequest("Không được chọn trùng lặp cùng một quỹ/ví đích trong quy tắc");
            }

            BigDecimal pct = itemReq.percentage();
            if (pct == null || pct.compareTo(BigDecimal.ZERO) <= 0 || pct.compareTo(ONE_HUNDRED) > 0) {
                throw ApiException.badRequest("Tỷ lệ phần trăm phân bổ phải lớn hơn 0% và không vượt quá 100%");
            }
            BigDecimal normalizedPct = pct.setScale(2, RoundingMode.HALF_UP);
            totalPercentage = totalPercentage.add(normalizedPct);

            Wallet targetWallet = walletRepository.findAccessibleWalletById(targetId, userId, WalletStatus.ACTIVE)
                    .orElseThrow(() -> ApiException.badRequest("Không tìm thấy quỹ/ví đích hoạt động với ID: " + targetId));

            items.add(AllocationRuleItem.builder()
                    .rule(rule)
                    .targetWallet(targetWallet)
                    .percentage(normalizedPct)
                    .build());
        }

        if (totalPercentage.compareTo(ONE_HUNDRED) > 0) {
            throw ApiException.badRequest(
                    "Tổng tỷ lệ phân bổ (" + totalPercentage.stripTrailingZeros().toPlainString()
                            + "%) không được vượt quá 100%"
            );
        }

        return items;
    }

    private String generateAutoCode(LocalDateTime txTime) {
        String datePart = txTime.format(CODE_DATE_FORMAT);
        String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 6).toUpperCase(Locale.ROOT);
        return "AL" + datePart + "-" + suffix;
    }
}
