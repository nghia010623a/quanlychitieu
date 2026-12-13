package quanlychitieu.service;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import lombok.RequiredArgsConstructor;
import quanlychitieu.dto.*;
import quanlychitieu.entity.FinanceGroup;
import quanlychitieu.entity.GroupMember;
import quanlychitieu.entity.GroupMemberId;
import quanlychitieu.entity.Transaction;
import quanlychitieu.entity.User;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.GroupMemberStatus;
import quanlychitieu.enums.GroupRole;
import quanlychitieu.enums.GroupStatus;
import quanlychitieu.enums.TransactionStatus;
import quanlychitieu.enums.TransactionType;
import quanlychitieu.enums.WalletStatus;
import quanlychitieu.enums.WalletType;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.*;

@Service
@RequiredArgsConstructor
public class GroupService {

    private final FinanceGroupRepository financeGroupRepo;
    private final GroupMemberRepository groupMemberRepo;
    private final WalletRepository walletRepo;
    private final UserRepository userRepo;
    private final FriendshipRepository friendshipRepo;
    private final TransactionRepository transactionRepo;

    @Transactional
    public GroupResponse createGroup(Long currentUserId, GroupCreateRequest request) {
        if (request == null || request.getGroupName() == null || request.getGroupName().trim().isEmpty()) {
            throw ApiException.badRequest("Tên quỹ nhóm không được để trống");
        }
        String groupName = request.getGroupName().trim();
        String purpose = request.getPurpose() != null ? request.getPurpose().trim() : "";

        // Chặn tạo trùng tên quỹ đang hoạt động của cùng một người tạo
        if (financeGroupRepo.existsByCreatedByUserIdAndGroupNameIgnoreCaseAndStatus(
                currentUserId, groupName, GroupStatus.ACTIVE)) {
            throw ApiException.badRequest("Bạn đã có một quỹ nhóm đang hoạt động với tên \"" + groupName + "\"");
        }

        User creator = userRepo.findById(currentUserId)
                .orElseThrow(() -> ApiException.unauthorized("Không tìm thấy người dùng"));

        FinanceGroup financeGroup = FinanceGroup.builder()
                .groupName(groupName)
                .purpose(purpose)
                .createdBy(creator)
                .status(GroupStatus.ACTIVE)
                .build();
        financeGroup = financeGroupRepo.save(financeGroup);

        Wallet groupWallet = Wallet.builder()
                .walletType(WalletType.GROUP)
                .user(null)
                .groupId(financeGroup.getGroupId())
                .walletName("Ví quỹ: " + groupName)
                .balance(BigDecimal.ZERO)
                .currency("VND")
                .status(WalletStatus.ACTIVE)
                .build();
        groupWallet = walletRepo.save(groupWallet);

        financeGroup.setWallet(groupWallet);
        financeGroupRepo.save(financeGroup);

        GroupMember ownerMember = GroupMember.builder()
                .id(new GroupMemberId(financeGroup.getGroupId(), creator.getUserId()))
                .group(financeGroup)
                .user(creator)
                .role(GroupRole.OWNER)
                .status(GroupMemberStatus.ACTIVE)
                .joinedAt(LocalDateTime.now())
                .build();
        groupMemberRepo.save(ownerMember);

        return GroupResponse.builder()
                .groupId(financeGroup.getGroupId())
                .walletId(groupWallet.getWalletId())
                .groupName(financeGroup.getGroupName())
                .purpose(financeGroup.getPurpose())
                .balance(groupWallet.getBalance())
                .currency(groupWallet.getCurrency())
                .memberCount(1)
                .myRole(GroupRole.OWNER.name())
                .createdAt(financeGroup.getCreatedAt())
                .build();
    }

