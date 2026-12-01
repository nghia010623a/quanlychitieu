package quanlychitieu.service;

import java.util.List;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import quanlychitieu.dto.CategoryDtos.CategoryDto;
import quanlychitieu.dto.CategoryDtos.CategoryRequest;
import quanlychitieu.entity.Category;
import quanlychitieu.entity.User;
import quanlychitieu.enums.CategoryType;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.CategoryRepository;
import quanlychitieu.repository.TransactionRepository;
import quanlychitieu.repository.UserRepository;

@Service
public class CategoryService {

    private final CategoryRepository categoryRepository;
    private final TransactionRepository transactionRepository;
    private final UserRepository userRepo;

    public CategoryService(
            CategoryRepository categoryRepository,
            TransactionRepository transactionRepository,
            UserRepository userRepo
    ) {
        this.categoryRepository = categoryRepository;
        this.transactionRepository = transactionRepository;
        this.userRepo = userRepo;
    }

    @Transactional(readOnly = true)
    public List<CategoryDto> getCategories(Long userId, CategoryType type) {
        List<Category> categories = type == null
                ? categoryRepository.findVisibleForUser(userId)
                : categoryRepository.findVisibleForUserByType(userId, type);

        return categories.stream()
                .map(c -> CategoryDto.from(c, userId))
                .toList();
    }

    @Transactional
    public CategoryDto createCategory(Long userId, CategoryRequest request) {
        if (request == null || request.categoryName() == null || request.categoryName().isBlank()) {
            throw ApiException.badRequest("Tên danh mục không được để trống");
        }
        if (request.categoryType() == null) {
            throw ApiException.badRequest("Loại danh mục không hợp lệ");
        }
        String cleanName = request.categoryName().trim();
        if (cleanName.length() > 100) {
            throw ApiException.badRequest("Tên danh mục tối đa 100 ký tự");
        }

        if (categoryRepository.existsDuplicateName(userId, cleanName, request.categoryType(), null)) {
            throw ApiException.badRequest("Danh mục đã tồn tại");
        }

        User owner = userRepo.findById(userId)
                .orElseThrow(() -> ApiException.unauthorized("Không tìm thấy người dùng"));

        Category category = Category.builder()
                .user(owner)
                .categoryName(cleanName)
                .categoryType(request.categoryType())
                .isDefault(false)
                .build();

        return CategoryDto.from(categoryRepository.save(category), userId);
    }

    @Transactional
    public CategoryDto updateCategory(Long userId, Long categoryId, CategoryRequest request) {
        Category category = requireEditableCategory(userId, categoryId);

        if (request == null || request.categoryName() == null || request.categoryName().isBlank()) {
            throw ApiException.badRequest("Tên danh mục không được để trống");
        }
        String cleanName = request.categoryName().trim();
        if (cleanName.length() > 100) {
            throw ApiException.badRequest("Tên danh mục tối đa 100 ký tự");
        }

        CategoryType targetType = request.categoryType() != null
                ? request.categoryType()
                : category.getCategoryType();

        if (categoryRepository.existsDuplicateName(userId, cleanName, targetType, categoryId)) {
            throw ApiException.badRequest("Tên danh mục đã tồn tại");
        }

        category.setCategoryName(cleanName);
        category.setCategoryType(targetType);
        return CategoryDto.from(categoryRepository.save(category), userId);
    }

    @Transactional
    public void deleteCategory(Long userId, Long categoryId) {
        Category category = requireEditableCategory(userId, categoryId);

        Category fallback = findFallbackCategory(category.getCategoryType(), categoryId);
        if (fallback != null) {
            transactionRepository.reassignCategory(categoryId, fallback);
        } else {
            transactionRepository.clearCategory(categoryId);
        }
        categoryRepository.delete(category);
    }

    public Category requireVisibleCategory(Long userId, Long categoryId) {
        Category category = categoryRepository.findById(categoryId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy danh mục"));
        boolean isDefault = Boolean.TRUE.equals(category.getIsDefault()) && category.getGroupId() == null;
        boolean isOwned = category.getUser() != null && category.getUser().getUserId().equals(userId);
        if (!isDefault && !isOwned) {
            throw ApiException.forbidden("Bạn không có quyền sử dụng danh mục này");
        }
        return category;
    }

    private Category requireEditableCategory(Long userId, Long categoryId) {
        Category category = categoryRepository.findById(categoryId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy danh mục"));

        if (Boolean.TRUE.equals(category.getIsDefault()) || category.getUser() == null) {
            throw ApiException.forbidden("Không thể sửa hoặc xóa danh mục mặc định của hệ thống");
        }
        if (!category.getUser().getUserId().equals(userId)) {
            throw ApiException.forbidden("Bạn không có quyền chỉnh sửa danh mục này");
        }
        return category;
    }

    private Category findFallbackCategory(CategoryType type, Long deletedId) {
        List<Category> khacCandidates = categoryRepository.findDefaultFallback(type, "khác");
        for (Category candidate : khacCandidates) {
            if (!candidate.getCategoryId().equals(deletedId)) {
                return candidate;
            }
        }
        return categoryRepository
                .findFirstByGroupIdIsNullAndCategoryTypeAndIsDefaultTrueOrderByCategoryIdAsc(type)
                .filter(c -> !c.getCategoryId().equals(deletedId))
                .orElse(null);
    }
}
