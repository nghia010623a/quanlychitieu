package quanlychitieu.repository;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import quanlychitieu.entity.GroupWithdrawalRequest;
import quanlychitieu.enums.WithdrawalStatus;

@Repository
public interface GroupWithdrawalRequestRepository extends JpaRepository<GroupWithdrawalRequest, Long> {
    List<GroupWithdrawalRequest> findByGroupGroupIdOrderByCreatedAtDesc(Long groupId);
    List<GroupWithdrawalRequest> findByStatusOrderByCreatedAtAsc(WithdrawalStatus status);
}