    @Transactional(readOnly = true)
    public List<GroupResponse> getMyGroups(Long currentUserId) {
        return groupMemberRepo.findByIdUserIdAndStatus(currentUserId, GroupMemberStatus.ACTIVE).stream()
                .filter(gm -> gm.getGroup().getStatus() == GroupStatus.ACTIVE)
                .map(gm -> {
                    FinanceGroup g = gm.getGroup();
                    Wallet w = g.getWallet();
                    long memberCount = groupMemberRepo.countByIdGroupIdAndStatus(g.getGroupId(), GroupMemberStatus.ACTIVE);
                    return GroupResponse.builder()
                            .groupId(g.getGroupId())
                            .walletId(w != null ? w.getWalletId() : null)
                            .groupName(g.getGroupName())
                            .purpose(g.getPurpose())
                            .balance(w != null ? w.getBalance() : BigDecimal.ZERO)
                            .currency(w != null ? w.getCurrency() : "VND")
                            .memberCount(memberCount)
                            .myRole(gm.getRole().name())
                            .createdAt(g.getCreatedAt())
                            .build();
                })
                .toList();
    }

    @Transactional(readOnly = true)
    public GroupDetailResponse getGroupDetail(Long currentUserId, Long groupId) {
        GroupMember myMembership = requireActiveMembership(groupId, currentUserId);
        FinanceGroup g = myMembership.getGroup();
        Wallet w = g.getWallet();

        List<GroupMemberDto> memberList = groupMemberRepo
                .findByIdGroupIdAndStatus(groupId, GroupMemberStatus.ACTIVE)
                .stream()
                .map(this::toMemberDto)
                .toList();

        return GroupDetailResponse.builder()
                .groupId(g.getGroupId())
                .walletId(w != null ? w.getWalletId() : null)
                .groupName(g.getGroupName())
                .purpose(g.getPurpose())
                .balance(w != null ? w.getBalance() : BigDecimal.ZERO)
                .currency(w != null ? w.getCurrency() : "VND")
                .myRole(myMembership.getRole().name())
                .memberCount(memberList.size())
                .members(memberList)
                .createdAt(g.getCreatedAt())
                .build();
    }

    @Transactional(readOnly = true)
    public GroupMemberListResponse getGroupMembers(Long currentUserId, Long groupId) {
        GroupMember me = requireActiveMembership(groupId, currentUserId);

        List<GroupMemberDto> members = groupMemberRepo
                .findByIdGroupIdAndStatus(groupId, GroupMemberStatus.ACTIVE)
                .stream()
                .map(this::toMemberDto)
                .toList();

        List<GroupMemberDto> pendingInvites = groupMemberRepo
                .findByIdGroupIdAndStatus(groupId, GroupMemberStatus.INVITED)
                .stream()
                .map(this::toMemberDto)
                .toList();

        return GroupMemberListResponse.builder()
                .myRole(me.getRole().name())
                .members(members)
                .pendingInvites(pendingInvites)
                .build();
    }

    @Transactional
    public int inviteMembers(Long currentUserId, Long groupId, List<Long> userIds) {
        GroupMember me = requireActiveMembership(groupId, currentUserId);
        if (me.getRole() == GroupRole.MEMBER) {
            throw ApiException.forbidden("Chỉ Chủ nhóm hoặc Quản lý mới được mời thành viên");
        }
        if (userIds == null || userIds.isEmpty()) {
            throw ApiException.badRequest("Danh sách bạn mời trống");
        }

        FinanceGroup group = me.getGroup();
        User inviter = me.getUser();
        int invitedCount = 0;
        String lastSkipReason = "Không có thành viên hợp lệ để gửi lời mời";

        for (Long targetUserId : userIds) {
            if (targetUserId == null || targetUserId.equals(currentUserId)) {
                lastSkipReason = "Không thể tự mời chính mình vào quỹ";
                continue;
            }
            User targetUser = userRepo.findById(targetUserId).orElse(null);
            if (targetUser == null) {
                lastSkipReason = "Không tìm thấy người dùng được mời";
                continue;
            }
            if (!friendshipRepo.existsByIdUserIdAndIdFriendUserId(currentUserId, targetUserId)) {
                lastSkipReason = "Chỉ có thể mời những người đã kết bạn vào quỹ";
                continue;
            }

            GroupMember existing = groupMemberRepo.findByIdGroupIdAndIdUserId(groupId, targetUserId).orElse(null);
            if (existing != null) {
                if (existing.getStatus() == GroupMemberStatus.ACTIVE) {
                    lastSkipReason = "Người dùng này đã là thành viên của quỹ";
                    continue;
                }
                if (existing.getStatus() == GroupMemberStatus.INVITED) {
                    lastSkipReason = "Người dùng này đã được gửi lời mời trước đó";
                    continue;
                }
            }

            GroupMember member = (existing != null) ? existing : GroupMember.builder()
                    .id(new GroupMemberId(groupId, targetUserId))
                    .group(group)
                    .user(targetUser)
                    .build();

            member.setRole(GroupRole.MEMBER);
            member.setStatus(GroupMemberStatus.INVITED); // Trạng thái chờ xác nhận
            member.setInvitedBy(inviter);
            member.setJoinedAt(null);
            groupMemberRepo.save(member);
            invitedCount++;
        }

        if (invitedCount == 0) {
            throw ApiException.badRequest(lastSkipReason);
        }
        return invitedCount;
    }

