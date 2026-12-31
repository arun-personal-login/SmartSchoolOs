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
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.stream.Collectors;

/** In-memory sample-data store mirroring the SmartSchool OS prototype. */
@Service
public class StoreService {
    public static final List<String> TOPICS = List.of("Fractions", "Decimals", "Geometry", "Algebra");
    public static final List<String> STOPS = List.of("School", "Market Road", "Lake View", "Anu's stop");
    public static final List<String> ROLES = List.of("Admin", "Teacher", "Parent", "Student", "Principal",
            "HOD", "Accountant", "Transport", "Super Admin");

    private final AiService ai;

    private final List<Student> students = new CopyOnWriteArrayList<>();
    private final List<Notice> notices = new CopyOnWriteArrayList<>();
    private final List<HomeworkItem> homework = new CopyOnWriteArrayList<>();
    private final List<LeaveRequest> leaves = new CopyOnWriteArrayList<>();
    private final List<String> alerts = new CopyOnWriteArrayList<>();
    private final List<String> audit = new CopyOnWriteArrayList<>();

    private final List<Integer> examMarks = new ArrayList<>(List.of(42, 46, 31, 38));
    private final Map<String, String> periodAttendance = new HashMap<>();
    private final List<String> applications = new CopyOnWriteArrayList<>(List.of("Kavin, Class 6|0"));
    private final Map<String, Object> org = new LinkedHashMap<>();
    private boolean examPublished = false;
    private boolean scanned = false;
    private boolean remedialCreated = false;
    private boolean remedialSent = false;
    private boolean holiday = false;
    private boolean subscriptionActive = false;
    private int busIndex = 0;
    private int studentsCount = 500;
    private int price = 30;
    private int cost = 8;
    private String language = "English";
    private String school = "Green Valley School";
    private String academicYear = "2026-27";

    public StoreService(AiService ai) {
        this.ai = ai;
        reset();
    }

    public synchronized void reset() {
        students.clear();
        students.add(new Student("S1", "Anu", true, 4500, new ArrayList<>(List.of(35, 70, 82, 48))));
        students.add(new Student("S2", "Bala", true, 0, new ArrayList<>(List.of(88, 91, 76, 80))));
        students.add(new Student("S3", "Divya", false, 4500, new ArrayList<>(List.of(62, 40, 55, 33))));
        students.add(new Student("S4", "Farid", true, 0, new ArrayList<>(List.of(74, 66, 45, 71))));
        notices.clear();
        homework.clear();
        homework.add(new HomeworkItem("H1", "Fractions sheet", "02-01-2027", false, ""));
        leaves.clear();
        leaves.add(new LeaveRequest("L1", "Meena", "04-01-2027", "Family event", "Pending"));
        alerts.clear();
        audit.clear();
        examMarks.clear();
        examMarks.addAll(List.of(42, 46, 31, 38));
        periodAttendance.clear();
        applications.clear();
        applications.add("Kavin, Class 6|0");
        org.clear();
        org.put("hods", new ArrayList<>(List.of("Lakshmi, Science", "Ramesh, Languages")));
        org.put("teachers", new ArrayList<>(List.of(Map.of("name", "Meena", "hod", 0),
                Map.of("name", "Ravi", "hod", 0), Map.of("name", "Suma", "hod", 1))));
        org.put("classTeachers", new LinkedHashMap<>(Map.of("6A", 0, "6B", 0, "7A", 1, "7B", 2)));
        List<Map<String, String>> pupils = students.stream()
                .map(s -> Map.of("name", s.getName(), "class", "6A")).collect(Collectors.toList());
        pupils.add(Map.of("name", "Hari", "class", "6B"));
        pupils.add(Map.of("name", "Isha", "class", "7A"));
        pupils.add(Map.of("name", "John", "class", "7B"));
        org.put("students", pupils);
        examPublished = false;
        scanned = false;
        remedialCreated = false;
        remedialSent = false;
        holiday = false;
        subscriptionActive = false;
        busIndex = 0;
        language = "English";
        audit.add("Sample school loaded (" + school + ", " + academicYear + ")");
    }

    public synchronized Map<String, Object> snapshot() {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("roles", ROLES);
        m.put("topics", TOPICS);
        m.put("stops", STOPS);
        m.put("students", students);
        m.put("notices", notices);
        m.put("homework", homework);
        m.put("leaves", leaves);
        m.put("alerts", alerts);
        m.put("audit", audit);
        m.put("examMarks", examMarks);
        m.put("examPublished", examPublished);
        m.put("scanned", scanned);
        m.put("remedialCreated", remedialCreated);
        m.put("remedialSent", remedialSent);
        m.put("holiday", holiday);
        m.put("subscriptionActive", subscriptionActive);
        m.put("busIndex", busIndex);
        m.put("studentsCount", studentsCount);
        m.put("price", price);
        m.put("cost", cost);
        m.put("language", language);
        m.put("school", school);
        m.put("academicYear", academicYear);
        m.put("applications", applications);
        m.put("org", org);
        m.put("periodAttendance", periodAttendance);
        m.put("stats", dashboard());
        return m;
    }

