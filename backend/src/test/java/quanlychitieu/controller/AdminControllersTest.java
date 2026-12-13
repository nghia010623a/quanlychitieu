package quanlychitieu.controller;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.http.MediaType;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import quanlychitieu.entity.Category;
import quanlychitieu.entity.FinanceGroup;
import quanlychitieu.entity.GroupWithdrawalRequest;
import quanlychitieu.entity.Transaction;
import quanlychitieu.entity.User;
import quanlychitieu.entity.UserSession;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.CategoryType;
import quanlychitieu.enums.GroupMemberStatus;
import quanlychitieu.enums.GroupStatus;
import quanlychitieu.enums.TransactionSource;
import quanlychitieu.enums.TransactionStatus;
import quanlychitieu.enums.TransactionType;
import quanlychitieu.enums.UserRole;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.enums.WalletStatus;
import quanlychitieu.enums.WalletType;
import quanlychitieu.enums.WithdrawalStatus;
import quanlychitieu.exception.GlobalExceptionHandler;
import quanlychitieu.repository.CategoryRepository;
import quanlychitieu.repository.FinanceGroupRepository;
import quanlychitieu.repository.GroupMemberRepository;
import quanlychitieu.repository.GroupWithdrawalRequestRepository;
import quanlychitieu.repository.TransactionRepository;
import quanlychitieu.repository.UserRepository;
import quanlychitieu.repository.UserSessionRepository;
import quanlychitieu.repository.WalletRepository;
import quanlychitieu.security.JwtAuthenticationFilter;
import quanlychitieu.security.JwtTokenProvider;
import quanlychitieu.service.AdminUserService;
import quanlychitieu.service.GroupWithdrawalService;

class AdminControllersTest {

    private static final String TEST_SECRET = "KeepooTestSecretKeyThatIsLongEnoughForHmacSha256!";

    private JwtTokenProvider jwtProvider;
    private UserRepository userRepo;
    private WalletRepository walletRepo;
    private CategoryRepository categoryRepo;
    private TransactionRepository transactionRepo;
    private UserSessionRepository sessionRepo;
    private FinanceGroupRepository groupRepo;
    private GroupMemberRepository groupMemberRepo;
    private GroupWithdrawalRequestRepository withdrawalRepo;
    private GroupWithdrawalService withdrawalService;
    private MockMvc mockMvc;

    private User adminUser;
    private User regularUser;
    private String adminToken;
    private String userToken;

    @BeforeEach
    void setUp() {
        jwtProvider = new JwtTokenProvider(TEST_SECRET, 3_600_000L, 7_200_000L);
        userRepo = mock(UserRepository.class);
        walletRepo = mock(WalletRepository.class);
        categoryRepo = mock(CategoryRepository.class);
        transactionRepo = mock(TransactionRepository.class);
        sessionRepo = mock(UserSessionRepository.class);
        groupRepo = mock(FinanceGroupRepository.class);
        groupMemberRepo = mock(GroupMemberRepository.class);
        withdrawalRepo = mock(GroupWithdrawalRequestRepository.class);
        withdrawalService = mock(GroupWithdrawalService.class);

        AdminUserService adminUserService = new AdminUserService(
                userRepo, walletRepo, transactionRepo, sessionRepo
        );
        AdminUserController adminUserController = new AdminUserController(adminUserService);
        AdminOperationsController adminOperationsController = new AdminOperationsController(
                userRepo, categoryRepo, transactionRepo, groupRepo, groupMemberRepo, withdrawalRepo
        );
        AdminGroupWithdrawalController adminWithdrawalController =
                new AdminGroupWithdrawalController(withdrawalService);

        JwtAuthenticationFilter jwtFilter = new JwtAuthenticationFilter(jwtProvider, userRepo);
        mockMvc = MockMvcBuilders
                .standaloneSetup(adminUserController, adminOperationsController, adminWithdrawalController)
                .setControllerAdvice(new GlobalExceptionHandler())
                .addFilters(jwtFilter)
                .build();

        adminUser = User.builder()
                .userId(1L)
                .nickname("admin")
                .fullName("Quản trị viên")
                .email("admin@keepoo.vn")
                .role(UserRole.ADMIN)
                .status(UserStatus.ACTIVE)
                .createdAt(LocalDateTime.of(2026, 1, 1, 8, 0))
                .build();
        regularUser = User.builder()
                .userId(2L)
                .nickname("nguyenvana")
                .fullName("Nguyễn Văn A")
                .email("a@keepoo.vn")
                .phone("0901234567")
                .role(UserRole.USER)
                .status(UserStatus.ACTIVE)
                .createdAt(LocalDateTime.of(2026, 2, 1, 9, 0))
                .build();

        when(userRepo.findById(1L)).thenReturn(Optional.of(adminUser));
        when(userRepo.findById(2L)).thenReturn(Optional.of(regularUser));
        adminToken = "Bearer " + jwtProvider.generateAccessToken(adminUser);
        userToken = "Bearer " + jwtProvider.generateAccessToken(regularUser);
    }

