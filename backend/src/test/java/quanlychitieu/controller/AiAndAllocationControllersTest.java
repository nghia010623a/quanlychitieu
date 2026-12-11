package quanlychitieu.controller;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doNothing;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import quanlychitieu.config.SecurityConfig;
import quanlychitieu.dto.AiDtos.NlpParseResponse;
import quanlychitieu.dto.AiDtos.ParsedTransactionDraft;
import quanlychitieu.dto.AiDtos.ReceiptOcrResponse;
import quanlychitieu.dto.AllocationDtos.AllocationRuleDto;
import quanlychitieu.dto.AllocationDtos.AllocationRuleItemDto;
import quanlychitieu.dto.AllocationDtos.TargetFundOptionDto;
import quanlychitieu.dto.TransactionDtos.TransactionDto;
import quanlychitieu.entity.User;
import quanlychitieu.enums.CategoryType;
import quanlychitieu.enums.TransactionSource;
import quanlychitieu.enums.TransactionStatus;
import quanlychitieu.enums.TransactionType;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.enums.WalletType;
import quanlychitieu.exception.GlobalExceptionHandler;
import quanlychitieu.repository.UserRepository;
import quanlychitieu.security.JwtAuthenticationFilter;
import quanlychitieu.security.JwtTokenProvider;
import quanlychitieu.service.AiTransactionService;
import quanlychitieu.service.AllocationRuleService;
import quanlychitieu.service.ReceiptStorageService;
import quanlychitieu.service.ReceiptStorageService.LoadedReceipt;
import quanlychitieu.service.TransactionService;

