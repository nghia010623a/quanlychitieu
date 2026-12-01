package quanlychitieu.repository;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import quanlychitieu.entity.Category;
import quanlychitieu.enums.CategoryType;

@Repository
public interface CategoryRepository extends JpaRepository<Category, Long> {

    List<Category> findAllByOrderByCategoryIdDesc();

    @Query("""
            SELECT c FROM Category c
            WHERE c.groupId IS NULL
              AND (c.isDefault = true OR c.user.userId = :userId)
            ORDER BY c.isDefault DESC, c.categoryId ASC
            """)
    List<Category> findVisibleForUser(@Param("userId") Long userId);

    @Query("""
            SELECT c FROM Category c
            WHERE c.groupId IS NULL
              AND c.categoryType = :type
              AND (c.isDefault = true OR c.user.userId = :userId)
            ORDER BY c.isDefault DESC, c.categoryId ASC
            """)
    List<Category> findVisibleForUserByType(
            @Param("userId") Long userId,
            @Param("type") CategoryType type
    );

    @Query("""
            SELECT COUNT(c) > 0 FROM Category c
            WHERE c.groupId IS NULL
              AND c.categoryType = :type
              AND LOWER(TRIM(c.categoryName)) = LOWER(TRIM(:name))
              AND (c.isDefault = true OR c.user.userId = :userId)
              AND (:excludeId IS NULL OR c.categoryId <> :excludeId)
            """)
    boolean existsDuplicateName(
            @Param("userId") Long userId,
            @Param("name") String name,
            @Param("type") CategoryType type,
            @Param("excludeId") Long excludeId
    );

    @Query("""
            SELECT c FROM Category c
            WHERE c.groupId IS NULL
              AND c.categoryType = :type
              AND c.isDefault = true
              AND LOWER(c.categoryName) LIKE LOWER(CONCAT('%', :namePart, '%'))
            ORDER BY c.categoryId ASC
            """)
    List<Category> findDefaultFallback(
            @Param("type") CategoryType type,
            @Param("namePart") String namePart
    );

    Optional<Category> findFirstByGroupIdIsNullAndCategoryTypeAndIsDefaultTrueOrderByCategoryIdAsc(
            CategoryType type
    );

    @Query("""
            SELECT c FROM Category c
            WHERE c.categoryId = :categoryId
              AND (c.isDefault = true OR c.user.userId = :userId)
            """)
    Optional<Category> findAccessibleCategoryById(
            @Param("categoryId") Long categoryId,
            @Param("userId") Long userId
    );
}
