package quanlychitieu.service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import quanlychitieu.dto.AiDtos.NlpParseResponse;
import quanlychitieu.dto.AiDtos.ParsedTransactionDraft;
import quanlychitieu.dto.AiDtos.ReceiptLineItemDto;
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
import quanlychitieu.service.ReceiptStorageService.StoredReceipt;

@Service
public class AiTransactionService {

    private static final ZoneId VN_ZONE = ZoneId.of("Asia/Ho_Chi_Minh");

    private final GeminiClient geminiClient;
    private final ReceiptStorageService receiptStorageService;
    private final WalletRepository walletRepository;
    private final CategoryRepository categoryRepository;
    private final ObjectMapper objectMapper;

    public AiTransactionService(
            GeminiClient geminiClient,
            ReceiptStorageService receiptStorageService,
            WalletRepository walletRepository,
            CategoryRepository categoryRepository,
            ObjectMapper objectMapper
    ) {
        this.geminiClient = geminiClient;
        this.receiptStorageService = receiptStorageService;
        this.walletRepository = walletRepository;
        this.categoryRepository = categoryRepository;
        this.objectMapper = objectMapper;
    }

    @Transactional(readOnly = true)
    public NlpParseResponse parseNaturalLanguage(Long userId, String text) {
        String cleanText = text == null ? "" : text.trim();
        if (cleanText.isEmpty()) {
            throw ApiException.badRequest("Vui lòng nhập nội dung giao dịch để AI phân tích");
        }
        if (cleanText.length() > 1000) {
            throw ApiException.badRequest("Nội dung nhập quá dài (tối đa 1000 ký tự)");
        }

        List<Wallet> wallets = walletRepository.findByUserUserIdAndWalletTypeAndStatusOrderByCreatedAtAsc(
                userId,
                WalletType.PERSONAL,
                WalletStatus.ACTIVE
        );
        List<Category> categories = categoryRepository.findVisibleForUser(userId);

        String systemPrompt = buildNlpSystemPrompt(wallets, categories);
        JsonNode result = geminiClient.generateStructuredJson(systemPrompt, cleanText, buildNlpResponseSchema());

        JsonNode txArray = result.path("transactions");
        if (!txArray.isArray() || txArray.isEmpty()) {
            String reason = result.path("warning").asText("").trim();
            throw ApiException.badRequest(
                    !reason.isEmpty()
                            ? reason
                            : "Không tìm thấy thông tin thu chi hợp lệ trong câu nhập. Ví dụ: \"Ăn sáng 35k ví tiền mặt, đổ xăng 60k Momo\"."
            );
        }

        Map<Long, Wallet> walletMap = wallets.stream()
                .collect(Collectors.toMap(Wallet::getWalletId, Function.identity(), (a, b) -> a));
        Map<Long, Category> categoryMap = categories.stream()
                .collect(Collectors.toMap(Category::getCategoryId, Function.identity(), (a, b) -> a));

        List<ParsedTransactionDraft> drafts = new ArrayList<>();
        for (JsonNode item : txArray) {
            BigDecimal amount = parsePositiveAmount(item.path("amount"));
            if (amount == null) {
                continue;
            }
            TransactionType txType = parseTransactionType(item.path("transactionType").asText("EXPENSE"));
            Wallet resolvedWallet = resolveWallet(item, walletMap, wallets);
            Category resolvedCategory = resolveCategory(item, txType, categoryMap, categories);
            String title = item.path("title").asText("").trim();
            if (title.isEmpty()) {
                title = resolvedCategory != null ? resolvedCategory.getCategoryName() : txType.name();
            }
            String note = item.path("note").asText("").trim();
            LocalDateTime txTime = parseDateTimeOrNow(item.path("transactionTime").asText(""));
            Double confidence = item.has("confidence") && item.path("confidence").isNumber()
                    ? item.path("confidence").asDouble()
                    : 0.9;

            drafts.add(new ParsedTransactionDraft(
                    txType,
                    amount,
                    title,
                    note,
                    resolvedWallet != null ? resolvedWallet.getWalletId() : null,
                    resolvedWallet != null ? resolvedWallet.getWalletName() : null,
                    resolvedCategory != null ? resolvedCategory.getCategoryId() : null,
                    resolvedCategory != null ? resolvedCategory.getCategoryName() : null,
                    txTime,
                    TransactionSource.NLP,
                    null,
                    buildNlpMetadata(cleanText, confidence),
                    confidence
            ));
        }

        if (drafts.isEmpty()) {
            throw ApiException.badRequest("Không trích xuất được số tiền hợp lệ từ câu nhập. Vui lòng ghi rõ số tiền.");
        }

        String warning = result.path("warning").asText("").trim();
        return new NlpParseResponse(cleanText, drafts, warning.isEmpty() ? null : warning);
    }

