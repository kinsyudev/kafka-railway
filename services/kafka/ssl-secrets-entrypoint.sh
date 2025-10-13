#!/usr/bin/env bash
set -euo pipefail

# Fix Railway volume permissions (must run as root before Confluent entrypoint)
if [[ "$(id -u)" -eq 0 ]]; then
  if [[ -n "${KAFKA_LOG_DIRS:-}" ]]; then
    for dir in ${KAFKA_LOG_DIRS//,/ }; do
      mkdir -p "$dir"
      chown -R appuser:appuser "$dir"
    done
  fi
fi

SECRETS_DIR="/etc/kafka/secrets"

# Decode PKCS12 keystore from env (Base64-encoded)
if [[ -n "${KAFKA_P12_B64:-}" ]]; then
  echo "[kafka] Installing PKCS12 keystore"
  if ! printf "%s" "$KAFKA_P12_B64" | base64 -d >"$SECRETS_DIR/server.p12" 2>/dev/null; then
    # Fallback to openssl if base64 is not available
    printf "%s" "$KAFKA_P12_B64" | openssl base64 -d -A >"$SECRETS_DIR/server.p12"
  fi
  chmod 640 "$SECRETS_DIR/server.p12" || true
  chown appuser:appuser "$SECRETS_DIR/server.p12" || true
  export KAFKA_SSL_KEYSTORE_LOCATION="${KAFKA_SSL_KEYSTORE_LOCATION:-$SECRETS_DIR/server.p12}"
  export KAFKA_SSL_KEYSTORE_TYPE="${KAFKA_SSL_KEYSTORE_TYPE:-PKCS12}"
fi

# Optionally decode PKCS12 truststore from env (Base64-encoded)
if [[ -n "${KAFKA_TRUSTSTORE_P12_B64:-}" ]]; then
  echo "[kafka] Installing PKCS12 truststore"
  if ! printf "%s" "$KAFKA_TRUSTSTORE_P12_B64" | base64 -d >"$SECRETS_DIR/truststore.p12" 2>/dev/null; then
    printf "%s" "$KAFKA_TRUSTSTORE_P12_B64" | openssl base64 -d -A >"$SECRETS_DIR/truststore.p12"
  fi
  chmod 640 "$SECRETS_DIR/truststore.p12" || true
  chown appuser:appuser "$SECRETS_DIR/truststore.p12" || true
  export KAFKA_SSL_TRUSTSTORE_LOCATION="${KAFKA_SSL_TRUSTSTORE_LOCATION:-$SECRETS_DIR/truststore.p12}"
  export KAFKA_SSL_TRUSTSTORE_TYPE="${KAFKA_SSL_TRUSTSTORE_TYPE:-PKCS12}"
fi

# Adjust listener security protocol map based on keystore presence
if [[ -n "${KAFKA_P12_B64:-}" ]]; then
  if [[ "${KAFKA_LISTENER_SECURITY_PROTOCOL_MAP:-}" == *"EXTERNAL:SASL_PLAINTEXT"* ]]; then
    export KAFKA_LISTENER_SECURITY_PROTOCOL_MAP="${KAFKA_LISTENER_SECURITY_PROTOCOL_MAP/EXTERNAL:SASL_PLAINTEXT/EXTERNAL:SASL_SSL}"
  elif [[ -z "${KAFKA_LISTENER_SECURITY_PROTOCOL_MAP:-}" ]]; then
    export KAFKA_LISTENER_SECURITY_PROTOCOL_MAP="CONTROLLER:PLAINTEXT,INTERNAL:SASL_PLAINTEXT,EXTERNAL:SASL_SSL"
  fi
else
  if [[ "${KAFKA_LISTENER_SECURITY_PROTOCOL_MAP:-}" == *"EXTERNAL:SASL_SSL"* ]]; then
    echo "[kafka] No PKCS12 provided; downgrading EXTERNAL to SASL_PLAINTEXT"
    export KAFKA_LISTENER_SECURITY_PROTOCOL_MAP="${KAFKA_LISTENER_SECURITY_PROTOCOL_MAP/EXTERNAL:SASL_SSL/EXTERNAL:SASL_PLAINTEXT}"
  fi
fi

# Chain to the original Confluent entrypoint (which handles volume permissions)
exec /etc/confluent/docker/run "$@"
