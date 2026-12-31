package com.smartschool.service;

import com.smartschool.model.AiRequest;
import com.smartschool.model.DashboardStats;
import com.smartschool.model.HomeworkItem;
import com.smartschool.model.LeaveRequest;
import com.smartschool.model.Notice;
import com.smartschool.model.Student;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.util.*;
import java.util.stream.Collectors;

/**
 * Application state service.
 * Primary persistence: Supabase Postgres (DbStore / app_state table).
 * File snapshot: Excel saved locally and uploaded to Supabase Storage (1GB free).
 */
@Service
public class StoreService {
    public static final List<String> TOPICS = List.of("Fractions", "Decimals", "Geometry", "Algebra");
    public static final List<String> STOPS = List.of("School", "Market Road", "Lake View", "Anu's stop");
    public static final List<String> ROLES = List.of("Admin", "Teacher", "Parent", "Student", "Principal",
            "HOD", "Accountant", "Transport", "Super Admin");

    private final AiService ai;
    private final DbStore db;
    private final ExcelStore excel;
    private final SupabaseStorageService storage;
    private final ExcelStore.Data d;

    public StoreService(AiService ai, DbStore db, ExcelStore excel, SupabaseStorageService storage) {
        this.ai = ai;
        this.db = db;
        this.excel = excel;
        this.storage = storage;
        // Restore from the Excel file in Supabase Storage first (1GB free file storage),
        // then fall back to the small Postgres state row, then seed sample data.
        this.d = db.loadOrSeed(() -> storage.downloadBytes("smartschool.xlsx")
                .map(excel::fromBytes)
                .orElseGet(excel::seed));
        normalize();
        persist();
    }

    private synchronized void persist() {
        db.save(d);
        try {
            byte[] bytes = excel.toBytes(d);
            excel.saveBytes(bytes);
            storage.uploadBytes(bytes, "smartschool.xlsx");
        } catch (Exception ignored) { /* snapshot best-effort */ }
    }

    private void normalize() {
        if (d.students == null) d.students = new ArrayList<>();
        if (d.notices == null) d.notices = new ArrayList<>();
        if (d.homework == null) d.homework = new ArrayList<>();
        if (d.leaves == null) d.leaves = new ArrayList<>();
        if (d.alerts == null) d.alerts = new ArrayList<>();
        if (d.audit == null) d.audit = new ArrayList<>();
        if (d.examMarks == null) d.examMarks = new ArrayList<>();
        if (d.applications == null) d.applications = new ArrayList<>();
        if (d.periodAttendance == null) d.periodAttendance = new LinkedHashMap<>();
        if (d.org == null || d.org.isEmpty()) d.org = excel.seed().org;
        if (d.flags == null) d.flags = new LinkedHashMap<>();
        while (d.examMarks.size() < d.students.size()) d.examMarks.add(0);
        if (d.examMarks.size() > d.students.size()) d.examMarks = new ArrayList<>(d.examMarks.subList(0, d.students.size()));
    }

    public synchronized void reset() {
        ExcelStore.Data fresh = excel.seed();
        d.school = fresh.school; d.academicYear = fresh.academicYear; d.language = fresh.language;
        d.scanned = false; d.remedialCreated = false; d.remedialSent = false; d.holiday = false;
        d.subscriptionActive = false; d.examPublished = false; d.busIndex = 0;
        d.studentsCount = fresh.studentsCount; d.price = fresh.price; d.cost = fresh.cost;
        d.students = fresh.students; d.notices = fresh.notices; d.homework = fresh.homework;
        d.leaves = fresh.leaves; d.alerts = fresh.alerts; d.audit = fresh.audit;
        d.examMarks = fresh.examMarks; d.applications = fresh.applications;
        d.periodAttendance = fresh.periodAttendance; d.org = fresh.org;
        d.flags = new LinkedHashMap<>();
        persist();
    }

