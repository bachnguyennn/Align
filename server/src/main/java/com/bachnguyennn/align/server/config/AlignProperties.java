package com.bachnguyennn.align.server.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Deploy-time settings under {@code align.*}.
 *
 * @param maxRequestBytes largest accepted request body; larger bodies are rejected with 413
 * @param rateLimit fixed-window request limits (429 when exceeded)
 * @param trustForwardedFor read the client address from X-Forwarded-For; only behind our own proxy,
 *                          because clients can send any value in that header
 */
@ConfigurationProperties("align")
public record AlignProperties(
        @DefaultValue("524288") long maxRequestBytes,
        @DefaultValue RateLimit rateLimit,
        @DefaultValue("false") boolean trustForwardedFor) {

    /**
     * @param registrationsPerWindow {@code POST /api/v1/devices} allowed per client address per window
     * @param requestsPerWindow authenticated requests allowed per device per window
     * @param windowSeconds window length
     */
    public record RateLimit(
            @DefaultValue("10") int registrationsPerWindow,
            @DefaultValue("300") int requestsPerWindow,
            @DefaultValue("60") long windowSeconds) {
    }
}
