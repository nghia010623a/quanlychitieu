package quanlychitieu.repository;

import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import quanlychitieu.entity.GroupPayment;
import quanlychitieu.enums.GroupPaymentStatus;

@Repository
public interface GroupPaymentRepository extends JpaRepository<GroupPayment, Long> {
    Optional<GroupPayment> findByOrderCode(Long orderCode);
    long countByGroupGroupIdAndStatus(Long groupId, GroupPaymentStatus status);
}
