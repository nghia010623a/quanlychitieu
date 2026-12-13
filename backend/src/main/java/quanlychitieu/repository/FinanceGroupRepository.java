package quanlychitieu.repository;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import quanlychitieu.entity.FinanceGroup;
import quanlychitieu.enums.GroupStatus;

@Repository
public interface FinanceGroupRepository extends JpaRepository<FinanceGroup, Long> {
    boolean existsByCreatedByUserIdAndGroupNameIgnoreCaseAndStatus(
            Long userId, String groupName, GroupStatus status);
    boolean existsByCreatedByUserIdAndGroupNameIgnoreCaseAndStatusAndGroupIdNot(
            Long userId, String groupName, GroupStatus status, Long groupId);

    long countByStatus(GroupStatus status);

    @Query("""
            SELECT g FROM FinanceGroup g
            LEFT JOIN FETCH g.createdBy
            LEFT JOIN FETCH g.wallet
            WHERE (:keyword IS NULL OR LOWER(g.groupName) LIKE LOWER(CONCAT('%', :keyword, '%'))
                OR LOWER(COALESCE(g.purpose, '')) LIKE LOWER(CONCAT('%', :keyword, '%'))
                OR LOWER(g.createdBy.nickname) LIKE LOWER(CONCAT('%', :keyword, '%')))
              AND (:status IS NULL OR g.status = :status)
            ORDER BY g.createdAt DESC
            """)
    List<FinanceGroup> searchAdminGroups(
            @Param("keyword") String keyword,
            @Param("status") GroupStatus status
    );
}
