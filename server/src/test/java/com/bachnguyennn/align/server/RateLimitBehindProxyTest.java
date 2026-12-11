package com.bachnguyennn.align.server;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.ResultActions;

/** Behind a proxy: every request arrives from one address, the client is in X-Forwarded-For. */
@TestPropertySource(properties = {
        "align.rate-limit.registrations-per-window=2",
        "align.trust-forwarded-for=true"})
class RateLimitBehindProxyTest extends ApiTestSupport {

    private ResultActions registerVia(String proxyAddr, String clientAddr) throws Exception {
        return mvc.perform(post("/api/v1/devices").header("X-Forwarded-For", clientAddr).with(request -> {
            request.setRemoteAddr(proxyAddr);
            return request;
        }));
    }

    @Test
    void limitIsPerClientFromForwardedForWhenTrusted() throws Exception {
        String proxy = "10.0.0.1";
        registerVia(proxy, "203.0.113.50").andExpect(status().isCreated());
        registerVia(proxy, "203.0.113.50").andExpect(status().isCreated());
        registerVia(proxy, "203.0.113.50").andExpect(problem(429, "too-many-requests"));
        registerVia(proxy, "203.0.113.51").andExpect(status().isCreated());
    }
}
