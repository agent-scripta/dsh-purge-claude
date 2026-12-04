#!/usr/bin/env bash
# 卸载 CC 本体（ClaudeCN 容器）。默认保留 /data 持久卷（破甲/配置/会话都在里面）。
# 用法：bash cc-uninstall.sh [--wipe-data]
set -uo pipefail
NAME="${CC_NAME:-claude-cn}"
DATA_HOST="${CC_DATA_DIR:-/data/claude-cn-data}"
WIPE=0
for a in "$@"; do case "$a" in --wipe-data) WIPE=1;; esac; done

echo "==> 停止并删除容器 $NAME"
docker rm -f "$NAME" 2>/dev/null || true

if [ "$WIPE" = "1" ]; then
  echo "==> 删除数据卷 $DATA_HOST（破甲/配置/会话全部清除）"
  rm -rf "$DATA_HOST"
else
  echo "==> 已保留数据卷 $DATA_HOST（连数据一起删：加 --wipe-data）"
fi
echo "[cc-uninstall] 完成。"