    @AfterEach
    void tearDown() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void nonAdminCannotAccessAdminEndpoints() throws Exception {
        mockMvc.perform(get("/api/admin/overview").header("Authorization", userToken))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/admin/users").header("Authorization", userToken))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/admin/groups").header("Authorization", userToken))
                .andExpect(status().isForbidden());
    }

    @Test
    void adminCanViewUserDetailUpdateRoleAndRevokeSessions() throws Exception {
        Wallet wallet = Wallet.builder()
                .walletId(11L)
                .user(regularUser)
                .walletName("Ví tiền mặt")
                .walletType(WalletType.PERSONAL)
                .balance(new BigDecimal("1250000"))
                .currency("VND")
                .status(WalletStatus.ACTIVE)
                .build();
        Category cat = Category.builder()
                .categoryId(3L)
                .categoryName("Ăn uống")
                .categoryType(CategoryType.EXPENSE)
                .build();
        Transaction tx = Transaction.builder()
                .transactionId(99L)
                .transactionCode("GD-99")
                .transactionType(TransactionType.EXPENSE)
                .status(TransactionStatus.SUCCESS)
                .amount(new BigDecimal("50000"))
                .description("Cà phê")
                .category(cat)
                .createdBy(regularUser)
                .transactionTime(LocalDateTime.of(2026, 12, 10, 10, 0))
                .build();
        UserSession activeSession = UserSession.builder()
                .sessionId(5L)
                .user(regularUser)
                .refreshToken("rt-123")
                .expiresAt(LocalDateTime.now().plusDays(1))
                .build();

        when(walletRepo.findByUserUserIdOrderByCreatedAtAsc(2L)).thenReturn(List.of(wallet));
        when(transactionRepo.countByCreatedByUserId(2L)).thenReturn(4L);
        when(sessionRepo.countByUser_UserIdAndRevokedAtIsNullAndExpiresAtAfter(eq(2L), any(LocalDateTime.class)))
                .thenReturn(1L);
        when(transactionRepo.findRecentByUserId(eq(2L), any(Pageable.class))).thenReturn(List.of(tx));
        when(userRepo.save(any(User.class))).thenAnswer(inv -> inv.getArgument(0));
        when(userRepo.existsById(2L)).thenReturn(true);
        when(userRepo.countByRoleAndStatus(UserRole.ADMIN, UserStatus.ACTIVE)).thenReturn(2L);
        when(sessionRepo.findAllByUser_UserIdAndRevokedAtIsNull(2L)).thenReturn(List.of(activeSession));

        mockMvc.perform(get("/api/admin/users/2").header("Authorization", adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.nickname").value("nguyenvana"))
                .andExpect(jsonPath("$.totalBalance").value(1250000))
                .andExpect(jsonPath("$.transactionCount").value(4))
                .andExpect(jsonPath("$.activeSessions").value(1))
                .andExpect(jsonPath("$.wallets[0].walletName").value("Ví tiền mặt"))
                .andExpect(jsonPath("$.recentTransactions[0].transactionCode").value("GD-99"));

        // Promote to ADMIN
        mockMvc.perform(patch("/api/admin/users/2/role")
                        .header("Authorization", adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"role\":\"ADMIN\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.role").value("ADMIN"));

        // Admin cannot self-demote
        mockMvc.perform(patch("/api/admin/users/1/role")
                        .header("Authorization", adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"role\":\"USER\"}"))
                .andExpect(status().isBadRequest());

        // Lock user -> also revokes sessions
        mockMvc.perform(patch("/api/admin/users/2/status")
                        .header("Authorization", adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"status\":\"LOCKED\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("LOCKED"));
        assertNotNull(activeSession.getRevokedAt());

        // Revoke sessions endpoint
        mockMvc.perform(post("/api/admin/users/2/revoke-sessions")
                        .header("Authorization", adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.revokedSessions").value(1));
    }

    @Test
    void adminOverviewReportsGroupsAndWithdrawalsReturnEnrichedData() throws Exception {
        when(userRepo.count()).thenReturn(10L);
        when(userRepo.countByStatus(UserStatus.ACTIVE)).thenReturn(8L);
        when(userRepo.countByStatus(UserStatus.LOCKED)).thenReturn(1L);
        when(userRepo.countByStatus(UserStatus.DISABLED)).thenReturn(1L);
        when(userRepo.countByRole(UserRole.ADMIN)).thenReturn(2L);
        when(categoryRepo.count()).thenReturn(12L);
        when(transactionRepo.count()).thenReturn(45L);
        when(transactionRepo.countByStatus(TransactionStatus.SUCCESS)).thenReturn(40L);
        when(transactionRepo.sumAdminByTypeAndPeriod(any(), eq(TransactionStatus.SUCCESS), any(), any()))
                .thenReturn(new BigDecimal("2500000"));
        when(transactionRepo.findRecentAdminTransactions(any(Pageable.class))).thenReturn(List.of());
        when(groupRepo.count()).thenReturn(3L);
        when(groupRepo.countByStatus(GroupStatus.ACTIVE)).thenReturn(2L);
        when(withdrawalRepo.countByStatus(WithdrawalStatus.PENDING)).thenReturn(1L);
        when(withdrawalRepo.sumAmountByStatus(WithdrawalStatus.PENDING)).thenReturn(new BigDecimal("500000"));

        mockMvc.perform(get("/api/admin/overview").header("Authorization", adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.users").value(10))
                .andExpect(jsonPath("$.activeUsers").value(8))
                .andExpect(jsonPath("$.groups").value(3))
                .andExpect(jsonPath("$.pendingWithdrawals").value(1))
                .andExpect(jsonPath("$.monthlySeries.length()").value(6));

        when(transactionRepo.sumAdminByCategoryAndPeriod(eq(TransactionType.EXPENSE), eq(TransactionStatus.SUCCESS), any(), any()))
                .thenReturn(List.<Object[]>of(new Object[]{"Ăn uống", new BigDecimal("1200000"), 8L}));
        when(transactionRepo.sumAdminByCategoryAndPeriod(eq(TransactionType.INCOME), eq(TransactionStatus.SUCCESS), any(), any()))
                .thenReturn(List.<Object[]>of(new Object[]{"Lương", new BigDecimal("5000000"), 1L}));
        when(transactionRepo.countAdminBySourceAndPeriod(eq(TransactionStatus.SUCCESS), any(), any()))
                .thenReturn(List.<Object[]>of(new Object[]{TransactionSource.MANUAL, new BigDecimal("6200000"), 9L}));

        mockMvc.perform(get("/api/admin/reports")
                        .header("Authorization", adminToken)
                        .param("from", "2026-12-01")
                        .param("to", "2026-12-31"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.topExpenseCategories[0].categoryName").value("Ăn uống"))
                .andExpect(jsonPath("$.topIncomeCategories[0].categoryName").value("Lương"))
                .andExpect(jsonPath("$.sourceBreakdown[0].source").value("MANUAL"));

        Wallet groupWallet = Wallet.builder()
                .walletId(50L)
                .walletType(WalletType.GROUP)
                .walletName("Ví quỹ: Du lịch")
                .balance(new BigDecimal("3500000"))
                .currency("VND")
                .status(WalletStatus.ACTIVE)
                .build();
        FinanceGroup group = FinanceGroup.builder()
                .groupId(7L)
                .groupName("Du lịch Đà Lạt")
                .purpose("Quỹ đi chơi")
                .createdBy(regularUser)
                .wallet(groupWallet)
                .status(GroupStatus.ACTIVE)
                .build();
        when(groupRepo.searchAdminGroups(null, null)).thenReturn(List.of(group));
        when(groupMemberRepo.countByIdGroupIdAndStatus(7L, GroupMemberStatus.ACTIVE)).thenReturn(4L);
        when(groupRepo.findById(7L)).thenReturn(Optional.of(group));
        when(groupRepo.save(any(FinanceGroup.class))).thenAnswer(inv -> inv.getArgument(0));

        mockMvc.perform(get("/api/admin/groups").header("Authorization", adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].groupName").value("Du lịch Đà Lạt"))
                .andExpect(jsonPath("$[0].memberCount").value(4))
                .andExpect(jsonPath("$[0].balance").value(3500000));

        mockMvc.perform(patch("/api/admin/groups/7/status")
                        .header("Authorization", adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"status\":\"CLOSED\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("CLOSED"));
        assertEquals(GroupStatus.CLOSED, group.getStatus());

        GroupWithdrawalRequest req = GroupWithdrawalRequest.builder()
                .withdrawalId(21L)
                .group(group)
                .requestedBy(regularUser)
                .amount(new BigDecimal("500000"))
                .bankName("Vietcombank")
                .accountNumber("0123456789")
                .accountName("NGUYEN VAN A")
                .status(WithdrawalStatus.APPROVED)
                .processedBy(adminUser)
                .build();
        when(withdrawalService.listForAdmin(null)).thenReturn(List.of(req));

        mockMvc.perform(get("/api/admin/group-withdrawals")
                        .header("Authorization", adminToken)
                        .param("status", "ALL"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].groupName").value("Du lịch Đà Lạt"))
                .andExpect(jsonPath("$[0].requestedByNickname").value("nguyenvana"))
                .andExpect(jsonPath("$[0].status").value("APPROVED"));

        when(transactionRepo.searchAdminTransactions(any(), any(), any(), any(), any(), any(PageRequest.class)))
                .thenReturn(new PageImpl<>(List.of()));
        mockMvc.perform(get("/api/admin/transactions")
                        .header("Authorization", adminToken)
                        .param("from", "2026-12-01")
                        .param("to", "2026-12-13"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElements").value(0));
        verify(transactionRepo).searchAdminTransactions(any(), any(), any(), any(), any(), any(PageRequest.class));
    }
}
