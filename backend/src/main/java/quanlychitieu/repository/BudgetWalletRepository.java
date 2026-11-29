package quanlychitieu.repository;

import java.util.Collection;
import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import quanlychitieu.entity.BudgetWallet;
import quanlychitieu.entity.BudgetWalletId;

@Repository
public interface BudgetWalletRepository extends JpaRepository<BudgetWallet, BudgetWalletId> {

    List<BudgetWallet> findByIdBudgetId(String budgetId);

    List<BudgetWallet> findByIdBudgetIdIn(Collection<String> budgetIds);

    void deleteByIdBudgetId(String budgetId);
}
