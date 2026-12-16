package com.monibank.zos;

import java.util.Map;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class ModernStatusController {
    private final boolean enabled;
    private final boolean writesEnabled;

    public ModernStatusController(
            @Value("${monibank.zos.enabled:false}") boolean enabled,
            @Value("${monibank.zos.writes-enabled:false}") boolean writesEnabled) {
        this.enabled = enabled;
        this.writesEnabled = writesEnabled;
    }

    // Configuration status only; does not contact the mainframe or disclose credentials.
    @GetMapping("/api/modern/status")
    public ResponseEntity<Map<String, Object>> status() {
        return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(Map.of(
                "service", "monibank-modern",
                "integrationEnabled", enabled,
                "writesEnabled", enabled && writesEnabled,
                "upstreamConnectivity", "NOT_CHECKED"));
    }
}