    public ReceiptOcrResponse extractReceipt(Long userId, MultipartFile file) {
        if (file == null || file.isEmpty()) {
            throw ApiException.badRequest("Vui lòng chọn hoặc chụp ảnh hóa đơn");
        }
        try {
            return extractReceiptBytes(userId, file.getBytes(), file.getContentType(), file.getOriginalFilename());
        } catch (ApiException e) {
            throw e;
        } catch (Exception e) {
            throw ApiException.badRequest("Không thể đọc dữ liệu file ảnh hóa đơn");
        }
    }

    public ReceiptOcrResponse extractReceiptBase64(
            Long userId,
            String base64Data,
            String mimeType,
            String fileName
    ) {
        if (base64Data == null || base64Data.isBlank()) {
            throw ApiException.badRequest("Thiếu dữ liệu ảnh hóa đơn");
        }
        String cleaned = base64Data.trim();
        String detectedMime = mimeType;
        if (cleaned.startsWith("data:") && cleaned.contains(",")) {
            int commaIdx = cleaned.indexOf(',');
            String header = cleaned.substring(5, commaIdx);
            int semiIdx = header.indexOf(';');
            if (semiIdx > 0 && (detectedMime == null || detectedMime.isBlank())) {
                detectedMime = header.substring(0, semiIdx);
            }
            cleaned = cleaned.substring(commaIdx + 1);
        }

        byte[] bytes;
        try {
            bytes = Base64.getDecoder().decode(cleaned);
        } catch (IllegalArgumentException e) {
            throw ApiException.badRequest("Dữ liệu ảnh base64 không hợp lệ");
        }
        return extractReceiptBytes(userId, bytes, detectedMime, fileName);
    }

    @Transactional(readOnly = true)
    public ReceiptOcrResponse extractReceiptBytes(
            Long userId,
            byte[] imageBytes,
            String mimeType,
            String originalFilename
    ) {
        StoredReceipt stored = receiptStorageService.store(imageBytes, mimeType, originalFilename);

        List<Wallet> wallets = walletRepository.findByUserUserIdAndWalletTypeAndStatusOrderByCreatedAtAsc(
                userId,
                WalletType.PERSONAL,
                WalletStatus.ACTIVE
        );
        List<Category> categories = categoryRepository.findVisibleForUser(userId);

        String systemPrompt = buildOcrSystemPrompt(wallets, categories);
        JsonNode result = geminiClient.generateStructuredJsonFromImage(
                systemPrompt,
                "Hãy đọc hóa đơn trong ảnh này và trích xuất đầy đủ thông tin giao dịch theo đúng schema JSON.",
                imageBytes,
                stored.mimeType(),
                buildOcrResponseSchema()
        );

        boolean readable = result.path("readable").asBoolean(true);
        BigDecimal totalAmount = parsePositiveAmount(result.path("totalAmount"));
        if (!readable || totalAmount == null) {
            String reason = result.path("unreadableReason").asText("").trim();
            throw ApiException.badRequest(
                    !reason.isEmpty()
                            ? reason
                            : "Ảnh hóa đơn bị mờ hoặc không đọc được tổng số tiền. Vui lòng chụp lại rõ nét hơn."
            );
        }

        Map<Long, Wallet> walletMap = wallets.stream()
                .collect(Collectors.toMap(Wallet::getWalletId, Function.identity(), (a, b) -> a));
        Map<Long, Category> categoryMap = categories.stream()
                .collect(Collectors.toMap(Category::getCategoryId, Function.identity(), (a, b) -> a));

        String merchantName = result.path("merchantName").asText("").trim();
        if (merchantName.isEmpty()) {
            merchantName = "Hóa đơn chi tiêu";
        }

        LocalDateTime txDate = parseDateTimeOrNow(result.path("transactionDate").asText(""));
        Wallet resolvedWallet = resolveWallet(result, walletMap, wallets);
        Category resolvedCategory = resolveCategory(result, TransactionType.EXPENSE, categoryMap, categories);

        List<ReceiptLineItemDto> lineItems = new ArrayList<>();
        JsonNode itemsNode = result.path("items");
        if (itemsNode.isArray()) {
            for (JsonNode itemNode : itemsNode) {
                String name = itemNode.path("name").asText("").trim();
                if (name.isEmpty()) {
                    continue;
                }
                int qty = itemNode.has("quantity") && itemNode.path("quantity").isNumber()
                        ? Math.max(1, itemNode.path("quantity").asInt(1))
                        : 1;
                BigDecimal itemAmount = parseNonNegativeAmount(itemNode.path("amount"));
                lineItems.add(new ReceiptLineItemDto(name, qty, itemAmount));
            }
        }

        String note = result.path("note").asText("").trim();
        if (note.isEmpty() && !lineItems.isEmpty()) {
            note = lineItems.stream()
                    .limit(3)
                    .map(ReceiptLineItemDto::name)
                    .collect(Collectors.joining(", "));
            if (lineItems.size() > 3) {
                note += " (+" + (lineItems.size() - 3) + " món)";
            }
        }

        Double confidence = result.has("confidence") && result.path("confidence").isNumber()
                ? result.path("confidence").asDouble()
                : 0.9;

        String metadataJson = buildOcrMetadata(merchantName, stored.publicUrl(), lineItems, confidence);

        ParsedTransactionDraft draft = new ParsedTransactionDraft(
                TransactionType.EXPENSE,
                totalAmount,
                merchantName,
                note,
                resolvedWallet != null ? resolvedWallet.getWalletId() : null,
                resolvedWallet != null ? resolvedWallet.getWalletName() : null,
                resolvedCategory != null ? resolvedCategory.getCategoryId() : null,
                resolvedCategory != null ? resolvedCategory.getCategoryName() : null,
                txDate,
                TransactionSource.OCR,
                stored.publicUrl(),
                metadataJson,
                confidence
        );

        String warning = result.path("warning").asText("").trim();
        return new ReceiptOcrResponse(
                merchantName,
                totalAmount,
                txDate,
                stored.publicUrl(),
                lineItems,
                draft,
                warning.isEmpty() ? null : warning
        );
    }

