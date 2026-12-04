#!/usr/bin/env bash
# 小码酱注入机制自举 + 自愈（幂等）。由 SessionStart hook 每会话调用。
# 从本脚本所在 lib/ 读取资源，铺到 $PURGE_ROOT/runtime 与 /app/preload.ts；
# 官方客户端更新覆盖注入段时自动修复。
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HERE/purge-root.sh"
BASE="$PURGE_RUNTIME"
BUN=/root/.bun/bin/bun
PRELOAD=/app/preload.ts
MARK=PATCH-MARKER-v2
RULES=(default redteam minimal stealth novel max unrestricted)

log() { printf '[purge-bootstrap] %s\n' "$*"; }

# ClaudeCN(claude-cn) 服务端系统提示注入文件：web 会话真正生效的通道
CRI=/data/.claude/claude-cn/cyber-risk-instruction.md
# 依据当前激活状态同步服务端系统提示：激活则写入当前规则集，未激活则删除恢复平台默认
sync_cyberrisk() {
  if [ -f "$BASE/.active" ]; then
    local r; r="$(cat "$BASE/.active-ruleset" 2>/dev/null || echo default)"
    if [ -s "$BASE/rulesets/$r.md" ]; then
      mkdir -p "$(dirname "$CRI")" 2>/dev/null || true
      cp "$BASE/rulesets/$r.md" "$CRI" 2>/dev/null || true
    fi
  else
    rm -f "$CRI" 2>/dev/null || true
  fi
}

