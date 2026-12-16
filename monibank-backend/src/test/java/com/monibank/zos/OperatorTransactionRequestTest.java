package com.monibank.zos;

import org.junit.jupiter.api.Test;
import tools.jackson.databind.json.JsonMapper;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class OperatorTransactionRequestTest {
    private final JsonMapper mapper = JsonMapper.builder().build();

    @Test
    void suppliesCashRequestIdAndChannelAndKeepsOriginalUnchanged() throws Exception {
        var contract = new ZosApiContract(mapper);
        var original = mapper.readTree("""
                {"MBTXNCA":{"CA_ACCOUNT_ID":"A000000000001",
                "CA_TXN_TYPE":"DP","CA_TXN_AMOUNT":12.34}}
                """);
        var prepared = OperatorTransactionRequest.prepare("postMoniBank_POSTTXNC", original);
        assertTrue(prepared.requestId().matches("[A-Z0-9]{8}"));
        assertEquals(prepared.requestId(), prepared.body().path("MBTXNCA").path("CA_REQUEST_ID").asText());
        assertEquals("CASHDESK00001", prepared.body().path("MBTXNCA").path("CA_TXN_SOURCE_ID").asText());
        assertFalse(original.path("MBTXNCA").has("CA_REQUEST_ID"));
        assertDoesNotThrow(() -> contract.validate(contract.resolve("POST", "/transactions"), Map.of(), prepared.body()));
    }

    @Test
    void transfersReceiveOneServerRequestIdForBothLedgerEntries() throws Exception {
        var contract = new ZosApiContract(mapper);
        var original = mapper.readTree("""
                {"MBTRFCA":{"TF_FROM_ACCOUNT":"A000000000001",
                "TF_TO_ACCOUNT":"A000000000002","TF_AMOUNT":10,"TF_DETAIL":"demo"}}
                """);
        var prepared = OperatorTransactionRequest.prepare("postMoniBank_POSTTRFC", original);
        assertEquals(prepared.requestId(), prepared.body().path("MBTRFCA").path("TF_REQUEST_ID").asText());
        assertTrue(prepared.requestId().matches("[A-Z0-9]{8}"));
        assertDoesNotThrow(() -> contract.validate(contract.resolve("POST", "/transfers"), Map.of(), prepared.body()));
    }

    @Test
    void rejectsCallerProvidedIdentifiersAndMalformedEnvelopes() throws Exception {
        var supplied = mapper.readTree("""
                {"MBTXNCA":{"CA_REQUEST_ID":"DEMO0001","CA_ACCOUNT_ID":"A000000000001"}}
                """);
        assertThrows(IllegalArgumentException.class,
                () -> OperatorTransactionRequest.prepare("postMoniBank_POSTTXNC", supplied));
        assertThrows(IllegalArgumentException.class,
                () -> OperatorTransactionRequest.prepare("postMoniBank_POSTTRFC", mapper.readTree("{}")));
    }

    @Test
    void leavesNonFinancialOperationsUnchanged() throws Exception {
        var original = mapper.readTree("{\"MBCUSTCA\":{\"CA_FIRST_NAME\":\"DEMO\"}}");
        var prepared = OperatorTransactionRequest.prepare("postMoniBank_ADDCUSTC", original);
        assertSame(original, prepared.body());
        assertNull(prepared.requestId());
    }
}