    public synchronized Map<String, Object> snapshot() {
        normalize();
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("roles", ROLES);
        m.put("topics", TOPICS);
        m.put("stops", STOPS);
        m.put("students", d.students);
        m.put("notices", d.notices.stream().map(Notice::getText).collect(Collectors.toList()));
        m.put("homework", d.homework);
        m.put("leaves", d.leaves);
        m.put("alerts", d.alerts);
        m.put("audit", d.audit);
        m.put("examMarks", d.examMarks);
        m.put("examPublished", d.examPublished);
        m.put("scanned", d.scanned);
        m.put("remedialCreated", d.remedialCreated);
        m.put("remedialSent", d.remedialSent);
        m.put("holiday", d.holiday);
        m.put("subscriptionActive", d.subscriptionActive);
        m.put("busIndex", d.busIndex);
        m.put("studentsCount", d.studentsCount);
        m.put("price", d.price);
        m.put("cost", d.cost);
        m.put("language", d.language);
        m.put("school", d.school);
        m.put("academicYear", d.academicYear);
        m.put("applications", d.applications);
        m.put("org", d.org);
        m.put("periodAttendance", d.periodAttendance);
        m.put("flags", d.flags);
        m.put("stats", dashboard());
        m.put("storage", Map.of("type", "supabase-postgres+excel-snapshot", "supabaseStorage", storage.status(), "bucket", storage.getBucket(), "file", excel.getFile().getFileName().toString()));
        return m;
    }

    public DashboardStats dashboard() {
        int present = (int) d.students.stream().filter(Student::isPresent).count();
        int due = d.students.stream().mapToInt(Student::getDue).sum();
        List<String> attention = d.students.stream()
                .filter(s -> !s.isPresent() || s.getDue() > 0 || weakTopics(s).size() > 1)
                .sorted(Comparator.comparingInt((Student s) -> -risk(s)))
                .map(s -> {
                    List<String> parts = new ArrayList<>();
                    if (!weakTopics(s).isEmpty()) parts.add("weak in " + String.join(", ", weakTopics(s)));
                    if (!s.isPresent()) parts.add("absent");
                    if (s.getDue() > 0) parts.add("fees due");
                    return s.getName() + ": " + String.join("; ", parts);
                }).collect(Collectors.toList());
        return new DashboardStats(present, d.students.size(), due, attention);
    }

    public List<String> weakTopics(Student s) { List<String> out = new ArrayList<>(); List<Integer> m=s.getMarks()==null?List.of():s.getMarks(); for (int i = 0; i < TOPICS.size() && i < m.size(); i++) if (m.get(i) < 50) out.add(TOPICS.get(i)); return out; }
    public int risk(Student s) { return (weakTopics(s).size() > 1 ? 1 : 0) + (!s.isPresent() ? 1 : 0) + (s.getDue() > 0 ? 1 : 0); }
    private Student student(String id) { return d.students.stream().filter(s -> s.getId().equalsIgnoreCase(id)).findFirst().orElseThrow(() -> new NoSuchElementException("Student not found: " + id)); }
    private void log(String action) { d.audit.add(0, LocalDate.now() + " - " + action); if (d.audit.size() > 200) d.audit = new ArrayList<>(d.audit.subList(0, 200)); }
    private void push(String message) { d.alerts.add(0, message); if (d.alerts.size() > 100) d.alerts = new ArrayList<>(d.alerts.subList(0, 100)); }

