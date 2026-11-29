package quanlychitieu.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import quanlychitieu.entity.Wallet;
import quanlychitieu.enums.WalletStatus;
import quanlychitieu.enums.WalletType;
import java.util.List;

@Repository
public interface WalletRepo extends JpaRepository<Wallet, Long> {
    List<Wallet> findByUserUserIdAndWalletTypeAndStatus(Long userId, WalletType walletType, WalletStatus walletStatus);
}
