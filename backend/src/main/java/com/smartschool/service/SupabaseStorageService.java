package com.smartschool.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.Optional;

/**
 * Stores the Excel snapshot in Supabase Storage (free tier: 1GB file storage).
 * Backend uses the service role key (keep secret; never put in Flutter).
 *
 * Env:
 *   SUPABASE_URL=https://<project-ref>.supabase.co
 *   SUPABASE_SERVICE_KEY=<service-role-key>
 *   SUPABASE_STORAGE_BUCKET=smartschool
 */
@Service
public class SupabaseStorageService {
    private final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
    private final String supabaseUrl;
    private final String serviceKey;
    private final String bucket;

    public SupabaseStorageService(
            @Value("${supabase.url:}") String supabaseUrl,
            @Value("${supabase.service-key:}") String serviceKey,
            @Value("${supabase.storage-bucket:smartschool}") String bucket) {
        this.supabaseUrl = supabaseUrl == null ? "" : supabaseUrl.trim().replaceAll("/$", "");
        this.serviceKey = serviceKey == null ? "" : serviceKey.trim();
        this.bucket = bucket == null || bucket.isBlank() ? "smartschool" : bucket.trim();
    }

    public boolean isConfigured() {
        return !supabaseUrl.isBlank() && !serviceKey.isBlank();
    }

    public void uploadBytes(byte[] bytes, String objectName) {
        if (!isConfigured() || bytes == null) return;
        try {
            String name = (objectName == null || objectName.isBlank()) ? "smartschool.xlsx" : objectName;
            HttpRequest req = HttpRequest.newBuilder(
                            URI.create(supabaseUrl + "/storage/v1/object/" + bucket + "/" + name))
                    .timeout(Duration.ofSeconds(20))
                    .header("Authorization", "Bearer " + serviceKey)
                    .header("apikey", serviceKey)
                    .header("Content-Type", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
                    .header("x-upsert", "true")
                    .POST(HttpRequest.BodyPublishers.ofByteArray(bytes))
                    .build();
            HttpResponse<String> res = client.send(req, HttpResponse.BodyHandlers.ofString());
            if (res.statusCode() >= 300) {
                System.err.println("[SupabaseStorage] upload failed: " + res.statusCode() + " " + res.body());
            }
        } catch (Exception e) {
            System.err.println("[SupabaseStorage] upload error: " + e.getMessage());
        }
    }

    public Optional<byte[]> downloadBytes(String objectName) {
        if (!isConfigured()) return Optional.empty();
        try {
            String name = (objectName == null || objectName.isBlank()) ? "smartschool.xlsx" : objectName;
            HttpRequest req = HttpRequest.newBuilder(
                            URI.create(supabaseUrl + "/storage/v1/object/" + bucket + "/" + name))
                    .timeout(Duration.ofSeconds(20))
                    .header("Authorization", "Bearer " + serviceKey)
                    .header("apikey", serviceKey)
                    .GET()
                    .build();
            HttpResponse<byte[]> res = client.send(req, HttpResponse.BodyHandlers.ofByteArray());
            if (res.statusCode() >= 200 && res.statusCode() < 300 && res.body() != null && res.body().length > 0) {
                return Optional.of(res.body());
            }
        } catch (Exception e) {
            System.err.println("[SupabaseStorage] download error: " + e.getMessage());
        }
        return Optional.empty();
    }

    public String status() { return isConfigured() ? "configured" : "not-configured"; }
    public String getBucket() { return bucket; }
}
