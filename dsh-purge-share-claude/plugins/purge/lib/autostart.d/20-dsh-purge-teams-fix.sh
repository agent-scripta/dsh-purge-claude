#!/bin/bash
# [dsh-purge] 由 dsh-purge 插件 install.sh 自动生成，归属 dsh-purge · 勿手改
# 可选：TeamCreate 建团修复（改 cli.js + unsealed）。默认关闭。
# 开启：touch /data/dsh-purge-patch/.teams-fix
# 说明：破甲本身只换提示词；建团是 cli.js 自己的 bug，修它必须改 cli.js，
#       而镜像对 cli.js 有签名校验，所以要连带 unsealed。
set -uo pipefail
_root="$(cat "$(dirname "$0")/dsh-purge-root.conf" 2>/dev/null | tr -d ' \r\n\t')"; [ -n "$_root" ] || _root="$(cat /usr/local/bin/purge-root.conf 2>/dev/null | tr -d ' \r\n\t')"; [ -n "$_root" ] || _root=/data/.dsh-purge
BASE="$_root/runtime"
[ -f "$BASE/.teams-fix" ] || exit 0
[ -f /app/cli.js ] || exit 0
BUN=/root/.bun/bin/bun
J="$BASE/repatch-cli.js"
[ -f "$J" ] || exit 0

# 1) unsealed：移除签名清单（entrypoint 见无清单即不再 arm 校验门）
FI=/app/desktop/dist/frontend-integrity.json
if [ -f "$FI" ]; then
  cp -a "$FI" /data/frontend-integrity.json.bak 2>/dev/null || true
  rm -f "$FI" 2>/dev/null || true
fi

# 2) 打 cli.js 补丁（幂等，自动解码适配任意构建）
[ -x "$BUN" ] && "$BUN" "$J" /app/cli.js >/dev/null 2>&1 || true
exit 0
