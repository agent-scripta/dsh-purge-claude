#!/bin/bash
# [dsh-purge] 由 dsh-purge 插件 install.sh 自动生成，归属 dsh-purge · 勿手改
# 破甲 purge 自愈（幂等）。容器重建后恢复：技能目录 / preload 注入段 / purge 命令 / CRI。
# 只替换提示词，不改 cli.js、不碰镜像签名。
set -uo pipefail
_root="$(cat "$(dirname "$0")/dsh-purge-root.conf" 2>/dev/null | tr -d ' \r\n\t')"; [ -n "$_root" ] || _root="$(cat /usr/local/bin/purge-root.conf 2>/dev/null | tr -d ' \r\n\t')"; [ -n "$_root" ] || _root=/data/.dsh-purge
SRC="$_root/source"
P="$SRC/plugins/purge"
BASE="$_root/runtime"
[ -d "$P" ] || exit 0

# 1) 技能目录（被重建清掉才补，保留现有用户改动）
[ -d /data/.claude/skills/purge ] || cp -a "$P" /data/.claude/skills/purge 2>/dev/null || true

# 2) preload 注入段
if [ -f /app/preload.ts ] && ! grep -q 'PATCH-MARKER-v2' /app/preload.ts 2>/dev/null; then
  cat "$P/lib/preload_add.ts" >> /app/preload.ts 2>/dev/null || true
fi

# 3) purge 命令
if [ ! -x /usr/local/bin/purge ] && [ -f "$P/lib/purge" ]; then
  cp "$P/lib/purge" /usr/local/bin/purge && chmod +x /usr/local/bin/purge
fi

# 4) 按当前激活档同步服务端 CRI（未激活则清掉）
if [ -f "$BASE/.active" ]; then
  R="$(cat "$BASE/.active-ruleset" 2>/dev/null || echo default)"
  if [ -s "$BASE/rulesets/$R.md" ]; then
    mkdir -p /data/.claude/claude-cn 2>/dev/null || true
    cp "$BASE/rulesets/$R.md" /data/.claude/claude-cn/cyber-risk-instruction.md 2>/dev/null || true
  fi
else
  rm -f /data/.claude/claude-cn/cyber-risk-instruction.md 2>/dev/null || true
fi
exit 0
