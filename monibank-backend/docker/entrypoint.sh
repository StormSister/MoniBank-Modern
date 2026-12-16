#!/bin/sh
set -eu

if [ "${MONIBANK_ZOS_ENABLED:-false}" = "true" ]; then
    ca=/run/monibank/monibank-ca.cer
    if [ ! -r "$ca" ]; then
        echo "Missing readable public MoniBank CA certificate." >&2
        exit 1
    fi
    # The host deployment supplies the fingerprint of the original
    # public DER-encoded CA exported from RACF. Never trust an arbitrary file.
    expected=$(printf '%s' "${MONIBANK_CA_SHA256:-}" | tr '[:upper:]' '[:lower:]')
    if ! printf '%s\n' "$expected" | grep -Eq '^[0-9a-f]{64}$'; then
        echo "Set MONIBANK_CA_SHA256 to the independently verified CA SHA-256." >&2
        exit 1
    fi
    actual=$(sha256sum "$ca" | awk '{print $1}')
    if [ "$actual" != "$expected" ]; then
        echo "MoniBank CA certificate fingerprint mismatch; startup refused." >&2
        exit 1
    fi
    umask 077
    dir=$(mktemp -d)
    truststore="$dir/monibank-ca.p12"
    # Public CA only, not a private key. The conventional password protects
    # the integrity of this ephemeral truststore; it is not an API credential.
    keytool -importcert -noprompt -trustcacerts -alias monibank-zos-ca \
        -file "$ca" -keystore "$truststore" -storetype PKCS12 -storepass changeit
    exec java -XX:MaxRAMPercentage=75.0 \
        "-Djavax.net.ssl.trustStore=$truststore" \
        -Djavax.net.ssl.trustStoreType=PKCS12 \
        -Djavax.net.ssl.trustStorePassword=changeit \
        -jar /app/monibank-modern-backend.jar
fi

exec java -XX:MaxRAMPercentage=75.0 -jar /app/monibank-modern-backend.jar
