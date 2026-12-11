package com.bachnguyennn.align.server.session;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.bachnguyennn.align.server.ApiTestSupport;
import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.dao.DataIntegrityViolationException;

/**
 * A real database error (a second row for the same device and session id) must not write the
 * ids to the log. Runs on whichever database the suite uses: H2 locally, PostgreSQL 16 in CI.
 */
@ExtendWith(OutputCaptureExtension.class)
class DatabaseErrorLogTest extends ApiTestSupport {

    @Autowired
    SessionRepository sessions;

    @Test
    void duplicateKeyErrorDoesNotLogDeviceOrSessionIds(CapturedOutput output) throws Exception {
        Device device = register();
        UUID sessionId = UUID.randomUUID();
        SessionUpload upload = new SessionUpload(null, Instant.parse("2026-03-02T08:00:00Z"), null,
                1.0, 1.0, 1.0, 0, 0, "real");

        SessionEntity first = new SessionEntity(device.id(), sessionId, Instant.now());
        first.apply(upload);
        sessions.saveAndFlush(first);

        SessionEntity duplicate = new SessionEntity(device.id(), sessionId, Instant.now());
        duplicate.apply(upload);
        assertThatThrownBy(() -> sessions.saveAndFlush(duplicate))
                .isInstanceOf(DataIntegrityViolationException.class);

        assertThat(output.getAll())
                .doesNotContain(device.id().toString())
                .doesNotContain(sessionId.toString());
    }
}
