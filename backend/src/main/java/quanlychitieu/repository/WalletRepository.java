package quanlychitieu.repository;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.WalletStatus;
import quanlychitieu.enums.WalletType;

@Repository
public interface WalletRepository extends JpaRepository<Wallet, Long> {

    List<Wallet> findByUserUserIdAndWalletTypeAndStatusOrderByCreatedAtAsc(
            Long userId,
            WalletType walletType,
            WalletStatus status
    );

    Optional<Wallet> findByWalletIdAndStatus(Long walletId, WalletStatus status);
}
