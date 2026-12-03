package quanlychitieu.service;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.core.io.UrlResource;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;

import quanlychitieu.exception.ApiException;

@Service
public class ReceiptStorageService {

    private static final long MAX_BYTES = 10L * 1024 * 1024; // 10 MB

    private static final Map<String, String> MIME_TO_EXT = Map.of(
            "image/jpeg", "jpg",
            "image/jpg", "jpg",
            "image/png", "png",
            "image/webp", "webp"
    );

    private final Path storageRoot;

    public ReceiptStorageService(
            @Value("${app.storage.receipts-dir:uploads/receipts}") String receiptsDir
    ) {
        this.storageRoot = Paths.get(receiptsDir).toAbsolutePath().normalize();
    }

    public StoredReceipt store(byte[] bytes, String mimeType, String originalFilename) {
        if (bytes == null || bytes.length == 0) {
            throw ApiException.badRequest("Vui lòng chọn ảnh hóa đơn hợp lệ");
        }
        if (bytes.length > MAX_BYTES) {
            throw ApiException.badRequest("Ảnh hóa đơn vượt quá dung lượng tối đa 10MB");
        }

        String normalizedMime = normalizeMimeType(mimeType, originalFilename);
        String ext = MIME_TO_EXT.get(normalizedMime);
        if (ext == null) {
            throw ApiException.badRequest("Chỉ hỗ trợ ảnh định dạng JPG, PNG hoặc WEBP");
        }

        String storedName = UUID.randomUUID().toString().replace("-", "") + "." + ext;
        try {
            Files.createDirectories(storageRoot);
            Path target = storageRoot.resolve(storedName).normalize();
            if (!target.startsWith(storageRoot)) {
                throw ApiException.badRequest("Đường dẫn lưu ảnh không hợp lệ");
            }
            Files.write(target, bytes);
            return new StoredReceipt(storedName, "/api/receipts/" + storedName, normalizedMime);
        } catch (IOException e) {
            throw new ApiException(
                    org.springframework.http.HttpStatus.INTERNAL_SERVER_ERROR,
                    "STORAGE_ERROR",
                    "Không thể lưu ảnh hóa đơn lên máy chủ"
            );
        }
    }

    public LoadedReceipt load(String filename) {
        if (filename == null || filename.isBlank()
                || filename.contains("..") || filename.contains("/") || filename.contains("\\")) {
            throw ApiException.badRequest("Tên file ảnh hóa đơn không hợp lệ");
        }
        try {
            Path resolved = storageRoot.resolve(filename).normalize();
            if (!resolved.startsWith(storageRoot) || !Files.exists(resolved) || !Files.isRegularFile(resolved)) {
                throw ApiException.notFound("Không tìm thấy ảnh hóa đơn");
            }
            Resource resource = new UrlResource(resolved.toUri());
            String contentType = Files.probeContentType(resolved);
            if (contentType == null) {
                contentType = inferMimeFromName(filename);
            }
            return new LoadedReceipt(resource, MediaType.parseMediaType(contentType));
        } catch (ApiException e) {
            throw e;
        } catch (Exception e) {
            throw ApiException.notFound("Không thể đọc ảnh hóa đơn");
        }
    }

    private String normalizeMimeType(String mimeType, String originalFilename) {
        if (mimeType != null && !mimeType.isBlank()) {
            String lower = mimeType.trim().toLowerCase(Locale.ROOT);
            int semi = lower.indexOf(';');
            if (semi > 0) {
                lower = lower.substring(0, semi).trim();
            }
            if ("image/jpg".equals(lower)) {
                return "image/jpeg";
            }
            if (MIME_TO_EXT.containsKey(lower)) {
                return lower;
            }
        }
        return inferMimeFromName(originalFilename);
    }

    private String inferMimeFromName(String filename) {
        if (filename == null) {
            return "image/jpeg";
        }
        String lower = filename.toLowerCase(Locale.ROOT);
        if (lower.endsWith(".png")) {
            return "image/png";
        }
        if (lower.endsWith(".webp")) {
            return "image/webp";
        }
        if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) {
            return "image/jpeg";
        }
        return "application/octet-stream";
    }

    public record StoredReceipt(String fileName, String publicUrl, String mimeType) {
    }

    public record LoadedReceipt(Resource resource, MediaType mediaType) {
    }
}