    @Transactional
    public void revokeInvite(Long currentUserId, Long groupId, Long targetUserId) {
        GroupMember me = requireActiveMembership(groupId, currentUserId);
        if (me.getRole() == GroupRole.MEMBER) {
            throw ApiException.forbidden("Bạn không có quyền thu hồi lời mời");
        }

        GroupMember target = groupMemberRepo.findByIdGroupIdAndIdUserId(groupId, targetUserId)
                .orElseThrow(() -> ApiException.badRequest("Không tìm thấy lời mời của người dùng này trong nhóm"));

        if (target.getStatus() != GroupMemberStatus.INVITED) {
            throw ApiException.badRequest("Người dùng này đã tham gia nhóm, không thể thu hồi lời mời");
        }

        groupMemberRepo.delete(target);
    }

    @Transactional
    public boolean respondGroupInvite(Long currentUserId, Long groupId, Boolean accept) {
        if (groupId == null) {
            throw ApiException.badRequest("ID quỹ nhóm không hợp lệ");
        }
        if (accept == null) {
            throw ApiException.badRequest("Thiếu lựa chọn xác nhận lời mời (accept)");
        }

        FinanceGroup group = financeGroupRepo.findById(groupId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Không tìm thấy quỹ nhóm với ID: " + groupId));

        if (group.getStatus() != GroupStatus.ACTIVE) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Quỹ nhóm đã đóng hoặc không còn hoạt động");
        }

        GroupMember invite = groupMemberRepo.findByIdGroupIdAndIdUserId(groupId, currentUserId)
                .orElseThrow(() -> ApiException.badRequest("Bạn không có lời mời tham gia quỹ nhóm này"));

        if (invite.getStatus() != GroupMemberStatus.INVITED) {
            throw ApiException.badRequest("Lời mời không hợp lệ hoặc đã được xử lý trước đó");
        }

        if (Boolean.TRUE.equals(accept)) {
            invite.setStatus(GroupMemberStatus.ACTIVE);
            invite.setJoinedAt(LocalDateTime.now());
            groupMemberRepo.save(invite);
            return true;
        } else {
            groupMemberRepo.delete(invite);
            return false;
        }
    }

    @Transactional
    public void updateMemberRole(Long currentUserId, Long groupId, Long targetUserId, String newRoleStr) {
        GroupMember me = requireActiveMembership(groupId, currentUserId);
        if (me.getRole() != GroupRole.OWNER) {
            throw ApiException.forbidden("Chỉ Chủ nhóm mới có quyền phân quyền");
        }
        if (currentUserId.equals(targetUserId)) {
            throw ApiException.badRequest("Không thể tự thay đổi vai trò của chính mình");
        }
        if (newRoleStr == null || newRoleStr.isBlank()) {
            throw ApiException.badRequest("Vai trò mới không hợp lệ");
        }

        GroupMember target = groupMemberRepo.findByIdGroupIdAndIdUserId(groupId, targetUserId)
                .filter(m -> m.getStatus() == GroupMemberStatus.ACTIVE)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy thành viên"));

        GroupRole newRole;
        try {
            newRole = GroupRole.valueOf(newRoleStr.trim().toUpperCase());
        } catch (IllegalArgumentException e) {
            throw ApiException.badRequest("Vai trò không hợp lệ (chỉ chấp nhận OWNER, MANAGER, MEMBER)");
        }

        if (newRole == GroupRole.OWNER) {
            me.setRole(GroupRole.MEMBER);
            groupMemberRepo.save(me);
        }
        target.setRole(newRole);
        groupMemberRepo.save(target);
    }

