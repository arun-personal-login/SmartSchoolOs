package com.smartschool.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.smartschool.model.HomeworkItem;
import com.smartschool.model.LeaveRequest;
import com.smartschool.model.Notice;
import com.smartschool.model.Student;
import org.apache.poi.ss.usermodel.*;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.file.*;
import java.time.LocalDate;
import java.util.*;

/**
 * Excel snapshot/export helper.
 * Primary persistence: Supabase Postgres (DbStore).
 * File copy: also saved locally and uploaded to Supabase Storage (1GB free tier).
 */
@Component
public class ExcelStore {
    private final ObjectMapper mapper = new ObjectMapper();
    private final Path file;

    public ExcelStore(@Value("${app.data-file:./data/smartschool.xlsx}") String dataFile) {
        this.file = Paths.get(dataFile).toAbsolutePath().normalize();
    }

    public Path getFile() { return file; }

    public static final class Data {
        public String school = "Green Valley School";
        public String academicYear = "2026-27";
        public String language = "English";
        public boolean scanned;
        public boolean remedialCreated;
        public boolean remedialSent;
        public boolean holiday;
        public boolean subscriptionActive;
        public boolean examPublished;
        public int busIndex;
        public int studentsCount = 500;
        public int price = 30;
        public int cost = 8;
        public List<Student> students = new ArrayList<>();
        public List<Notice> notices = new ArrayList<>();
        public List<HomeworkItem> homework = new ArrayList<>();
        public List<LeaveRequest> leaves = new ArrayList<>();
        public List<String> alerts = new ArrayList<>();
        public List<String> audit = new ArrayList<>();
        public List<Integer> examMarks = new ArrayList<>();
        public List<String> applications = new ArrayList<>(); // "name|stage"
        public Map<String, String> periodAttendance = new LinkedHashMap<>();
        public Map<String, Object> org = new LinkedHashMap<>();
        public Map<String, Object> flags = new LinkedHashMap<>();
    }

    public synchronized byte[] toBytes(Data data) {
        try (Workbook wb = new XSSFWorkbook(); ByteArrayOutputStream out = new ByteArrayOutputStream()) {
            writeSettings(wb, data);
            writeStudents(wb, data.students);
            writeNotices(wb, data.notices);
            writeHomework(wb, data.homework);
            writeLeaves(wb, data.leaves);
            writeStrings(wb, "Alerts", data.alerts);
            writeStrings(wb, "Audit", data.audit);
            writeExamMarks(wb, data.examMarks);
            writeApplications(wb, data.applications);
            writePeriodAttendance(wb, data.periodAttendance);
            writeOrg(wb, data.org);
            writeFlags(wb, data.flags);
            wb.write(out);
            return out.toByteArray();
        } catch (IOException e) {
            throw new RuntimeException("Failed to build Excel snapshot", e);
        }
    }

    public synchronized void save(Data data) {
        saveBytes(toBytes(data));
    }

    public synchronized void saveBytes(byte[] bytes) {
        try {
            Files.createDirectories(file.getParent() == null ? Paths.get(".") : file.getParent());
            Path tmp = file.resolveSibling(file.getFileName().toString() + ".tmp");
            Files.write(tmp, bytes, StandardOpenOption.CREATE, StandardOpenOption.TRUNCATE_EXISTING);
            try {
                Files.move(tmp, file, StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE);
            } catch (AtomicMoveNotSupportedException e) {
                Files.move(tmp, file, StandardCopyOption.REPLACE_EXISTING);
            }
        } catch (IOException e) {
            throw new RuntimeException("Failed to save Excel snapshot: " + file, e);
        }
    }

