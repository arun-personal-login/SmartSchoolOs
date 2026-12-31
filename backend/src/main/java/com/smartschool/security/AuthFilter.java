package com.smartschool.security;

import com.smartschool.repo.UserRepository;
import io.jsonwebtoken.Claims;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.Set;

@Component
public class AuthFilter extends OncePerRequestFilter {
    private final JwtService jwt;
    private final UserRepository users;

    private static final Set<String> OPEN = Set.of(
            "/api/health",
            "/api/auth/login",
            "/api/auth/register"
    );

    private static final Set<String> ADMIN_ONLY = Set.of(
            "/api/reset",
            "/api/scope",
            "/api/pricing",
            "/api/subscription",
            "/api/storage",
            "/api/storage/excel"
    );

    public AuthFilter(JwtService jwt, UserRepository users) {
        this.jwt = jwt;
        this.users = users;
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        String path = request.getServletPath();
        if ("OPTIONS".equalsIgnoreCase(request.getMethod())) return true;
        if (OPEN.contains(path)) return true;
        // allow static/non-api
        return !path.startsWith("/api/");
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {
        String auth = request.getHeader("Authorization");
        if (auth == null || !auth.startsWith("Bearer ")) {
            unauthorized(response, "Missing login token. Please sign in.");
            return;
        }
        String token = auth.substring(7).trim();
        try {
            Claims claims = jwt.parse(token);
            String userId = claims.getSubject();
            var user = users.findById(userId).orElse(null);
            if (user == null || !user.isActive()) {
                unauthorized(response, "Account not found or disabled. Please sign in again.");
                return;
            }
            String role = user.getRole();
            if (ADMIN_ONLY.contains(request.getServletPath())
                    && !"Admin".equals(role) && !"Super Admin".equals(role)) {
                response.setStatus(HttpServletResponse.SC_FORBIDDEN);
                response.setContentType("application/json");
                response.getWriter().write("{\"error\":\"Admin access required\"}");
                return;
            }
            request.setAttribute("userId", user.getId());
            request.setAttribute("userEmail", user.getEmail());
            request.setAttribute("userRole", role);
            request.setAttribute("userName", user.getName());
            chain.doFilter(request, response);
        } catch (Exception e) {
            unauthorized(response, "Session expired or invalid. Please sign in again.");
        }
    }

    private void unauthorized(HttpServletResponse response, String message) throws IOException {
        response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
        response.setContentType("application/json");
        response.getWriter().write("{\"error\":\"" + message.replace("\"", "'") + "\"}");
    }
}
