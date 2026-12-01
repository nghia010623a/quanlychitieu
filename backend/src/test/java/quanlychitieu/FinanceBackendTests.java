package quanlychitieu;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import quanlychitieu.controller.CategoryController;
import quanlychitieu.controller.DashboardController;
import quanlychitieu.controller.TransactionController;
import quanlychitieu.controller.WalletController;
import quanlychitieu.dto.CategoryDtos.CategoryRequest;
import quanlychitieu.dto.TransactionDtos.CreateTransactionRequest;
import quanlychitieu.dto.TransactionDtos.TransactionDto;
import quanlychitieu.dto.TransactionDtos.UpdateTransactionRequest;
import quanlychitieu.dto.WalletDtos.CreateWalletRequest;
import quanlychitieu.entity.Category;
import quanlychitieu.entity.Transaction;
import quanlychitieu.entity.User;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.CategoryType;
import quanlychitieu.enums.TransactionStatus;
import quanlychitieu.enums.TransactionType;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.enums.WalletStatus;
import quanlychitieu.enums.WalletType;
import quanlychitieu.exception.ApiException;
import quanlychitieu.exception.GlobalExceptionHandler;
import quanlychitieu.repository.CategoryRepository;
import quanlychitieu.repository.TransactionRepository;
import quanlychitieu.repository.UserRepository;
import quanlychitieu.repository.WalletRepository;
import quanlychitieu.security.JwtAuthenticationFilter;
import quanlychitieu.security.JwtTokenProvider;
import quanlychitieu.service.CategoryService;
import quanlychitieu.service.TransactionService;
import quanlychitieu.service.WalletService;

class FinanceBackendTests {

    private static final String TEST_SECRET = "KeepooTestSecretKeyThatIsLongEnoughForHmacSha256!";

    private JwtTokenProvider jwtProvider;
    private UserRepository userRepo;
    private WalletRepository walletRepo;
    private CategoryRepository categoryRepo;
    private TransactionRepository transactionRepo;

    private WalletService walletService;
    private CategoryService categoryService;
    private TransactionService transactionService;
    private MockMvc mockMvc;

    private User userA;
    private User userB;
    private User lockedUser;

    @BeforeEach
    void setUp() {
        jwtProvider = new JwtTokenProvider(TEST_SECRET, 3_600_000L, 7_200_000L);
        userRepo = mock(UserRepository.class);
        walletRepo = mock(WalletRepository.class);
        categoryRepo = mock(CategoryRepository.class);
        transactionRepo = mock(TransactionRepository.class);

        walletService = new WalletService(walletRepo, transactionRepo, userRepo);
        categoryService = new CategoryService(categoryRepo, transactionRepo, userRepo);
        transactionService = new TransactionService(
                transactionRepo, walletRepo, userRepo, walletService, categoryService
        );

        JwtAuthenticationFilter jwtFilter = new JwtAuthenticationFilter(jwtProvider, userRepo);
        mockMvc = MockMvcBuilders
                .standaloneSetup(
                        new DashboardController(walletService),
                        new WalletController(walletService),
                        new CategoryController(categoryService),
                        new TransactionController(transactionService)
                )
                .setControllerAdvice(new GlobalExceptionHandler())
                .addFilters(jwtFilter)
                .build();

        userA = User.builder()
                .userId(1L)
                .nickname("userA")
                .email("a@keepoo.vn")
                .fullName("User A")
                .status(UserStatus.ACTIVE)
                .build();
        userB = User.builder()
                .userId(2L)
                .nickname("userB")
                .email("b@keepoo.vn")
                .fullName("User B")
                .status(UserStatus.ACTIVE)
                .build();
        lockedUser = User.builder()
                .userId(3L)
                .nickname("locked")
                .email("locked@keepoo.vn")
                .fullName("Locked User")
                .status(UserStatus.LOCKED)
                .build();

        when(userRepo.findById(1L)).thenReturn(Optional.of(userA));
        when(userRepo.findById(2L)).thenReturn(Optional.of(userB));
        when(userRepo.findById(3L)).thenReturn(Optional.of(lockedUser));
    }