    /** Read a workbook created by toBytes() so Supabase Storage can restore state. */
    public Data fromBytes(byte[] bytes) {
        Data d = new Data();
        if (bytes == null || bytes.length == 0) return seed();
        DataFormatter fmt = new DataFormatter();
        try (Workbook wb = new XSSFWorkbook(new ByteArrayInputStream(bytes))) {
            Sheet settings = wb.getSheet("Settings");
            if (settings == null) return seed();
            for (Row r : settings) {
                if (r.getRowNum() == 0) continue;
                String key = cell(r, 0, fmt);
                String val = cell(r, 1, fmt);
                switch (key) {
                    case "school" -> d.school = val;
                    case "academicYear" -> d.academicYear = val;
                    case "language" -> d.language = val;
                    case "scanned" -> d.scanned = Boolean.parseBoolean(val);
                    case "remedialCreated" -> d.remedialCreated = Boolean.parseBoolean(val);
                    case "remedialSent" -> d.remedialSent = Boolean.parseBoolean(val);
                    case "holiday" -> d.holiday = Boolean.parseBoolean(val);
                    case "subscriptionActive" -> d.subscriptionActive = Boolean.parseBoolean(val);
                    case "examPublished" -> d.examPublished = Boolean.parseBoolean(val);
                    case "busIndex" -> d.busIndex = parseInt(val, 0);
                    case "studentsCount" -> d.studentsCount = parseInt(val, 500);
                    case "price" -> d.price = parseInt(val, 30);
                    case "cost" -> d.cost = parseInt(val, 8);
                    default -> { }
                }
            }
            Sheet students = wb.getSheet("Students");
            if (students != null) for (Row r : students) {
                if (r.getRowNum() == 0) continue;
                List<Integer> marks = new ArrayList<>();
                for (int i = 0; i < 4; i++) marks.add(parseInt(cell(r, 4 + i, fmt), 0));
                d.students.add(new Student(cell(r, 0, fmt), cell(r, 1, fmt),
                        Boolean.parseBoolean(cell(r, 2, fmt)), parseInt(cell(r, 3, fmt), 0), marks));
            }
            Sheet notices = wb.getSheet("Notices");
            if (notices != null) for (Row r : notices) {
                if (r.getRowNum() == 0) continue;
                d.notices.add(new Notice(cell(r, 0, fmt), cell(r, 1, fmt), cell(r, 2, fmt)));
            }
            Sheet homework = wb.getSheet("Homework");
            if (homework != null) for (Row r : homework) {
                if (r.getRowNum() == 0) continue;
                d.homework.add(new HomeworkItem(cell(r, 0, fmt), cell(r, 1, fmt), cell(r, 2, fmt),
                        Boolean.parseBoolean(cell(r, 3, fmt)), cell(r, 4, fmt)));
            }
            Sheet leaves = wb.getSheet("Leaves");
            if (leaves != null) for (Row r : leaves) {
                if (r.getRowNum() == 0) continue;
                d.leaves.add(new LeaveRequest(cell(r, 0, fmt), cell(r, 1, fmt), cell(r, 2, fmt),
                        cell(r, 3, fmt), cell(r, 4, fmt)));
            }
            readStrings(wb, "Alerts", fmt, d.alerts);
            readStrings(wb, "Audit", fmt, d.audit);
            Sheet marks = wb.getSheet("ExamMarks");
            if (marks != null) for (Row r : marks) {
                if (r.getRowNum() == 0) continue;
                d.examMarks.add(parseInt(cell(r, 1, fmt), 0));
            }
            Sheet admissions = wb.getSheet("Admissions");
            if (admissions != null) for (Row r : admissions) {
                if (r.getRowNum() == 0) continue;
                d.applications.add(cell(r, 0, fmt) + "|" + parseInt(cell(r, 1, fmt), 0));
            }
            Sheet periods = wb.getSheet("PeriodAttendance");
            if (periods != null) for (Row r : periods) {
                if (r.getRowNum() == 0) continue;
                d.periodAttendance.put(cell(r, 0, fmt), cell(r, 1, fmt));
            }
            Sheet org = wb.getSheet("Org");
            if (org != null && org.getRow(1) != null) {
                String json = cell(org.getRow(1), 0, fmt);
                if (json != null && !json.isBlank()) {
                    d.org = mapper.readValue(json, new TypeReference<Map<String, Object>>() {});
                }
            }
            Sheet flags = wb.getSheet("Flags");
            if (flags != null && flags.getRow(1) != null) {
                String json = cell(flags.getRow(1), 0, fmt);
                if (json != null && !json.isBlank()) {
                    d.flags = mapper.readValue(json, new TypeReference<Map<String, Object>>() {});
                }
            }
            return d;
        } catch (Exception e) {
            System.err.println("[ExcelStore] failed to parse workbook: " + e.getMessage());
            return seed();
        }
    }

    private static void readStrings(Workbook wb, String sheet, DataFormatter fmt, List<String> out) {
        Sheet sh = wb.getSheet(sheet);
        if (sh == null) return;
        for (Row r : sh) {
            if (r.getRowNum() == 0) continue;
            out.add(cell(r, 0, fmt));
        }
    }

    private static String cell(Row row, int idx, DataFormatter fmt) {
        Cell c = row.getCell(idx);
        return c == null ? "" : fmt.formatCellValue(c).trim();
    }

