package com.monibank.zos;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.node.ObjectNode;

import java.security.SecureRandom;

/** Adds server-owned request metadata before validation against the upstream Swagger. */
final class OperatorTransactionRequest {
    private static final SecureRandom RANDOM = new SecureRandom();
    private static final String ALPHABET = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ";
    private static final String CASH_SOURCE = "CASHDESK00001";

    private OperatorTransactionRequest() {}

    static Prepared prepare(String operationId, JsonNode body) {
        final String envelope;
        final String requestField;
        switch (operationId) {
            case "postMoniBank_POSTTXNC" -> {
                envelope = "MBTXNCA";
                requestField = "CA_REQUEST_ID";
            }
            case "postMoniBank_POSTTRFC" -> {
                envelope = "MBTRFCA";
                requestField = "TF_REQUEST_ID";
            }
            default -> { return new Prepared(body, null); }
        }
        if (!(body instanceof ObjectNode original) || !(original.get(envelope) instanceof ObjectNode fields)
                || fields.isEmpty()) {
            throw new IllegalArgumentException(envelope + " object body required");
        }
        if (fields.has(requestField)) {
            throw new IllegalArgumentException(requestField + " is assigned by the Modern backend; omit it");
        }
        // Never mutate the caller's JSON, and preserve the original COMMAREA
        // envelope and all operation fields for the upstream schema check.
        ObjectNode copy = original.deepCopy();
        ObjectNode request = (ObjectNode) copy.get(envelope);
        String id = nextRequestId();
        request.put(requestField, id);
        // POSTTXNC requires a nonblank source. This is a channel reference,
        // not an authenticated operator identity or a transaction ID.
        if ("MBTXNCA".equals(envelope) && !request.has("CA_TXN_SOURCE_ID")) {
            request.put("CA_TXN_SOURCE_ID", CASH_SOURCE);
        }
        return new Prepared(copy, id);
    }

    static String nextRequestId() {
        StringBuilder id = new StringBuilder(8);
        for (int i = 0; i < 8; i++) id.append(ALPHABET.charAt(RANDOM.nextInt(ALPHABET.length())));
        return id.toString();
    }

    record Prepared(JsonNode body, String requestId) {}
}
