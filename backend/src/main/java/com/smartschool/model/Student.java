package com.smartschool.model;

import java.util.List;

public class Student {
    private String id;
    private String name;
    private boolean present;
    private int due;
    private List<Integer> marks; // Fractions, Decimals, Geometry, Algebra

    public Student() {}
    public Student(String id, String name, boolean present, int due, List<Integer> marks) {
        this.id = id; this.name = name; this.present = present; this.due = due; this.marks = marks;
    }
    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public boolean isPresent() { return present; }
    public void setPresent(boolean present) { this.present = present; }
    public int getDue() { return due; }
    public void setDue(int due) { this.due = due; }
    public List<Integer> getMarks() { return marks; }
    public void setMarks(List<Integer> marks) { this.marks = marks; }
}
