package quanlychitieu.controller;

import java.util.List;
import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import quanlychitieu.dto.CategoryDtos.CategoryDto;
import quanlychitieu.dto.CategoryDtos.CategoryRequest;
import quanlychitieu.entity.Category;
import quanlychitieu.enums.CategoryType;
import quanlychitieu.security.SecurityUtils;
import quanlychitieu.service.CategoryService;

@RestController
@RequestMapping("/api/categories")
public class CategoryController {

    private final CategoryService categoryService;

    public CategoryController(CategoryService categoryService) {
        this.categoryService = categoryService;
    }

    @GetMapping
    public ResponseEntity<List<CategoryDto>> getCategories(
            @RequestParam(required = false) CategoryType type
    ) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(categoryService.getCategories(userId, type));
    }

    @GetMapping("/{categoryId}")
    public ResponseEntity<CategoryDto> getCategoryDetail(@PathVariable Long categoryId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        Category category = categoryService.requireVisibleCategory(userId, categoryId);
        return ResponseEntity.ok(CategoryDto.from(category, userId));
    }

    @PostMapping
    public ResponseEntity<CategoryDto> createCategory(@RequestBody CategoryRequest request) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(categoryService.createCategory(userId, request));
    }

    @PutMapping("/{categoryId}")
    public ResponseEntity<CategoryDto> updateCategory(
            @PathVariable Long categoryId,
            @RequestBody CategoryRequest request
    ) {
        Long userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(categoryService.updateCategory(userId, categoryId, request));
    }

    @DeleteMapping("/{categoryId}")
    public ResponseEntity<Map<String, String>> deleteCategory(@PathVariable Long categoryId) {
        Long userId = SecurityUtils.requireCurrentUserId();
        categoryService.deleteCategory(userId, categoryId);
        return ResponseEntity.ok(Map.of("message", "Đã xóa danh mục thành công"));
    }
}
