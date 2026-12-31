package com.smartschool.model;
public class DashboardStats {
    private int present; private int total; private int feesDue; private java.util.List<String> attention;
    public DashboardStats() {}
    public DashboardStats(int present, int total, int feesDue, java.util.List<String> attention) { this.present=present; this.total=total; this.feesDue=feesDue; this.attention=attention; }
    public int getPresent() { return present; } public void setPresent(int present) { this.present = present; }
    public int getTotal() { return total; } public void setTotal(int total) { this.total = total; }
    public int getFeesDue() { return feesDue; } public void setFeesDue(int feesDue) { this.feesDue = feesDue; }
    public java.util.List<String> getAttention() { return attention; } public void setAttention(java.util.List<String> attention) { this.attention = attention; }
}
