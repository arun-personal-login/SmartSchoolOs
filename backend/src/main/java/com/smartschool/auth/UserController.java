package com.smartschool.auth;

import com.smartschool.model.AppUser;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;
import java.util.Set;

@RestController
@RequestMapping("/api/users")
public class UserController {
    private static final Set<String> ADMIN_ROLES = Set.of("Super Admin", "Admin");
    private final AuthService auth;

    public UserController(AuthService auth) { this.auth = auth; }

    private boolean isAdmin(HttpServletRequest request) {
        Object role = request.getAttribute("userRole");
        return role != null && ADMIN_ROLES.contains(role.toString());
    }

    private ResponseEntity<?> forbidden() {
        return ResponseEntity.status(403).body(Map.of("error", "Only Admin or Super Admin can manage users"));
    }

    @GetMapping
    public ResponseEntity<?> list(HttpServletRequest request) {
        if (!isAdmin(request)) return forbidden();
        return ResponseEntity.ok(auth.listUsers());
    }

    @PostMapping
    public ResponseEntity<?> create(HttpServletRequest request, @RequestBody AuthDtos.RegisterRequest req) {
        if (!isAdmin(request)) return forbidden();
        try {
            return ResponseEntity.ok(auth.createUser(req));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    @PutMapping("/{id}")
    public ResponseEntity<?> update(HttpServletRequest request, @PathVariable String id, @RequestBody AuthDtos.UpdateUserRequest req) {
        if (!isAdmin(request)) return forbidden();
        try {
            return ResponseEntity.ok(auth.updateUser(id, req));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        } catch (Exception e) {
            return ResponseEntity.status(404).body(Map.of("error", e.getMessage()));
        }
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<?> delete(HttpServletRequest request, @PathVariable String id) {
        if (!isAdmin(request)) return forbidden();
        try {
            auth.deleteUser(id, String.valueOf(request.getAttribute("userId")));
            return ResponseEntity.ok(Map.of("ok", true));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        } catch (Exception e) {
            return ResponseEntity.status(404).body(Map.of("error", e.getMessage()));
        }
    }
}
