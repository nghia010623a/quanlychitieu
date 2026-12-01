package quanlychitieu.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import quanlychitieu.entity.FinanceGroup;
import quanlychitieu.enums.GroupStatus;

@Repository
public interface FinanceGroupRepository extends JpaRepository<FinanceGroup, Long> {
    boolean existsByCreatedByUserIdAndGroupNameIgnoreCaseAndStatus(
            Long userId, String groupName, GroupStatus status);
}
