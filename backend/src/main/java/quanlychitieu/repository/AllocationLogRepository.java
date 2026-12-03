package quanlychitieu.repository;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import quanlychitieu.entity.AllocationLog;
import quanlychitieu.enums.AllocationLogStatus;

@Repository
public interface AllocationLogRepository extends JpaRepository<AllocationLog, Long> {

    @Query("""
            SELECT l FROM AllocationLog l
            JOIN FETCH l.sourceWallet
            JOIN FETCH l.targetWallet
            JOIN FETCH l.generatedTransaction
            LEFT JOIN FETCH l.rule
            WHERE l.sourceTransaction.transactionId = :sourceTxId
              AND l.status = :status
            ORDER BY l.logId ASC
            """)
    List<AllocationLog> findBySourceTransactionIdAndStatus(
            @Param("sourceTxId") Long sourceTxId,
            @Param("status") AllocationLogStatus status
    );

    @Query("""
            SELECT l FROM AllocationLog l
            JOIN FETCH l.sourceWallet
            JOIN FETCH l.targetWallet
            JOIN FETCH l.sourceTransaction
            JOIN FETCH l.generatedTransaction
            LEFT JOIN FETCH l.rule
            WHERE l.user.userId = :userId
            ORDER BY l.createdAt DESC, l.logId DESC
            """)
    List<AllocationLog> findAllByUserIdOrderByCreatedAtDesc(@Param("userId") Long userId);
}
