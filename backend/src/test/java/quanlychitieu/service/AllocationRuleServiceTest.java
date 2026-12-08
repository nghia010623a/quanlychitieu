package quanlychitieu.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.concurrent.atomic.AtomicLong;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;

import quanlychitieu.dto.AllocationDtos.AllocationRuleDto;
import quanlychitieu.dto.AllocationDtos.AllocationRuleItemRequest;
import quanlychitieu.dto.AllocationDtos.UpsertAllocationRuleRequest;
import quanlychitieu.dto.TransactionDtos.CreateTransactionRequest;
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

class AllocationRuleServiceTest {

    private AllocationRuleRepository ruleRepository;
    private AllocationLogRepository logRepository;
    private WalletRepository walletRepository;
    private TransactionRepository transactionRepository;
    private UserRepository userRepository;
    private WalletService walletService;
    private CategoryService categoryService;
    private AllocationRuleService allocationRuleService;
    private TransactionService transactionService;

    private User user;
    private Wallet salaryWallet;
    private Wallet savingsFund;
    private Wallet groupFund;

    @BeforeEach
    void setUp() {
        ruleRepository = mock(AllocationRuleRepository.class);
        logRepository = mock(AllocationLogRepository.class);
        walletRepository = mock(WalletRepository.class);
        transactionRepository = mock(TransactionRepository.class);
        userRepository = mock(UserRepository.class);
        walletService = mock(WalletService.class);
        categoryService = mock(CategoryService.class);

        allocationRuleService = new AllocationRuleService(
                ruleRepository,
                logRepository,
                walletRepository,
                transactionRepository,
                userRepository,
                walletService
        );
        transactionService = new TransactionService(
                transactionRepository,
                walletRepository,
                userRepository,
                walletService,
                categoryService,
                allocationRuleService
        );

        user = User.builder().userId(1L).nickname("demo").build();
        salaryWallet = Wallet.builder()
                .walletId(10L)
                .user(user)
                .walletName("Ví lương")
                .walletType(WalletType.PERSONAL)
                .status(WalletStatus.ACTIVE)
                .balance(new BigDecimal("1000000.00"))
                .build();
        savingsFund = Wallet.builder()
                .walletId(20L)
                .user(user)
                .walletName("Quỹ Tiết Kiệm")
                .walletType(WalletType.PERSONAL)
                .status(WalletStatus.ACTIVE)
                .balance(new BigDecimal("500000.00"))
                .build();
        groupFund = Wallet.builder()
                .walletId(30L)
                .groupId(7L)
                .walletName("Quỹ Gia Đình")
                .walletType(WalletType.GROUP)
                .status(WalletStatus.ACTIVE)
                .balance(new BigDecimal("200000.00"))
                .build();

        when(userRepository.findById(1L)).thenReturn(Optional.of(user));
        when(walletService.requireOwnedActiveWallet(1L, 10L)).thenReturn(salaryWallet);
        when(walletRepository.findAccessibleWalletById(20L, 1L, WalletStatus.ACTIVE))
                .thenReturn(Optional.of(savingsFund));
        when(walletRepository.findAccessibleWalletById(30L, 1L, WalletStatus.ACTIVE))
                .thenReturn(Optional.of(groupFund));
        when(walletRepository.save(any(Wallet.class))).thenAnswer(inv -> inv.getArgument(0));
    }