@WebMvcTest(controllers = {
        AiTransactionController.class,
        AllocationRuleController.class,
        ReceiptController.class
})
@Import({SecurityConfig.class, JwtAuthenticationFilter.class, JwtTokenProvider.class, GlobalExceptionHandler.class})
@TestPropertySource(properties = {
        "jwt.secret=KeepooTestSecretKeyThatIsLongEnoughForHmacSha256!",
        "jwt.access-expiration-ms=900000",
        "jwt.refresh-expiration-ms=604800000"
})
class AiAndAllocationControllersTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JwtTokenProvider jwtTokenProvider;

    @MockitoBean
    private AiTransactionService aiTransactionService;

    @MockitoBean
    private TransactionService transactionService;

    @MockitoBean
    private AllocationRuleService allocationRuleService;

    @MockitoBean
    private ReceiptStorageService receiptStorageService;

    @MockitoBean
    private UserRepository userRepo;

    private String bearerHeader;

    @BeforeEach
    void setUp() {
        User activeUser = User.builder()
                .userId(1L)
                .nickname("demo")
                .email("demo@keepoo.vn")
                .fullName("Demo User")
                .status(UserStatus.ACTIVE)
                .build();
        when(userRepo.findById(1L)).thenReturn(Optional.of(activeUser));
        bearerHeader = "Bearer " + jwtTokenProvider.generateAccessToken(activeUser);
    }

    @Test
    void protectedAiAndAllocationEndpointsRequireJwt() throws Exception {
        mockMvc.perform(post("/api/ai/transactions/parse-text")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"text\":\"Ăn sáng 35k\"}"))
                .andExpect(status().isUnauthorized());

        mockMvc.perform(get("/api/allocation-rules"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void parseTextAndConfirmBatchWorkWithJwt() throws Exception {
        ParsedTransactionDraft draft = new ParsedTransactionDraft(
                TransactionType.EXPENSE,
                new BigDecimal("35000.00"),
                "Ăn sáng",
                "",
                1L,
                "Ví tiền mặt",
                10L,
                "Ăn uống",
                LocalDateTime.of(2026, 12, 3, 7, 30),
                TransactionSource.NLP,
                null,
                "{\"aiSource\":\"NLP\"}",
                0.95
        );
        when(aiTransactionService.parseNaturalLanguage(1L, "Ăn sáng 35k ví tiền mặt"))
                .thenReturn(new NlpParseResponse("Ăn sáng 35k ví tiền mặt", List.of(draft), null));

        mockMvc.perform(post("/api/ai/transactions/parse-text")
                        .header("Authorization", bearerHeader)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"text\":\"Ăn sáng 35k ví tiền mặt\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.drafts[0].title").value("Ăn sáng"))
                .andExpect(jsonPath("$.drafts[0].amount").value(35000.00))
                .andExpect(jsonPath("$.drafts[0].source").value("NLP"));

        TransactionDto saved = new TransactionDto(
                55L, "GD20261203-ABC123", TransactionType.EXPENSE, TransactionStatus.SUCCESS,
                new BigDecimal("35000.00"), "Ăn sáng", "", "Ăn sáng",
                LocalDateTime.of(2026, 12, 3, 7, 30), LocalDateTime.of(2026, 12, 3, 7, 30),
                1L, "Ví tiền mặt", 10L, "Ăn uống", CategoryType.EXPENSE,
                null, TransactionSource.NLP, "{\"aiSource\":\"NLP\"}"
        );
        when(transactionService.createBatchTransactions(eq(1L), any())).thenReturn(List.of(saved));

        mockMvc.perform(post("/api/ai/transactions/confirm-batch")
                        .header("Authorization", bearerHeader)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "transactions": [
                                    {
                                      "transactionType": "EXPENSE",
                                      "walletId": 1,
                                      "categoryId": 10,
                                      "amount": 35000,
                                      "title": "Ăn sáng",
                                      "source": "NLP"
                                    }
                                  ]
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.createdCount").value(1))
                .andExpect(jsonPath("$.transactions[0].transactionId").value(55));
    }

    @Test
    void parseReceiptBase64AndServeReceiptImageWork() throws Exception {
        ParsedTransactionDraft draft = new ParsedTransactionDraft(
                TransactionType.EXPENSE,
                new BigDecimal("79000.00"),
                "Highlands Coffee",
                "",
                1L,
                "Ví tiền mặt",
                10L,
                "Ăn uống",
                LocalDateTime.of(2026, 12, 3, 9, 15),
                TransactionSource.OCR,
                "/api/receipts/receipt_test.png",
                null,
                0.92
        );
        when(aiTransactionService.extractReceiptBase64(eq(1L), any(), eq("image/png"), eq("bill.png")))
                .thenReturn(new ReceiptOcrResponse(
                        "Highlands Coffee",
                        new BigDecimal("79000.00"),
                        LocalDateTime.of(2026, 12, 3, 9, 15),
                        "/api/receipts/receipt_test.png",
                        List.of(),
                        draft,
                        null
                ));

        mockMvc.perform(post("/api/ai/transactions/parse-receipt-base64")
                        .header("Authorization", bearerHeader)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"imageBase64\":\"iVBORw0KGgo=\",\"mimeType\":\"image/png\",\"fileName\":\"bill.png\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.merchantName").value("Highlands Coffee"))
                .andExpect(jsonPath("$.receiptImageUrl").value("/api/receipts/receipt_test.png"));

        when(receiptStorageService.load("receipt_test.png"))
                .thenReturn(new LoadedReceipt(new ByteArrayResource(new byte[]{1, 2, 3}), MediaType.IMAGE_PNG));

        mockMvc.perform(get("/api/receipts/receipt_test.png"))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.IMAGE_PNG));
    }

    @Test
    void allocationRuleCrudEndpointsWorkWithJwt() throws Exception {
        AllocationRuleDto ruleDto = new AllocationRuleDto(
                10L, "Chia lương", 1L, "Ví lương", true,
                new BigDecimal("20.00"),
                List.of(new AllocationRuleItemDto(
                        1L, 2L, "Quỹ Tiết Kiệm", WalletType.PERSONAL,
                        new BigDecimal("500000"), new BigDecimal("20.00")
                )),
                LocalDateTime.now(), LocalDateTime.now()
        );
        when(allocationRuleService.getRules(1L)).thenReturn(List.of(ruleDto));
        when(allocationRuleService.getAvailableTargetFunds(1L)).thenReturn(List.of(
                new TargetFundOptionDto(2L, "Quỹ Tiết Kiệm", WalletType.PERSONAL, new BigDecimal("500000"), "VND")
        ));
        when(allocationRuleService.createRule(eq(1L), any())).thenReturn(ruleDto);
        when(allocationRuleService.toggleRule(1L, 10L, false)).thenReturn(ruleDto);
        doNothing().when(allocationRuleService).deleteRule(1L, 10L);

        mockMvc.perform(get("/api/allocation-rules").header("Authorization", bearerHeader))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].ruleName").value("Chia lương"));

        mockMvc.perform(get("/api/allocation-rules/target-funds").header("Authorization", bearerHeader))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].walletName").value("Quỹ Tiết Kiệm"));

        mockMvc.perform(post("/api/allocation-rules")
                        .header("Authorization", bearerHeader)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "ruleName": "Chia lương",
                                  "sourceWalletId": 1,
                                  "isActive": true,
                                  "items": [{"targetWalletId": 2, "percentage": 20}]
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.ruleId").value(10));

        mockMvc.perform(patch("/api/allocation-rules/10/toggle")
                        .header("Authorization", bearerHeader)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"isActive\":false}"))
                .andExpect(status().isOk());

        mockMvc.perform(delete("/api/allocation-rules/10").header("Authorization", bearerHeader))
                .andExpect(status().isOk());
    }
}