    public DashboardStats dashboard() {
        int present = (int) students.stream().filter(Student::isPresent).count();
        int due = students.stream().mapToInt(Student::getDue).sum();
        List<String> attention = students.stream()
                .filter(s -> !s.isPresent() || s.getDue() > 0 || weakTopics(s).size() > 1)
                .sorted(Comparator.comparingInt((Student s) -> -risk(s)))
                .map(s -> {
                    List<String> parts = new ArrayList<>();
                    if (!weakTopics(s).isEmpty()) parts.add("weak in " + String.join(", ", weakTopics(s)));
                    if (!s.isPresent()) parts.add("absent");
                    if (s.getDue() > 0) parts.add("fees due");
                    return s.getName() + ": " + String.join("; ", parts);
                }).collect(Collectors.toList());
        return new DashboardStats(present, students.size(), due, attention);
    }

    public List<String> weakTopics(Student s) {
        List<String> out = new ArrayList<>();
        for (int i = 0; i < TOPICS.size(); i++) if (s.getMarks().get(i) < 50) out.add(TOPICS.get(i));
        return out;
    }

    public int risk(Student s) {
        return (weakTopics(s).size() > 1 ? 1 : 0) + (!s.isPresent() ? 1 : 0) + (s.getDue() > 0 ? 1 : 0);
    }

    private Student student(String id) {
        return students.stream().filter(s -> s.getId().equalsIgnoreCase(id)).findFirst()
                .orElseThrow(() -> new NoSuchElementException("Student not found: " + id));
    }

    private void log(String action) { audit.add(0, action); }
    private void push(String message) { alerts.add(0, message); }

    public synchronized Map<String, Object> setAttendance(String id, boolean present) {
        Student s = student(id);
        s.setPresent(present);
        log("Attendance " + s.getName() + " = " + (present ? "Present" : "Absent"));
        return snapshot();
    }

    public synchronized Map<String, Object> setPeriodAttendance(String id, String code) {
        Student s = student(id);
        periodAttendance.put(id, code);
        s.setPresent(!"A".equalsIgnoreCase(code));
        log("Period attendance " + s.getName() + " = " + code);
        return snapshot();
    }

    public synchronized Map<String, Object> payFees(String id) {
        Student s = student(id);
        if (s.getDue() > 0) {
            s.setDue(0);
            log("Fee payment recorded for " + s.getName());
            push("Fee payment received for " + s.getName() + " (demo)");
        }
        return snapshot();
    }

    public synchronized Map<String, Object> leaveDecision(String id, String status) {
        LeaveRequest r = leaves.stream().filter(x -> x.getId().equalsIgnoreCase(id)).findFirst()
                .orElseThrow(() -> new NoSuchElementException("Leave not found: " + id));
        r.setStatus(status);
        log("Leave " + r.getPerson() + " " + status);
        return snapshot();
    }

    public synchronized Map<String, Object> applyLeave(String person, String date, String reason) {
        leaves.add(0, new LeaveRequest("L" + (leaves.size() + 1), person, date, reason, "Pending"));
        log("Leave request sent by " + person);
        return snapshot();
    }

    public synchronized Map<String, Object> declareHoliday(String from, String to, String reason) {
        if (from.isBlank() || to.isBlank() || reason.isBlank())
            throw new IllegalArgumentException("Pick both dates and write a reason");
        if (to.compareTo(from) < 0) throw new IllegalArgumentException("The to date cannot be before the from date");
        String text = "School closed " + (from.equals(to) ? "on " + from : "from " + from + " to " + to)
                + ". Reason: " + reason;
        notices.add(0, new Notice("N" + (notices.size() + 1), text, LocalDate.now().toString()));
        holiday = true;
        log("Holiday declared: " + text);
        push(text);
        return snapshot();
    }

    public synchronized Map<String, Object> scanSampleTest() {
        scanned = true;
        student("S1").getMarks().set(0, 30); // Fractions
        student("S2").getMarks().set(2, 64); // Geometry
        log("Sample answer sheets scanned");
        return snapshot();
    }

    public synchronized Map<String, Object> createRemedial() {
        remedialCreated = true;
        log("Remedial practice plan created");
        return snapshot();
    }

