package com.smartschool.controller;

import com.smartschool.model.AiRequest;
import com.smartschool.service.StoreService;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import jakarta.servlet.http.HttpServletRequest;

import java.nio.file.Files;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;
import java.util.Set;

@RestController
@RequestMapping("/api")
public class SchoolController {
    private final StoreService store;

    public SchoolController(StoreService store) { this.store = store; }

    @GetMapping("/health")
    public Map<String, String> health() { return Map.of("status", "ok", "app", "SmartSchool OS"); }

    @GetMapping("/bootstrap")
    public Map<String, Object> bootstrap() { return store.snapshot(); }

    @GetMapping("/state")
    public Map<String, Object> state() { return store.snapshot(); }

    /** Download the Excel snapshot stored on the backend. */
    @GetMapping("/storage/excel")
    public ResponseEntity<Resource> downloadExcel() throws Exception {
        var path = store.dataFile();
        if (!Files.exists(path)) store.reset();
        FileSystemResource resource = new FileSystemResource(path);
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=smartschool.xlsx")
                .contentType(MediaType.parseMediaType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"))
                .contentLength(resource.contentLength())
                .body(resource);
    }

    @GetMapping("/storage")
    public Map<String, Object> storage() {
        var path = store.dataFile();
        return Map.of("type", "supabase-postgres+excel-snapshot", "file", path.toString(), "exists", Files.exists(path));
    }

    @PostMapping("/reset")
    public Map<String, Object> reset() { store.reset(); return store.snapshot(); }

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

    // ---------- Prototype parity actions ----------

    private ResponseEntity<?> deny(HttpServletRequest request, String... roles) {
        Object role = request.getAttribute("userRole");
        return Set.of(roles).contains(role == null ? "" : role.toString())
                ? null : ResponseEntity.status(403).body(Map.of("error", "Your role cannot perform this action"));
    }

    @PostMapping("/flags")
    public ResponseEntity<?> setFlag(HttpServletRequest request, @RequestBody Map<String, Object> body) {
        String key = String.valueOf(body.getOrDefault("key", ""));
        if (Set.of("roleUpdate", "mfa", "subscriptionActive").contains(key)) {
            ResponseEntity<?> d = deny(request, "Super Admin");
            if (d != null) return d;
        }
        return ResponseEntity.ok(store.setFlag(key, body.get("value")));
    }

    @PostMapping("/org")
    public ResponseEntity<?> updateOrg(HttpServletRequest request, @RequestBody Map<String, Object> body) {
        ResponseEntity<?> d = deny(request, "Admin", "Super Admin", "Principal");
        if (d != null) return d;
        try {
            return ResponseEntity.ok(store.updateOrg(body));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/exams/setup")
    public ResponseEntity<?> examSetup(HttpServletRequest request, @RequestBody Map<String, Integer> body) {
        ResponseEntity<?> d = deny(request, "Teacher", "Admin", "Principal", "Super Admin");
        if (d != null) return d;
        try {
            return ResponseEntity.ok(store.setupExam(body.get("maxMarks"), body.get("weightage")));
        } catch (IllegalArgumentException | IllegalStateException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/exams/import")
    public ResponseEntity<?> examImport(HttpServletRequest request, @RequestBody Map<String, String> body) {
        ResponseEntity<?> d = deny(request, "Teacher", "Admin", "Principal", "Super Admin");
        if (d != null) return d;
        try {
            return ResponseEntity.ok(store.importMarks(body.get("csv")));
        } catch (IllegalArgumentException | IllegalStateException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/exams/grace")
    public ResponseEntity<?> examGrace(HttpServletRequest request, @RequestBody Map<String, String> body) {
        ResponseEntity<?> d = deny(request, "Teacher", "Admin", "Principal", "Super Admin");
        if (d != null) return d;
        try {
            return ResponseEntity.ok(store.graceMarks(body.get("reason"), body.get("studentName")));
        } catch (IllegalArgumentException | IllegalStateException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/exams/lock")
    public ResponseEntity<?> examLock(HttpServletRequest request) {
        ResponseEntity<?> d = deny(request, "Teacher", "Admin", "Principal", "Super Admin");
        if (d != null) return d;
        return ResponseEntity.ok(store.lockMarks());
    }

    @PostMapping("/library/issue")
    public Map<String, Object> libraryIssue(@RequestBody(required = false) Map<String, String> body) {
        return store.issueLibrary(body == null ? "" : body.get("item"));
    }

    @PostMapping("/library/return")
    public Map<String, Object> libraryReturn(@RequestBody(required = false) Map<String, String> body) {
        return store.returnLibrary(body == null ? "" : body.get("item"));
    }

    @PostMapping("/circulars/read")
    public Map<String, Object> readCircular() { return store.readCircular(); }

    @PostMapping("/counter/payment")
    public ResponseEntity<?> counterPayment(HttpServletRequest request, @RequestBody Map<String, String> body) {
        ResponseEntity<?> d = deny(request, "Admin", "Accountant", "Super Admin");
        if (d != null) return d;
        try {
            return ResponseEntity.ok(store.counterPayment(body.get("reference")));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/fee-structure")
    public ResponseEntity<?> feeStructure(HttpServletRequest request, @RequestBody Map<String, Boolean> body) {
        ResponseEntity<?> d = deny(request, "Admin", "Accountant", "Super Admin");
        if (d != null) return d;
        return ResponseEntity.ok(store.setFeeStructure(body.get("scholarship"), body.get("lateFee")));
    }

    @PostMapping("/periods/all-present")
    public ResponseEntity<?> allPresent(HttpServletRequest request) {
        ResponseEntity<?> d = deny(request, "Teacher", "Admin", "Super Admin");
        if (d != null) return d;
        return ResponseEntity.ok(store.markAllPresent());
    }

    @PostMapping("/announcement")
    public ResponseEntity<?> announcement(HttpServletRequest request, @RequestBody Map<String, String> body) {
        ResponseEntity<?> d = deny(request, "Admin", "Principal", "Super Admin");
        if (d != null) return d;
        try {
            return ResponseEntity.ok(store.sendAnnouncement(body.get("text")));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/meetings/book")
    public Map<String, Object> bookMeeting(@RequestBody(required = false) Map<String, String> body) {
        return store.bookMeeting(body == null ? "" : body.get("slot"));
    }

    @ExceptionHandler(NoSuchElementException.class)
    public ResponseEntity<?> missing(NoSuchElementException e) {
        return ResponseEntity.status(404).body(Map.of("error", e.getMessage()));
    }

    @ExceptionHandler({IllegalArgumentException.class, IllegalStateException.class})
    public ResponseEntity<?> bad(RuntimeException e) {
        return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
    }
}
