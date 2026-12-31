package com.smartschool.auth;

import com.smartschool.model.AppUser;
import com.smartschool.repo.UserRepository;
import com.smartschool.security.JwtService;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.NoSuchElementException;

@Service
public class AuthService {
    public static final List<String> ROLES = List.of("Admin", "Teacher", "Parent", "Student", "Principal",
            "HOD", "Accountant", "Transport", "Super Admin");
    /** Public self-registration must never create privileged accounts. */
    public static final List<String> SELF_REGISTER_ROLES = List.of("Parent", "Student", "Teacher");

    private final UserRepository users;
    private final JwtService jwt;
    private final BCryptPasswordEncoder encoder = new BCryptPasswordEncoder();

    @Value("${app.admin.email:admin@smartschool.local}")
    private String adminEmail;
    @Value("${app.admin.password:Admin@123}")
    private String adminPassword;
    @Value("${app.admin.name:School Admin}")
    private String adminName;

    public AuthService(UserRepository users, JwtService jwt) {
        this.users = users;
        this.jwt = jwt;
    }

    /** Ensure there is at least one admin so the deployed app is usable. */
    public void ensureDefaultAdmin() {
        if (users.count() > 0) return;
        String email = normalizeEmail(adminEmail);
        if (email.isBlank()) email = "admin@smartschool.local";
        String pwd = (adminPassword == null || adminPassword.isBlank()) ? "Admin@123" : adminPassword;
        AppUser admin = new AppUser(adminName == null ? "School Admin" : adminName, email, "",
                encoder.encode(pwd), "Super Admin");
        users.save(admin);
    }

    public AuthDtos.AuthResponse login(AuthDtos.LoginRequest req) {
        String email = normalizeEmail(req.email());
        AppUser user = users.findByEmailIgnoreCase(email)
                .orElseThrow(() -> new IllegalArgumentException("Invalid email or password"));
        if (!user.isActive()) throw new IllegalArgumentException("This account is disabled");
        if (!encoder.matches(req.password() == null ? "" : req.password(), user.getPasswordHash()))
            throw new IllegalArgumentException("Invalid email or password");
        return auth(user);
    }

    public AuthDtos.AuthResponse register(AuthDtos.RegisterRequest req) {
        String name = safe(req.name());
        String email = normalizeEmail(req.email());
        String phone = safe(req.phone());
        String role = normalizeRole(req.role());
        if (!SELF_REGISTER_ROLES.contains(role)) {
            throw new IllegalArgumentException("Self-registration is allowed only for Parent, Student or Teacher");
        }
        String password = req.password() == null ? "" : req.password();
        if (name.isBlank()) throw new IllegalArgumentException("Name is required");
        if (!isValidEmail(email)) throw new IllegalArgumentException("A valid email is required");
        if (password.length() < 6) throw new IllegalArgumentException("Password must be at least 6 characters");
        if (users.existsByEmailIgnoreCase(email)) throw new IllegalArgumentException("An account with this email already exists");
        AppUser user = new AppUser(name, email, phone, encoder.encode(password), role);
        users.save(user);
        return auth(user);
    }

    public AppUser requireUser(String userId) {
        return users.findById(userId).orElseThrow(() -> new NoSuchElementException("User not found"));
    }

    public List<AuthDtos.UserDto> listUsers() {
        return users.findAll().stream().map(this::dto).toList();
    }

    public AuthDtos.UserDto createUser(AuthDtos.RegisterRequest req) {
        String name = safe(req.name());
        String email = normalizeEmail(req.email());
        String role = normalizeRole(req.role());
        String password = req.password() == null ? "" : req.password();
        if (name.isBlank()) throw new IllegalArgumentException("Name is required");
        if (!isValidEmail(email)) throw new IllegalArgumentException("A valid email is required");
        if (password.length() < 6) throw new IllegalArgumentException("Password must be at least 6 characters");
        if (users.existsByEmailIgnoreCase(email)) throw new IllegalArgumentException("An account with this email already exists");
        AppUser user = new AppUser(name, email, safe(req.phone()), encoder.encode(password), role);
        return dto(users.save(user));
    }

    public AuthDtos.UserDto updateUser(String id, AuthDtos.UpdateUserRequest req) {
        AppUser user = requireUser(id);
        if (req.name() != null && !req.name().isBlank()) user.setName(safe(req.name()));
        if (req.email() != null && !req.email().isBlank()) {
            String email = normalizeEmail(req.email());
            if (!isValidEmail(email)) throw new IllegalArgumentException("A valid email is required");
            users.findByEmailIgnoreCase(email).filter(other -> !other.getId().equals(id)).ifPresent(other -> {
                throw new IllegalArgumentException("Another account already uses this email");
            });
            user.setEmail(email);
        }
        if (req.phone() != null) user.setPhone(safe(req.phone()));
        if (req.role() != null && !req.role().isBlank()) user.setRole(normalizeRole(req.role()));
        if (req.active() != null) {
            // prevent disabling the last active super admin
            if (!req.active() && "Super Admin".equals(user.getRole()) && activeSuperAdminCount() <= 1) {
                throw new IllegalArgumentException("Cannot disable the last active Super Admin");
            }
            user.setActive(req.active());
        }
        if (req.newPassword() != null && !req.newPassword().isBlank()) {
            if (req.newPassword().length() < 6) throw new IllegalArgumentException("Password must be at least 6 characters");
            user.setPasswordHash(encoder.encode(req.newPassword()));
        }
        return dto(users.save(user));
    }

    public void deleteUser(String id, String currentUserId) {
        AppUser user = requireUser(id);
        if (id.equals(currentUserId)) throw new IllegalArgumentException("You cannot delete your own account");
        if ("Super Admin".equals(user.getRole()) && activeSuperAdminCount() <= 1)
            throw new IllegalArgumentException("Cannot delete the last active Super Admin");
        users.delete(user);
    }

    public void changePassword(String userId, AuthDtos.ChangePasswordRequest req) {
        AppUser user = requireUser(userId);
        String current = req.currentPassword() == null ? "" : req.currentPassword();
        String next = req.newPassword() == null ? "" : req.newPassword();
        if (!encoder.matches(current, user.getPasswordHash()))
            throw new IllegalArgumentException("Current password is incorrect");
        if (next.length() < 6) throw new IllegalArgumentException("Password must be at least 6 characters");
        user.setPasswordHash(encoder.encode(next));
        users.save(user);
    }

    public AuthDtos.UserDto dto(AppUser user) {
        return new AuthDtos.UserDto(user.getId(), user.getName(), user.getEmail(), user.getPhone(),
                user.getRole(), user.isActive());
    }

    private AuthDtos.AuthResponse auth(AppUser user) {
        String token = jwt.createToken(user.getId(), user.getEmail(), user.getRole(), user.getName());
        return new AuthDtos.AuthResponse(token, dto(user));
    }

    private long activeSuperAdminCount() {
        return users.findAll().stream().filter(u -> u.isActive() && "Super Admin".equals(u.getRole())).count();
    }

    private static String normalizeEmail(String email) { return email == null ? "" : email.trim().toLowerCase(); }
    private static String safe(String v) { return v == null ? "" : v.trim(); }
    private static boolean isValidEmail(String email) { return email != null && email.matches("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$"); }
    public static String normalizeRole(String role) {
        if (role == null) return "Parent";
        for (String r : ROLES) if (r.equalsIgnoreCase(role.trim())) return r;
        return "Parent";
    }
}
