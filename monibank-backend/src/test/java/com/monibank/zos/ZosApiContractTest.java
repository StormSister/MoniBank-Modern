package com.monibank.zos;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class ZosApiContractTest {
    private final JsonMapper mapper = JsonMapper.builder().build();
    private ZosApiContract contract;

    @BeforeEach
    void setup() throws Exception {
        contract = new ZosApiContract(mapper);
    }

    @Test
    void supportsDocumentedOperationsButNotPlaceholderVerbs() {
        assertNotNull(contract.resolve("GET", "/customers"));
        assertNotNull(contract.resolve("POST", "/customers"));
        assertNotNull(contract.resolve("GET", "/customers/C000000000001"));
        assertNotNull(contract.resolve("PATCH", "/cards/K000000000001"));
        assertNull(contract.resolve("DELETE", "/customers/C000000000001"));
        assertNull(contract.resolve("POST", "/cards/K000000000001"));
        assertNull(contract.resolve("GET", "/customers/../admin"));
        assertNull(contract.resolve("GET", "/customers/C123-123"));
    }

    @Test
    void validatesExactEnvelopesAndFieldNames() throws Exception {
        var operation = contract.resolve("POST", "/customers");
        JsonNode valid = mapper.readTree("""
                {"MBCUSTCA":{"CA_COUNTRY":"PL","CA_NATIONAL_ID":"12345678901",
                "CA_FIRST_NAME":"Demo","CA_LAST_NAME":"Person","CA_DATE_BIRTH":"1990-01-01"}}
                """);
        assertDoesNotThrow(() -> contract.validate(operation, Map.of(), valid));
        JsonNode wrongCase = mapper.readTree("""
                {"MBCUSTCA":{"CA_COUNTRY":"PL","CA_NATIONAL_ID":"12345678901",
                "CA_FIRST_NAME":"Demo","CA_LAST_NAME":"Person","CA_DATE_BIRTH":"1990-01-01",
                "ca_status":"A"}}
                """);
        assertThrows(IllegalArgumentException.class, () -> contract.validate(operation, Map.of(), wrongCase));
        JsonNode badDate = mapper.readTree("""
                {"MBCUSTCA":{"CA_COUNTRY":"PL","CA_NATIONAL_ID":"12345678901",
                "CA_FIRST_NAME":"Demo","CA_LAST_NAME":"Person","CA_DATE_BIRTH":"1990-02-31"}}
                """);
        assertThrows(IllegalArgumentException.class, () -> contract.validate(operation, Map.of(), badDate));
    }

    @Test
    void validatesQueryParameterRequirementsAndLengths() {
        var operation = contract.resolve("GET", "/reports/daily");
        assertThrows(IllegalArgumentException.class,
                () -> contract.validate(operation, Map.of(), null));
        assertThrows(IllegalArgumentException.class,
                () -> contract.validate(operation, Map.of("date", new String[]{"20261301"}), null));
        assertDoesNotThrow(() -> contract.validate(operation,
                Map.of("date", new String[]{"20261119"}), null));
    }

    @Test
    void refusesNonPositiveTransfers() throws Exception {
        var operation = contract.resolve("POST", "/transfers");
        JsonNode payload = mapper.readTree("""
                {"MBTRFCA":{"TF_REQUEST_ID":"DEMO0001","TF_FROM_ACCOUNT":"A000000000001",
                "TF_TO_ACCOUNT":"A000000000002","TF_AMOUNT":0}}
                """);
        assertThrows(IllegalArgumentException.class,
                () -> contract.validate(operation, Map.of(), payload));
    }

    @Test
    void currentSwaggerTransactionsGetHasAnUnusualBodyRequirement() {
        var operation = contract.resolve("GET", "/transactions");
        assertDoesNotThrow(() -> contract.validate(operation, Map.of(), null));
    }
}
