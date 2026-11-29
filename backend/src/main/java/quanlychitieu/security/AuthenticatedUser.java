package quanlychitieu.security;

import java.security.Principal;

/**
 * Authenticated user principal populated exclusively from a verified JWT token.
 */
public record AuthenticatedUser(
        Long userId,
        String nickname,
        String email
) implements Principal {

    @Override
    public String getName() {
        return String.valueOf(userId);
    }
}
