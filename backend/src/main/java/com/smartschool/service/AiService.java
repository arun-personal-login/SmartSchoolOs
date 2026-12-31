package com.smartschool.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.smartschool.model.AiRequest;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.List;
import java.util.Map;

/**
 * Free AI text generation.
 * Default: Ollama running locally (free, no API key, no cloud bill).
 * Optional: any OpenAI-compatible free-tier endpoint (Groq, OpenRouter free models, etc.)
 * via ai.provider=openai, ai.base-url, ai.api-key, ai.model.
 * Always falls back to a deterministic, offline "free AI" draft generator so the app
 * works even with no model installed and no internet connection.
 */
@Service
public class AiService {
    private final ObjectMapper mapper = new ObjectMapper();
    private final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(3)).build();

    @Value("${ai.provider:ollama}") private String provider;
    @Value("${ai.base-url:http://localhost:11434}") private String baseUrl;
    @Value("${ai.model:llama3.2}") private String model;
    @Value("${ai.api-key:}") private String apiKey;

    public String generate(AiRequest req) {
        String prompt = buildPrompt(req);
        try {
            String remote = provider.equalsIgnoreCase("openai") ? callOpenAiCompatible(prompt) : callOllama(prompt);
            if (remote != null && !remote.isBlank()) return remote;
        } catch (Exception ignored) {
            // Model unavailable -> offline fallback below.
        }
        return offlineDraft(req);
    }

    private String buildPrompt(AiRequest req) {
        String kind = req.getKind() == null ? "notice" : req.getKind();
        String facts = req.getPrompt() == null ? "" : req.getPrompt().trim();
        String lang = isTamil(req.getLanguage()) ? "Tamil" : "English";
        String instruction = switch (kind) {
            case "remark" -> "Write a short, warm, factual teacher remark for a student's report card. Do not invent marks or events.";
            case "remedial" -> "Write a brief, practical remedial practice plan for the given weak topics (15 minutes per topic per day).";
            case "brief" -> "Write a concise principal's executive brief from the given facts, listing students who need follow-up and fee dues.";
            case "answer_sheet" -> "Given the topic scores, identify weak topics (<50%) and suggest targeted practice. Return plain text.";
            default -> "Write a clear, polite notice to parents using only the given facts. Include the words 'Dear parents'.";
        };
        return instruction + " Reply in " + lang + " in at most 80 words, plain text, no markdown. Facts: " + facts
                + (req.getContext() == null || req.getContext().isBlank() ? "" : " Context: " + req.getContext());
    }

    private String callOllama(String prompt) throws Exception {
        String body = mapper.writeValueAsString(Map.of(
                "model", model, "prompt", prompt, "stream", false));
        HttpRequest request = HttpRequest.newBuilder(URI.create(baseUrl.replaceAll("/$", "") + "/api/generate"))
                .timeout(Duration.ofSeconds(12))
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(body)).build();
        HttpResponse<String> res = client.send(request, HttpResponse.BodyHandlers.ofString());
        if (res.statusCode() != 200) return null;
        JsonNode node = mapper.readTree(res.body()).get("response");
        return node == null ? null : node.asText().trim();
    }

    private String callOpenAiCompatible(String prompt) throws Exception {
        String body = mapper.writeValueAsString(Map.of(
                "model", model,
                "messages", List.of(Map.of("role", "user", "content", prompt)),
                "temperature", 0.3));
        HttpRequest.Builder b = HttpRequest.newBuilder(URI.create(baseUrl.replaceAll("/$", "") + "/v1/chat/completions"))
                .timeout(Duration.ofSeconds(12)).header("Content-Type", "application/json");
        if (apiKey != null && !apiKey.isBlank()) b.header("Authorization", "Bearer " + apiKey);
        HttpResponse<String> res = client.send(b.POST(HttpRequest.BodyPublishers.ofString(body)).build(),
                HttpResponse.BodyHandlers.ofString());
        if (res.statusCode() != 200) return null;
        JsonNode node = mapper.readTree(res.body()).at("/choices/0/message/content");
        return node.isMissingNode() ? null : node.asText().trim();
    }

    private static boolean isTamil(String lang) {
        return "Tamil".equalsIgnoreCase(lang) || "தமிழ்".equals(lang);
    }

    /** Deterministic offline generator: free, private, no API key required. */
    public String offlineDraft(AiRequest req) {
        String kind = req.getKind() == null ? "notice" : req.getKind();
        String facts = req.getPrompt() == null ? "" : req.getPrompt().trim();
        if (facts.isEmpty()) facts = "school activities";
        boolean tamil = isTamil(req.getLanguage());
        return switch (kind) {
            case "remark" -> tamil
                    ? "நிலையான முயற்சி காணப்படுகிறது. " + facts + ". தொடர்ந்து பயிற்சி செய்ய வேண்டும்."
                    : "Shows steady effort. " + facts + ". Keep practising regularly to build confidence.";
            case "remedial" -> tamil
                    ? "தினமும் 15 நிமிட பயிற்சி: " + facts + ". அடிப்படைக் கருத்துகளை மீண்டும் பார்த்து சிறு வினாக்களைத் தீர்க்கவும்."
                    : "Practice plan: 15 minutes a day on " + facts + ". Revisit the basics, solve two short exercises, and check answers with the teacher.";
            case "brief" -> tamil
                    ? "நிர்வாகச் சுருக்கம்: " + facts + ". தேவையான குடும்பங்களை இந்த வாரம் தொடர்பு கொள்ளவும்."
                    : "Executive brief: " + facts + ". Follow up with the families this week and review progress after the next test.";
            case "answer_sheet" -> "Topic analysis: " + facts + ". Focus first on scores below 50%; review errors and practise 15 minutes daily.";
            default -> tamil
                    ? "அன்பான பெற்றோர்களே, " + facts + ". கூட்டுறவுக்கு நன்றி."
                    : "Dear parents, " + facts + ". Thank you for your continued support.";
        };
    }
}
