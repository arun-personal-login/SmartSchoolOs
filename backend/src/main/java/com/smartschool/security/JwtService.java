package com.smartschool.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Date;
import java.util.Map;

@Component
public class JwtService {
    private final SecretKey key;
    private final long expiryHours;

    public JwtService(
            @Value("${app.jwt.secret:change-this-in-prod-please-use-a-long-random-secret-key-32+}") String secret,
            @Value("${app.jwt.expiry-hours:72}") long expiryHours) {
        // ensure minimum length for HS256
        String s = secret == null ? "" : secret;
        if (s.length() < 32) s = (s + "smartschool-default-secret-key-0123456789").substring(0, 48);
        this.key = Keys.hmacShaKeyFor(s.getBytes(StandardCharsets.UTF_8));
        this.expiryHours = expiryHours;
    }

    public String createToken(String userId, String email, String role, String name) {
        Instant now = Instant.now();
        return Jwts.builder()
                .subject(userId)
                .claims(Map.of("email", email, "role", role, "name", name))
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plusSeconds(expiryHours * 3600)))
                .signWith(key)
                .compact();
    }

    public Claims parse(String token) {
        return Jwts.parser().verifyWith(key).build().parseSignedClaims(token).getPayload();
    }
}
