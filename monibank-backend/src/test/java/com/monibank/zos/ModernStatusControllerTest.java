package com.monibank.zos;

import java.time.Duration;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.json.JsonMapper;
import static org.junit.jupiter.api.Assertions.*;

class ModernStatusControllerTest {
    @Test
    void disabledIntegrationDoesNotReportWritesEnabled() {
        var payload = new ModernStatusController(false, true).status().getBody();
        assertNotNull(payload);
        assertEquals(false, payload.get("integrationEnabled"));
        assertEquals(false, payload.get("writesEnabled"));
        assertEquals("NOT_CHECKED", payload.get("upstreamConnectivity"));
    }

    @Test
    void rejectsAdministrativeCredentialsWhenIntegrationIsEnabled() throws Exception {
        var mapper = JsonMapper.builder().build();
        var contract = new ZosApiContract(mapper);
        assertThrows(IllegalArgumentException.class, () -> new ZosProxyController(contract, mapper,
                true, false, "https://zos-connect.example.invalid/monibank/v1",
                "ADCDMST", "placeholder", Duration.ofSeconds(5), Duration.ofSeconds(30)));
    }
}