    @Transactional
    public void removeMember(Long currentUserId, Long groupId, Long targetUserId) {
        GroupMember me = requireActiveMembership(groupId, currentUserId);
        GroupMember target = groupMemberRepo.findByIdGroupIdAndIdUserId(groupId, targetUserId)
                .filter(m -> m.getStatus() == GroupMemberStatus.ACTIVE)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy thành viên trong nhóm"));

        if (currentUserId.equals(targetUserId)) {
            if (me.getRole() == GroupRole.OWNER) {
                throw ApiException.badRequest("Chủ nhóm cần chuyển quyền cho thành viên khác trước khi rời nhóm");
            }
            groupMemberRepo.delete(me);
            return;
        }

        if (me.getRole() != GroupRole.OWNER) {
            throw ApiException.forbidden("Chỉ Chủ nhóm mới được xóa thành viên");
        }
        groupMemberRepo.delete(target);
    }

    @Transactional
    public GroupContributionResponse contributeToGroup(Long currentUserId, Long groupId, GroupContributeRequest request) {
        GroupMember me = requireActiveMembership(groupId, currentUserId);
        if (request == null || request.getAmount() == null || request.getAmount().compareTo(BigDecimal.ZERO) <= 0) {
            throw ApiException.badRequest("Số tiền đóng góp phải lớn hơn 0");
        }

        BigDecimal amount = request.getAmount();
        Wallet sourceWallet;
        if (request.getSourceWalletId() != null) {
            sourceWallet = walletRepo.findById(request.getSourceWalletId())
                    .orElseThrow(() -> ApiException.badRequest("Không tìm thấy ví nguồn"));
        } else {
            List<Wallet> personalWallets = walletRepo.findByUserUserIdAndWalletTypeAndStatus(
                    currentUserId, WalletType.PERSONAL, WalletStatus.ACTIVE);
            if (personalWallets.isEmpty()) {
                throw ApiException.badRequest("Bạn chưa có ví cá nhân hoạt động");
            }
            sourceWallet = personalWallets.get(0);
        }

        if (sourceWallet.getWalletType() != WalletType.PERSONAL
            || sourceWallet.getUser() == null
            || !sourceWallet.getUser().getUserId().equals(currentUserId)) {
            throw ApiException.badRequest("Ví cá nhân nguồn không hợp lệ");
        }
        if (sourceWallet.getStatus() != WalletStatus.ACTIVE) {
            throw ApiException.badRequest("Ví cá nhân đang bị khóa hoặc đóng");
        }
        if (sourceWallet.getBalance().compareTo(amount) < 0) {
            throw ApiException.badRequest("Số dư ví cá nhân không đủ để đóng góp");
        }

        FinanceGroup group = me.getGroup();
        Wallet destWallet = group.getWallet();
        if (destWallet == null || destWallet.getStatus() != WalletStatus.ACTIVE) {
            throw ApiException.badRequest("Ví nhóm không khả dụng");
        }

        sourceWallet.setBalance(sourceWallet.getBalance().subtract(amount));
        destWallet.setBalance(destWallet.getBalance().add(amount));
        walletRepo.save(sourceWallet);
        walletRepo.save(destWallet);

        String description = (request.getDescription() != null && !request.getDescription().trim().isEmpty())
                ? request.getDescription().trim()
                : "Đóng góp vào quỹ " + group.getGroupName();

        String txCode = "GRP-" + System.currentTimeMillis() + "-" + UUID.randomUUID().toString().substring(0, 4).toUpperCase();
        Transaction tx = Transaction.builder()
                .transactionCode(txCode)
                .transactionType(TransactionType.GROUP_CONTRIBUTION)
                .status(TransactionStatus.SUCCESS)
                .sourceWallet(sourceWallet)
                .destinationWallet(destWallet)
                .createdBy(me.getUser())
                .amount(amount)
                .description(description)
                .transactionTime(LocalDateTime.now())
                .build();
        tx = transactionRepo.save(tx);

        User contributor = me.getUser();
        return GroupContributionResponse.builder()
                .transactionId(tx.getTransactionId())
                .transactionCode(tx.getTransactionCode())
                .userId(contributor.getUserId())
                .contributorName(contributor.getFullName())
                .nickname(contributor.getNickname())
                .amount(tx.getAmount())
                .description(tx.getDescription())
                .status(tx.getStatus().name())
                .newPersonalBalance(sourceWallet.getBalance())
                .newGroupBalance(destWallet.getBalance())
                .transactionTime(tx.getTransactionTime())
                .build();
    }

