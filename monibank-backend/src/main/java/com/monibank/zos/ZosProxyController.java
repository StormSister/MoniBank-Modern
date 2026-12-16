package com.monibank.zos;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;
import jakarta.servlet.http.HttpServletRequest;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestMethod;
import org.springframework.web.bind.annotation.RestController;

import java.io.IOException;
import tools.jackson.core.JacksonException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Base64;
import java.util.Map;
import java.util.TreeMap;

/** Public DEMO API: strict operation allowlist, server-side Basic Auth, never generic open proxy. */
@RestController
@RequestMapping("/api/zos")
public class ZosProxyController {
    private static final String REQUEST_REFERENCE = "monibank.operationRequestId";
    private static final Logger log = LoggerFactory.getLogger(ZosProxyController.class);
    private final ZosApiContract contract;
    private final JsonMapper mapper;
    private final HttpClient client;
    private final boolean enabled;
    private final boolean writesEnabled;
    private final String baseUrl;
    private final String credentials;
    private final Duration timeout;

    public ZosProxyController(ZosApiContract contract, JsonMapper mapper,
            @Value("${monibank.zos.enabled:false}") boolean enabled,
            @Value("${monibank.zos.writes-enabled:false}") boolean writesEnabled,
            @Value("${monibank.zos.connect.base-url:}") String baseUrl,
            @Value("${monibank.zos.connect.username:}") String username,
            @Value("${monibank.zos.connect.password:}") String password,
            @Value("${monibank.zos.connect.connect-timeout:PT5S}") Duration connectTimeout,
            @Value("${monibank.zos.connect.read-timeout:PT30S}") Duration readTimeout) {
        this.contract = contract;
        this.mapper = mapper;
        this.enabled = enabled;
        this.writesEnabled = writesEnabled;
        this.baseUrl = baseUrl.strip().replaceAll("/+$", "");
        this.timeout = readTimeout;
        this.credentials = "Basic " + Base64.getEncoder().encodeToString(
                (username + ":" + password).getBytes(StandardCharsets.UTF_8));
        this.client = HttpClient.newBuilder().connectTimeout(connectTimeout)
                .followRedirects(HttpClient.Redirect.NEVER).build();
        if (enabled) {
            URI uri = URI.create(this.baseUrl);
            if (!"https".equalsIgnoreCase(uri.getScheme()) || uri.getHost() == null
                    || uri.getUserInfo() != null || uri.getRawQuery() != null || uri.getRawFragment() != null
                    || username.isBlank() || password.isBlank()) {
                throw new IllegalArgumentException("Enabled z/OS Connect requires HTTPS URL and operator credentials");
            }
            if (java.util.Set.of("ADCDMST", "IBMUSER").contains(username.strip().toUpperCase(java.util.Locale.ROOT))) {
                throw new IllegalArgumentException("Use a dedicated restricted RACF technical identity, not an administrative account");
            }
        }
    }

