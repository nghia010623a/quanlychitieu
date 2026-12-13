package quanlychitieu.service;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import quanlychitieu.dto.GroupPaymentDtos.WithdrawalRequest;
import quanlychitieu.entity.*;
import quanlychitieu.enums.*;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.*;

@Service @RequiredArgsConstructor
public class GroupWithdrawalService {
    private final FinanceGroupRepository groups;
    private final GroupMemberRepository members;
    private final GroupWithdrawalRequestRepository requests;
    private final WalletRepository wallets;
    private final UserRepository users;
    private final TransactionRepository transactions;

    @Transactional
    public GroupWithdrawalRequest request(Long userId, Long groupId, WithdrawalRequest input) {
        GroupMember member = members.findByIdGroupIdAndIdUserId(groupId, userId)
                .filter(m -> m.getStatus() == GroupMemberStatus.ACTIVE && m.getRole() == GroupRole.OWNER)
                .orElseThrow(() -> ApiException.forbidden("Chỉ chủ nhóm mới được yêu cầu rút quỹ"));
        if (input == null || input.amount() == null || input.amount().compareTo(BigDecimal.ZERO) <= 0
                || input.bankName() == null || input.accountNumber() == null || input.accountName() == null) {
            throw ApiException.badRequest("Vui lòng nhập số tiền và thông tin tài khoản nhận");
        }
        if (requests.findByGroupGroupIdOrderByCreatedAtDesc(groupId).stream().anyMatch(r -> r.getStatus() == WithdrawalStatus.PENDING)) {
            throw ApiException.badRequest("Quỹ đang có yêu cầu rút tiền chờ xử lý");
        }
        Wallet wallet = wallets.findWithLockByWalletId(member.getGroup().getWallet().getWalletId())
                .orElseThrow(() -> ApiException.badRequest("Ví quỹ không khả dụng"));
        if (wallet.getBalance().compareTo(input.amount()) < 0) throw ApiException.badRequest("Số dư quỹ không đủ");
        return requests.save(GroupWithdrawalRequest.builder().group(member.getGroup()).requestedBy(member.getUser())
                .amount(input.amount()).bankName(input.bankName().trim()).accountNumber(input.accountNumber().trim())
                .accountName(input.accountName().trim()).note(input.note()).status(WithdrawalStatus.PENDING).build());
    }

    @Transactional(readOnly = true)
    public List<GroupWithdrawalRequest> listForGroup(Long userId, Long groupId) {
        members.findByIdGroupIdAndIdUserId(groupId, userId).filter(m -> m.getStatus() == GroupMemberStatus.ACTIVE)
                .orElseThrow(() -> ApiException.forbidden("Bạn không thuộc quỹ nhóm này"));
        return requests.findByGroupGroupIdOrderByCreatedAtDesc(groupId);
    }

    @Transactional(readOnly = true)
    public List<GroupWithdrawalRequest> pendingForAdmin() {
        return requests.findAdminWithdrawals(WithdrawalStatus.PENDING);
    }

    @Transactional(readOnly = true)
    public List<GroupWithdrawalRequest> listForAdmin(WithdrawalStatus status) {
        return requests.findAdminWithdrawals(status);
    }

    @Transactional
    public GroupWithdrawalRequest decide(Long adminId, Long requestId, boolean approved, String note) {
        User admin = users.findById(adminId).orElseThrow(() -> ApiException.unauthorized("Không tìm thấy admin"));
        GroupWithdrawalRequest request = requests.findById(requestId).orElseThrow(() -> ApiException.notFound("Không tìm thấy yêu cầu rút tiền"));
        if (request.getStatus() != WithdrawalStatus.PENDING) throw ApiException.badRequest("Yêu cầu đã được xử lý");
        request.setProcessedBy(admin); request.setProcessedAt(LocalDateTime.now()); request.setAdminNote(note);
        if (!approved) { request.setStatus(WithdrawalStatus.REJECTED); return requests.save(request); }
        Wallet wallet = wallets.findWithLockByWalletId(request.getGroup().getWallet().getWalletId()).orElseThrow(() -> ApiException.badRequest("Ví quỹ không khả dụng"));
        if (wallet.getBalance().compareTo(request.getAmount()) < 0) throw ApiException.badRequest("Số dư quỹ đã thay đổi, không đủ để duyệt");
        wallet.setBalance(wallet.getBalance().subtract(request.getAmount())); wallets.save(wallet);
        transactions.save(Transaction.builder().transactionCode("WITHDRAW-" + request.getWithdrawalId())
                .transactionType(TransactionType.WITHDRAW).status(TransactionStatus.SUCCESS).sourceWallet(wallet)
                .createdBy(request.getRequestedBy()).amount(request.getAmount()).description("Rút quỹ nhóm - admin chuyển thủ công")
                .source(TransactionSource.GROUP_WITHDRAWAL).build());
        request.setStatus(WithdrawalStatus.APPROVED);
        return requests.save(request);
    }
}
