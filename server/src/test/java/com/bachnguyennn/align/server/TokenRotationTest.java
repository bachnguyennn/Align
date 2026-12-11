package com.bachnguyennn.align.server;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.bachnguyennn.align.server.auth.TokenService;
import com.bachnguyennn.align.server.device.DeviceEntity;
import com.bachnguyennn.align.server.device.DeviceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import java.util.Set;
import java.util.TreeSet;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpHeaders;

class TokenRotationTest extends ApiTestSupport {

    private static final String ROTATE = "/api/v1/devices/me/token";

    @Autowired
    DeviceRepository devices;
    @Autowired
    TokenService tokens;

    /** Rotates the device's token and returns the response body. */
    private JsonNode rotate(Device device) throws Exception {
        return body(mvc.perform(post(ROTATE).header(HttpHeaders.AUTHORIZATION, device.bearer()))
                .andExpect(status().isOk())
                .andExpect(header().string(HttpHeaders.CACHE_CONTROL, containsString("no-store"))));
    }

    @Test
    void oldTokenStopsWorkingAndNewTokenWorks() throws Exception {
        Device device = register();
        String first = rotate(device).get("token").asText();
        assertThat(first).isNotEqualTo(device.token());

        getAs(device, "/api/v1/sessions").andExpect(problem(401, "unauthorized"));
        getAs(new Device(device.id(), first), "/api/v1/sessions").andExpect(status().isOk());

        // Rotating again also retires the token issued by the previous rotation.
        String second = rotate(new Device(device.id(), first)).get("token").asText();
        getAs(new Device(device.id(), first), "/api/v1/sessions").andExpect(problem(401, "unauthorized"));
        getAs(new Device(device.id(), second), "/api/v1/sessions").andExpect(status().isOk());
    }

    @Test
    void rotatingOneDeviceLeavesOthersAlone() throws Exception {
        Device rotating = register();
        Device other = register();
        UUID sessionId = UUID.randomUUID();
        putSession(other, sessionId, session()).andExpect(status().isCreated());
        String otherHash = devices.findById(other.id()).orElseThrow().getTokenSha256();

        rotate(rotating);

        getAs(other, "/api/v1/sessions/{id}", sessionId).andExpect(status().isOk());
        assertThat(devices.findById(other.id()).orElseThrow().getTokenSha256()).isEqualTo(otherHash);
    }

    @Test
    void newTokenIsStoredOnlyAsAHash() throws Exception {
        Device device = register();
        String newToken = rotate(device).get("token").asText();

        DeviceEntity stored = devices.findById(device.id()).orElseThrow();
        assertThat(stored.getTokenSha256()).isEqualTo(tokens.hash(newToken)).isNotEqualTo(newToken).hasSize(64);
    }

    @Test
    void responseHasTheRegistrationShape() throws Exception {
        Device device = register();
        JsonNode rotated = rotate(device);

        Set<String> fields = new TreeSet<>();
        rotated.fieldNames().forEachRemaining(fields::add);
        assertThat(fields).containsExactlyInAnyOrder("deviceId", "token", "createdAt");
        assertThat(rotated.get("deviceId").asText()).isEqualTo(device.id().toString());
        assertThat(rotated.get("token").asText()).matches("[A-Za-z0-9_-]{43}");
        assertThat(rotated.get("createdAt").isTextual()).isTrue();
    }
}
