package com.smartschool.model;
public class AiRequest {
    private String kind; private String prompt; private String language; private String context;
    public String getKind() { return kind; } public void setKind(String kind) { this.kind = kind; }
    public String getPrompt() { return prompt; } public void setPrompt(String prompt) { this.prompt = prompt; }
    public String getLanguage() { return language; } public void setLanguage(String language) { this.language = language; }
    public String getContext() { return context; } public void setContext(String context) { this.context = context; }
}
