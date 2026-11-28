# V2ray_base

Single-service Xray-core VLESS over WebSocket. Designed for deployment behind a platform edge that terminates TLS.

## Required environment variables

- `PORT`: HTTP/WebSocket listener port (Railway injects this; default 8080).
- `XRAY_UUID`: one client UUID, or
- `XRAY_UUIDS`: comma-separated UUIDs (takes precedence over XRAY_UUID).
- `WS_PATH`: private WebSocket path beginning with `/`.

Do not commit real UUIDs, tokens, private keys, or credentials to this repository. Set them as encrypted service variables in your hosting dashboard.

## Railway

Deploy this repository as a Dockerfile-based service. Expose the service domain to container port 8080 and use the platform's HTTPS endpoint from the client. The client profile uses VLESS, WebSocket, TLS, encryption=none, and the same WebSocket path configured in the service.

This service forwards traffic using Xray's freedom outbound. UDP behavior depends on the client transport and hosting platform's network support; verify it on the deployed service rather than assuming it is available.
