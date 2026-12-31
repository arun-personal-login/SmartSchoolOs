package com.smartschool.controller;

import com.smartschool.model.AiRequest;
import com.smartschool.service.StoreService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;

@RestController
@RequestMapping("/api")
public class SchoolController {
    private final StoreService store;

    public SchoolController(StoreService store) { this.store = store; }

    @GetMapping("/health")
    public Map<String, String> health() { return Map.of("status", "ok", "app", "SmartSchool OS"); }

    @GetMapping("/bootstrap")
    public Map<String, Object> bootstrap() { return store.snapshot(); }

    @PostMapping("/reset")
    public Map<String, Object> reset() { store.reset(); return store.snapshot(); }

    /** Demo OTP login; code 123456 matches the prototype. */
    @PostMapping("/login")
    public ResponseEntity<?> login(@RequestBody Map<String, String> body) {
        String email = body.getOrDefault("email", "").trim();
        String password = body.getOrDefault("password", "").trim();
        if (email.isEmpty() || password.isEmpty())
            return ResponseEntity.badRequest().body(Map.of("error", "Enter your email or phone and password"));
        if (!"123456".equals(body.getOrDefault("otp", "").trim()))
            return ResponseEntity.badRequest().body(Map.of("error", "Wrong code. Try again."));
        return ResponseEntity.ok(Map.of("authenticated", true, "state", store.snapshot()));
    }

    @PostMapping("/scope")
    public Map<String, Object> scope(@RequestBody Map<String, String> body) {
        return store.setScope(body.get("school"), body.get("academicYear"));
    }

    @PostMapping("/attendance")
    public Map<String, Object> attendance(@RequestBody Map<String, Object> body) {
        return store.setAttendance(String.valueOf(body.get("studentId")), Boolean.TRUE.equals(body.get("present")));
    }

    @PostMapping("/attendance/period")
    public Map<String, Object> periodAttendance(@RequestBody Map<String, String> body) {
        return store.setPeriodAttendance(body.get("studentId"), body.get("code"));
    }

    @PostMapping("/fees/pay")
    public Map<String, Object> pay(@RequestBody Map<String, String> body) {
        return store.payFees(body.get("studentId"));
    }

    @PostMapping("/leave")
    public Map<String, Object> applyLeave(@RequestBody Map<String, String> body) {
        return store.applyLeave(body.getOrDefault("person", "Meena"), body.getOrDefault("date", ""),
                body.getOrDefault("reason", ""));
    }

    @PostMapping("/leave/{id}/decision")
    public Map<String, Object> leaveDecision(@PathVariable String id, @RequestBody Map<String, String> body) {
        return store.leaveDecision(id, body.getOrDefault("status", "Approved"));
    }

    @PostMapping("/notices/holiday")
    public ResponseEntity<?> holiday(@RequestBody Map<String, String> body) {
        try {
            return ResponseEntity.ok(store.declareHoliday(body.getOrDefault("fromDate", ""),
                    body.getOrDefault("toDate", ""), body.getOrDefault("reason", "")));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/scan")
    public Map<String, Object> scan() { return store.scanSampleTest(); }

    @PostMapping("/remedial/create")
    public Map<String, Object> createRemedial() { return store.createRemedial(); }

    @PostMapping("/remedial/send")
    public Map<String, Object> sendRemedial() { return store.sendRemedial(); }

    @PostMapping("/homework")
    public ResponseEntity<?> assignHomework(@RequestBody Map<String, String> body) {
        try {
            return ResponseEntity.ok(store.assignHomework(body.getOrDefault("title", ""),
                    body.getOrDefault("dueDate", "")));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/homework/{id}/submit")
    public Map<String, Object> submitHomework(@PathVariable String id) { return store.submitHomework(id); }

    @PostMapping("/homework/{id}/grade")
    public Map<String, Object> gradeHomework(@PathVariable String id, @RequestBody Map<String, String> body) {
        return store.gradeHomework(id, body.getOrDefault("grade", ""));
    }

    @PostMapping("/exams/publish")
    public ResponseEntity<?> publishExam(@RequestBody Map<String, List<Integer>> body) {
        try {
            return ResponseEntity.ok(store.publishExam(body.get("marks")));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/bus/next")
    public Map<String, Object> nextBus() { return store.nextBusStop(); }

    @PostMapping("/admissions")
    public ResponseEntity<?> admit(@RequestBody Map<String, Object> body) {
        try {
            return ResponseEntity.ok(store.admit(String.valueOf(body.getOrDefault("name", "")),
                    Integer.parseInt(String.valueOf(body.getOrDefault("stage", 0)))));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/admissions/{index}/advance")
    public Map<String, Object> advance(@PathVariable int index) { return store.advanceApplication(index); }

    @PostMapping("/pricing")
    public Map<String, Object> pricing(@RequestBody Map<String, Integer> body) {
        return store.setPricing(body.get("studentsCount"), body.get("price"), body.get("cost"));
    }

    @PostMapping("/subscription")
    public Map<String, Object> subscribe() { return store.subscribe(); }

    @PostMapping("/language")
    public Map<String, Object> language(@RequestBody Map<String, String> body) {
        return store.setLanguage(body.getOrDefault("language", "English"));
    }

    @PostMapping("/ask")
    public Map<String, Object> ask(@RequestBody Map<String, String> body) {
        return store.askSchool(body.getOrDefault("question", ""));
    }

    @PostMapping("/ai/draft")
    public Map<String, String> draft(@RequestBody AiRequest body) {
        return Map.of("draft", store.draft(body));
    }

    @ExceptionHandler(NoSuchElementException.class)
    public ResponseEntity<?> missing(NoSuchElementException e) {
        return ResponseEntity.status(404).body(Map.of("error", e.getMessage()));
    }
}
