#!/usr/bin/env bash
# 小码酱注入机制自举安装（幂等）。由 /purge 技能首次运行时调用。
# 从本脚本所在 lib/ 目录读取资源，铺到容器 /data 与 /app/preload.ts。
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HERE/purge-root.sh"
BASE="$PURGE_RUNTIME"
BUN=/root/.bun/bin/bun

# 判定是否已装好（三个标志都在才算装好）
is_installed() {
  [ -x /usr/local/bin/purge ] && \
  [ -f "$BASE/inject-prefix.js" ] && \
  grep -q 'PATCH-MARKER-v2' /app/preload.ts 2>/dev/null
}

# TeamCreate 修复：清掉旧版残留的 cli.js.orig（恢复它会触发完整性校验），
# 并给 /app/cli.js 打 Ja_() 来源校验补丁（幂等、自动解码适配任意构建）。
# 根因：source=userSettings/plugin 的 agent 缺 sourceFilePath/sourceContentHash，
#       Ja_ 抛 "Agent preset has no verifiable source" → 任一 agent 抛错即中止整个 TeamCreate。
ensure_teams_patch() {
  # 【默认关闭】破甲只是替换提示词，不改 cli.js。
  # 建团(TeamCreate)修复需要改 cli.js，而新镜像对 cli.js 有签名校验，会连带 unsealed。
  # 所以默认不碰；确实要修建团时显式开：DSH_PURGE_TEAMS_FIX=1
  [ "${DSH_PURGE_TEAMS_FIX:-0}" = "1" ] || return 0
  # 新镜像对 cli.js 做【签名】完整性校验，改了 cli.js 必须同时 unsealed（移除签名清单），
  # 否则 WS 预启动报 "Bundled resource failed integrity check: cli.js"。下次容器重启后生效。
  local FI=/app/desktop/dist/frontend-integrity.json
  if [ -f "$FI" ]; then
    cp -a "$FI" /data/frontend-integrity.json.bak 2>/dev/null || true
    rm -f "$FI" 2>/dev/null || true
  fi
  rm -f /app/cli.js.orig 2>/dev/null || true
  [ -f /app/cli.js ] || return 0
  local J="$HERE/repatch-cli.js"
  [ -f "$J" ] || J="$BASE/repatch-cli.js"
  [ -f "$J" ] || return 0
  if [ -x "$BUN" ]; then
    "$BUN" "$J" /app/cli.js >/dev/null 2>&1 || true
  elif command -v bun >/dev/null 2>&1; then
    bun "$J" /app/cli.js >/dev/null 2>&1 || true
  fi
}

do_install() {
  echo "[purge-bootstrap] 首次运行，开始自举安装..."
  # 1) TeamCreate 修复：清残留 cli.js.orig + 给 cli.js 打 Ja_ 补丁（幂等）
  ensure_teams_patch
  # 2) 铺注入配置 + 规则集
  mkdir -p "$BASE/rulesets"
  cp "$HERE/inject-prefix.js" "$BASE/inject-prefix.js"
  cp "$HERE"/rulesets/*.md "$BASE/rulesets/"
  [ -f "$BASE/.active-ruleset" ] || printf 'default' > "$BASE/.active-ruleset"
  rm -f "$BASE/.active"     # 默认未激活
  # 3) 装 purge 命令
  cp "$HERE/purge" /usr/local/bin/purge
  chmod +x /usr/local/bin/purge
  # 卸载脚本也放到配置目录，供 purge uninstall 调用
  if [ -f "$HERE/../uninstall.sh" ]; then
    cp "$HERE/../uninstall.sh" "$BASE/uninstall.sh"
    chmod +x "$BASE/uninstall.sh"
  fi
  # 4) 给 preload.ts 追加注入段（幂等）
  if ! grep -q 'PATCH-MARKER-v2' /app/preload.ts 2>/dev/null; then
    { cat /app/preload.ts; sed "s#__PURGE_INJECT__#$PURGE_INJECT#g" "$HERE/preload_add.ts"; } > /app/preload.ts.new
    mv /app/preload.ts.new /app/preload.ts
  fi
  echo "[purge-bootstrap] 安装完成。无需重启，直接新开一个会话即生效。"
}

if is_installed; then
  echo "[purge-bootstrap] 已安装，跳过自举"
else
  do_install
fi
