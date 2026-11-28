package quanlychitieu.repository;

import java.time.LocalDateTime;
import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import quanlychitieu.entity.Category;
import quanlychitieu.entity.Transaction;
import quanlychitieu.enums.TransactionStatus;

@Repository
public interface TransactionRepository extends JpaRepository<Transaction, Long> {

    @Query("""
            SELECT t FROM Transaction t
            LEFT JOIN FETCH t.category
            LEFT JOIN FETCH t.sourceWallet
            LEFT JOIN FETCH t.destinationWallet
            WHERE t.createdBy.userId = :userId
              AND t.status = :status
            ORDER BY t.transactionTime DESC, t.transactionId DESC
            """)
    List<Transaction> findAllByUserIdAndStatus(
            @Param("userId") Long userId,
            @Param("status") TransactionStatus status
    );

    @Query("""
            SELECT t FROM Transaction t
            LEFT JOIN FETCH t.category
            LEFT JOIN FETCH t.sourceWallet
            LEFT JOIN FETCH t.destinationWallet
            WHERE t.createdBy.userId = :userId
              AND t.status = :status
              AND (t.sourceWallet.walletId = :walletId OR t.destinationWallet.walletId = :walletId)
              AND (:startTime IS NULL OR t.transactionTime >= :startTime)
              AND (:endTime IS NULL OR t.transactionTime <= :endTime)
            ORDER BY t.transactionTime DESC, t.transactionId DESC
            """)
    List<Transaction> findByUserIdAndWalletId(
            @Param("userId") Long userId,
            @Param("walletId") Long walletId,
            @Param("status") TransactionStatus status,
            @Param("startTime") LocalDateTime startTime,
            @Param("endTime") LocalDateTime endTime
    );

    @Modifying
    @Query("UPDATE Transaction t SET t.category = :fallback WHERE t.category.categoryId = :oldCategoryId")
    int reassignCategory(
            @Param("oldCategoryId") Long oldCategoryId,
            @Param("fallback") Category fallback
    );

    @Modifying
    @Query("UPDATE Transaction t SET t.category = NULL WHERE t.category.categoryId = :oldCategoryId")
    int clearCategory(@Param("oldCategoryId") Long oldCategoryId);
}
