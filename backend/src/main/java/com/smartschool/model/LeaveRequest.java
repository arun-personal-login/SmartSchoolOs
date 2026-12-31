package com.smartschool.model;

public class LeaveRequest {
    private String id;
    private String person;
    private String date;
    private String reason;
    private String status; // Pending, Approved, Rejected

    public LeaveRequest() {}
    public LeaveRequest(String id, String person, String date, String reason, String status) {
        this.id = id; this.person = person; this.date = date; this.reason = reason; this.status = status;
    }
    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getPerson() { return person; }
    public void setPerson(String person) { this.person = person; }
    public String getDate() { return date; }
    public void setDate(String date) { this.date = date; }
    public String getReason() { return reason; }
    public void setReason(String reason) { this.reason = reason; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
}