    public synchronized Map<String, Object> setAttendance(String id, boolean present) { Student s = student(id); s.setPresent(present); log("Attendance " + s.getName() + " = " + (present ? "Present" : "Absent")); persist(); return snapshot(); }
    public synchronized Map<String, Object> setPeriodAttendance(String id, String code) { Student s = student(id); d.periodAttendance.put(id, code); s.setPresent(!"A".equalsIgnoreCase(code)); log("Period attendance " + s.getName() + " = " + code); persist(); return snapshot(); }
    public synchronized Map<String, Object> payFees(String id) { Student s = student(id); if (s.getDue() > 0) { s.setDue(0); log("Fee payment recorded for " + s.getName()); push("Fee payment received for " + s.getName() + " (demo)"); } persist(); return snapshot(); }
    public synchronized Map<String, Object> leaveDecision(String id, String status) { LeaveRequest r = d.leaves.stream().filter(x -> x.getId().equalsIgnoreCase(id)).findFirst().orElseThrow(() -> new NoSuchElementException("Leave not found: " + id)); r.setStatus(status); log("Leave " + r.getPerson() + " " + status); persist(); return snapshot(); }
    public synchronized Map<String, Object> applyLeave(String person, String date, String reason) { String id = "L" + (d.leaves.size() + 1) + "-" + System.currentTimeMillis() % 100000; d.leaves.add(0, new LeaveRequest(id, person, date, reason, "Pending")); log("Leave request sent by " + person); persist(); return snapshot(); }
    public synchronized Map<String, Object> declareHoliday(String from, String to, String reason) { if (from == null || from.isBlank() || to == null || to.isBlank() || reason == null || reason.isBlank()) throw new IllegalArgumentException("Pick both dates and write a reason"); if (to.compareTo(from) < 0) throw new IllegalArgumentException("The to date cannot be before the from date"); String text = "School closed " + (from.equals(to) ? "on " + from : "from " + from + " to " + to) + ". Reason: " + reason; d.notices.add(0, new Notice("N" + (d.notices.size() + 1), text, LocalDate.now().toString())); d.holiday = true; log("Holiday declared: " + text); push(text); persist(); return snapshot(); }
    public synchronized Map<String, Object> scanSampleTest() { d.scanned = true; if (!d.students.isEmpty() && d.students.get(0).getMarks().size() > 0) d.students.get(0).getMarks().set(0, 30); if (d.students.size() > 1 && d.students.get(1).getMarks().size() > 2) d.students.get(1).getMarks().set(2, 64); log("Sample answer sheets scanned"); persist(); return snapshot(); }
    public synchronized Map<String, Object> createRemedial() { d.remedialCreated = true; log("Remedial practice plan created"); persist(); return snapshot(); }
    public synchronized Map<String, Object> sendRemedial() { d.remedialCreated = true; d.remedialSent = true; push("New practice plan for Anu"); AiRequest req = new AiRequest(); req.setKind("remedial"); req.setPrompt(d.students.isEmpty() ? "core topics" : String.join(", ", weakTopics(d.students.get(0)))); req.setLanguage(d.language); String draft = ai.generate(req); d.homework.add(0, new HomeworkItem("H" + (d.homework.size() + 1) + "-" + System.currentTimeMillis() % 100000, "AI practice: " + draft, "09-01-2027", false, "")); log("Practice plan sent to parents"); persist(); return snapshot(); }
    public synchronized Map<String, Object> assignHomework(String title, String dueDate) { if (title == null || title.isBlank() || dueDate == null || dueDate.isBlank()) throw new IllegalArgumentException("Enter title and due date"); d.homework.add(0, new HomeworkItem("H" + (d.homework.size() + 1) + "-" + System.currentTimeMillis() % 100000, title, dueDate, false, "")); log("Homework assigned: " + title); persist(); return snapshot(); }
    public synchronized Map<String, Object> submitHomework(String id) { d.homework.stream().filter(h -> h.getId().equalsIgnoreCase(id)).findFirst().orElseThrow(() -> new NoSuchElementException("Homework not found: " + id)).setSubmitted(true); log("Homework submitted " + id); persist(); return snapshot(); }
    public synchronized Map<String, Object> gradeHomework(String id, String grade) { HomeworkItem h = d.homework.stream().filter(x -> x.getId().equalsIgnoreCase(id)).findFirst().orElseThrow(() -> new NoSuchElementException("Homework not found: " + id)); h.setGrade(grade); log("Homework " + id + " graded " + grade); persist(); return snapshot(); }
    public synchronized Map<String, Object> publishExam(List<Integer> marks) { if (marks == null || marks.size() != d.students.size()) throw new IllegalArgumentException("Provide marks for every student"); for (int i = 0; i < marks.size(); i++) { if (marks.get(i) < 0 || marks.get(i) > 50) throw new IllegalArgumentException("Marks must be 0..50"); d.examMarks.set(i, marks.get(i)); } d.examPublished = true; push("Report card is ready"); log("Report cards published"); persist(); return snapshot(); }
    public synchronized Map<String, Object> nextBusStop() { d.busIndex = (d.busIndex + 1) % STOPS.size(); if (d.busIndex == 2) push("The school bus is one stop away"); persist(); return snapshot(); }
    public synchronized Map<String, Object> admit(String name, int stage) { if (name == null || name.isBlank()) throw new IllegalArgumentException("Enter the child and class"); int s = Math.max(0, Math.min(3, stage)); d.applications.add(name + "|" + s); log("Admission enquiry added: " + name); persist(); return snapshot(); }
    public synchronized Map<String, Object> advanceApplication(int index) { if (index < 0 || index >= d.applications.size()) throw new NoSuchElementException("Application not found"); String[] parts = d.applications.get(index).split("\\|", 2); int next = Math.min(3, parseInt(parts.length > 1 ? parts[1] : "0", 0) + 1); d.applications.set(index, parts[0] + "|" + next); persist(); return snapshot(); }
    public synchronized Map<String, Object> setPricing(Integer studentsCount, Integer price, Integer cost) { if (studentsCount != null) d.studentsCount = studentsCount; if (price != null) d.price = price; if (cost != null) d.cost = cost; persist(); return snapshot(); }
    public synchronized Map<String, Object> subscribe() { d.subscriptionActive = true; log("Demo subscription activated"); persist(); return snapshot(); }
    public synchronized Map<String, Object> setLanguage(String lang) { d.language = "தமிழ்".equals(lang) ? "தமிழ்" : "English"; persist(); return snapshot(); }
    public synchronized Map<String, Object> setScope(String school, String year) { if (school == null || year == null) throw new IllegalArgumentException("School and year required"); d.school = school; d.academicYear = year; persist(); return snapshot(); }
    public synchronized boolean hasData() { return "Green Valley School".equals(d.school) && "2026-27".equals(d.academicYear); }
    public synchronized Map<String, Object> askSchool(String question) { String q = question == null ? "" : question.toLowerCase(Locale.ROOT); String answer; String source; if (q.contains("annual")) { source = "Annual day circular, page 1: Annual day is on 23-01-2027."; AiRequest req = new AiRequest(); req.setKind("notice"); req.setPrompt("Answer the parent's question using only this circular: " + source + " Question: " + question); req.setLanguage(d.language); answer = ai.generate(req); } else { source = ""; answer = "I could not find that in the school circulars."; } log("Ask school: " + question); persist(); return Map.of("answer", answer, "source", source, "state", snapshot()); }
    public synchronized String draft(AiRequest req) { String result = ai.generate(req); log("AI " + (req.getKind() == null ? "notice" : req.getKind()) + " draft created"); persist(); return result; }
    // ---------- Prototype parity actions (all persisted in Supabase) ----------

