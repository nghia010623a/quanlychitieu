package quanlychitieu.security;

import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.time.Instant;
import java.util.Base64;
import java.util.Date;
import java.util.UUID;

import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.nimbusds.jose.JOSEException;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.MACSigner;
import com.nimbusds.jose.crypto.MACVerifier;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;

import quanlychitieu.entity.User;

/**
 * Generates and verifies HMAC-SHA256 JWT access tokens and opaque refresh tokens.
 */
@Component
public class JwtTokenProvider {

    private final byte[] secretBytes;
    private final long accessExpirationMs;
    private final long refreshExpirationMs;
    private final SecureRandom secureRandom = new SecureRandom();

    public JwtTokenProvider(
            @Value("${app.jwt.secret:KeepooPersonalFinanceJwtSecretKey2026MustBeAtLeast32BytesLong!}") String secret,
            @Value("${app.jwt.access-expiration-ms:3600000}") long accessExpirationMs,
            @Value("${app.jwt.refresh-expiration-ms:604800000}") long refreshExpirationMs
    ) {
        byte[] raw = secret.getBytes(StandardCharsets.UTF_8);
        if (raw.length < 32) {
            byte[] padded = new byte[32];
            System.arraycopy(raw, 0, padded, 0, raw.length);
            raw = padded;
        }
        this.secretBytes = raw;
        this.accessExpirationMs = accessExpirationMs;
        this.refreshExpirationMs = refreshExpirationMs;
    }

    public String generateAccessToken(User user) {
        Instant now = Instant.now();
        Instant expiry = now.plusMillis(accessExpirationMs);

        JWTClaimsSet claims = new JWTClaimsSet.Builder()
                .subject(String.valueOf(user.getUserId()))
                .claim("userId", user.getUserId())
                .claim("nickname", user.getNickname())
                .claim("email", user.getEmail())
                .issueTime(Date.from(now))
                .expirationTime(Date.from(expiry))
                .jwtID(UUID.randomUUID().toString())
                .build();

        try {
            SignedJWT signedJWT = new SignedJWT(new JWSHeader(JWSAlgorithm.HS256), claims);
            SecretKey key = new SecretKeySpec(secretBytes, "HmacSHA256");
            signedJWT.sign(new MACSigner(key));
            return signedJWT.serialize();
        } catch (JOSEException ex) {
            throw new IllegalStateException("Không thể khởi tạo JWT access token", ex);
        }
    }

    public String generateRefreshToken() {
        byte[] bytes = new byte[48];
        secureRandom.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    public AuthenticatedUser validateAndExtractUser(String token) {
        try {
            SignedJWT signedJWT = SignedJWT.parse(token);
            MACVerifier verifier = new MACVerifier(secretBytes);
            if (!signedJWT.verify(verifier)) {
                throw new JwtAuthenticationException("Chữ ký JWT không hợp lệ");
            }

            JWTClaimsSet claims = signedJWT.getJWTClaimsSet();
            Date expiration = claims.getExpirationTime();
            if (expiration == null || expiration.toInstant().isBefore(Instant.now())) {
                throw new JwtAuthenticationException("JWT đã hết hạn");
            }

            Long userId = extractUserId(claims);
            String nickname = claims.getStringClaim("nickname");
            String email = claims.getStringClaim("email");
            return new AuthenticatedUser(userId, nickname, email);
        } catch (JwtAuthenticationException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new JwtAuthenticationException("JWT không hợp lệ");
        }
    }

    public long getAccessExpirationSeconds() {
        return accessExpirationMs / 1000L;
    }

    public long getRefreshExpirationMs() {
        return refreshExpirationMs;
    }

    private Long extractUserId(JWTClaimsSet claims) throws Exception {
        Object userIdClaim = claims.getClaim("userId");
        if (userIdClaim instanceof Number num) {
            return num.longValue();
        }
        String sub = claims.getSubject();
        if (sub != null && !sub.isBlank()) {
            return Long.parseLong(sub);
        }
        throw new JwtAuthenticationException("JWT thiếu thông tin userId");
    }

    public static class JwtAuthenticationException extends RuntimeException {
        public JwtAuthenticationException(String message) {
            super(message);
        }
    }
}
