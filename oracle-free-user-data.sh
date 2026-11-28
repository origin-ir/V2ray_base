#!/bin/bash
# Oracle Cloud Always Free bootstrap for one VLESS + REALITY client.
# Paste this whole file into the OCI instance's "cloud-init / user data" field.
set -euo pipefail
exec > >(tee -a /var/log/origin-v2ray-bootstrap.log) 2>&1

XRAY_VERSION="v26.11.9"
SNI="www.microsoft.com"
TARGET="${SNI}:443"

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y --no-install-recommends ca-certificates curl unzip jq openssl ufw

case "$(uname -m)" in
  x86_64) ASSET="Xray-linux-64.zip" ;;
  aarch64|arm64) ASSET="Xray-linux-arm64-v8a.zip" ;;
  *)
    echo "Unsupported CPU architecture: $(uname -m)" >&2
    exit 1
    ;;
esac

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
curl -fL --retry 4 --retry-delay 2 \
  "https://github.com/XTLS/Xray-core/releases/download/${XRAY_VERSION}/${ASSET}" \
  -o "$TMP_DIR/xray.zip"
unzip -oq "$TMP_DIR/xray.zip" -d "$TMP_DIR/xray"
install -m 0755 "$TMP_DIR/xray/xray" /usr/local/bin/xray

UUID="$(/usr/local/bin/xray uuid | tr -d '\r\n')"
KEY_OUTPUT="$(/usr/local/bin/xray x25519)"
PRIVATE_KEY="$(printf '%s\n' "$KEY_OUTPUT" | awk -F': *' '/^(PrivateKey|Private key):/ {print $2; exit}')"
PUBLIC_KEY="$(printf '%s\n' "$KEY_OUTPUT" | awk -F': *' '/^(Password|Password \(PublicKey\)|PublicKey|Public key):/ {print $2; exit}')"
SHORT_ID="$(openssl rand -hex 8)"

if [ -z "$UUID" ] || [ -z "$PRIVATE_KEY" ] || [ -z "$PUBLIC_KEY" ] || [ -z "$SHORT_ID" ]; then
  echo "Could not generate Xray UUID/REALITY keys. Check xray x25519 output." >&2
  exit 1
fi

id xray >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin xray
install -d -o root -g xray -m 0750 /usr/local/etc/xray

jq -n \
  --arg uuid "$UUID" \
  --arg privateKey "$PRIVATE_KEY" \
  --arg shortId "$SHORT_ID" \
  --arg target "$TARGET" \
  --arg sni "$SNI" \
  '{
    log: {loglevel: "warning"},
    inbounds: [{
      listen: "0.0.0.0",
      port: 443,
      protocol: "vless",
      settings: {
        users: [{id: $uuid, flow: "xtls-rprx-vision"}],
        decryption: "none"
      },
      streamSettings: {
        network: "raw",
        security: "reality",
        realitySettings: {
          show: false,
          target: $target,
          xver: 0,
          serverNames: [$sni],
          privateKey: $privateKey,
          shortIds: [$shortId]
        }
      },
      sniffing: {
        enabled: true,
        destOverride: ["http", "tls", "quic"],
        routeOnly: true
      }
    }],
    outbounds: [{protocol: "freedom", tag: "direct"}]
  }' > /usr/local/etc/xray/config.json

chown root:xray /usr/local/etc/xray/config.json
chmod 0640 /usr/local/etc/xray/config.json

cat > /etc/systemd/system/xray.service <<'UNIT'
[Unit]
Description=Xray VLESS REALITY proxy
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=xray
Group=xray
ExecStart=/usr/local/bin/xray run -config /usr/local/etc/xray/config.json
Restart=on-failure
RestartSec=3
LimitNOFILE=1048576
AmbientCapabilities=CAP_NET_BIND_SERVICE
CapabilityBoundingSet=CAP_NET_BIND_SERVICE
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
UNIT

/usr/local/bin/xray run -test -config /usr/local/etc/xray/config.json
ufw allow OpenSSH
ufw allow 443/tcp
ufw --force enable
systemctl daemon-reload
systemctl enable --now xray

PUBLIC_IP="$(curl -fsS -H 'Authorization: Bearer Oracle' \
  http://169.254.169.254/opc/v2/vnics/ | jq -r '.[0].publicIp // empty' || true)"
if [ -z "$PUBLIC_IP" ]; then
  PUBLIC_IP="$(curl -4fsS --max-time 10 https://api.ipify.org || true)"
fi

if [ -z "$PUBLIC_IP" ]; then
  echo "Xray is installed, but public IPv4 could not be detected." >&2
  echo "After the VM receives a public IPv4, run the link-generation command in README.md." >&2
  exit 1
fi

VLESS_URI="vless://${UUID}@${PUBLIC_IP}:443?encryption=none&flow=xtls-rprx-vision&security=reality&sni=${SNI}&fp=chrome&pbk=${PUBLIC_KEY}&sid=${SHORT_ID}&spx=%2F&type=raw#Origin-V2Ray"

umask 077
printf '%s\n' "$VLESS_URI" > /root/origin-v2ray-client.txt

echo "Origin-V2Ray installation completed."
echo "Service status: $(systemctl is-active xray)"
echo "Public endpoint: ${PUBLIC_IP}:443"
echo "Client URI saved securely to /root/origin-v2ray-client.txt"
echo "Retrieve it over SSH with: sudo cat /root/origin-v2ray-client.txt"