    private boolean flagBool(String key) { return Boolean.TRUE.equals(d.flags.get(key)); }
    private int flagInt(String key, int def) { return parseInt(String.valueOf(d.flags.getOrDefault(key, def)), def); }
    private void requireUnlocked() {
        if (flagBool("markSheetLocked")) throw new IllegalStateException("Mark sheet is locked");
    }

    public synchronized Map<String, Object> setFlag(String key, Object value) {
        if (key == null || key.isBlank()) throw new IllegalArgumentException("Flag name required");
        if (key.length() > 60) throw new IllegalArgumentException("Flag name too long");
        d.flags.put(key.trim(), value == null ? true : value);
        log("Action: " + key);
        persist();
        return snapshot();
    }

    @SuppressWarnings("unchecked")
    public synchronized Map<String, Object> updateOrg(Map<String, Object> org) {
        if (org == null) throw new IllegalArgumentException("Organisation data required");
        List<Object> hods = asList(org.get("hods"));
        List<Object> teachers = asList(org.get("teachers"));
        Map<String, Object> classTeachers = asMap(org.get("classTeachers"));
        List<Object> pupils = asList(org.get("students"));
        int hodCount = hods.size();
        for (Object t : teachers) {
            Map<String, Object> tm = asMap(t);
            int h = parseInt(String.valueOf(tm.getOrDefault("hod", 0)), 0);
            if (h < 0 || h >= hodCount) throw new IllegalArgumentException("Teacher has an invalid HOD");
            String name = String.valueOf(tm.getOrDefault("name", "")).trim();
            if (name.isEmpty()) throw new IllegalArgumentException("Teacher name required");
        }
        int teacherCount = teachers.size();
        Map<Integer, Integer> classLoad = new HashMap<>();
        for (Map.Entry<String, Object> e : classTeachers.entrySet()) {
            String raw = e.getValue() == null ? "" : String.valueOf(e.getValue()).trim();
            if (raw.isEmpty()) continue;
            int ti = parseInt(raw, -1);
            if (ti < 0 || ti >= teacherCount) throw new IllegalArgumentException("Class teacher not found");
            int count = classLoad.merge(ti, 1, Integer::sum);
            if (count > 2) throw new IllegalArgumentException("A teacher can hold up to 2 classes");
        }
        for (Object p : pupils) {
            Map<String, Object> pm = asMap(p);
            if (String.valueOf(pm.getOrDefault("name", "")).trim().isEmpty())
                throw new IllegalArgumentException("Student name required");
        }
        d.org = new LinkedHashMap<>();
        d.org.put("hods", hods);
        d.org.put("teachers", teachers);
        d.org.put("classTeachers", classTeachers);
        d.org.put("students", pupils);
        log("Organisation changed");
        persist();
        return snapshot();
    }

