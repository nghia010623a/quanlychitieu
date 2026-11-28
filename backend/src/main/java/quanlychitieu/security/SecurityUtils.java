package quanlychitieu.security;

import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;

import quanlychitieu.exception.ApiException;

/**
 * Resolves the authenticated user ID strictly from the verified JWT SecurityContext.
 */
public final class SecurityUtils {

    private SecurityUtils() {
    }

    public static Long requireCurrentUserId() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !authentication.isAuthenticated()) {
            throw ApiException.unauthorized("Yêu cầu xác thực JWT");
        }
        Object principal = authentication.getPrincipal();
        if (principal instanceof AuthenticatedUser user && user.userId() != null) {
            return user.userId();
        }
        throw ApiException.unauthorized("Token xác thực không hợp lệ");
    }
}