    public Data seed() {
        Data d = new Data();
        d.students.add(new Student("S1", "Anu", true, 4500, new ArrayList<>(List.of(35, 70, 82, 48))));
        d.students.add(new Student("S2", "Bala", true, 0, new ArrayList<>(List.of(88, 91, 76, 80))));
        d.students.add(new Student("S3", "Divya", false, 4500, new ArrayList<>(List.of(62, 40, 55, 33))));
        d.students.add(new Student("S4", "Farid", true, 0, new ArrayList<>(List.of(74, 66, 45, 71))));
        d.homework.add(new HomeworkItem("H1", "Fractions sheet", "02-01-2027", false, ""));
        d.leaves.add(new LeaveRequest("L1", "Meena", "04-01-2027", "Family event", "Pending"));
        d.examMarks = new ArrayList<>(List.of(42, 46, 31, 38));
        d.applications = new ArrayList<>(List.of("Kavin, Class 6|0"));
        d.org = defaultOrg(d.students);
        d.audit.add("Sample school loaded (" + d.school + ", " + d.academicYear + ") - " + LocalDate.now());
        return d;
    }

    private Map<String, Object> defaultOrg(List<Student> students) {
        Map<String, Object> org = new LinkedHashMap<>();
        org.put("hods", new ArrayList<>(List.of("Lakshmi, Science", "Ramesh, Languages")));
        List<Map<String, Object>> teachers = new ArrayList<>();
        teachers.add(new LinkedHashMap<>(Map.of("name", "Meena", "hod", 0)));
        teachers.add(new LinkedHashMap<>(Map.of("name", "Ravi", "hod", 0)));
        teachers.add(new LinkedHashMap<>(Map.of("name", "Suma", "hod", 1)));
        org.put("teachers", teachers);
        Map<String, Object> classTeachers = new LinkedHashMap<>();
        classTeachers.put("6A", 0); classTeachers.put("6B", 0); classTeachers.put("7A", 1); classTeachers.put("7B", 2);
        org.put("classTeachers", classTeachers);
        List<Map<String, String>> pupils = new ArrayList<>();
        List<Student> src = (students == null || students.isEmpty()) ? seedStudents() : students;
        for (Student s : src) pupils.add(new LinkedHashMap<>(Map.of("name", s.getName(), "class", "6A")));
        pupils.add(new LinkedHashMap<>(Map.of("name", "Hari", "class", "6B")));
        pupils.add(new LinkedHashMap<>(Map.of("name", "Isha", "class", "7A")));
        pupils.add(new LinkedHashMap<>(Map.of("name", "John", "class", "7B")));
        org.put("students", pupils);
        return org;
    }
    private List<Student> seedStudents() {
        return List.of(new Student("S1","Anu",true,0,new ArrayList<>(List.of(0,0,0,0))),
                new Student("S2","Bala",true,0,new ArrayList<>(List.of(0,0,0,0))),
                new Student("S3","Divya",true,0,new ArrayList<>(List.of(0,0,0,0))),
                new Student("S4","Farid",true,0,new ArrayList<>(List.of(0,0,0,0))));
    }

