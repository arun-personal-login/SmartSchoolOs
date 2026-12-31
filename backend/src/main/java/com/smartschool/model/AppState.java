package com.smartschool.model;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "app_state")
public class AppState {
    @Id
    private String id; // e.g. "default"

    @Lob
    @Column(nullable = false, columnDefinition = "TEXT")
    private String stateJson;

    @Column(nullable = false)
    private Instant updatedAt = Instant.now();

    public AppState() {}
    public AppState(String id, String stateJson) { this.id = id; this.stateJson = stateJson; this.updatedAt = Instant.now(); }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getStateJson() { return stateJson; }
    public void setStateJson(String stateJson) { this.stateJson = stateJson; }
    public Instant getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Instant updatedAt) { this.updatedAt = updatedAt; }
}
