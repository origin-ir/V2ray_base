#!/bin/sh
set -eu

: "${PORT:=8080}"
: "${XRAY_UUIDS:=${XRAY_UUID:-}}"
: "${XRAY_UUIDS:?Set XRAY_UUID or XRAY_UUIDS in the service environment}"
: "${WS_PATH:?Set WS_PATH in the service environment}"

case "$WS_PATH" in
  /*) ;;
  *) echo "WS_PATH must start with /" >&2; exit 1 ;;
esac

USERS_JSON="$(printf '%s' "$XRAY_UUIDS" | jq -R 'split(",") | map(select(length > 0)) | map({id: .})')"
if [ "$(printf '%s' "$USERS_JSON" | jq 'length')" -lt 1 ]; then
  echo "At least one UUID is required" >&2
  exit 1
fi

jq -n \
  --argjson port "$PORT" \
  --arg path "$WS_PATH" \
  --argjson users "$USERS_JSON" \
  '{
    log: {loglevel: "warning"},
    inbounds: [{
      tag: "vless-ws-in",
      listen: "0.0.0.0",
      port: $port,
      protocol: "vless",
      settings: {users: $users, decryption: "none"},
      streamSettings: {
        network: "ws",
        security: "none",
        wsSettings: {path: $path}
      }
    }],
    outbounds: [{protocol: "freedom", tag: "direct"}]
  }' > /tmp/config.json

/opt/xray/xray run -test -config /tmp/config.json
exec /opt/xray/xray run -config /tmp/config.json
