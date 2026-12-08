package quanlychitieu.repository;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import quanlychitieu.entity.AllocationRule;

@Repository
public interface AllocationRuleRepository extends JpaRepository<AllocationRule, Long> {

    @Query("""
            SELECT DISTINCT r FROM AllocationRule r
            LEFT JOIN FETCH r.sourceWallet
            LEFT JOIN FETCH r.items i
            LEFT JOIN FETCH i.targetWallet
            WHERE r.user.userId = :userId
            ORDER BY r.createdAt DESC
            """)
    List<AllocationRule> findAllByUserIdWithDetails(@Param("userId") Long userId);

    @Query("""
            SELECT DISTINCT r FROM AllocationRule r
            LEFT JOIN FETCH r.sourceWallet
            LEFT JOIN FETCH r.items i
            LEFT JOIN FETCH i.targetWallet
            WHERE r.ruleId = :ruleId
              AND r.user.userId = :userId
            """)
    Optional<AllocationRule> findByIdAndUserIdWithDetails(
            @Param("ruleId") Long ruleId,
            @Param("userId") Long userId
    );

    @Query("""
            SELECT DISTINCT r FROM AllocationRule r
            LEFT JOIN FETCH r.sourceWallet sw
            LEFT JOIN FETCH r.items i
            LEFT JOIN FETCH i.targetWallet tw
            WHERE r.user.userId = :userId
              AND r.isActive = true
              AND (sw IS NULL OR sw.walletId = :sourceWalletId)
            ORDER BY CASE WHEN sw IS NOT NULL THEN 0 ELSE 1 END, r.createdAt ASC
            """)
    List<AllocationRule> findActiveMatchingRules(
            @Param("userId") Long userId,
            @Param("sourceWalletId") Long sourceWalletId
    );
}
