package com.smartschool.auth;

public class AuthDtos {
    public record LoginRequest(String email, String password) {}
    public record RegisterRequest(String name, String email, String phone, String password, String role) {}
    public record UserDto(String id, String name, String email, String phone, String role, boolean active) {}
    public record AuthResponse(String token, UserDto user) {}
    public record ChangePasswordRequest(String currentPassword, String newPassword) {}
    public record UpdateUserRequest(String name, String email, String phone, String role, Boolean active, String newPassword) {}
}
