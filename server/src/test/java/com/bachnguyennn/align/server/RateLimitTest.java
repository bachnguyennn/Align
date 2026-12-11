package com.bachnguyennn.align.server;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.ResultActions;

/** Tight limits for this class only: 3 registrations per IP and 5 requests per device per 60 s. */
@TestPropertySource(properties = {
        "align.rate-limit.registrations-per-window=3",
        "align.rate-limit.requests-per-window=5",
        "align.rate-limit.window-seconds=60"})
class RateLimitTest extends ApiTestSupport {

    /** Registers from a given remote address. Each test uses its own address (counters live as long as the context). */
    private ResultActions registerFrom(String remoteAddr) throws Exception {
        return mvc.perform(post("/api/v1/devices").with(request -> {
            request.setRemoteAddr(remoteAddr);
            return request;
        }));
    }

    private Device registerDeviceFrom(String remoteAddr) throws Exception {
        JsonNode node = body(registerFrom(remoteAddr).andExpect(status().isCreated()));
        return new Device(UUID.fromString(node.get("deviceId").asText()), node.get("token").asText());
    }

    @Test
    void registrationsFromOneIpAreLimitedWithRetryAfter() throws Exception {
        String ip = "203.0.113.1";
        for (int i = 0; i < 3; i++) {
            registerFrom(ip).andExpect(status().isCreated());
        }
        MvcResult limited = registerFrom(ip)
                .andExpect(problem(429, "too-many-requests"))
                .andExpect(header().exists(HttpHeaders.RETRY_AFTER))
                .andReturn();
        int retryAfter = Integer.parseInt(limited.getResponse().getHeader(HttpHeaders.RETRY_AFTER));
        assertThat(retryAfter).isBetween(1, 60);
        assertThat(limited.getResponse().getContentAsString()).doesNotContain(ip);
    }

    @Test
    void otherIpsAreNotAffected() throws Exception {
        String ip = "203.0.113.2";
        for (int i = 0; i < 3; i++) {
            registerFrom(ip).andExpect(status().isCreated());
        }
        registerFrom(ip).andExpect(problem(429, "too-many-requests"));
        registerFrom("198.51.100.7").andExpect(status().isCreated());
    }

    @Test
    void forwardedForIsIgnoredByDefault() throws Exception {
        // A client that rotates a spoofed X-Forwarded-For must still hit the per-IP limit.
        String ip = "203.0.113.3";
        for (int i = 0; i < 3; i++) {
            mvc.perform(post("/api/v1/devices").header("X-Forwarded-For", "192.0.2." + i).with(request -> {
                request.setRemoteAddr(ip);
                return request;
            })).andExpect(status().isCreated());
        }
        mvc.perform(post("/api/v1/devices").header("X-Forwarded-For", "192.0.2.99").with(request -> {
            request.setRemoteAddr(ip);
            return request;
        })).andExpect(problem(429, "too-many-requests"));
    }

    @Test
    void deviceOverItsLimitGetsA429WhileAnotherDeviceIsFine() throws Exception {
        Device busy = registerDeviceFrom("203.0.113.4");
        Device idle = registerDeviceFrom("203.0.113.5");
        for (int i = 0; i < 5; i++) {
            getAs(busy, "/api/v1/devices/me").andExpect(status().isOk());
        }
        getAs(busy, "/api/v1/devices/me")
                .andExpect(problem(429, "too-many-requests"))
                .andExpect(header().exists(HttpHeaders.RETRY_AFTER));
        getAs(idle, "/api/v1/devices/me").andExpect(status().isOk());
    }

    @Test
    void unauthenticatedCallsToProtectedRoutesDoNotUseTheDeviceBudget() throws Exception {
        Device device = registerDeviceFrom("203.0.113.6");
        for (int i = 0; i < 10; i++) {
            mvc.perform(get("/api/v1/devices/me")).andExpect(problem(401, "unauthorized"));
        }
        getAs(device, "/api/v1/devices/me").andExpect(status().isOk());
    }
}
