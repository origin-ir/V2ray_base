FROM alpine:3.20

ARG XRAY_VERSION=v26.11.9

RUN apk add --no-cache ca-certificates curl unzip jq \
    && mkdir -p /opt/xray \
    && curl -fsSL "https://github.com/XTLS/Xray-core/releases/download/${XRAY_VERSION}/Xray-linux-64.zip" -o /tmp/xray.zip \
    && unzip -oq /tmp/xray.zip -d /opt/xray \
    && chmod +x /opt/xray/xray \
    && rm -f /tmp/xray.zip

COPY entrypoint.sh /entrypoint.sh
RUN chmod 0755 /entrypoint.sh

ENV PORT=8080
EXPOSE 8080

ENTRYPOINT ["/entrypoint.sh"]
