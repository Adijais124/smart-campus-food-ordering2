package com.smartcampus.backend.service;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.web.client.RestTemplateBuilder;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestTemplate;

import java.time.Duration;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

/**
 * HTTP client for the Python FastAPI demand-score ML microservice.
 *
 * <p>Integration is opt-in: set {@code ml.service.enabled=true} in application.yml.
 * If disabled, the service is unreachable, or it times out, this client returns
 * {@code FALLBACK_SCORE} (0.5) so PenaltyService always has a value to work with.
 *
 * <p>application.yml settings:
 * <pre>
 * ml:
 *   service:
 *     url:        http://localhost:8000
 *     enabled:    true
 *     timeout-ms: 3000
 * </pre>
 */
@Component
public class MLClient {

    private static final Logger log = LoggerFactory.getLogger(MLClient.class);

    /** Returned on any error so PenaltyService never crashes. */
    static final double FALLBACK_SCORE = 0.5;

    private static final String PREDICT_PATH = "/predict/demand-score";
    private static final DateTimeFormatter ISO = DateTimeFormatter.ISO_LOCAL_DATE_TIME;

    private final RestTemplate restTemplate;

    @Value("${ml.service.url:http://localhost:8000}")
    private String mlServiceUrl;

    @Value("${ml.service.enabled:false}")
    private boolean enabled;

    public MLClient(
            @Value("${ml.service.timeout-ms:3000}") long timeoutMs,
            RestTemplateBuilder builder) {

        this.restTemplate = builder
                .connectTimeout(Duration.ofMillis(timeoutMs))
                .readTimeout(Duration.ofMillis(timeoutMs))
                .build();
    }

    // ── Public API ────────────────────────────────────────────────────────────

    /**
     * Ask the ML service for a demand score for {@code menuItemId} at the
     * time represented by {@code expiresAt}.
     *
     * @return score ∈ [0.1, 0.9], or 0.5 on any failure
     */
    public double predictDemandScore(Long menuItemId, LocalDateTime expiresAt) {

        if (!enabled) {
            log.debug("[MLClient] disabled — returning fallback score");
            return FALLBACK_SCORE;
        }

        try {
            PredictRequest  body     = new PredictRequest(menuItemId, expiresAt.format(ISO));
            PredictResponse response = restTemplate.postForObject(
                    mlServiceUrl + PREDICT_PATH,
                    body,
                    PredictResponse.class
            );

            if (response == null || response.demandScore == null) {
                log.warn("[MLClient] null response from ML service — using fallback");
                return FALLBACK_SCORE;
            }

            log.info(
                "[MLClient] item={} expiresAt={} → score={} strategy={} confidence={}",
                menuItemId, expiresAt, response.demandScore,
                response.strategy, response.confidence
            );
            return response.demandScore;

        } catch (Exception ex) {
            log.warn("[MLClient] call failed ({}): {} — using fallback score {}",
                     ex.getClass().getSimpleName(), ex.getMessage(), FALLBACK_SCORE);
            return FALLBACK_SCORE;
        }
    }

    /**
     * Ping the ML service health endpoint.
     *
     * @return true if the service responds with status != 5xx
     */
    public boolean isHealthy() {
        if (!enabled) return false;
        try {
            restTemplate.getForObject(mlServiceUrl + "/health", String.class);
            return true;
        } catch (Exception ex) {
            return false;
        }
    }

    // ── Internal DTOs (ML service speaks snake_case JSON) ─────────────────────

    private record PredictRequest(
            @JsonProperty("menu_item_id") Long menuItemId,
            @JsonProperty("expires_at")   String expiresAt
    ) {}

    @JsonIgnoreProperties(ignoreUnknown = true)
    private static class PredictResponse {
        @JsonProperty("demand_score") Double demandScore;
        @JsonProperty("penalty")      Double penalty;
        @JsonProperty("strategy")     String strategy;
        @JsonProperty("confidence")   String confidence;
    }
}