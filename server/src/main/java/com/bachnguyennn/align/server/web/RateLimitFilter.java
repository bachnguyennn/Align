package com.bachnguyennn.align.server.web;

import com.bachnguyennn.align.server.auth.DeviceAuthentication;
import com.bachnguyennn.align.server.config.AlignProperties;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.time.Clock;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;

/**
 * Fixed-window limits (api-contracts.md, section 5): {@code POST /api/v1/devices} per client
 * address, every other authenticated request per device. Runs after bearer-token authentication
 * and before authorization. Unauthenticated requests are not counted; they already get 401.
 *
 * <p>ponytail: counters are in memory and per instance, so the real limit is this number times
 * the instance count. Move to a shared store or a proxy limit before running more than one instance.
 */
public class RateLimitFilter extends OncePerRequestFilter {

    static final String REGISTRATION_PATH = "/api/v1/devices";
    /** Most keys tracked at once; expired windows are swept when this is reached. */
    static final int MAX_KEYS = 100_000;

    private final AlignProperties.RateLimit limits;
    private final boolean trustForwardedFor;
    private final long windowMillis;
    private final Clock clock;
    private final Problems problems;
    private final Map<String, Window> windows = new ConcurrentHashMap<>();

    public RateLimitFilter(AlignProperties properties, Clock clock, Problems problems) {
        if (properties.rateLimit().windowSeconds() < 1) {
            throw new IllegalArgumentException("align.rate-limit.window-seconds must be at least 1");
        }
        this.limits = properties.rateLimit();
        this.trustForwardedFor = properties.trustForwardedFor();
        this.windowMillis = limits.windowSeconds() * 1000;
        this.clock = clock;
        this.problems = problems;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {
        String key;
        int limit;
        if (HttpMethod.POST.matches(request.getMethod()) && REGISTRATION_PATH.equals(request.getRequestURI())) {
            key = "ip:" + clientAddress(request);
            limit = limits.registrationsPerWindow();
        } else if (SecurityContextHolder.getContext().getAuthentication() instanceof DeviceAuthentication device) {
            key = "device:" + device.getPrincipal().deviceId();
            limit = limits.requestsPerWindow();
        } else {
            chain.doFilter(request, response);
            return;
        }
        long retryAfter = retryAfterSeconds(key, limit);
        if (retryAfter > 0) {
            response.setHeader(HttpHeaders.RETRY_AFTER, String.valueOf(retryAfter));
            problems.write(request, response, ProblemType.TOO_MANY_REQUESTS,
                    "Too many requests. Wait for the Retry-After time, then try again.");
            return;
        }
        chain.doFilter(request, response);
    }

    /** Only with trust enabled: the last entry is the one our proxy appended; earlier ones can be forged. */
    private String clientAddress(HttpServletRequest request) {
        if (trustForwardedFor) {
            String forwarded = request.getHeader("X-Forwarded-For");
            if (forwarded != null && !forwarded.isBlank()) {
                return forwarded.substring(forwarded.lastIndexOf(',') + 1).trim();
            }
        }
        return request.getRemoteAddr();
    }

    /** 0 when the request is counted and allowed, otherwise the seconds until the current window ends. */
    private long retryAfterSeconds(String key, int limit) {
        long now = clock.millis();
        long start = now - Math.floorMod(now, windowMillis);
        long retryAfter = (start + windowMillis - now + 999) / 1000;
        if (windows.size() >= MAX_KEYS) {
            windows.values().removeIf(window -> window.start < start);
            if (windows.size() >= MAX_KEYS && !windows.containsKey(key)) {
                return retryAfter;
            }
        }
        boolean[] allowed = new boolean[1];
        windows.compute(key, (k, window) -> {
            Window current = window != null && window.start == start ? window : new Window(start);
            if (current.count < limit) {
                current.count++;
                allowed[0] = true;
            }
            return current;
        });
        return allowed[0] ? 0 : retryAfter;
    }

    private static final class Window {
        final long start;
        int count;

        Window(long start) {
            this.start = start;
        }
    }
}
