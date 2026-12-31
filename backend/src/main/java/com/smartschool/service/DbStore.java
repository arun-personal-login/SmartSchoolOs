package com.smartschool.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.smartschool.model.AppState;
import com.smartschool.repo.AppStateRepository;
import org.springframework.stereotype.Component;

import java.time.Instant;
import java.util.function.Supplier;

@Component
public class DbStore {
    private static final String DEFAULT_ID = "default";
    private final AppStateRepository repo;
    private final ObjectMapper mapper = new ObjectMapper();

    public DbStore(AppStateRepository repo) { this.repo = repo; }

    public synchronized ExcelStore.Data loadOrSeed(Supplier<ExcelStore.Data> seedSupplier) {
        return repo.findById(DEFAULT_ID).map(row -> {
            try {
                ExcelStore.Data d = mapper.readValue(row.getStateJson(), new TypeReference<ExcelStore.Data>() {});
                return d == null ? seedSupplier.get() : d;
            } catch (Exception e) {
                return seedSupplier.get();
            }
        }).orElseGet(() -> {
            ExcelStore.Data seed = seedSupplier.get();
            save(seed);
            return seed;
        });
    }

    public synchronized void save(ExcelStore.Data data) {
        try {
            String json = mapper.writeValueAsString(data);
            AppState row = repo.findById(DEFAULT_ID).orElseGet(() -> new AppState(DEFAULT_ID, json));
            row.setStateJson(json);
            row.setUpdatedAt(Instant.now());
            repo.save(row);
        } catch (Exception e) {
            throw new RuntimeException("Failed to save app state to database", e);
        }
    }
}
