package com.bachnguyennn.align.server;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.bachnguyennn.align.server.session.PostureEventRepository;
import com.bachnguyennn.align.server.session.SessionRepository;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

/** {@code DELETE /api/v1/sessions}: the history goes, the device and its settings stay (issue 15). */
class DeleteHistoryTest extends ApiTestSupport {

    @Autowired
    SessionRepository sessions;
    @Autowired
    PostureEventRepository events;

    private ResultActions deleteHistory(Device device) throws Exception {
        return mvc.perform(delete("/api/v1/sessions").header(HttpHeaders.AUTHORIZATION, device.bearer()));
    }

    private void upload(Device device, UUID sessionId, UUID eventId) throws Exception {
        putSession(device, sessionId, session()).andExpect(status().isCreated());
        putEvents(device, sessionId, batch(List.of(event(eventId)))).andExpect(status().isOk());
    }

    @Test
    void historyIsEmptyWhileTheDeviceAndSettingsStay() throws Exception {
        Device device = register();
        UUID sessionId = UUID.randomUUID();
        upload(device, sessionId, UUID.randomUUID());
        upload(device, UUID.randomUUID(), UUID.randomUUID());
        mvc.perform(put("/api/v1/settings").header(HttpHeaders.AUTHORIZATION, device.bearer())
                        .header(HttpHeaders.IF_MATCH, "\"0\"").contentType(MediaType.APPLICATION_JSON)
                        .content(json.writeValueAsString(Map.of("settings", Map.of("soundEnabled", false)))))
                .andExpect(status().isOk());

        deleteHistory(device).andExpect(status().isNoContent());

        assertThat(sessions.findAll()).noneMatch(s -> s.getDeviceId().equals(device.id()));
        assertThat(events.findAll()).noneMatch(e -> e.getDeviceId().equals(device.id()));
        getAs(device, "/api/v1/sessions").andExpect(status().isOk())
                .andExpect(jsonPath("$.items.length()").value(0));
        getAs(device, "/api/v1/sessions/{id}", sessionId).andExpect(problem(404, "not-found"));
        getAs(device, "/api/v1/analytics/summary?from=2026-03-02&to=2026-03-02&tz=UTC")
                .andExpect(jsonPath("$.days[0].totalMonitoredMinutes").value(0.0));
        getAs(device, "/api/v1/settings").andExpect(status().isOk())
                .andExpect(jsonPath("$.version").value(1))
                .andExpect(jsonPath("$.settings.soundEnabled").value(false));
        getAs(device, "/api/v1/devices/me").andExpect(status().isOk());
    }

    @Test
    void anotherDeviceKeepsItsHistoryEvenWithTheSameIds() throws Exception {
        Device device = register();
        Device other = register();
        UUID sessionId = UUID.randomUUID();
        UUID eventId = UUID.randomUUID();
        upload(device, sessionId, eventId);
        upload(other, sessionId, eventId);

        deleteHistory(device).andExpect(status().isNoContent());

        getAs(device, "/api/v1/sessions/{id}", sessionId).andExpect(problem(404, "not-found"));
        getAs(other, "/api/v1/sessions/{id}", sessionId).andExpect(status().isOk())
                .andExpect(jsonPath("$.events.length()").value(1));
    }

    @Test
    void repeatingItIsSafeAndTheSameIdsCanBeUploadedAgain() throws Exception {
        Device device = register();
        UUID sessionId = UUID.randomUUID();
        UUID eventId = UUID.randomUUID();
        deleteHistory(device).andExpect(status().isNoContent());
        upload(device, sessionId, eventId);
        deleteHistory(device).andExpect(status().isNoContent());
        deleteHistory(device).andExpect(status().isNoContent());
        upload(device, sessionId, eventId);
        getAs(device, "/api/v1/sessions").andExpect(jsonPath("$.items.length()").value(1));
    }
}
