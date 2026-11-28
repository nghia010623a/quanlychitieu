package quanlychitieu.dto;

import java.time.LocalDateTime;

import quanlychitieu.entity.Category;
import quanlychitieu.enums.CategoryType;

public final class CategoryDtos {

    private CategoryDtos() {
    }

    public record CategoryDto(
            Long categoryId,
            String categoryName,
            CategoryType categoryType,
            boolean isDefault,
            boolean editable,
            LocalDateTime createdAt
    ) {
        public static CategoryDto from(Category category, Long currentUserId) {
            boolean ownerEditable = !Boolean.TRUE.equals(category.getIsDefault())
                    && category.getUser() != null
                    && category.getUser().getUserId().equals(currentUserId);
            return new CategoryDto(
                    category.getCategoryId(),
                    category.getCategoryName(),
                    category.getCategoryType(),
                    Boolean.TRUE.equals(category.getIsDefault()),
                    ownerEditable,
                    category.getCreatedAt()
            );
        }
    }

    public record CategoryRequest(
            String categoryName,
            CategoryType categoryType
    ) {
    }
}
