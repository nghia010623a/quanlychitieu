package quanlychitieu.service;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.net.http.HttpTimeoutException;
import java.time.Duration;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import quanlychitieu.exception.ApiException;

@Component
public class GeminiClient {

    private final String apiKey;
    private final String model;
    private final String baseUrl;
    private final int timeoutSeconds;
    private final ObjectMapper objectMapper;
    private final HttpClient httpClient;

    public GeminiClient(
            @Value("${app.ai.gemini.api-key:}") String apiKey,
            @Value("${app.ai.gemini.model:gemini-3.5-flash-lite}") String model,
            @Value("${app.ai.gemini.base-url:https://generativelanguage.googleapis.com}") String baseUrl,
            @Value("${app.ai.gemini.timeout-seconds:25}") int timeoutSeconds,
            ObjectMapper objectMapper
    ) {
        this.apiKey = apiKey == null ? "" : apiKey.trim();
        this.model = model == null || model.isBlank() ? "gemini-3.5-flash-lite" : model.trim();
        this.baseUrl = baseUrl == null || baseUrl.isBlank()
                ? "https://generativelanguage.googleapis.com"
                : baseUrl.replaceAll("/+$", "");
        this.timeoutSeconds = Math.max(5, timeoutSeconds);
        this.objectMapper = objectMapper;
        this.httpClient = HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(Math.min(10, this.timeoutSeconds)))
                .build();
    }

    public boolean isConfigured() {
        return !apiKey.isBlank();
    }

    public JsonNode generateStructuredJson(
            String systemInstruction,
            String userText,
            Map<String, Object> responseSchema
    ) {
        List<Map<String, Object>> parts = List.of(Map.of("text", userText));
        return callGenerateContent(systemInstruction, parts, responseSchema);
    }

    public JsonNode generateStructuredJsonFromImage(
            String systemInstruction,
            String userPrompt,
            byte[] imageBytes,
            String mimeType,
            Map<String, Object> responseSchema
    ) {
        String encoded = Base64.getEncoder().encodeToString(imageBytes);
        List<Map<String, Object>> parts = List.of(
                Map.of("text", userPrompt),
                Map.of("inlineData", Map.of(
                        "mimeType", mimeType,
                        "data", encoded
                ))
        );
        return callGenerateContent(systemInstruction, parts, responseSchema);
    }

    private JsonNode callGenerateContent(
            String systemInstruction,
            List<Map<String, Object>> userParts,
            Map<String, Object> responseSchema
    ) {
        if (!isConfigured()) {
            throw new ApiException(
                    HttpStatus.SERVICE_UNAVAILABLE,
                    "AI_NOT_CONFIGURED",
                    "Chưa cấu hình GEMINI_API_KEY trong backend/.env để sử dụng tính năng AI"
            );
        }

        Map<String, Object> payload = new LinkedHashMap<>();
        payload.put("systemInstruction", Map.of(
                "parts", List.of(Map.of("text", systemInstruction))
        ));
        payload.put("contents", List.of(Map.of(
                "role", "user",
                "parts", userParts
        )));

        Map<String, Object> genConfig = new LinkedHashMap<>();
        genConfig.put("temperature", 0.1);
        genConfig.put("responseMimeType", "application/json");
        if (responseSchema != null && !responseSchema.isEmpty()) {
            genConfig.put("responseSchema", responseSchema);
        }
        payload.put("generationConfig", genConfig);

        try {
            String requestBody = objectMapper.writeValueAsString(payload);
            String endpoint = baseUrl + "/v1beta/models/" + model + ":generateContent";

            HttpRequest request = HttpRequest.newBuilder()
                    .uri(URI.create(endpoint))
                    .timeout(Duration.ofSeconds(timeoutSeconds))
                    .header("Content-Type", "application/json; charset=utf-8")
                    .header("x-goog-api-key", apiKey)
                    .POST(HttpRequest.BodyPublishers.ofString(requestBody))
                    .build();

            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
            int status = response.statusCode();
            if (status == 429) {
                throw new ApiException(
                        HttpStatus.TOO_MANY_REQUESTS,
                        "AI_RATE_LIMITED",
                        "Hệ thống AI đang quá tải, vui lòng thử lại sau giây lát"
                );
            }
            if (status < 200 || status >= 300) {
                String upstreamDetail = extractUpstreamErrorMessage(response.body());
                String suffix = upstreamDetail.isEmpty() ? "" : (" Chi tiết: " + upstreamDetail);
                throw new ApiException(
                        HttpStatus.BAD_GATEWAY,
                        "AI_UPSTREAM_ERROR",
                        "Dịch vụ Gemini AI trả về lỗi (" + status + "). Vui lòng kiểm tra GEMINI_API_KEY hoặc GEMINI_MODEL." + suffix
                );
            }

            JsonNode root = objectMapper.readTree(response.body());
            String responseText = extractResponseText(root);
            if (responseText.isBlank()) {
                throw new ApiException(
                        HttpStatus.UNPROCESSABLE_ENTITY,
                        "AI_EMPTY_RESPONSE",
                        "AI không trích xuất được dữ liệu từ nội dung gửi lên"
                );
            }

            String rawJson = stripCodeFences(responseText);
            return objectMapper.readTree(rawJson);
        } catch (ApiException e) {
            throw e;
        } catch (HttpTimeoutException e) {
            throw new ApiException(
                    HttpStatus.GATEWAY_TIMEOUT,
                    "AI_TIMEOUT",
                    "Kết nối tới Gemini AI quá thời gian chờ, vui lòng thử lại"
            );
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new ApiException(
                    HttpStatus.GATEWAY_TIMEOUT,
                    "AI_INTERRUPTED",
                    "Yêu cầu phân tích AI bị gián đoạn"
            );
        } catch (Exception e) {
            throw new ApiException(
                    HttpStatus.BAD_GATEWAY,
                    "AI_PARSE_ERROR",
                    "Không thể xử lý phản hồi từ Gemini AI: " + e.getMessage()
            );
        }
    }

    private String extractResponseText(JsonNode root) {
        JsonNode parts = root.path("candidates").path(0).path("content").path("parts");
        if (parts.isArray()) {
            for (JsonNode part : parts) {
                if (part.path("thought").asBoolean(false)) {
                    continue;
                }
                String text = part.path("text").asText("");
                if (!text.isBlank()) {
                    return text;
                }
            }
        }
        return root.path("candidates").path(0).path("content").path("parts").path(0).path("text").asText("");
    }

    private String extractUpstreamErrorMessage(String responseBody) {
        if (responseBody == null || responseBody.isBlank()) {
            return "";
        }
        try {
            JsonNode node = objectMapper.readTree(responseBody);
            String msg = node.path("error").path("message").asText("").trim();
            return msg.length() > 240 ? msg.substring(0, 240) + "..." : msg;
        } catch (Exception ignored) {
            return "";
        }
    }

    private String stripCodeFences(String text) {
        String trimmed = text.trim();
        if (trimmed.startsWith("```")) {
            int firstNewline = trimmed.indexOf('\n');
            if (firstNewline > 0) {
                trimmed = trimmed.substring(firstNewline + 1);
            }
            if (trimmed.endsWith("```")) {
                trimmed = trimmed.substring(0, trimmed.length() - 3);
            }
        }
        return trimmed.trim();
    }
}
