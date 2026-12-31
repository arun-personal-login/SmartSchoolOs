package com.smartschool.model;

import java.util.List;

public class DashboardStats {
    private int present;
    private int total;
    private int feesDue;
    private List<String> attention;

    public DashboardStats() {}
    public DashboardStats(int present, int total, int feesDue, List<String> attention) {
        this.present = present; this.total = total; this.feesDue = feesDue; this.attention = attention;
    }
    public int getPresent() { return present; }
    public void setPresent(int present) { this.present = present; }
    public int getTotal() { return total; }
    public void setTotal(int total) { this.total = total; }
    public int getFeesDue() { return feesDue; }
    public void setFeesDue(int feesDue) { this.feesDue = feesDue; }
    public List<String> getAttention() { return attention; }
    public void setAttention(List<String> attention) { this.attention = attention; }
}