    @Test
    void createRuleRejectsTotalPercentageOver100() {
        UpsertAllocationRuleRequest req = new UpsertAllocationRuleRequest(
                "Quá 100%",
                10L,
                true,
                List.of(
                        new AllocationRuleItemRequest(20L, new BigDecimal("60")),
                        new AllocationRuleItemRequest(30L, new BigDecimal("50"))
                )
        );

        ApiException ex = assertThrows(ApiException.class, () -> allocationRuleService.createRule(1L, req));
        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatus());
    }

    @Test
    void createRuleRejectsSelfAllocationAndDuplicates() {
        UpsertAllocationRuleRequest selfReq = new UpsertAllocationRuleRequest(
                "Tự phân bổ",
                10L,
                true,
                List.of(new AllocationRuleItemRequest(10L, new BigDecimal("20")))
        );
        assertThrows(ApiException.class, () -> allocationRuleService.createRule(1L, selfReq));

        UpsertAllocationRuleRequest dupReq = new UpsertAllocationRuleRequest(
                "Trùng quỹ",
                10L,
                true,
                List.of(
                        new AllocationRuleItemRequest(20L, new BigDecimal("10")),
                        new AllocationRuleItemRequest(20L, new BigDecimal("20"))
                )
        );
        assertThrows(ApiException.class, () -> allocationRuleService.createRule(1L, dupReq));
    }

    @Test
    void createRuleSucceedsWhenValid() {
        when(ruleRepository.save(any(AllocationRule.class))).thenAnswer(inv -> {
            AllocationRule r = inv.getArgument(0);
            r.setRuleId(100L);
            return r;
        });

        UpsertAllocationRuleRequest req = new UpsertAllocationRuleRequest(
                "Chia lương 20/10",
                10L,
                true,
                List.of(
                        new AllocationRuleItemRequest(20L, new BigDecimal("20")),
                        new AllocationRuleItemRequest(30L, new BigDecimal("10"))
                )
        );

        AllocationRuleDto dto = allocationRuleService.createRule(1L, req);
        assertEquals(100L, dto.ruleId());
        assertEquals(new BigDecimal("30.00"), dto.totalPercentage());
        assertEquals(2, dto.items().size());
    }

    @Test
    void incomeTransactionTriggersAutoAllocationAndRollbackOnDelete() {
        AllocationRule rule = AllocationRule.builder()
                .ruleId(5L)
                .user(user)
                .ruleName("Chia lương")
                .sourceWallet(salaryWallet)
                .isActive(true)
                .build();
        AllocationRuleItem item1 = AllocationRuleItem.builder()
                .rule(rule)
                .targetWallet(savingsFund)
                .percentage(new BigDecimal("20.00"))
                .build();
        AllocationRuleItem item2 = AllocationRuleItem.builder()
                .rule(rule)
                .targetWallet(groupFund)
                .percentage(new BigDecimal("10.00"))
                .build();
        rule.setItems(List.of(item1, item2));

        when(ruleRepository.findActiveMatchingRules(1L, 10L)).thenReturn(List.of(rule));

        AtomicLong txSeq = new AtomicLong(1000L);
        when(transactionRepository.save(any(Transaction.class))).thenAnswer(inv -> {
            Transaction tx = inv.getArgument(0);
            if (tx.getTransactionId() == null) {
                tx.setTransactionId(txSeq.incrementAndGet());
            }
            return tx;
        });

        java.util.ArrayList<AllocationLog> storedLogs = new java.util.ArrayList<>();
        when(logRepository.save(any(AllocationLog.class))).thenAnswer(inv -> {
            AllocationLog log = inv.getArgument(0);
            if (log.getLogId() == null) {
                log.setLogId((long) (storedLogs.size() + 1));
                storedLogs.add(log);
            }
            return log;
        });

        // Create 10,000,000 VND income on salaryWallet (starts at 1,000,000)
        // After income: 11,000,000. Auto-allocates 20% (2,000,000) to savingsFund & 10% (1,000,000) to groupFund.
        // Remaining salaryWallet = 8,000,000; savingsFund = 2,500,000; groupFund = 1,200,000.
        var created = transactionService.createTransaction(1L, new CreateTransactionRequest(
                TransactionType.INCOME,
                10L,
                null,
                new BigDecimal("10000000.00"),
                "Lương tháng 12",
                "",
                null,
                LocalDateTime.of(2026, 12, 3, 9, 0)
        ));

        assertEquals(new BigDecimal("8000000.00"), salaryWallet.getBalance());
        assertEquals(new BigDecimal("2500000.00"), savingsFund.getBalance());
        assertEquals(new BigDecimal("1200000.00"), groupFund.getBalance());
        assertEquals(2, storedLogs.size());
        assertEquals(TransactionType.TRANSFER, storedLogs.get(0).getGeneratedTransaction().getTransactionType());
        assertEquals(TransactionType.GROUP_CONTRIBUTION, storedLogs.get(1).getGeneratedTransaction().getTransactionType());
        assertEquals(TransactionSource.AUTO_RULE, storedLogs.get(0).getGeneratedTransaction().getSource());

        // Direct delete of generated AUTO_RULE transaction must be rejected
        Transaction autoChild = storedLogs.get(0).getGeneratedTransaction();
        when(transactionRepository.findById(autoChild.getTransactionId())).thenReturn(Optional.of(autoChild));
        ApiException childDeleteEx = assertThrows(
                ApiException.class,
                () -> transactionService.deleteTransaction(1L, autoChild.getTransactionId())
        );
        assertEquals(HttpStatus.BAD_REQUEST, childDeleteEx.getStatus());

        // Deleting original INCOME transaction must roll back both allocations and restore exact original balances
        Transaction incomeTx = storedLogs.get(0).getSourceTransaction();
        when(transactionRepository.findById(created.transactionId())).thenReturn(Optional.of(incomeTx));
        when(logRepository.findBySourceTransactionIdAndStatus(eq(created.transactionId()), eq(AllocationLogStatus.APPLIED)))
                .thenReturn(storedLogs);

        transactionService.deleteTransaction(1L, created.transactionId());

        assertEquals(new BigDecimal("1000000.00"), salaryWallet.getBalance());
        assertEquals(new BigDecimal("500000.00"), savingsFund.getBalance());
        assertEquals(new BigDecimal("200000.00"), groupFund.getBalance());
        assertEquals(TransactionStatus.CANCELLED, incomeTx.getStatus());
        assertEquals(TransactionStatus.REVERSED, storedLogs.get(0).getGeneratedTransaction().getStatus());
        assertEquals(AllocationLogStatus.REVERSED, storedLogs.get(0).getStatus());
        verify(transactionRepository, org.mockito.Mockito.times(2)).save(incomeTx);
    }

    @Test
    void rollbackFailsWhenTargetFundLacksBalance() {
        Transaction incomeTx = Transaction.builder()
                .transactionId(500L)
                .transactionType(TransactionType.INCOME)
                .status(TransactionStatus.SUCCESS)
                .destinationWallet(salaryWallet)
                .createdBy(user)
                .amount(new BigDecimal("1000000.00"))
                .build();

        savingsFund.setBalance(new BigDecimal("50000.00")); // Less than 200,000 allocated
        AllocationLog log = AllocationLog.builder()
                .logId(1L)
                .sourceTransaction(incomeTx)
                .sourceWallet(salaryWallet)
                .targetWallet(savingsFund)
                .allocatedAmount(new BigDecimal("200000.00"))
                .percentage(new BigDecimal("20.00"))
                .status(AllocationLogStatus.APPLIED)
                .build();

        when(logRepository.findBySourceTransactionIdAndStatus(500L, AllocationLogStatus.APPLIED))
                .thenReturn(List.of(log));

        ApiException ex = assertThrows(
                ApiException.class,
                () -> allocationRuleService.rollbackAllocationsForIncome(incomeTx)
        );
        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatus());
    }
}
