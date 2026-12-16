package com.monibank.zos;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.io.InputStream;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.Iterator;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;
import java.util.regex.Pattern;

/** Allowlist and field validation sourced from the checked-in z/OS Connect Swagger 2.0. */
@Component
public class ZosApiContract {
    /** Swagger 2.0 does not declare required body properties. Require only the
     * operator-input fields whose business meaning is clear from the contract.
     * Leave optional COBOL fields optional to avoid rejecting legitimate input. */
    private static final Map<String, Set<String>> REQUIRED_BODY_FIELDS = Map.of(
            "postMoniBank_ADDCUSTC", Set.of("CA_COUNTRY", "CA_NATIONAL_ID", "CA_FIRST_NAME", "CA_LAST_NAME", "CA_DATE_BIRTH"),
            "putMoniBank_SETCUSTC", Set.of("CA_CUSTOMER_STATUS"),
            "postMoniBank_ADDACCTC", Set.of("AA_CUSTOMER_ID", "AA_ACCOUNT_TYPE", "AA_CURRENCY"),
            "putMoniBank_SETACCTC", Set.of("AA_ACCOUNT_STATUS"),
            "postMoniBank_ADDCARDC", Set.of("CA_ACCOUNT_ID", "CA_CARD_TYPE", "CA_NETWORK", "CA_EXPIRY", "CA_DAILY_LIMIT"),
            "patchMoniBank_SETCARDC", Set.of("SC_CHANGE_STATUS", "SC_CHANGE_LIMIT"),
            "postMoniBank_POSTTXNC", Set.of("CA_REQUEST_ID", "CA_ACCOUNT_ID", "CA_TXN_TYPE", "CA_TXN_AMOUNT", "CA_TXN_SOURCE_ID"),
            "postMoniBank_POSTTRFC", Set.of("TF_REQUEST_ID", "TF_FROM_ACCOUNT", "TF_TO_ACCOUNT", "TF_AMOUNT"));

    private final JsonNode swagger;
    private final JsonMapper mapper;

    public ZosApiContract(JsonMapper mapper) throws IOException {
        this.mapper = mapper;
        try (InputStream input = getClass().getResourceAsStream("/zos/monibank-swagger.json")) {
            if (input == null) throw new IOException("Missing z/OS API contract");
            swagger = mapper.readTree(input);
        }
    }

    public Operation resolve(String method, String path) {
        Iterator<Map.Entry<String, JsonNode>> paths = swagger.path("paths").properties().iterator();
        while (paths.hasNext()) {
            var entry = paths.next();
            String template = entry.getKey();
            String pattern = "^" + Pattern.quote(template)
                    .replace("{accountId}", "\\E[A-Za-z0-9]{1,13}\\Q")
                    .replace("{customerId}", "\\E[A-Za-z0-9]{1,13}\\Q")
                    .replace("{cardId}", "\\E[A-Za-z0-9]{1,13}\\Q") + "$";
            if (!Pattern.matches(pattern, path)) continue;
            JsonNode operation = entry.getValue().path(method.toLowerCase());
            // Swagger contains placeholder verbs without an operationId; do NOT expose them.
            if (!operation.hasNonNull("operationId")) return null;
            return new Operation(operation);
        }
        return null;
    }

    public void validate(Operation operation, Map<String, String[]> query, JsonNode body) {
        Map<String, JsonNode> querySpec = new LinkedHashMap<>();
        JsonNode bodySpec = null;
        for (JsonNode p : operation.node().path("parameters")) {
            if ("query".equals(p.path("in").asText())) querySpec.put(p.path("name").asText(), p);
            if ("body".equals(p.path("in").asText())) bodySpec = p;
        }
        for (String name : query.keySet()) {
            JsonNode spec = querySpec.get(name);
            if (spec == null || query.get(name) == null || query.get(name).length != 1) {
                throw new IllegalArgumentException("Unsupported query parameter: " + name);
            }
            checkValue(name, mapper.getNodeFactory().textNode(query.get(name)[0]), spec);
        }
        for (var entry : querySpec.entrySet()) {
            if (entry.getValue().path("required").asBoolean() && !query.containsKey(entry.getKey())) {
                throw new IllegalArgumentException("Missing required query parameter: " + entry.getKey());
            }
        }
        if (bodySpec == null) {
            if (body != null && !body.isNull()) throw new IllegalArgumentException("Body not allowed");
            return;
        }
        // GET /transactions has an unusual required body in the exported Swagger.
        // This is generated inside the proxy; browsers cannot attach bodies to GET requests.
        if ("getMoniBank_LISTTXNA".equals(operation.node().path("operationId").asText())
                && (body == null || body.isNull())) return;
        if (body == null || !body.isObject()) throw new IllegalArgumentException("JSON object body required");
        String ref = bodySpec.path("schema").path("$ref").asText();
        JsonNode schema = swagger.path("definitions").path(ref.substring(ref.lastIndexOf('/') + 1));
        validateProperties(body, schema, "request");
        String operationId = operation.node().path("operationId").asText();
        JsonNode requestFields = body.path(schema.path("properties").propertyNames().iterator().next());
        for (String field : REQUIRED_BODY_FIELDS.getOrDefault(operationId, Set.of())) {
            JsonNode value = requestFields.path(field);
            if (value.isMissingNode() || value.isNull()
                    || value.isTextual() && value.asText().isBlank()) {
                throw new IllegalArgumentException("Missing required field: " + field);
            }
        }
        if ("patchMoniBank_SETCARDC".equals(operationId)) {
            boolean status = "Y".equals(requestFields.path("SC_CHANGE_STATUS").asText());
            boolean limit = "Y".equals(requestFields.path("SC_CHANGE_LIMIT").asText());
            if (!status && !limit) throw new IllegalArgumentException("Select a card property to update");
            if (status && requestFields.path("SC_NEW_STATUS").asText().isBlank())
                throw new IllegalArgumentException("SC_NEW_STATUS is required");
            if (limit && !requestFields.hasNonNull("SC_NEW_LIMIT"))
                throw new IllegalArgumentException("SC_NEW_LIMIT is required");
        }
    }

