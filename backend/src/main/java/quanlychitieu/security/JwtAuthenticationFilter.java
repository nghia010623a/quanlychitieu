package quanlychitieu.security;

import java.io.IOException;
import java.util.List;

import org.springframework.http.MediaType;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.authentication.WebAuthenticationDetailsSource;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import quanlychitieu.entity.User;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.repository.UserRepository;

/**
 * Validates Authorization Bearer JWT on incoming requests and populates SecurityContext.
 */
@Component
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private static final String BEARER_PREFIX = "Bearer ";

    private final JwtTokenProvider jwtTokenProvider;
    private final UserRepository userRepo;

    public JwtAuthenticationFilter(JwtTokenProvider jwtTokenProvider, UserRepository userRepo) {
        this.jwtTokenProvider = jwtTokenProvider;
        this.userRepo = userRepo;
    }

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            HttpServletResponse response,
            FilterChain filterChain
    ) throws ServletException, IOException {
        String header = request.getHeader("Authorization");
        if (header == null || !header.startsWith(BEARER_PREFIX)) {
            filterChain.doFilter(request, response);
            return;
        }

        String token = header.substring(BEARER_PREFIX.length()).trim();
        if (token.isEmpty()) {
            writeErrorResponse(response, HttpServletResponse.SC_UNAUTHORIZED, "UNAUTHORIZED", "Thiếu JWT token");
            return;
        }

        try {
            AuthenticatedUser jwtUser = jwtTokenProvider.validateAndExtractUser(token);
            User dbUser = userRepo.findById(jwtUser.userId()).orElse(null);
            if (dbUser == null) {
                writeErrorResponse(response, HttpServletResponse.SC_UNAUTHORIZED, "UNAUTHORIZED", "Tài khoản không tồn tại");
                return;
            }
            if (dbUser.getStatus() != UserStatus.ACTIVE) {
                writeErrorResponse(response, HttpServletResponse.SC_FORBIDDEN, "ACCOUNT_LOCKED", "Tài khoản đã bị khóa hoặc vô hiệu hóa");
                return;
            }

            AuthenticatedUser principal = new AuthenticatedUser(
                    dbUser.getUserId(),
                    dbUser.getNickname(),
                    dbUser.getEmail()
            );

            UsernamePasswordAuthenticationToken authentication =
                    new UsernamePasswordAuthenticationToken(
                            principal,
                            null,
                            List.of(new SimpleGrantedAuthority("ROLE_" + dbUser.getRole().name()))
                    );
            authentication.setDetails(new WebAuthenticationDetailsSource().buildDetails(request));
            SecurityContextHolder.getContext().setAuthentication(authentication);

            filterChain.doFilter(request, response);
        } catch (JwtTokenProvider.JwtAuthenticationException ex) {
            SecurityContextHolder.clearContext();
            writeErrorResponse(response, HttpServletResponse.SC_UNAUTHORIZED, "INVALID_TOKEN", ex.getMessage());
        }
    }

    public static void writeErrorResponse(
            HttpServletResponse response,
            int status,
            String errorCode,
            String message
    ) throws IOException {
        response.setStatus(status);
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        response.setCharacterEncoding("UTF-8");
        String safeMessage = message == null ? "" : message.replace("\"", "\\\"");
        String body = "{\"status\":" + status + ",\"error\":\"" + errorCode + "\",\"message\":\"" + safeMessage + "\"}";
        response.getWriter().write(body);
    }
}