    @AfterEach
    void tearDown() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void jwtFilterRejectsMissingInvalidExpiredAndLockedUsers() throws Exception {
        // 1. Missing JWT -> 401 from SecurityUtils
        mockMvc.perform(get("/api/wallets"))
                .andExpect(status().isUnauthorized());

        // 2. Empty Bearer token -> 401 from JwtAuthenticationFilter
        mockMvc.perform(get("/api/wallets")
                        .header("Authorization", "Bearer "))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("UNAUTHORIZED"));

        // 3. Tampered JWT -> 401 INVALID_TOKEN
        String validTokenA = jwtProvider.generateAccessToken(userA);
        String tamperedToken = validTokenA.substring(0, validTokenA.length() - 4) + "xxxx";
        mockMvc.perform(get("/api/wallets")
                        .header("Authorization", "Bearer " + tamperedToken))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("INVALID_TOKEN"));

        // 4. Expired JWT -> 401 INVALID_TOKEN
        JwtTokenProvider expiredProvider = new JwtTokenProvider(TEST_SECRET, -5_000L, 10_000L);
        String expiredToken = expiredProvider.generateAccessToken(userA);
        mockMvc.perform(get("/api/wallets")
                        .header("Authorization", "Bearer " + expiredToken))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("INVALID_TOKEN"));

        // 5. Locked user JWT -> 403 ACCOUNT_LOCKED
        String lockedToken = jwtProvider.generateAccessToken(lockedUser);
        mockMvc.perform(get("/api/wallets")
                        .header("Authorization", "Bearer " + lockedToken))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error").value("ACCOUNT_LOCKED"));
    }

    @Test
    void userACannotAccessModifyOrDeleteUserBResources() throws Exception {
        String tokenA = jwtProvider.generateAccessToken(userA);

        Wallet walletB = Wallet.builder()
                .walletId(20L)
                .user(userB)
                .walletType(WalletType.PERSONAL)
                .walletName("Ví B")
                .balance(new BigDecimal("500000"))
                .currency("VND")
                .status(WalletStatus.ACTIVE)
                .build();
        Category categoryB = Category.builder()
                .categoryId(30L)
                .user(userB)
                .categoryName("Riêng của B")
                .categoryType(CategoryType.EXPENSE)
                .isDefault(false)
                .build();
        Category defaultCat = Category.builder()
                .categoryId(1L)
                .categoryName("Ăn uống")
                .categoryType(CategoryType.EXPENSE)
                .isDefault(true)
                .build();
        Transaction txB = Transaction.builder()
                .transactionId(40L)
                .transactionCode("GD20261115-BBBB")
                .transactionType(TransactionType.EXPENSE)
                .status(TransactionStatus.SUCCESS)
                .sourceWallet(walletB)
                .category(defaultCat)
                .createdBy(userB)
                .amount(new BigDecimal("50000"))
                .transactionTime(LocalDateTime.now())
                .build();

        when(walletRepo.findById(20L)).thenReturn(Optional.of(walletB));
        when(categoryRepo.findById(30L)).thenReturn(Optional.of(categoryB));
        when(categoryRepo.findById(1L)).thenReturn(Optional.of(defaultCat));
        when(transactionRepo.findById(40L)).thenReturn(Optional.of(txB));

        // Wallet ownership checks -> 403
        mockMvc.perform(get("/api/wallets/20").header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isForbidden());
        mockMvc.perform(put("/api/wallets/20")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"walletName\":\"Hack\"}"))
                .andExpect(status().isForbidden());
        mockMvc.perform(delete("/api/wallets/20").header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isForbidden());

        // Transaction ownership checks -> 403
        mockMvc.perform(get("/api/transactions/40").header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isForbidden());
        mockMvc.perform(put("/api/transactions/40")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"amount\":1000}"))
                .andExpect(status().isForbidden());
        mockMvc.perform(delete("/api/transactions/40").header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isForbidden());

        // Category ownership & default category protection -> 403
        mockMvc.perform(get("/api/categories/30").header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isForbidden());
        mockMvc.perform(put("/api/categories/30")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"categoryName\":\"Sửa B\"}"))
                .andExpect(status().isForbidden());
        mockMvc.perform(delete("/api/categories/30").header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isForbidden());
        mockMvc.perform(put("/api/categories/1")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"categoryName\":\"Sửa mặc định\"}"))
                .andExpect(status().isForbidden());
        mockMvc.perform(delete("/api/categories/1").header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isForbidden());
    }

    @Test
    void incomeExpenseUpdateReversalAndDoubleDeleteIdempotency() {
        Wallet wallet = Wallet.builder()
                .walletId(10L)
                .user(userA)
                .walletType(WalletType.PERSONAL)
                .walletName("Ví tiền mặt")
                .balance(new BigDecimal("100000"))
                .currency("VND")
                .status(WalletStatus.ACTIVE)
                .build();
        Category incomeCat = Category.builder()
                .categoryId(1L)
                .categoryName("Lương")
                .categoryType(CategoryType.INCOME)
                .isDefault(true)
                .build();
        Category expenseCat = Category.builder()
                .categoryId(2L)
                .categoryName("Ăn uống")
                .categoryType(CategoryType.EXPENSE)
                .isDefault(true)
                .build();

        when(walletRepo.findById(10L)).thenReturn(Optional.of(wallet));
        when(categoryRepo.findById(1L)).thenReturn(Optional.of(incomeCat));
        when(categoryRepo.findById(2L)).thenReturn(Optional.of(expenseCat));
        when(walletRepo.save(any(Wallet.class))).thenAnswer(inv -> inv.getArgument(0));
        when(transactionRepo.save(any(Transaction.class))).thenAnswer(inv -> {
            Transaction tx = inv.getArgument(0);
            if (tx.getTransactionId() == null) {
                tx.setTransactionId(100L);
            }
            return tx;
        });

        // 1. Create INCOME (+50,000) -> balance = 150,000
        TransactionDto incomeDto = transactionService.createTransaction(
                1L,
                new CreateTransactionRequest(
                        TransactionType.INCOME,
                        10L,
                        1L,
                        new BigDecimal("50000"),
                        "Thưởng",
                        "Thưởng tuần",
                        null,
                        LocalDateTime.of(2026, 11, 15, 9, 0)
                )
        );
        assertEquals(new BigDecimal("150000"), wallet.getBalance());
        assertEquals("Thưởng", incomeDto.title());
        assertEquals("Thưởng tuần", incomeDto.note());

        // 2. Create EXPENSE (-40,000) -> balance = 110,000
        TransactionDto expenseDto = transactionService.createTransaction(
                1L,
                new CreateTransactionRequest(
                        TransactionType.EXPENSE,
                        10L,
                        2L,
                        new BigDecimal("40000"),
                        "Ăn trưa",
                        null,
                        null,
                        LocalDateTime.of(2026, 11, 15, 12, 0)
                )
        );
        assertEquals(new BigDecimal("110000"), wallet.getBalance());

        // 3. Edit that EXPENSE (-40,000) -> INCOME (+20,000):
        // Reverse -40,000 => 150,000, apply +20,000 => 170,000
        Transaction persistedExpense = Transaction.builder()
                .transactionId(101L)
                .transactionCode(expenseDto.transactionCode())
                .transactionType(TransactionType.EXPENSE)
                .status(TransactionStatus.SUCCESS)
                .sourceWallet(wallet)
                .category(expenseCat)
                .createdBy(userA)
                .amount(new BigDecimal("40000"))
                .description("Ăn trưa")
                .transactionTime(LocalDateTime.of(2026, 11, 15, 12, 0))
                .build();
        when(transactionRepo.findById(101L)).thenReturn(Optional.of(persistedExpense));

        transactionService.updateTransaction(
                1L,
                101L,
                new UpdateTransactionRequest(
                        TransactionType.INCOME,
                        10L,
                        1L,
                        new BigDecimal("20000"),
                        "Hoàn tiền",
                        null,
                        null,
                        null
                )
        );
        assertEquals(new BigDecimal("170000"), wallet.getBalance());
        assertEquals(TransactionType.INCOME, persistedExpense.getTransactionType());
        assertNull(persistedExpense.getSourceWallet());
        assertEquals(wallet, persistedExpense.getDestinationWallet());

        // 4. Delete/Cancel transaction twice -> reverses +20,000 ONCE (balance = 150,000)
        transactionService.deleteTransaction(1L, 101L);
        assertEquals(new BigDecimal("150000"), wallet.getBalance());
        assertEquals(TransactionStatus.CANCELLED, persistedExpense.getStatus());

        transactionService.deleteTransaction(1L, 101L);
        assertEquals(new BigDecimal("150000"), wallet.getBalance());
    }

    @Test
    void deleteCategoryReassignsTransactionsToFallbackAndDeletes() {
        Category customCat = Category.builder()
                .categoryId(50L)
                .user(userA)
                .categoryName("Cà phê")
                .categoryType(CategoryType.EXPENSE)
                .isDefault(false)
                .build();
        Category fallbackKhac = Category.builder()
                .categoryId(9L)
                .categoryName("Khác")
                .categoryType(CategoryType.EXPENSE)
                .isDefault(true)
                .build();

        when(categoryRepo.findById(50L)).thenReturn(Optional.of(customCat));
        when(categoryRepo.findDefaultFallback(CategoryType.EXPENSE, "khác"))
                .thenReturn(List.of(fallbackKhac));

        categoryService.deleteCategory(1L, 50L);

        verify(transactionRepo, times(1)).reassignCategory(50L, fallbackKhac);
        verify(transactionRepo, never()).clearCategory(50L);
        verify(categoryRepo, times(1)).delete(customCat);
    }

    @Test
    void inputValidationReturns400BadRequest() throws Exception {
        String tokenA = jwtProvider.generateAccessToken(userA);

        Wallet walletA = Wallet.builder()
                .walletId(10L)
                .user(userA)
                .walletType(WalletType.PERSONAL)
                .walletName("Ví A")
                .balance(new BigDecimal("100000"))
                .currency("VND")
                .status(WalletStatus.ACTIVE)
                .build();
        Category expenseCat = Category.builder()
                .categoryId(2L)
                .categoryName("Ăn uống")
                .categoryType(CategoryType.EXPENSE)
                .isDefault(true)
                .build();

        when(walletRepo.findById(10L)).thenReturn(Optional.of(walletA));
        when(categoryRepo.findById(2L)).thenReturn(Optional.of(expenseCat));

        // Blank wallet name / >50 chars / negative balance -> 400
        mockMvc.perform(post("/api/wallets")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"walletName\":\"   \",\"initialBalance\":0}"))
                .andExpect(status().isBadRequest());
        assertThrows(ApiException.class, () -> walletService.createWallet(
                1L, new CreateWalletRequest("a".repeat(51), BigDecimal.ZERO, "VND")
        ));
        assertThrows(ApiException.class, () -> walletService.createWallet(
                1L, new CreateWalletRequest("Ví mới", new BigDecimal("-1"), "VND")
        ));

        // Invalid month in wallet detail -> 400
        mockMvc.perform(get("/api/wallets/10")
                        .header("Authorization", "Bearer " + tokenA)
                        .param("month", "13")
                        .param("year", "2026"))
                .andExpect(status().isBadRequest());

        // Invalid transaction amount <= 0 -> 400
        mockMvc.perform(post("/api/transactions")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"transactionType\":\"EXPENSE\",\"walletId\":10,\"categoryId\":2,\"amount\":0}"))
                .andExpect(status().isBadRequest());

        // Category type mismatch (INCOME tx with EXPENSE category) -> 400
        mockMvc.perform(post("/api/transactions")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"transactionType\":\"INCOME\",\"walletId\":10,\"categoryId\":2,\"amount\":50000}"))
                .andExpect(status().isBadRequest());

        // Invalid enum query param -> 400
        mockMvc.perform(get("/api/transactions")
                        .header("Authorization", "Bearer " + tokenA)
                        .param("type", "NOT_A_TYPE"))
                .andExpect(status().isBadRequest());

        // Duplicate category name -> 400
        when(categoryRepo.existsDuplicateName(1L, "Ăn uống", CategoryType.EXPENSE, null))
                .thenReturn(true);
        assertThrows(ApiException.class, () -> categoryService.createCategory(
                1L, new CategoryRequest("Ăn uống", CategoryType.EXPENSE)
        ));
    }
}