    public synchronized Map<String, Object> sendRemedial() {
        remedialCreated = true;
        remedialSent = true;
        push("New practice plan for Anu");
        AiRequest req = new AiRequest();
        req.setKind("remedial");
        req.setPrompt(String.join(", ", weakTopics(student("S1"))));
        req.setLanguage(language);
        String draft = ai.generate(req);
        homework.add(0, new HomeworkItem("H" + (homework.size() + 1), "AI practice: " + draft,
                "09-01-2027", false, ""));
        log("Practice plan sent to parents");
        return snapshot();
    }

    public synchronized Map<String, Object> assignHomework(String title, String dueDate) {
        if (title.isBlank() || dueDate.isBlank()) throw new IllegalArgumentException("Enter title and due date");
        homework.add(0, new HomeworkItem("H" + (homework.size() + 1), title, dueDate, false, ""));
        log("Homework assigned: " + title);
        return snapshot();
    }

    public synchronized Map<String, Object> submitHomework(String id) {
        homework.stream().filter(h -> h.getId().equalsIgnoreCase(id)).findFirst()
                .orElseThrow(() -> new NoSuchElementException("Homework not found: " + id)).setSubmitted(true);
        log("Homework submitted " + id);
        return snapshot();
    }

    public synchronized Map<String, Object> gradeHomework(String id, String grade) {
        HomeworkItem h = homework.stream().filter(x -> x.getId().equalsIgnoreCase(id)).findFirst()
                .orElseThrow(() -> new NoSuchElementException("Homework not found: " + id));
        h.setGrade(grade);
        log("Homework " + id + " graded " + grade);
        return snapshot();
    }

    public synchronized Map<String, Object> publishExam(List<Integer> marks) {
        if (marks == null || marks.size() != students.size())
            throw new IllegalArgumentException("Provide marks for every student");
        for (int i = 0; i < marks.size(); i++) {
            if (marks.get(i) < 0 || marks.get(i) > 50) throw new IllegalArgumentException("Marks must be 0..50");
            examMarks.set(i, marks.get(i));
        }
        examPublished = true;
        push("Report card is ready");
        log("Report cards published");
        return snapshot();
    }

    public synchronized Map<String, Object> nextBusStop() {
        busIndex = (busIndex + 1) % STOPS.size();
        if (busIndex == 2) push("The school bus is one stop away");
        return snapshot();
    }

    public synchronized Map<String, Object> admit(String name, int stage) {
        if (name == null || name.isBlank()) throw new IllegalArgumentException("Enter the child and class");
        int s = Math.max(0, Math.min(3, stage));
        applications.add(name + "|" + s);
        log("Admission enquiry added: " + name);
        return snapshot();
    }

    public synchronized Map<String, Object> advanceApplication(int index) {
        String[] parts = applications.get(index).split("\\|", 2);
        applications.set(index, parts[0] + "|" + Math.min(3, Integer.parseInt(parts[1]) + 1));
        return snapshot();
    }

    public synchronized Map<String, Object> setPricing(Integer studentsCount, Integer price, Integer cost) {
        if (studentsCount != null) this.studentsCount = studentsCount;
        if (price != null) this.price = price;
        if (cost != null) this.cost = cost;
        return snapshot();
    }

    public synchronized Map<String, Object> subscribe() {
        subscriptionActive = true;
        log("Demo subscription activated");
        return snapshot();
    }

    public synchronized Map<String, Object> setLanguage(String lang) {
        this.language = "தமிழ்".equals(lang) ? "தமிழ்" : "English";
        return snapshot();
    }

    public synchronized Map<String, Object> setScope(String school, String year) {
        if (school == null || year == null) throw new IllegalArgumentException("School and year required");
        this.school = school;
        this.academicYear = year;
        return snapshot();
    }

    public synchronized boolean hasData() {
        return "Green Valley School".equals(school) && "2026-27".equals(academicYear);
    }

    /** Grounded "Ask school" over circulars, using free AI when available. */
    public synchronized Map<String, Object> askSchool(String question) {
        String q = question == null ? "" : question.toLowerCase(Locale.ROOT);
        String answer;
        String source;
        if (q.contains("annual")) {
            source = "Annual day circular, page 1: Annual day is on 23-01-2027.";
            AiRequest req = new AiRequest();
            req.setKind("notice");
            req.setPrompt("Answer the parent's question using only this circular: " + source + " Question: " + question);
            req.setLanguage(language);
            answer = ai.generate(req);
        } else {
            source = "";
            answer = "I could not find that in the school circulars.";
        }
        log("Ask school: " + question);
        return Map.of("answer", answer, "source", source, "state", snapshot());
    }

    public String draft(AiRequest req) {
        String result = ai.generate(req);
        log("AI " + (req.getKind() == null ? "notice" : req.getKind()) + " draft created");
        return result;
    }
}
