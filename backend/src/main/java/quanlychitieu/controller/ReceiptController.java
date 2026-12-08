package quanlychitieu.controller;

import java.util.concurrent.TimeUnit;

import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import quanlychitieu.service.ReceiptStorageService;
import quanlychitieu.service.ReceiptStorageService.LoadedReceipt;

@RestController
@RequestMapping("/api/receipts")
public class ReceiptController {

    private final ReceiptStorageService receiptStorageService;

    public ReceiptController(ReceiptStorageService receiptStorageService) {
        this.receiptStorageService = receiptStorageService;
    }

    @GetMapping("/{filename:.+}")
    public ResponseEntity<Resource> getReceipt(@PathVariable String filename) {
        LoadedReceipt loaded = receiptStorageService.load(filename);
        return ResponseEntity.ok()
                .contentType(loaded.mediaType())
                .cacheControl(CacheControl.maxAge(7, TimeUnit.DAYS).cachePublic())
                .body(loaded.resource());
    }
}
