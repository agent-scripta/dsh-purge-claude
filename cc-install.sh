#!/usr/bin/env bash
# 安装 CC 本体（ClaudeCN 容器）。装好后进各版本目录 bash install.sh 再装破甲。
# 用法：bash cc-install.sh
#   可环境变量覆盖：CC_IMAGE / CC_NAME / CC_PORT / CC_DATA_DIR / CLAUDE_H5_TOKEN / WEBDAV_USER / WEBDAV_PASSWORD
set -euo pipefail
IMAGE="${CC_IMAGE:-host1syan/claude-cn:latest}"
NAME="${CC_NAME:-claude-cn}"
PORT="${CC_PORT:-3456}"
DATA_HOST="${CC_DATA_DIR:-/data/claude-cn-data}"
H5_TOKEN="${CLAUDE_H5_TOKEN:-$(head -c16 /dev/urandom | od -An -tx1 | tr -d ' \n')}"
WEBDAV_USER="${WEBDAV_USER:-admin}"
WEBDAV_PASSWORD="${WEBDAV_PASSWORD:-$(head -c12 /dev/urandom | od -An -tx1 | tr -d ' \n')}"

echo "==> 拉取镜像 $IMAGE"
docker pull "$IMAGE"

echo "==> 启动容器 $NAME（端口 $PORT，数据卷 $DATA_HOST）"
docker rm -f "$NAME" >/dev/null 2>&1 || true
mkdir -p "$DATA_HOST"
docker run -d --name "$NAME" \
  --restart unless-stopped \
  -p "${PORT}:3456" \
  -v "${DATA_HOST}:/data" \
  -e SERVER_PORT=3457 \
  -e CLAUDE_CONFIG_DIR=/data/.claude \
  -e CC_CN_DOCKER_MODE=1 \
  -e CLAUDE_H5_TOKEN="$H5_TOKEN" \
  -e WEBDAV_USER="$WEBDAV_USER" \
  -e WEBDAV_PASSWORD="$WEBDAV_PASSWORD" \
  -e HOME=/data/php \
  -e MAGPIE_HOME=/data/php/magpie \
  -e MAGPIE_WEB_PORT=4430 \
  -e MAGPIE_GATEWAY_PORT=4425 \
  -e IS_SANDBOX=1 \
  -e SERVER_HOST=0.0.0.0 \
  -e DISABLE_TELEMETRY=1 \
  -e CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 \
  -e DEBIAN_FRONTEND=noninteractive \
  "$IMAGE"

echo "==> 等待健康检查..."
ok=0
for _ in $(seq 1 30); do
  code=$(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:${PORT}/" 2>/dev/null || echo 000)
  if [ "$code" = "200" ]; then ok=1; break; fi
  sleep 2
done
if [ "$ok" = "1" ]; then
  echo "==> CC 本体就绪: http://127.0.0.1:${PORT}/"
  echo "    H5 Token: $H5_TOKEN"
  echo "    WebDAV : $WEBDAV_USER / $WEBDAV_PASSWORD"
  echo "    下一步 : cd <某个版本>/plugins/purge && bash install.sh   （装破甲）"
else
  echo "!! 容器已起但健康检查未通过，看日志：docker logs $NAME" >&2
fi
