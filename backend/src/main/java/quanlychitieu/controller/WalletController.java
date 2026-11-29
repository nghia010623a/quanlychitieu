package quanlychitieu.controller;

import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import quanlychitieu.dto.WalletDtos.CreateWalletRequest;
import quanlychitieu.dto.WalletDtos.UpdateWalletRequest;
import quanlychitieu.dto.WalletDtos.WalletDetailResponse;
import quanlychitieu.dto.WalletDtos.WalletDto;
import quanlychitieu.dto.WalletDtos.WalletListResponse;
import quanlychitieu.enums.TransactionType;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.WalletService;

@RestController
@RequestMapping("/api/wallets")
public class WalletController {

    private final WalletService walletService;

    public WalletController(WalletService walletService) {
        this.walletService = walletService;
    }

    @GetMapping
    public ResponseEntity<WalletListResponse> getWallets() {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(walletService.getWallets(userId));
    }

    @GetMapping("/{walletId}")
    public ResponseEntity<WalletDetailResponse> getWalletDetail(
            @PathVariable Long walletId,
            @RequestParam(required = false) TransactionType type,
            @RequestParam(required = false) Integer month,
            @RequestParam(required = false) Integer year
    ) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(walletService.getWalletDetail(userId, walletId, type, month, year));
    }

    @PostMapping
    public ResponseEntity<WalletDto> createWallet(@RequestBody CreateWalletRequest request) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(walletService.createWallet(userId, request));
    }

    @PutMapping("/{walletId}")
    public ResponseEntity<WalletDto> updateWallet(
            @PathVariable Long walletId,
            @RequestBody UpdateWalletRequest request
    ) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(walletService.updateWallet(userId, walletId, request));
    }

    @DeleteMapping("/{walletId}")
    public ResponseEntity<Map<String, String>> deleteWallet(@PathVariable Long walletId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        walletService.deleteWallet(userId, walletId);
        return ResponseEntity.ok(Map.of("message", "Đã xóa ví thành công"));
    }
}
