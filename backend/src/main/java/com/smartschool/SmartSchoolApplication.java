package com.smartschool;

import com.smartschool.auth.AuthService;
import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;

@SpringBootApplication
public class SmartSchoolApplication {
    public static void main(String[] args) {
        SpringApplication.run(SmartSchoolApplication.class, args);
    }

    @Bean
    CommandLineRunner seedAdmin(AuthService auth) {
        return args -> auth.ensureDefaultAdmin();
    }
}
