package quanlychitieu.service;

import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import quanlychitieu.dto.AuthDtos.AuthResponse;
import quanlychitieu.dto.AuthDtos.LoginRequest;
import quanlychitieu.dto.AuthDtos.UserSummaryDto;
import quanlychitieu.entity.User;
import quanlychitieu.entity.UserSession;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.exception.ApiException;
import quanlychitieu.repository.UserRepository;
import quanlychitieu.repository.UserSessionRepository;
import quanlychitieu.security.JwtTokenProvider;

@Service
public class AuthService {

    private final UserRepository userRepo;
    private final UserSessionRepository userSessionRepository;
    private final JwtTokenProvider jwtTokenProvider;
    private final PasswordEncoder passwordEncoder;

    public AuthService(
            UserRepository userRepo,
            UserSessionRepository userSessionRepository,
            JwtTokenProvider jwtTokenProvider,
            PasswordEncoder passwordEncoder
    ) {
        this.userRepo = userRepo;
        this.userSessionRepository = userSessionRepository;
        this.jwtTokenProvider = jwtTokenProvider;
        this.passwordEncoder = passwordEncoder;
    }

    @Transactional
    public AuthResponse login(LoginRequest request) {
        if (request == null) {
            throw ApiException.badRequest("Thiếu thông tin đăng nhập");
        }
        String identifier = request.resolveIdentifier();
        String rawPassword = request.resolvePassword();

        if (identifier.isEmpty() || rawPassword.isEmpty()) {
            throw ApiException.badRequest("Vui lòng nhập tên đăng nhập/email và mật khẩu");
        }

        User user = userRepo.findByNicknameOrEmail(identifier)
                .orElseThrow(() -> ApiException.unauthorized("Sai tên đăng nhập hoặc mật khẩu"));

        if (!isPasswordValid(rawPassword, user.getPasswordHash())) {
            throw ApiException.unauthorized("Sai tên đăng nhập hoặc mật khẩu");
        }

        if (user.getStatus() != UserStatus.ACTIVE) {
            throw ApiException.forbidden("Tài khoản đã bị khóa hoặc vô hiệu hóa");
        }

        return issueTokensForUser(user, request.deviceName());
    }

    @Transactional
    public AuthResponse refreshAccessToken(String refreshToken) {
        if (refreshToken == null || refreshToken.isBlank()) {
            throw ApiException.unauthorized("Thiếu refresh token");
        }

        UserSession session = userSessionRepository
                .findByRefreshTokenAndRevokedAtIsNull(refreshToken.trim())
                .orElseThrow(() -> ApiException.unauthorized("Phiên đăng nhập không hợp lệ"));

        if (session.getExpiresAt().isBefore(LocalDateTime.now())) {
            session.setRevokedAt(LocalDateTime.now());
            userSessionRepository.save(session);
            throw ApiException.unauthorized("Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại");
        }

        User user = session.getUser();
        if (user.getStatus() != UserStatus.ACTIVE) {
            throw ApiException.forbidden("Tài khoản đã bị khóa hoặc vô hiệu hóa");
        }

        // Rotate refresh token on refresh
        session.setRevokedAt(LocalDateTime.now());
        userSessionRepository.save(session);

        return issueTokensForUser(user, session.getDeviceName());
    }

    @Transactional
    public void logout(String refreshToken) {
        if (refreshToken == null || refreshToken.isBlank()) {
            return;
        }
        userSessionRepository.findByRefreshTokenAndRevokedAtIsNull(refreshToken.trim())
                .ifPresent(session -> {
                    session.setRevokedAt(LocalDateTime.now());
                    userSessionRepository.save(session);
                });
    }

    @Transactional(readOnly = true)
    public UserSummaryDto getCurrentUser(Long userId) {
        User user = userRepo.findById(userId)
                .orElseThrow(() -> ApiException.unauthorized("Không tìm thấy người dùng"));
        return UserSummaryDto.from(user);
    }

    private AuthResponse issueTokensForUser(User user, String deviceName) {
        String accessToken = jwtTokenProvider.generateAccessToken(user);
        String refreshToken = jwtTokenProvider.generateRefreshToken();

        UserSession session = UserSession.builder()
                .user(user)
                .refreshToken(refreshToken)
                .deviceName(deviceName != null && !deviceName.isBlank() ? deviceName : "Keepoo App")
                .expiresAt(LocalDateTime.now().plus(jwtTokenProvider.getRefreshExpirationMs(), ChronoUnit.MILLIS))
                .build();
        userSessionRepository.save(session);

        return AuthResponse.of(
                accessToken,
                refreshToken,
                jwtTokenProvider.getAccessExpirationSeconds(),
                user
        );
    }

    private boolean isPasswordValid(String rawPassword, String storedHash) {
        if (storedHash == null || storedHash.isEmpty()) {
            return false;
        }
        if (storedHash.startsWith("$2a$") || storedHash.startsWith("$2b$") || storedHash.startsWith("$2y$")) {
            return passwordEncoder.matches(rawPassword, storedHash);
        }
        return rawPassword.equals(storedHash);
    }
}
