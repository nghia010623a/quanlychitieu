package quanlychitieu.repository;

import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.Lock;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.WalletStatus;
import quanlychitieu.enums.WalletType;

@Repository
public interface WalletRepository extends JpaRepository<Wallet, Long> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<Wallet> findWithLockByWalletId(Long walletId);

    List<Wallet> findByUserUserIdAndWalletTypeAndStatusOrderByCreatedAtAsc(
            Long userId,
            WalletType walletType,
            WalletStatus status
    );

    Optional<Wallet> findByWalletIdAndStatus(Long walletId, WalletStatus status);

    @Query("""
            SELECT w FROM Wallet w
            WHERE w.walletId = :walletId
              AND w.status = :status
              AND (
                w.user.userId = :userId
                OR w.groupId IN (
                    SELECT gm.group.groupId FROM GroupMember gm
                    WHERE gm.user.userId = :userId
                      AND gm.status = quanlychitieu.enums.GroupMemberStatus.ACTIVE
                )
              )
            """)
    Optional<Wallet> findAccessibleWalletById(
            @Param("walletId") Long walletId,
            @Param("userId") Long userId,
            @Param("status") WalletStatus status
    );

    @Query("""
            SELECT w FROM Wallet w
            WHERE w.status = :status
              AND (
                w.user.userId = :userId
                OR w.groupId IN (
                    SELECT gm.group.groupId FROM GroupMember gm
                    WHERE gm.user.userId = :userId
                      AND gm.status = quanlychitieu.enums.GroupMemberStatus.ACTIVE
                )
              )
            ORDER BY w.walletType ASC, w.createdAt ASC
            """)
    List<Wallet> findAccessibleWallets(
            @Param("userId") Long userId,
            @Param("status") WalletStatus status
    );

    List<Wallet> findByUserUserIdAndWalletTypeAndStatus(Long userId, WalletType walletType, WalletStatus walletStatus);

    List<Wallet> findByUserUserIdOrderByCreatedAtAsc(Long userId);
}
