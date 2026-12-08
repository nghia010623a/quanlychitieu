package quanlychitieu.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.math.BigDecimal;
import java.nio.file.Path;
import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.http.HttpStatus;

import com.fasterxml.jackson.databind.ObjectMapper;

import quanlychitieu.dto.AiDtos.NlpParseResponse;
import quanlychitieu.dto.AiDtos.ReceiptOcrResponse;
import quanlychitieu.entity.Category;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.CategoryType;
import quanlychitieu.enums.TransactionSource;
import quanlychitieu.enums.TransactionType;
import quanlychitieu.enums.WalletStatus;
import quanlychitieu.enums.WalletType;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.CategoryRepository;
import quanlychitieu.repository.WalletRepository;

class AiTransactionServiceTest {

    @TempDir
    Path tempDir;

    private GeminiClient geminiClient;
    private ReceiptStorageService receiptStorageService;
    private WalletRepository walletRepository;
    private CategoryRepository categoryRepository;
    private ObjectMapper objectMapper;
    private AiTransactionService service;

    private Wallet cashWallet;
    private Wallet momoWallet;
    private Category foodCat;
    private Category transportCat;

    @BeforeEach
    void setUp() {
        geminiClient = mock(GeminiClient.class);
        receiptStorageService = new ReceiptStorageService(tempDir.toString());
        walletRepository = mock(WalletRepository.class);
        categoryRepository = mock(CategoryRepository.class);
        objectMapper = new ObjectMapper();
        service = new AiTransactionService(
                geminiClient,
                receiptStorageService,
                walletRepository,
                categoryRepository,
                objectMapper
        );

        cashWallet = Wallet.builder()
                .walletId(1L)
                .walletName("Ví tiền mặt")
                .walletType(WalletType.PERSONAL)
                .status(WalletStatus.ACTIVE)
                .balance(new BigDecimal("1000000.00"))
                .build();
        momoWallet = Wallet.builder()
                .walletId(2L)
                .walletName("Momo")
                .walletType(WalletType.PERSONAL)
                .status(WalletStatus.ACTIVE)
                .balance(new BigDecimal("500000.00"))
                .build();

        foodCat = Category.builder()
                .categoryId(10L)
                .categoryName("Ăn uống")
                .categoryType(CategoryType.EXPENSE)
                .build();
        transportCat = Category.builder()
                .categoryId(11L)
                .categoryName("Di chuyển")
                .categoryType(CategoryType.EXPENSE)
                .build();

        when(walletRepository.findByUserUserIdAndWalletTypeAndStatusOrderByCreatedAtAsc(
                1L, WalletType.PERSONAL, WalletStatus.ACTIVE
        )).thenReturn(List.of(cashWallet, momoWallet));
        when(categoryRepository.findVisibleForUser(1L))
                .thenReturn(List.of(foodCat, transportCat));
    }

    @Test
    void parseNaturalLanguageSplitsSingleSentenceIntoTwoMappedDrafts() throws Exception {
        String aiJson = """
                {
                  "transactions": [
                    {
                      "transactionType": "EXPENSE",
                      "amount": 35000,
                      "title": "Ăn sáng",
                      "note": "",
                      "walletId": 1,
                      "walletHint": "Ví tiền mặt",
                      "categoryId": 10,
                      "categoryHint": "Ăn uống",
                      "transactionTime": "2026-12-03T07:30:00",
                      "confidence": 0.96
                    },
                    {
                      "transactionType": "EXPENSE",
                      "amount": 60000,
                      "title": "Đổ xăng",
                      "note": "Momo",
                      "walletId": 2,
                      "walletHint": "Momo",
                      "categoryId": 11,
                      "categoryHint": "Di chuyển",
                      "transactionTime": "2026-12-03T08:00:00",
                      "confidence": 0.94
                    }
                  ],
                  "warning": ""
                }
                """;
        when(geminiClient.generateStructuredJson(anyString(), anyString(), any()))
                .thenReturn(objectMapper.readTree(aiJson));

        NlpParseResponse response = service.parseNaturalLanguage(
                1L, "Ăn sáng 35k ví tiền mặt, đổ xăng 60k Momo"
        );

        assertEquals(2, response.drafts().size());
        assertEquals(new BigDecimal("35000.00"), response.drafts().get(0).amount());
        assertEquals(1L, response.drafts().get(0).walletId());
        assertEquals(10L, response.drafts().get(0).categoryId());
        assertEquals(TransactionSource.NLP, response.drafts().get(0).source());

        assertEquals(new BigDecimal("60000.00"), response.drafts().get(1).amount());
        assertEquals(2L, response.drafts().get(1).walletId());
        assertEquals(11L, response.drafts().get(1).categoryId());
        assertEquals(TransactionType.EXPENSE, response.drafts().get(1).transactionType());
    }