    private String buildNlpSystemPrompt(List<Wallet> wallets, List<Category> categories) {
        LocalDateTime now = LocalDateTime.now(VN_ZONE);
        StringBuilder sb = new StringBuilder();
        sb.append("Bạn là trợ lý tài chính cá nhân tiếng Việt cho ứng dụng Keepoo.\n");
        sb.append("Nhiệm vụ: phân tích câu nhập ngôn ngữ tự nhiên và tách thành MỘT hoặc NHIỀU giao dịch thu/chi chuẩn xác.\n");
        sb.append("Thời điểm hiện tại (Asia/Ho_Chi_Minh): ")
                .append(now.format(DateTimeFormatter.ISO_LOCAL_DATE_TIME)).append(".\n");
        sb.append("Quy tắc tiền tệ tiếng Việt: '35k' = 35000, '1tr5' / '1.5tr' = 1500000, '2 củ' = 2000000, '500 cành' = 500000.\n");
        sb.append("Chỉ trả về transactionType là 'EXPENSE' hoặc 'INCOME'. Nếu câu không chứa thông tin chi tiêu/thu nhập, trả mảng transactions rỗng và giải thích ở warning.\n");
        appendWalletsAndCategoriesContext(sb, wallets, categories);
        sb.append("Luôn chọn walletId và categoryId từ danh sách trên sao cho khớp tên nhất (không tự bịa ID). Nếu người dùng không nêu ví, chọn ví đầu tiên trong danh sách.");
        return sb.toString();
    }

    private String buildOcrSystemPrompt(List<Wallet> wallets, List<Category> categories) {
        LocalDateTime now = LocalDateTime.now(VN_ZONE);
        StringBuilder sb = new StringBuilder();
        sb.append("Bạn là chuyên gia OCR hóa đơn tiếng Việt/Anh cho ứng dụng Keepoo.\n");
        sb.append("Nhiệm vụ: đọc ảnh hóa đơn, trích xuất merchantName (tên cửa hàng/quán), totalAmount (tổng tiền thanh toán cuối cùng sau thuế/giảm giá, đơn vị VND), transactionDate (ISO-8601 yyyy-MM-dd'T'HH:mm:ss, nếu hóa đơn không ghi giờ thì dùng 12:00:00, nếu không thấy ngày thì để rỗng), danh sách món hàng items, và ánh xạ categoryId phù hợp.\n");
        sb.append("Thời điểm hiện tại: ").append(now.format(DateTimeFormatter.ISO_LOCAL_DATE_TIME)).append(".\n");
        sb.append("Nếu đọc được tổng số tiền trên hóa đơn thì đặt readable = true và luôn điền totalAmount là số VND (VD: 79000). Chỉ đặt readable = false và ghi lý do tiếng Việt vào unreadableReason khi ảnh quá mờ, bị cắt mất tổng tiền, hoặc hoàn toàn không phải hóa đơn/biên lai.\n");
        appendWalletsAndCategoriesContext(sb, wallets, categories);
        sb.append("Chỉ chọn categoryId thuộc loại EXPENSE từ danh sách trên và walletId phù hợp nhất (nếu hóa đơn không ghi phương thức thanh toán rõ ràng thì chọn ví đầu tiên).");
        return sb.toString();
    }