    @RequestMapping(path = "/**", method = {
            RequestMethod.GET, RequestMethod.POST, RequestMethod.PUT, RequestMethod.PATCH
    }, produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<JsonNode> proxy(HttpServletRequest request,
            @RequestBody(required = false) JsonNode body) throws IOException, InterruptedException {
        if (!enabled) return failure(HttpStatus.SERVICE_UNAVAILABLE, "MODERN_DISABLED",
                "Modern bank integration is disabled on this server");
        if (!"GET".equalsIgnoreCase(request.getMethod()) && !writesEnabled) {
            return failure(HttpStatus.FORBIDDEN, "MODERN_WRITES_DISABLED",
                    "Modern demo write operations are disabled on this server");
        }
        String requestUri = request.getRequestURI();
        if (!requestUri.startsWith("/api/zos/")) return failure(HttpStatus.NOT_FOUND, "UNKNOWN_ENDPOINT", "Unknown Modern API endpoint");
        String path = requestUri.substring("/api/zos".length());
        ZosApiContract.Operation operation = contract.resolve(request.getMethod(), path);
        if (operation == null) return failure(HttpStatus.METHOD_NOT_ALLOWED, "UNKNOWN_OPERATION", "Operation not defined in z/OS Connect contract");
        var prepared = OperatorTransactionRequest.prepare(operation.node().path("operationId").asText(), body);
        body = prepared.body();
        contract.validate(operation, request.getParameterMap(), body);
        if (prepared.requestId() != null) request.setAttribute(REQUEST_REFERENCE, prepared.requestId());
        StringBuilder url = new StringBuilder(baseUrl).append(path);
        Map<String, String[]> params = new TreeMap<>(request.getParameterMap());
        boolean first = true;
        for (var param : params.entrySet()) {
            url.append(first ? '?' : '&');
            first = false;
            url.append(URLEncoder.encode(param.getKey(), StandardCharsets.UTF_8))
                    .append('=').append(URLEncoder.encode(param.getValue()[0], StandardCharsets.UTF_8));
        }
        HttpRequest.BodyPublisher publisher;
        if (body != null && !body.isNull()) {
            publisher = HttpRequest.BodyPublishers.ofString(mapper.writeValueAsString(body));
        } else if ("getMoniBank_LISTTXNA".equals(operation.node().path("operationId").asText())) {
            // The supplied Swagger requires an unusual GET body for LISTTXNA.
            publisher = HttpRequest.BodyPublishers.ofString("{\"MBATXNCA\":{\"AT_ERROR_TEXT\":\"\"}}");
        } else publisher = HttpRequest.BodyPublishers.noBody();
        HttpRequest upstream = HttpRequest.newBuilder(URI.create(url.toString()))
                .header(HttpHeaders.AUTHORIZATION, credentials)
                .header(HttpHeaders.ACCEPT, MediaType.APPLICATION_JSON_VALUE)
                .header(HttpHeaders.CONTENT_TYPE, MediaType.APPLICATION_JSON_VALUE)
                .timeout(timeout).method(request.getMethod(), publisher).build();
        HttpResponse<String> response = client.send(upstream, HttpResponse.BodyHandlers.ofString());
        if (response.statusCode() >= 300) {
            log.warn("z/OS Connect request failed: method={}, operation={}, HTTP status={}",
                    request.getMethod(), operation.node().path("operationId").asText(), response.statusCode());
            // Never expose upstream authentication headers, HTML errors or server internals.
            return failure(HttpStatus.BAD_GATEWAY, "ZOS_UPSTREAM_ERROR",
                    "z/OS Connect rejected the request (HTTP " + response.statusCode() + ")", prepared.requestId());
        }
        try {
            JsonNode decoded = mapper.readTree(response.body());
            if (decoded == null || !decoded.isObject())
                return failure(HttpStatus.BAD_GATEWAY, "ZOS_INVALID_RESPONSE", "z/OS Connect returned an invalid JSON object", prepared.requestId());
            return ResponseEntity.ok().header(HttpHeaders.CACHE_CONTROL, "no-store").body(decoded);
        } catch (JacksonException exception) {
            log.warn("z/OS Connect returned invalid JSON for operation={}",
                    operation.node().path("operationId").asText());
            return failure(HttpStatus.BAD_GATEWAY, "ZOS_INVALID_RESPONSE", "z/OS Connect returned invalid JSON", prepared.requestId());
        }
    }

    @ExceptionHandler(IllegalArgumentException.class)
    public ResponseEntity<JsonNode> badRequest(IllegalArgumentException exception) {
        return failure(HttpStatus.BAD_REQUEST, "ZOS_VALIDATION_ERROR", exception.getMessage());
    }

    @ExceptionHandler({IOException.class, InterruptedException.class})
    public ResponseEntity<JsonNode> unavailable(Exception exception, HttpServletRequest request) {
        if (exception instanceof InterruptedException) Thread.currentThread().interrupt();
        // Log only the exception class. Never log credentials, request bodies or response payloads.
        log.warn("z/OS Connect transport error: {}", exception.getClass().getSimpleName());
        return failure(HttpStatus.BAD_GATEWAY, "ZOS_CONNECT_UNAVAILABLE", "The Modern bank cannot be reached", (String) request.getAttribute(REQUEST_REFERENCE));
    }

    private ResponseEntity<JsonNode> failure(HttpStatus status, String code, String message) {
        return failure(status, code, message, null);
    }

    private ResponseEntity<JsonNode> failure(HttpStatus status, String code, String message, String requestId) {
        var result = mapper.createObjectNode();
        result.put("code", code);
        if (requestId != null) result.put("requestId", requestId);
        result.put("message", message);
        return ResponseEntity.status(status).header(HttpHeaders.CACHE_CONTROL, "no-store").body(result);
    }
}