    @Test
    void parseNaturalLanguageRejectsSentenceWithoutTransactions() throws Exception {
        String aiJson = """
                {
                  "transactions": [],
                  "warning": "Câu nhập không chứa thông tin thu chi hợp lệ."
                }
                """;
        when(geminiClient.generateStructuredJson(anyString(), anyString(), any()))
                .thenReturn(objectMapper.readTree(aiJson));

        ApiException ex = assertThrows(
                ApiException.class,
                () -> service.parseNaturalLanguage(1L, "Hôm nay trời đẹp quá")
        );
        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatus());
        assertTrue(ex.getMessage().contains("thu chi"));
    }

    @Test
    void extractReceiptSavesImageAndReturnsStructuredOcrDraft() throws Exception {
        String ocrJson = """
                {
                  "isReadable": true,
                  "errorReason": "",
                  "merchantName": "Highlands Coffee",
                  "totalAmount": 79000,
                  "transactionDate": "2026-12-03T09:15:00",
                  "categoryId": 10,
                  "categoryHint": "Ăn uống",
                  "walletId": 2,
                  "note": "Thanh toán QR",
                  "items": [
                    {"name": "Phin Sữa Đá", "quantity": 1, "price": 45000},
                    {"name": "Bánh mì que", "quantity": 1, "price": 34000}
                  ]
                }
                """;
        when(geminiClient.generateStructuredJsonFromImage(anyString(), anyString(), any(), eq("image/png"), any()))
                .thenReturn(objectMapper.readTree(ocrJson));

        byte[] fakePng = new byte[]{(byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A};
        ReceiptOcrResponse res = service.extractReceiptBytes(1L, fakePng, "image/png", "bill.png");

        assertEquals("Highlands Coffee", res.merchantName());
        assertEquals(new BigDecimal("79000.00"), res.totalAmount());
        assertNotNull(res.receiptImageUrl());
        assertTrue(res.receiptImageUrl().startsWith("/api/receipts/"));
        assertEquals(2, res.items().size());
        assertEquals(TransactionSource.OCR, res.draft().source());
        assertEquals(10L, res.draft().categoryId());
        assertEquals(2L, res.draft().walletId());
    }

    @Test
    void extractReceiptRejectsBlurryImage() throws Exception {
        String blurryJson = """
                {
                  "isReadable": false,
                  "errorReason": "Ảnh hóa đơn quá mờ, không đọc được tổng tiền.",
                  "merchantName": "",
                  "totalAmount": 0
                }
                """;
        when(geminiClient.generateStructuredJsonFromImage(anyString(), anyString(), any(), eq("image/jpeg"), any()))
                .thenReturn(objectMapper.readTree(blurryJson));

        byte[] fakeJpg = new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, 0x00};
        ApiException ex = assertThrows(
                ApiException.class,
                () -> service.extractReceiptBytes(1L, fakeJpg, "image/jpeg", "blur.jpg")
        );
        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatus());
        assertTrue(ex.getMessage().contains("mờ"));
    }

    @Test
    void receiptStorageRejectsPathTraversal() {
        ApiException ex = assertThrows(
                ApiException.class,
                () -> receiptStorageService.load("../secret.env")
        );
        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatus());
    }
}
