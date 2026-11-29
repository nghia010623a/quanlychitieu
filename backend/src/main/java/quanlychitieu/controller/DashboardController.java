package quanlychitieu.controller;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import quanlychitieu.dto.WalletDtos.DashboardResponse;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.WalletService;

@RestController
@RequestMapping("/api/dashboard")
public class DashboardController {

    private final WalletService walletService;

    public DashboardController(WalletService walletService) {
        this.walletService = walletService;
    }

    @GetMapping
    public ResponseEntity<DashboardResponse> getDashboard() {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(walletService.getDashboard(userId));
    }
}