    private static void validateProperties(JsonNode object, JsonNode schema, String location) {
        if (!object.isObject()) throw new IllegalArgumentException(location + " must be an object");
        var fields = object.properties().iterator();
        while (fields.hasNext()) {
            var field = fields.next();
            JsonNode spec = schema.path("properties").path(field.getKey());
            if (spec.isMissingNode()) throw new IllegalArgumentException("Unknown field: " + location + "." + field.getKey());
            if (spec.path("type").asText().equals("object")) {
                validateProperties(field.getValue(), spec, location + "." + field.getKey());
            } else checkValue(field.getKey(), field.getValue(), spec);
        }
        // A request envelope must actually contain an operation's fields.
        if (object.isEmpty()) throw new IllegalArgumentException(location + " cannot be empty");
    }

    private static void checkValue(String name, JsonNode value, JsonNode spec) {
        if (value == null || value.isNull()) throw new IllegalArgumentException("Null field: " + name);
        String type = spec.path("type").asText();
        if ("string".equals(type)) {
            if (!value.isTextual()) throw new IllegalArgumentException(name + " must be a string");
            int max = spec.path("maxLength").asInt(Integer.MAX_VALUE);
            if (value.textValue().length() > max) throw new IllegalArgumentException(name + " exceeds " + max + " characters");
            if (value.textValue().chars().anyMatch(c -> c < 32 || c == 127))
                throw new IllegalArgumentException("Invalid control character in " + name);
            if ((name.endsWith("_REQUEST_ID")) && max == 8
                    && !value.asText().matches("[A-Za-z0-9]{8}")) {
                throw new IllegalArgumentException(name + " must have exactly eight alphanumeric characters");
            }
            if ((name.equals("CA_CUSTOMER_STATUS") || name.equals("AA_ACCOUNT_STATUS")
                    || name.equals("SC_NEW_STATUS")) && !Set.of("A", "I").contains(value.asText())) {
                throw new IllegalArgumentException(name + " must be A or I");
            }
            if ((name.equals("SC_CHANGE_STATUS") || name.equals("SC_CHANGE_LIMIT"))
                    && !Set.of("Y", "N").contains(value.asText())) {
                throw new IllegalArgumentException(name + " must be Y or N");
            }
            if (name.equals("CA_TXN_TYPE") && !Set.of("DP", "WD").contains(value.asText())) {
                throw new IllegalArgumentException("CA_TXN_TYPE must be DP or WD");
            }
            if (name.equals("AA_CURRENCY") && !Set.of("PLN", "EUR", "USD").contains(value.asText())) {
                throw new IllegalArgumentException("AA_CURRENCY must be PLN, EUR or USD");
            }
            if (Set.of("CA_DATE_BIRTH", "fromDate", "toDate").contains(name)) {
                try { LocalDate.parse(value.asText()); }
                catch (DateTimeParseException ex) {
                    throw new IllegalArgumentException(name + " must use YYYY-MM-DD and be a real date");
                }
            }
            if (name.equals("date")) {
                if (!value.asText().matches("\\d{8}"))
                    throw new IllegalArgumentException("date must use YYYYMMDD");
                try {
                    LocalDate.parse(value.asText(), java.time.format.DateTimeFormatter.BASIC_ISO_DATE);
                } catch (DateTimeParseException ex) {
                    throw new IllegalArgumentException("date must be a real date in YYYYMMDD format");
                }
            }
            if (name.equals("CA_COUNTRY") && !value.asText().matches("[A-Z]{2}")) {
                throw new IllegalArgumentException("CA_COUNTRY must be a two-letter country code");
            }
        } else if ("number".equals(type) || "integer".equals(type)) {
            if (!value.isNumber() || ("integer".equals(type) && !value.isIntegralNumber())) {
                throw new IllegalArgumentException(name + " must be a " + type);
            }
            BigDecimal amount = value.decimalValue();
            if (spec.has("minimum") && amount.compareTo(spec.path("minimum").decimalValue()) < 0
                    || spec.has("maximum") && amount.compareTo(spec.path("maximum").decimalValue()) > 0) {
                throw new IllegalArgumentException(name + " is out of range");
            }
            if ("number".equals(type) && amount.scale() > 2) throw new IllegalArgumentException(name + " accepts at most two decimal places");
            if (("CA_TXN_AMOUNT".equals(name) || "TF_AMOUNT".equals(name))
                    && amount.signum() <= 0) {
                throw new IllegalArgumentException(name + " must be greater than zero");
            }
            if (("CA_DAILY_LIMIT".equals(name) || "SC_NEW_LIMIT".equals(name))
                    && amount.signum() < 0) {
                throw new IllegalArgumentException(name + " cannot be negative");
            }
        }
    }

    public record Operation(JsonNode node) { }
}