    private void appendWalletsAndCategoriesContext(
            StringBuilder sb,
            List<Wallet> wallets,
            List<Category> categories
    ) {
        sb.append("\nDanh sách VÍ của người dùng:\n");
        if (wallets.isEmpty()) {
            sb.append("- (Chưa có ví)\n");
        } else {
            for (Wallet w : wallets) {
                sb.append("- walletId=").append(w.getWalletId())
                        .append(", walletName=\"").append(w.getWalletName()).append("\"\n");
            }
        }
        sb.append("\nDanh sách DANH MỤC của người dùng:\n");
        if (categories.isEmpty()) {
            sb.append("- (Chưa có danh mục)\n");
        } else {
            for (Category c : categories) {
                sb.append("- categoryId=").append(c.getCategoryId())
                        .append(", categoryName=\"").append(c.getCategoryName())
                        .append("\", type=").append(c.getCategoryType().name()).append("\n");
            }
        }
    }

    private Map<String, Object> buildNlpResponseSchema() {
        Map<String, Object> txProps = new LinkedHashMap<>();
        txProps.put("transactionType", Map.of("type", "STRING", "enum", List.of("EXPENSE", "INCOME")));
        txProps.put("amount", Map.of("type", "NUMBER"));
        txProps.put("title", Map.of("type", "STRING"));
        txProps.put("note", Map.of("type", "STRING"));
        txProps.put("walletId", Map.of("type", "INTEGER", "nullable", true));
        txProps.put("walletHint", Map.of("type", "STRING", "nullable", true));
        txProps.put("categoryId", Map.of("type", "INTEGER", "nullable", true));
        txProps.put("transactionTime", Map.of("type", "STRING", "nullable", true));
        txProps.put("confidence", Map.of("type", "NUMBER"));

        Map<String, Object> txItem = new LinkedHashMap<>();
        txItem.put("type", "OBJECT");
        txItem.put("properties", txProps);
        txItem.put("required", List.of("transactionType", "amount", "title"));

        Map<String, Object> rootProps = new LinkedHashMap<>();
        rootProps.put("transactions", Map.of("type", "ARRAY", "items", txItem));
        rootProps.put("warning", Map.of("type", "STRING", "nullable", true));

        return Map.of(
                "type", "OBJECT",
                "properties", rootProps,
                "required", List.of("transactions")
        );
    }

    private Map<String, Object> buildOcrResponseSchema() {
        Map<String, Object> itemProps = new LinkedHashMap<>();
        itemProps.put("name", Map.of("type", "STRING"));
        itemProps.put("quantity", Map.of("type", "INTEGER"));
        itemProps.put("amount", Map.of("type", "NUMBER"));

        Map<String, Object> lineItemSchema = Map.of(
                "type", "OBJECT",
                "properties", itemProps,
                "required", List.of("name", "amount")
        );

        Map<String, Object> rootProps = new LinkedHashMap<>();
        rootProps.put("readable", Map.of("type", "BOOLEAN"));
        rootProps.put("unreadableReason", Map.of("type", "STRING", "nullable", true));
        rootProps.put("merchantName", Map.of("type", "STRING", "nullable", true));
        rootProps.put("totalAmount", Map.of("type", "NUMBER", "nullable", true));
        rootProps.put("transactionDate", Map.of("type", "STRING", "nullable", true));
        rootProps.put("walletId", Map.of("type", "INTEGER", "nullable", true));
        rootProps.put("categoryId", Map.of("type", "INTEGER", "nullable", true));
        rootProps.put("note", Map.of("type", "STRING", "nullable", true));
        rootProps.put("items", Map.of("type", "ARRAY", "items", lineItemSchema));
        rootProps.put("confidence", Map.of("type", "NUMBER"));
        rootProps.put("warning", Map.of("type", "STRING", "nullable", true));

        return Map.of(
                "type", "OBJECT",
                "properties", rootProps,
                "required", List.of("readable", "merchantName", "totalAmount", "items")
        );
    }