    public synchronized Map<String, Object> setupExam(Integer maxMarks, Integer weightage) {
        requireUnlocked();
        int max = maxMarks == null ? flagInt("examMax", 50) : maxMarks;
        int wt = weightage == null ? flagInt("examWeightage", 20) : weightage;
        if (max < 1 || max > 1000) throw new IllegalArgumentException("Enter maximum marks between 1 and 1000");
        if (wt < 1 || wt > 100) throw new IllegalArgumentException("Enter weightage between 1 and 100");
        if (d.examMarks.stream().anyMatch(m -> m > max))
            throw new IllegalArgumentException("Existing marks exceed that maximum");
        d.flags.put("examMax", max);
        d.flags.put("examWeightage", wt);
        d.flags.putIfAbsent("examVersion", 1);
        log("Exam setup changed: max " + max + ", weightage " + wt + "%");
        persist();
        return snapshot();
    }

    public synchronized Map<String, Object> importMarks(String csv) {
        requireUnlocked();
        if (csv == null || csv.isBlank()) throw new IllegalArgumentException("Paste CSV lines like Anu,45");
        int max = flagInt("examMax", 50);
        String[] lines = csv.split("\\r?\\n");
        List<Integer> next = new ArrayList<>(d.examMarks);
        for (String line : lines) {
            if (line.isBlank()) continue;
            String[] parts = line.split(",", 2);
            if (parts.length != 2) throw new IllegalArgumentException("Nothing imported. Check line: " + line);
            String name = parts[0].trim();
            int idx = -1;
            for (int i = 0; i < d.students.size(); i++) if (d.students.get(i).getName().equalsIgnoreCase(name)) { idx = i; break; }
            int value = parseInt(parts[1], -1);
            if (idx < 0 || value < 0 || value > max)
                throw new IllegalArgumentException("Nothing imported. Check line: " + line);
            while (next.size() <= idx) next.add(0);
            next.set(idx, value);
        }
        d.examMarks = next;
        d.flags.put("examVersion", flagInt("examVersion", 1) + 1);
        d.examPublished = false;
        log("Marks imported from CSV");
        persist();
        return snapshot();
    }

