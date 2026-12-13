package quanlychitieu.repository;

import java.math.BigDecimal;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import quanlychitieu.entity.GroupWithdrawalRequest;
import quanlychitieu.enums.WithdrawalStatus;

@Repository
public interface GroupWithdrawalRequestRepository extends JpaRepository<GroupWithdrawalRequest, Long> {
    List<GroupWithdrawalRequest> findByGroupGroupIdOrderByCreatedAtDesc(Long groupId);
    List<GroupWithdrawalRequest> findByStatusOrderByCreatedAtAsc(WithdrawalStatus status);

    @Query("""
            SELECT r FROM GroupWithdrawalRequest r
            LEFT JOIN FETCH r.group g
            LEFT JOIN FETCH g.wallet
            LEFT JOIN FETCH r.requestedBy
            LEFT JOIN FETCH r.processedBy
            WHERE (:status IS NULL OR r.status = :status)
            ORDER BY r.createdAt DESC
            """)
    List<GroupWithdrawalRequest> findAdminWithdrawals(@Param("status") WithdrawalStatus status);

    long countByStatus(WithdrawalStatus status);

    @Query("SELECT COALESCE(SUM(r.amount), 0) FROM GroupWithdrawalRequest r WHERE r.status = :status")
    BigDecimal sumAmountByStatus(@Param("status") WithdrawalStatus status);
}
