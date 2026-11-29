package quanlychitieu.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import quanlychitieu.entity.Transaction;
import quanlychitieu.enums.TransactionType;
import java.util.List;

@Repository
public interface TransactionRepo extends JpaRepository<Transaction, Long> {
    List<Transaction> findByDestinationWalletWalletIdAndTransactionTypeOrderByTransactionTimeDesc(
            Long destinationWalletId, TransactionType transactionType
    );
}
