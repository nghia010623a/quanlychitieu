package quanlychitieu.service;

import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import quanlychitieu.dto.AuthDtos.AuthResponse;
import quanlychitieu.dto.AuthDtos.LoginRequest;
import quanlychitieu.dto.AuthDtos.UserSummaryDto;
import quanlychitieu.dto.AuthDtos.RegisterRequest;
import quanlychitieu.dto.AuthDtos.ChangePasswordRequest;
import quanlychitieu.dto.AuthDtos.UpdateProfileRequest;
import quanlychitieu.entity.User;
import quanlychitieu.entity.UserSession;
import quanlychitieu.enums.UserStatus;
import quanlychitieu.enums.UserRole;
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
        if (identifier.contains("@")) identifier = identifier.toLowerCase();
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
    public AuthResponse register(RegisterRequest request) {
        if (request == null) throw ApiException.badRequest("Thiếu thông tin đăng ký");
        String nickname = request.nickname() == null ? "" : request.nickname().trim();
        String email = request.email() == null || request.email().isBlank() ? null : request.email().trim().toLowerCase();
        String password = request.password() == null ? "" : request.password();
        String fullName = request.fullName() == null || request.fullName().isBlank()
                ? nickname : request.fullName().trim();

        if (!nickname.matches("[A-Za-z0-9_.-]{3,50}")) {
            throw ApiException.badRequest("Tên đăng nhập cần từ 3 đến 50 ký tự, chỉ gồm chữ, số, dấu chấm, gạch dưới hoặc gạch ngang");
        }
        if (email != null && !email.matches("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")) {
            throw ApiException.badRequest("Email không hợp lệ");
        }
        if (password.length() < 8) throw ApiException.badRequest("Mật khẩu cần ít nhất 8 ký tự");
        if (fullName.length() > 100) throw ApiException.badRequest("Họ tên tối đa 100 ký tự");
        if (userRepo.findByNickname(nickname).isPresent()) throw ApiException.badRequest("Tên đăng nhập đã được sử dụng");
        if (email != null && userRepo.findByEmail(email).isPresent()) throw ApiException.badRequest("Email đã được sử dụng");

        User user = User.builder()
                .nickname(nickname)
                .email(email)
                .fullName(fullName)
                .passwordHash(passwordEncoder.encode(password))
                .status(UserStatus.ACTIVE)
                .role(UserRole.USER)
                .build();
        return issueTokensForUser(userRepo.save(user), request.deviceName());
    }

    @Transactional
    public AuthResponse changePassword(Long userId, ChangePasswordRequest request) {
        if (request == null || request.currentPassword() == null || request.newPassword() == null) {
            throw ApiException.badRequest("Vui lòng nhập mật khẩu hiện tại và mật khẩu mới");
        }
        User user = userRepo.findById(userId).orElseThrow(() -> ApiException.unauthorized("Không tìm thấy người dùng"));
        if (!isPasswordValid(request.currentPassword(), user.getPasswordHash())) {
            throw ApiException.unauthorized("Mật khẩu hiện tại không chính xác");
        }
        if (request.newPassword().length() < 8) throw ApiException.badRequest("Mật khẩu mới cần ít nhất 8 ký tự");
        user.setPasswordHash(passwordEncoder.encode(request.newPassword()));
        userRepo.save(user);
        LocalDateTime now = LocalDateTime.now();
        userSessionRepository.findAllByUser_UserIdAndRevokedAtIsNull(userId).forEach(session -> {
            session.setRevokedAt(now);
            userSessionRepository.save(session);
        });
        return issueTokensForUser(user, "Keepoo Flutter");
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

    @Transactional
    public UserSummaryDto updateCurrentUser(Long userId, UpdateProfileRequest request) {
        if (request == null) throw ApiException.badRequest("Thiếu thông tin hồ sơ");
        User user = userRepo.findById(userId).orElseThrow(() -> ApiException.unauthorized("Không tìm thấy người dùng"));
        String fullName = request.fullName() == null ? "" : request.fullName().trim();
        String email = request.email() == null || request.email().isBlank() ? null : request.email().trim().toLowerCase();
        String phone = request.phone() == null || request.phone().isBlank() ? null : request.phone().trim();
        if (fullName.isEmpty() || fullName.length() > 100) throw ApiException.badRequest("Họ tên không hợp lệ");
        if (email != null && !email.matches("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")) throw ApiException.badRequest("Email không hợp lệ");
        if (phone != null && phone.length() > 20) throw ApiException.badRequest("Số điện thoại tối đa 20 ký tự");
        if (email != null && userRepo.findByEmail(email).filter(other -> !other.getUserId().equals(userId)).isPresent()) {
            throw ApiException.badRequest("Email đã được sử dụng");
        }
        if (phone != null && userRepo.findByPhone(phone).filter(other -> !other.getUserId().equals(userId)).isPresent()) {
            throw ApiException.badRequest("Số điện thoại đã được sử dụng");
        }
        user.setFullName(fullName);
        user.setEmail(email);
        user.setPhone(phone);
        return UserSummaryDto.from(userRepo.save(user));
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