    public synchronized Map<String, Object> graceMarks(String reason, String studentName) {
        requireUnlocked();
        if (reason == null || reason.isBlank()) throw new IllegalArgumentException("A reason is required for grace marks");
        int idx = 0;
        if (studentName != null && !studentName.isBlank()) {
            for (int i = 0; i < d.students.size(); i++) {
                if (d.students.get(i).getName().equalsIgnoreCase(studentName.trim())) { idx = i; break; }
            }
        }
        if (idx >= d.examMarks.size()) throw new IllegalArgumentException("Student not found");
        int max = flagInt("examMax", 50);
        d.examMarks.set(idx, Math.min(max, d.examMarks.get(idx) + 2));
        d.flags.put("examVersion", flagInt("examVersion", 1) + 1);
        log("Grace marks for " + d.students.get(idx).getName() + ": " + reason.trim());
        persist();
        return snapshot();
    }

    public synchronized Map<String, Object> lockMarks() {
        d.flags.put("markSheetLocked", true);
        log("Mark sheet locked");
        persist();
        return snapshot();
    }

    public synchronized Map<String, Object> issueLibrary(String item) {
        d.flags.put("libraryIssued", true);
        log("Library issued: " + safeText(item, "Science Atlas"));
        persist();
        return snapshot();
    }

    public synchronized Map<String, Object> returnLibrary(String item) {
        d.flags.put("libraryIssued", false);
        d.flags.put("libraryReturned", true);
        log("Library returned: " + safeText(item, "Tamil Stories"));
        persist();
        return snapshot();
    }

    public synchronized Map<String, Object> readCircular() {
        d.flags.put("circularRead", true);
        log("Circular read");
        persist();
        return snapshot();
    }

    public synchronized Map<String, Object> counterPayment(String reference) {
        String ref = safeText(reference, "");
        if (ref.isEmpty()) throw new IllegalArgumentException("Enter a cash or challan reference");
        if (ref.equalsIgnoreCase(String.valueOf(d.flags.getOrDefault("offlinePaymentRef", ""))))
            throw new IllegalArgumentException("Already recorded. No duplicate made.");
        d.flags.put("offlinePaymentRef", ref);
        log("Offline payment " + ref);
        persist();
        return snapshot();
    }

    public synchronized Map<String, Object> setFeeStructure(Boolean scholarship, Boolean late) {
        if (scholarship != null) d.flags.put("scholarshipApplied", scholarship);
        if (late != null) d.flags.put("lateFeeApplied", late);
        log("Fee structure rules updated");
        persist();
        return snapshot();
    }

    public synchronized Map<String, Object> markAllPresent() {
        for (Student s : d.students) { s.setPresent(true); d.periodAttendance.put(s.getId(), "P"); }
        log("Marked all students present");
        persist();
        return snapshot();
    }

    public synchronized Map<String, Object> sendAnnouncement(String text) {
        String msg = safeText(text, "");
        if (msg.isEmpty()) throw new IllegalArgumentException("Write the announcement first");
        d.notices.add(0, new Notice("N" + (d.notices.size() + 1), msg, LocalDate.now().toString()));
        d.flags.put("announcementSent", true);
        d.flags.put("announcementText", msg);
        push(msg);
        log("Announcement sent: " + msg);
        persist();
        return snapshot();
    }

    public synchronized Map<String, Object> bookMeeting(String slot) {
        String s = safeText(slot, "09-01-2027, 10:00");
        d.flags.put("meetingBooked", true);
        d.flags.put("meetingSlot", s);
        log("Teacher meeting booked: " + s);
        persist();
        return snapshot();
    }

    private static List<Object> asList(Object o) {
        return o instanceof List<?> l ? new ArrayList<>(l) : new ArrayList<>();
    }
    @SuppressWarnings("unchecked")
    private static Map<String, Object> asMap(Object o) {
        return o instanceof Map<?, ?> m ? new LinkedHashMap<>((Map<String, Object>) m) : new LinkedHashMap<>();
    }
    private static String safeText(String v, String fallback) {
        return v == null || v.isBlank() ? fallback : v.trim().replaceAll("[<>\"&]", "");
    }

    public java.nio.file.Path dataFile() { return excel.getFile(); }
    private static int parseInt(String v, int def) { try { return v == null || v.isBlank() ? def : (int) Double.parseDouble(v.trim()); } catch (Exception e) { return def; } }
}
