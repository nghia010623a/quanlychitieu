package quanlychitieu.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import quanlychitieu.entity.GroupMember;
import quanlychitieu.entity.GroupMemberId;
import quanlychitieu.enums.GroupMemberStatus;

import java.util.List;
import java.util.Optional;

@Repository
public interface GroupMemberRepository extends JpaRepository<GroupMember, GroupMemberId> {
    List<GroupMember> findByIdUserIdAndStatus(Long userId, GroupMemberStatus status);
    List<GroupMember> findByIdGroupIdAndStatus(Long groupId, GroupMemberStatus status);
    Optional<GroupMember> findByIdGroupIdAndIdUserId(Long groupId, Long userId);
    long countByIdGroupIdAndStatus(Long groupId, GroupMemberStatus status);
}