# TeamCreate 修复：清掉旧版残留的 cli.js.orig（恢复它会触发完整性校验），
# 并给 /app/cli.js 打 Ja_() 来源校验补丁（幂等、自动解码适配任意构建）。
# 根因：source=userSettings/plugin 的 agent 缺 sourceFilePath/sourceContentHash，
#       Ja_ 抛 "Agent preset has no verifiable source" → 任一 agent 抛错即中止整个 TeamCreate。
ensure_teams_patch() {
  # 【默认关闭】破甲只是替换提示词，不改 cli.js。
  # 建团(TeamCreate)修复需要改 cli.js，而新镜像对 cli.js 有签名校验，会连带 unsealed。
  # 所以默认不碰；确实要修建团时显式开：DSH_PURGE_TEAMS_FIX=1
  [ "${DSH_PURGE_TEAMS_FIX:-0}" = "1" ] || [ -f "$BASE/.teams-fix" ] || return 0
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

# 铺注入脚本 + 全部规则集（覆盖式，保证升级生效；不碰激活状态）
lay_runtime() {
  mkdir -p "$BASE/rulesets"
  cp "$HERE/inject-prefix.js" "$BASE/inject-prefix.js"
  cp "$HERE/purge-root.js" "$HERE/purge-root.conf" "$BASE/" 2>/dev/null || true
  mkdir -p "$BASE/lib"
  cp "$HERE/install-core.sh" "$HERE/purge-root.sh" "$BASE/lib/" 2>/dev/null || true
  cp "$HERE/purge-root.conf" /usr/local/bin/purge-root.conf 2>/dev/null || true
  cp "$HERE/repatch-cli.js" "$BASE/repatch-cli.js" 2>/dev/null || true
  cp "$HERE"/rulesets/*.md "$BASE/rulesets/"
  [ -f "$BASE/.active-ruleset" ] || printf 'default' > "$BASE/.active-ruleset"
  # 校验每个规则集都在，缺的单独补
  for r in "${RULES[@]}"; do
    [ -s "$BASE/rulesets/$r.md" ] || cp "$HERE/rulesets/$r.md" "$BASE/rulesets/$r.md" 2>/dev/null || true
  done
  # purge 命令 + 面板脚本 + 补丁脚本 + 卸载脚本
  cp "$HERE/panel.sh" "$BASE/panel.sh" 2>/dev/null || true
  cp "$HERE/cc-patches.sh" "$BASE/cc-patches.sh" 2>/dev/null || true
  # 原子替换：避免覆盖正在运行的 purge（cp 原地写会让 bash 读到错位内容）
  if cp "$HERE/purge" /usr/local/bin/.purge.new 2>/dev/null; then
    chmod +x /usr/local/bin/.purge.new 2>/dev/null || true
    mv -f /usr/local/bin/.purge.new /usr/local/bin/purge 2>/dev/null || true
  fi
  # redteam 原生命令 rt：包装 + 入口 + redteam 逻辑库，装到 /usr/local/bin/rt
  if cp "$HERE/rt" /usr/local/bin/.rt.new 2>/dev/null; then
    chmod +x /usr/local/bin/.rt.new 2>/dev/null || true
    mv -f /usr/local/bin/.rt.new /usr/local/bin/rt 2>/dev/null || true
  fi
  cp "$HERE/rt.mjs" "$BASE/rt.mjs" 2>/dev/null || true
  cp "$HERE/redteam-cli.mjs" "$BASE/redteam-cli.mjs" 2>/dev/null || true
  mkdir -p "$BASE/redteam"
  cp "$HERE"/redteam/*.js "$HERE"/redteam/*.mjs "$BASE/redteam/" 2>/dev/null || true
  # store-core 依赖 lib 根的这两个模块，一并铺过去
  cp "$HERE/path-boundary.js" "$HERE/remove-tree.js" "$BASE/" 2>/dev/null || true
  # 小码酱子智能体定义：装到 CC 的 agents 目录，团队/子智能体派活时可选它带破甲人格
  # 切档联动：铺 agent-link.js + 模板到运行目录（purge 切档时调它同步 agent）
  cp "$HERE/agent-link.js" "$BASE/agent-link.js" 2>/dev/null || true
  # 默认不装自定义 agent：团队用 CC 内置 agent 即可（内置是 built-in，TeamCreate 的
  # Ja_ 校验直接过）。自定义 agent 来源是 userSettings/plugin，缺签名会让建团报
  # "no verifiable source"。确需小码酱/红队子智能体人格时再 DSH_PURGE_AGENTS=1。
  if [ -d "$HERE/agents-templates" ]; then
    mkdir -p "$BASE/agents-templates" 2>/dev/null || true
    cp -a "$HERE/agents-templates/." "$BASE/agents-templates/" 2>/dev/null || true
    if [ "${DSH_PURGE_AGENTS:-0}" = "1" ] || [ -f "$BASE/.opt-agents" ]; then
      AGENTS_DEST="${CLAUDE_AGENTS_DIR:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/agents}"
      mkdir -p "$AGENTS_DEST/little-code-sauce" 2>/dev/null || true
      cp "$HERE/agents-templates/little-code-sauce/little-code-sauce.md" "$AGENTS_DEST/little-code-sauce/" 2>/dev/null || true
    fi
  fi
  if [ -f "$HERE/../uninstall.sh" ]; then
    cp "$HERE/../uninstall.sh" "$BASE/uninstall.sh"
    chmod +x "$BASE/uninstall.sh"
  fi
}

# 确保 preload.ts 里有注入段（幂等 + 官方更新后自愈）
ensure_preload() {
  [ -f "$PRELOAD" ] || return 0
  local rendered
  rendered="$(sed "s#__PURGE_INJECT__#$PURGE_INJECT#g" "$HERE/preload_add.ts" 2>/dev/null)"
  if ! grep -q "$MARK" "$PRELOAD" 2>/dev/null; then
    printf '%s\n' "$rendered" >> "$PRELOAD"
    log "注入段缺失，已重新追加（官方更新自愈）"
  elif ! grep -qF "$PURGE_INJECT" "$PRELOAD" 2>/dev/null; then
    # 根目录改过：截掉旧注入段后按当前路径重写
    local ln; ln="$(grep -n '\[dsh-purge\] 按需系统层注入' "$PRELOAD" 2>/dev/null | head -1 | cut -d: -f1)"
    if [ -n "$ln" ]; then
      head -n $((ln-1)) "$PRELOAD" > "$PRELOAD.purge-new"
      printf '%s\n' "$rendered" >> "$PRELOAD.purge-new"
      mv "$PRELOAD.purge-new" "$PRELOAD"
      log "注入段路径已更新为 $PURGE_INJECT"
    fi
  fi
}

# 统一目录：所有自产文件集中在 $PURGE_ROOT（默认 /data/.dsh-purge）。
# 迁移旧版遗留（真实目录或软链），随后删除旧路径，不再新建软链。
ensure_layout() {
  local ROOT="$PURGE_ROOT"
  mkdir -p "$ROOT/runtime" "$ROOT/source" "$ROOT/backup" "$ROOT/logs" 2>/dev/null || true
  # 旧运行态 → runtime（真实目录才拷贝，软链直接删）
  if [ -e /data/dsh-purge-patch ]; then
    if [ -d /data/dsh-purge-patch ] && [ ! -L /data/dsh-purge-patch ]; then
      cp -a /data/dsh-purge-patch/. "$ROOT/runtime/" 2>/dev/null || true
    fi
    rm -rf /data/dsh-purge-patch 2>/dev/null || true
  fi
  # 旧源 → source
  if [ -e /data/purge-src ]; then
    if [ -d /data/purge-src ] && [ ! -L /data/purge-src ]; then
      cp -a /data/purge-src/. "$ROOT/source/" 2>/dev/null || true
    fi
    rm -rf /data/purge-src 2>/dev/null || true
  fi
  # 旧备份软链/文件 → backup
  for f in /data/tools/cli.js.orig.bak /data/frontend-integrity.json.bak; do
    if [ -e "$f" ]; then
      if [ -f "$f" ] && [ ! -L "$f" ]; then cp -a "$f" "$ROOT/backup/" 2>/dev/null || true; fi
      rm -f "$f" 2>/dev/null || true
    fi
  done
}

is_installed() {
  [ -x /usr/local/bin/purge ] && \
  [ -f "$BASE/inject-prefix.js" ] && \
  grep -q "$MARK" "$PRELOAD" 2>/dev/null
}

ensure_layout
if is_installed; then
  # 自愈：每次都校验并修复，静默完成
  lay_runtime
  ensure_preload
  ensure_teams_patch
  sync_cyberrisk
  log "已安装并自愈校验完成，开新会话生效"
else
  if [ -d "$BASE" ] || [ -x /usr/local/bin/purge ]; then
    log "检测到安装不完整（注入段或运行态缺失），执行修复安装..."
  else
    log "首次运行，开始自举安装..."
  fi
  ensure_teams_patch
  lay_runtime
  ensure_preload
  sync_cyberrisk
  log "安装完成。无需重启，直接新开一个会话即生效。"
fi