    private Wallet resolveWallet(JsonNode node, Map<Long, Wallet> walletMap, List<Wallet> wallets) {
        if (node.has("walletId") && node.path("walletId").canConvertToLong()) {
            long id = node.path("walletId").asLong();
            if (walletMap.containsKey(id)) {
                return walletMap.get(id);
            }
        }
        String hint = node.path("walletHint").asText("").trim().toLowerCase(Locale.ROOT);
        if (!hint.isEmpty()) {
            for (Wallet w : wallets) {
                if (w.getWalletName() != null
                        && w.getWalletName().toLowerCase(Locale.ROOT).contains(hint)) {
                    return w;
                }
            }
        }
        return wallets.isEmpty() ? null : wallets.get(0);
    }

    private Category resolveCategory(
            JsonNode node,
            TransactionType txType,
            Map<Long, Category> categoryMap,
            List<Category> categories
    ) {
        CategoryType expectedType = txType == TransactionType.INCOME ? CategoryType.INCOME : CategoryType.EXPENSE;
        if (node.has("categoryId") && node.path("categoryId").canConvertToLong()) {
            Category candidate = categoryMap.get(node.path("categoryId").asLong());
            if (candidate != null && candidate.getCategoryType() == expectedType) {
                return candidate;
            }
        }
        return categories.stream()
                .filter(c -> c.getCategoryType() == expectedType)
                .findFirst()
                .orElse(null);
    }

    private TransactionType parseTransactionType(String raw) {
        if ("INCOME".equalsIgnoreCase(raw)) {
            return TransactionType.INCOME;
        }
        return TransactionType.EXPENSE;
    }

    private BigDecimal parsePositiveAmount(JsonNode node) {
        if (node == null || node.isNull() || node.isMissingNode()) {
            return null;
        }
        try {
            BigDecimal val = node.isNumber()
                    ? node.decimalValue()
                    : new BigDecimal(node.asText().replaceAll("[^0-9.]", ""));
            if (val.compareTo(BigDecimal.ZERO) <= 0) {
                return null;
            }
            return val.setScale(2, RoundingMode.HALF_UP);
        } catch (Exception e) {
            return null;
        }
    }

    private BigDecimal parseNonNegativeAmount(JsonNode node) {
        if (node == null || node.isNull() || node.isMissingNode()) {
            return BigDecimal.ZERO;
        }
        try {
            BigDecimal val = node.isNumber()
                    ? node.decimalValue()
                    : new BigDecimal(node.asText().replaceAll("[^0-9.]", ""));
            return val.compareTo(BigDecimal.ZERO) < 0 ? BigDecimal.ZERO : val.setScale(2, RoundingMode.HALF_UP);
        } catch (Exception e) {
            return BigDecimal.ZERO;
        }
    }

    private LocalDateTime parseDateTimeOrNow(String raw) {
        if (raw == null || raw.isBlank()) {
            return LocalDateTime.now(VN_ZONE);
        }
        String trimmed = raw.trim();
        try {
            return LocalDateTime.parse(trimmed);
        } catch (Exception ignored) {
        }
        try {
            return LocalDate.parse(trimmed).atTime(12, 0);
        } catch (Exception ignored) {
        }
        return LocalDateTime.now(VN_ZONE);
    }

    private String buildNlpMetadata(String originalText, Double confidence) {
        try {
            Map<String, Object> meta = new LinkedHashMap<>();
            meta.put("originalText", originalText);
            meta.put("confidence", confidence);
            return objectMapper.writeValueAsString(meta);
        } catch (Exception e) {
            return null;
        }
    }

    private String buildOcrMetadata(
            String merchantName,
            String receiptImageUrl,
            List<ReceiptLineItemDto> items,
            Double confidence
    ) {
        try {
            Map<String, Object> meta = new LinkedHashMap<>();
            meta.put("merchantName", merchantName);
            meta.put("receiptImageUrl", receiptImageUrl);
            meta.put("confidence", confidence);
            meta.put("items", items);
            return objectMapper.writeValueAsString(meta);
        } catch (Exception e) {
            return null;
        }
    }
}