    @Transactional(readOnly = true)
    public List<GroupContributionResponse> getGroupContributions(Long currentUserId, Long groupId) {
        GroupMember me = requireActiveMembership(groupId, currentUserId);
        Wallet groupWallet = me.getGroup().getWallet();
        if (groupWallet == null) {
            return List.of();
        }

        return transactionRepo.findGroupFundHistory(
                        groupWallet.getWalletId(), TransactionType.GROUP_CONTRIBUTION, TransactionType.WITHDRAW)
                .stream()
                .map(tx -> {
                    User contributor = tx.getCreatedBy();
                    return GroupContributionResponse.builder()
                            .transactionId(tx.getTransactionId())
                            .transactionCode(tx.getTransactionCode())
                            .userId(contributor.getUserId())
                            .contributorName(contributor.getFullName())
                            .nickname(contributor.getNickname())
                            .amount(tx.getAmount())
                            .description(tx.getDescription())
                            .status(tx.getStatus().name())
                            .transactionType(tx.getTransactionType().name())
                            .transactionTime(tx.getTransactionTime())
                            .build();
                })
                .toList();
    }

    private GroupMember requireActiveMembership(Long groupId, Long userId) {
        if (groupId == null) {
            throw ApiException.badRequest("ID quỹ nhóm không hợp lệ");
        }

        FinanceGroup group = financeGroupRepo.findById(groupId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Không tìm thấy quỹ nhóm với ID: " + groupId));

        if (group.getStatus() != GroupStatus.ACTIVE) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Quỹ nhóm đã đóng hoặc không còn hoạt động");
        }

        GroupMember member = groupMemberRepo.findByIdGroupIdAndIdUserId(groupId, userId).orElse(null);
        if (member == null || member.getStatus() != GroupMemberStatus.ACTIVE) {
            throw ApiException.forbidden("Bạn không thuộc quỹ nhóm này");
        }
        return member;
    }

    private GroupMemberDto toMemberDto(GroupMember m) {
        return GroupMemberDto.builder()
                .userId(m.getUser().getUserId())
                .fullName(m.getUser().getFullName())
                .nickname(m.getUser().getNickname())
                .phone(m.getUser().getPhone())
                .role(m.getRole().name())
                .status(m.getStatus().name())
                .joinedAt(m.getJoinedAt())
                .build();
    }

    @Transactional
    public void leaveGroup(Long currentUserId, Long groupId) {
        GroupMember me = requireActiveMembership(groupId, currentUserId);

        if (me.getRole() == GroupRole.OWNER) {
            long activeCount = groupMemberRepo.countByIdGroupIdAndStatus(groupId, GroupMemberStatus.ACTIVE);
            if (activeCount > 1) {
                throw ApiException.badRequest("Chủ nhóm cần chuyển quyền cho thành viên khác trước khi rời nhóm");
            }
            throw ApiException.badRequest("Bạn là thành viên duy nhất của quỹ, không thể rời nhóm");
        }

        groupMemberRepo.delete(me);
    }