    private void writeSettings(Workbook wb, Data d) {
        Sheet sh = wb.createSheet("Settings"); header(sh, "key", "value"); int r = 1;
        r = row(sh, r, "school", d.school); r = row(sh, r, "academicYear", d.academicYear); r = row(sh, r, "language", d.language);
        r = row(sh, r, "scanned", d.scanned); r = row(sh, r, "remedialCreated", d.remedialCreated); r = row(sh, r, "remedialSent", d.remedialSent);
        r = row(sh, r, "holiday", d.holiday); r = row(sh, r, "subscriptionActive", d.subscriptionActive); r = row(sh, r, "examPublished", d.examPublished);
        r = row(sh, r, "busIndex", d.busIndex); r = row(sh, r, "studentsCount", d.studentsCount); r = row(sh, r, "price", d.price); row(sh, r, "cost", d.cost); autosize(sh,2);
    }
    private void writeStudents(Workbook wb, List<Student> list) {
        Sheet sh = wb.createSheet("Students"); header(sh, "id", "name", "present", "due", "fractions", "decimals", "geometry", "algebra"); int r=1;
        for (Student s : list) { Row row = sh.createRow(r++); row.createCell(0).setCellValue(nz(s.getId())); row.createCell(1).setCellValue(nz(s.getName())); row.createCell(2).setCellValue(s.isPresent()); row.createCell(3).setCellValue(s.getDue()); List<Integer> m=s.getMarks()==null?List.of():s.getMarks(); for (int i=0;i<4;i++) row.createCell(4+i).setCellValue(i < m.size() ? m.get(i) : 0); }
        autosize(sh,8);
    }
    private void writeNotices(Workbook wb, List<Notice> list) { Sheet sh = wb.createSheet("Notices"); header(sh,"id","text","createdAt"); int r=1; for (Notice n:list){ Row row=sh.createRow(r++); row.createCell(0).setCellValue(nz(n.getId())); row.createCell(1).setCellValue(nz(n.getText())); row.createCell(2).setCellValue(nz(n.getCreatedAt())); } autosize(sh,3); }
    private void writeHomework(Workbook wb, List<HomeworkItem> list) { Sheet sh = wb.createSheet("Homework"); header(sh,"id","title","dueDate","submitted","grade"); int r=1; for (HomeworkItem h:list){ Row row=sh.createRow(r++); row.createCell(0).setCellValue(nz(h.getId())); row.createCell(1).setCellValue(nz(h.getTitle())); row.createCell(2).setCellValue(nz(h.getDueDate())); row.createCell(3).setCellValue(h.isSubmitted()); row.createCell(4).setCellValue(nz(h.getGrade())); } autosize(sh,5); }
    private void writeLeaves(Workbook wb, List<LeaveRequest> list) { Sheet sh = wb.createSheet("Leaves"); header(sh,"id","person","date","reason","status"); int r=1; for (LeaveRequest l:list){ Row row=sh.createRow(r++); row.createCell(0).setCellValue(nz(l.getId())); row.createCell(1).setCellValue(nz(l.getPerson())); row.createCell(2).setCellValue(nz(l.getDate())); row.createCell(3).setCellValue(nz(l.getReason())); row.createCell(4).setCellValue(nz(l.getStatus())); } autosize(sh,5); }
    private void writeStrings(Workbook wb, String name, List<String> list) { Sheet sh = wb.createSheet(name); header(sh,"value"); int r=1; for (String v:list) sh.createRow(r++).createCell(0).setCellValue(nz(v)); autosize(sh,1); }
    private void writeExamMarks(Workbook wb, List<Integer> marks) { Sheet sh = wb.createSheet("ExamMarks"); header(sh,"studentIndex","marks"); int r=1; for(int i=0;i<marks.size();i++){ Row row=sh.createRow(r++); row.createCell(0).setCellValue(i); row.createCell(1).setCellValue(marks.get(i)); } autosize(sh,2); }
    private void writeApplications(Workbook wb, List<String> apps) { Sheet sh = wb.createSheet("Admissions"); header(sh,"name","stage"); int r=1; for(String a:apps){ String[] parts=a.split("\\|",2); Row row=sh.createRow(r++); row.createCell(0).setCellValue(parts[0]); row.createCell(1).setCellValue(parts.length>1?parseInt(parts[1],0):0);} autosize(sh,2); }
    private void writePeriodAttendance(Workbook wb, Map<String,String> map) { Sheet sh = wb.createSheet("PeriodAttendance"); header(sh,"studentId","code"); int r=1; for(Map.Entry<String,String> e: map.entrySet()){ Row row=sh.createRow(r++); row.createCell(0).setCellValue(nz(e.getKey())); row.createCell(1).setCellValue(nz(e.getValue())); } autosize(sh,2); }
    private void writeOrg(Workbook wb, Map<String,Object> org) { Sheet sh = wb.createSheet("Org"); header(sh,"json"); try { sh.createRow(1).createCell(0).setCellValue(mapper.writerWithDefaultPrettyPrinter().writeValueAsString(org)); } catch (Exception e) { sh.createRow(1).createCell(0).setCellValue("{}"); } sh.setColumnWidth(0, 12000); }
    private void writeFlags(Workbook wb, Map<String,Object> flags) { Sheet sh = wb.createSheet("Flags"); header(sh,"json"); try { sh.createRow(1).createCell(0).setCellValue(mapper.writeValueAsString(flags == null ? Map.of() : flags)); } catch (Exception e) { sh.createRow(1).createCell(0).setCellValue("{}"); } sh.setColumnWidth(0, 12000); }

    private static void header(Sheet sh, String... cols) { Row r = sh.createRow(0); for (int i = 0; i < cols.length; i++) r.createCell(i).setCellValue(cols[i]); }
    private static int row(Sheet sh, int r, String key, Object value) { Row row = sh.createRow(r); row.createCell(0).setCellValue(key); if (value instanceof Boolean b) row.createCell(1).setCellValue(b); else if (value instanceof Number n) row.createCell(1).setCellValue(n.doubleValue()); else row.createCell(1).setCellValue(String.valueOf(value)); return r + 1; }
    private static void autosize(Sheet sh, int cols) { for (int i = 0; i < cols; i++) { try { sh.autoSizeColumn(i); } catch (Exception ignored) {} } }
    private static String nz(String s) { return s == null ? "" : s; }
    private static int parseInt(String v, int def) { try { return v == null || v.isBlank() ? def : (int) Double.parseDouble(v.trim()); } catch (Exception e) { return def; } }
}
