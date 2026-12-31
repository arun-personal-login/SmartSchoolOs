package com.smartschool.model;

public class HomeworkItem {
    private String id;
    private String title;
    private String dueDate;
    private boolean submitted;
    private String grade;

    public HomeworkItem() {}
    public HomeworkItem(String id, String title, String dueDate, boolean submitted, String grade) {
        this.id = id; this.title = title; this.dueDate = dueDate; this.submitted = submitted; this.grade = grade;
    }
    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }
    public String getDueDate() { return dueDate; }
    public void setDueDate(String dueDate) { this.dueDate = dueDate; }
    public boolean isSubmitted() { return submitted; }
    public void setSubmitted(boolean submitted) { this.submitted = submitted; }
    public String getGrade() { return grade; }
    public void setGrade(String grade) { this.grade = grade; }
}