    @Transactional(readOnly = true)
    public List<GroupInviteResponse> getMyGroupInvites(Long currentUserId) {
        return groupMemberRepo.findByIdUserIdAndStatus(currentUserId, GroupMemberStatus.INVITED).stream()
                .filter(gm -> gm.getGroup() != null && gm.getGroup().getStatus() == GroupStatus.ACTIVE)
                .map(gm -> {
                    FinanceGroup g = gm.getGroup();
                    Wallet w = g.getWallet();
                    User inviter = gm.getInvitedBy();
                    long memberCount = groupMemberRepo.countByIdGroupIdAndStatus(
                            g.getGroupId(), GroupMemberStatus.ACTIVE);

                    return GroupInviteResponse.builder()
                            .groupId(g.getGroupId())
                            .groupName(g.getGroupName())
                            .purpose(g.getPurpose())
                            .balance(w != null ? w.getBalance() : BigDecimal.ZERO)
                            .currency(w != null ? w.getCurrency() : "VND")
                            .memberCount(memberCount)
                            .invitedByUserId(inviter != null ? inviter.getUserId() : null)
                            .invitedByName(inviter != null ? inviter.getFullName() : "Thành viên nhóm")
                            .invitedByNickname(inviter != null ? inviter.getNickname() : null)
                            .invitedAt(g.getCreatedAt())
                            .build();
                })
                .toList();
    }

    @Transactional
    public GroupResponse updateGroup(Long currentUserId, Long groupId, GroupUpdateRequest request) {
        if (request == null || request.getGroupName() == null || request.getGroupName().trim().isEmpty()) {
            throw ApiException.badRequest("Tên quỹ nhóm không được để trống");
        }

        String groupName = request.getGroupName().trim();
        if (groupName.length() > 90) {
            throw ApiException.badRequest("Tên quỹ nhóm không được vượt quá 90 ký tự");
        }

        String purpose = request.getPurpose() != null ? request.getPurpose().trim() : "";
        if (purpose.length() > 255) {
            throw ApiException.badRequest("Mục đích quỹ không được vượt quá 255 ký tự");
        }

        // Gộp kiểm tra: quỹ tồn tại (404) -> quỹ đang ACTIVE (404) -> user là thành viên ACTIVE (403)
        GroupMember me = requireActiveMembership(groupId, currentUserId);

        // Chỉ Trưởng quỹ (OWNER) mới được sửa thông tin quỹ
        if (me.getRole() != GroupRole.OWNER) {
            throw ApiException.forbidden("Chỉ trưởng quỹ mới có quyền chỉnh sửa quỹ");
        }

        FinanceGroup group = me.getGroup();
        Long creatorId = group.getCreatedBy() != null ? group.getCreatedBy().getUserId() : currentUserId;
        if (financeGroupRepo.existsByCreatedByUserIdAndGroupNameIgnoreCaseAndStatusAndGroupIdNot(
                creatorId, groupName, GroupStatus.ACTIVE, groupId)) {
            throw ApiException.badRequest("Bạn đã có một quỹ nhóm đang hoạt động với tên \"" + groupName + "\"");
        }

        group.setGroupName(groupName);
        group.setPurpose(purpose);
        financeGroupRepo.save(group);

        // Đồng bộ lại tên ví nhóm tương ứng
        Wallet wallet = group.getWallet();
        if (wallet != null) {
            wallet.setWalletName("Ví quỹ: " + groupName);
            walletRepo.save(wallet);
        }

        long memberCount = groupMemberRepo.countByIdGroupIdAndStatus(groupId, GroupMemberStatus.ACTIVE);

        return GroupResponse.builder()
                .groupId(group.getGroupId())
                .walletId(wallet != null ? wallet.getWalletId() : null)
                .groupName(group.getGroupName())
                .purpose(group.getPurpose())
                .balance(wallet != null ? wallet.getBalance() : BigDecimal.ZERO)
                .currency(wallet != null ? wallet.getCurrency() : "VND")
                .memberCount(memberCount)
                .myRole(me.getRole().name())
                .createdAt(group.getCreatedAt())
                .build();
    }
}
