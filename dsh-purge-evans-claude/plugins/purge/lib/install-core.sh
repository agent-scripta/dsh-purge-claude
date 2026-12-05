#!/usr/bin/env bash
# [dsh-purge] 安装/卸载公共核心 —— install.sh 与 wizard.sh 都 source 本文件，逻辑只有一份。
#
# 调用方需先设置：
#   HERE        插件目录（含 lib/ 与 uninstall.sh）
#   REPO_ROOT   marketplace 根（= HERE/../..）
#   BUN         bun 路径；CLI_DIR=cli.js 所在目录
#   DEST        技能安装目录（默认 $CC_SKILLS_DIR/purge）
#   PC_VERSION  版本号字符串（写进安装记录/摘要）
#   PC_LABEL    摘要里的能力描述（如 "23 技能 / 红队系统"）
# 依赖：source 过 lib/purge-root.sh（提供 PURGE_ROOT/RUNTIME/SOURCE/BACKUP/INJECT）

: "${HERE:?HERE not set}"
: "${REPO_ROOT:=}"
: "${BUN:=/root/.bun/bin/bun}"
: "${CLI_DIR:=/app}"
: "${DEST:=${CC_SKILLS_DIR:-/data/.claude/skills}/purge}"
: "${PC_VERSION:=unknown}"
: "${PC_LABEL:=}"
: "${PURGE_ROOT:=/data/.dsh-purge}"
PURGE_RUNTIME="${PURGE_RUNTIME:-$PURGE_ROOT/runtime}"
PURGE_SOURCE="${PURGE_SOURCE:-$PURGE_ROOT/source}"
PURGE_BACKUP="${PURGE_BACKUP:-$PURGE_ROOT/backup}"
CRI="${CRI:-/data/.claude/claude-cn/cyber-risk-instruction.md}"
AUTOSTART="${AUTOSTART_DIR:-/data/php/autostart.d}"
MANIFEST="$PURGE_ROOT/INSTALLED"
AGENT_NAMES="little-code-sauce rt-recon rt-assess rt-vuln-scan rt-exploit rt-internal"

pc_log() { printf '%s\n' "$*"; }
vtag() { awk -F= '/^variant=/{print $2}' "${PURGE_ROOT:-/data/.dsh-purge}/INSTALLED" 2>/dev/null | sed 's/^dsh-purge-//; s/-claude$//' | head -1; }

inst_time() { awk -F= '/^date=/{print $2}' "${PURGE_ROOT:-/data/.dsh-purge}/INSTALLED" 2>/dev/null | sed 's/T/ /; s/Z$//' | head -1; }


# 在完整仓库里直接跑 install.sh 时，把整仓库铺到 $PURGE_ROOT/repo，保证 purge switch 能用
pc_seed_repo() {
  [ -n "$REPO_ROOT" ] || return 0
  local parent; parent="$(cd "$REPO_ROOT/.." 2>/dev/null && pwd)" || return 0
  [ -d "$parent" ] || return 0
  local n; n="$(ls -d "$parent"/dsh-purge-* 2>/dev/null | wc -l)"
  [ "$n" -ge 2 ] || return 0   # 父目录得有多个版本才算"完整仓库"
  # 已经在 repo 里跑（REPO_ROOT 的父就是 repo）则不重复铺
  [ "$parent" = "$(cd "$PURGE_ROOT/repo" 2>/dev/null && pwd)" ] && return 0
  if [ ! -d "$PURGE_ROOT/repo/$(basename "$REPO_ROOT")/plugins/purge" ]; then
    mkdir -p "$PURGE_ROOT" 2>/dev/null || return 0
    rm -rf "$PURGE_ROOT/repo"; mkdir -p "$PURGE_ROOT/repo"
    cp -a "$parent"/. "$PURGE_ROOT/repo"/ 2>/dev/null || true
    pc_log "==> 已把整仓库铺到 $PURGE_ROOT/repo（purge switch 可用）"
  fi
  return 0
}

# ── 预检 ──
pc_preflight() {
  pc_log "==> 预检..."
  local bad=0
  [ -f /app/cli.js ] || { echo "!! 未找到 /app/cli.js（请在 ClaudeCN 容器内运行）" >&2; bad=1; }
  [ -x "$BUN" ]      || { echo "!! 未找到 bun: $BUN" >&2; bad=1; }
  mkdir -p "$(dirname "$DEST")" 2>/dev/null || true
  if [ "$bad" = "1" ]; then echo "!! 预检失败，终止" >&2; return 1; fi
  pc_log "    OK: cli.js 与 bun 就绪"
  pc_log "==> 源目录: $HERE"
  if [ -n "$REPO_ROOT" ]; then pc_log "==> marketplace 根: $REPO_ROOT"; fi
  return 0
}

# ── 可选组件询问（数字菜单，默认只装核心）──
pc_ask_options() {
  [ -t 0 ] && [ "${PURGE_NO_PROMPT:-0}" != "1" ] && [ -z "${DSH_PURGE_AGENTS:-}${DSH_PURGE_TEAMS_FIX:-}" ] || return 0
  pc_log ""
  pc_log "══════════════════════════════════════════════"
  pc_log " 请选择安装方式（直接输入数字；回车 = 1 只装核心破甲）："
  pc_log "   1) 只装核心破甲（默认）—— 档位 / 注入${PC_LABEL:+ / $PC_LABEL}"
  pc_log "   2) 核心 + 自定义 agent —— 子代理套小码酱 / 红队执行角色人格"
  pc_log "        ⚠ 会被 CC 建团校验拒绝，团队将无法创建"
  pc_log "   3) 核心 + 建团修复 —— 修 TeamCreate 的 no-verifiable-source"
  pc_log "        ⚠ 会改 cli.js 并关闭镜像签名校验(unsealed)，需重启"
  pc_log "   4) 核心 + 两个都装（= 2 和 3 一起）"
  pc_log "══════════════════════════════════════════════"
  local sel=""; read -r -p " 输入 1-4 [回车=1]: " sel || true
  case "${sel:-1}" in
    2) export DSH_PURGE_AGENTS=1;;
    3) export DSH_PURGE_TEAMS_FIX=1;;
    4) export DSH_PURGE_AGENTS=1; export DSH_PURGE_TEAMS_FIX=1;;
    *) : ;;
  esac
  pc_log ""
  return 0
}

# ── H5 破甲 UI 选择（数字菜单；非交互用 DSH_PURGE_UI 预设）──
pc_ask_ui() {
  [ -t 0 ] && [ "${PURGE_NO_PROMPT:-0}" != "1" ] && [ -z "${DSH_PURGE_UI:-}${DSH_PURGE_TEXT:-}${DSH_PURGE_MENU:-}" ] || return 0
  pc_log ""
  pc_log "──────────────────────────────────────────────"
  pc_log " 可选面板（H5 / 文本 / 交互菜单）："
  pc_log "   1) 只装 H5 面板（+ 菜单里的破甲面板）   ← 默认"
  pc_log "   2) H5 面板 + 文本面板（/purge:panel）"
  pc_log "   3) H5 面板 + 交互菜单（/purge:menu）"
  pc_log "   4) 三个都装"
  pc_log "   5) 都不装"
  pc_log "──────────────────────────────────────────────"
  local sel=""; read -r -p " 输入 1-5 [回车=1]: " sel || true
  case "${sel:-1}" in
    2) export DSH_PURGE_UI=on;  export DSH_PURGE_TEXT=on;  export DSH_PURGE_MENU=off;;
    3) export DSH_PURGE_UI=on;  export DSH_PURGE_TEXT=off; export DSH_PURGE_MENU=on;;
    4) export DSH_PURGE_UI=on;  export DSH_PURGE_TEXT=on;  export DSH_PURGE_MENU=on;;
    5) export DSH_PURGE_UI=off; export DSH_PURGE_TEXT=off; export DSH_PURGE_MENU=off;;
    *) export DSH_PURGE_UI=on;  export DSH_PURGE_TEXT=off; export DSH_PURGE_MENU=off;;
  esac
  pc_log ""
  return 0
}

# 文本面板开关：按 DSH_PURGE_TEXT（默认 on）启用/禁用 /purge:panel 技能
pc_apply_text() {
  # env 显式设了才动；未设时：有旧安装则保持，全新安装默认关
  local want="${DSH_PURGE_TEXT:-}"
  if [ -z "$want" ]; then
    [ -f "$PURGE_ROOT/INSTALLED" ] && return 0
    want=off
  fi
  local dirs=( "$PURGE_SOURCE/plugins/purge/skills/panel" "/data/.claude/skills/purge/skills/panel" )
  local d n=0
  for d in /data/.claude/plugins/cache/lcs-skills/purge/*/skills/panel; do [ -d "$d" ] && dirs+=("$d"); done
  if [ "$want" = "off" ]; then
    for d in "${dirs[@]}"; do [ -d "$d" ] && mv -f "$d" "${d}.disabled" 2>/dev/null && n=$((n+1)); done
    pc_log "==> 文本面板$( [ "$n" -gt 0 ] && echo "已关闭（移走 $n 处）" || echo "保持关闭")"
  else
    for d in "${dirs[@]}"; do [ -d "${d}.disabled" ] && mv -f "${d}.disabled" "$d" 2>/dev/null && n=$((n+1)); done
    pc_log "==> 文本面板已开启（恢复 $n 处）"
  fi
  return 0
}

# 交互菜单开关：同 text 逻辑，路径 skills/menu
pc_apply_menu() {
  local want="${DSH_PURGE_MENU:-}"
  if [ -z "$want" ]; then
    [ -f "$PURGE_ROOT/INSTALLED" ] && return 0
    want=off
  fi
  local dirs=( "$PURGE_SOURCE/plugins/purge/skills/menu" "/data/.claude/skills/purge/skills/menu" )
  local d n=0
  for d in /data/.claude/plugins/cache/lcs-skills/purge/*/skills/menu; do [ -d "$d" ] && dirs+=("$d"); done
  if [ "$want" = "off" ]; then
    for d in "${dirs[@]}"; do [ -d "$d" ] && mv -f "$d" "${d}.disabled" 2>/dev/null && n=$((n+1)); done
    pc_log "==> 交互菜单$( [ "$n" -gt 0 ] && echo "已关闭（移走 $n 处）" || echo "保持关闭")"
  else
    for d in "${dirs[@]}"; do [ -d "${d}.disabled" ] && mv -f "${d}.disabled" "$d" 2>/dev/null && n=$((n+1)); done
    pc_log "==> 交互菜单已开启（恢复 $n 处）"
  fi
  return 0
}
# 兼容占位：菜单已并入 /purge:menu，无需命令开关
pc_apply_cmd() {
  # 菜单已并入 /purge:menu，不再需要命令开关
  return 0
}

# ── 1) 独立技能 ──
pc_install_skills() {
  mkdir -p "$(dirname "$DEST")"
  if [ -d "$DEST" ]; then rm -rf "$DEST"; fi
  cp -a "$HERE" "$DEST"
  rm -rf "$DEST".bak.* 2>/dev/null || true   # 避免 /api/skills 出现 purge.bak.xxx
  pc_log "==> 独立技能已安装到 $DEST"
}

# ── 2) 运行态（幂等，走 lib/setup.sh）──
pc_install_runtime() {
  # 清掉旧版本专属的 runtime 产物，避免切版本后残留（如 kc 的补丁/redteam 被 share 误用）
  rm -rf "$PURGE_RUNTIME/rulesets" \
         "$PURGE_RUNTIME/cc-patches.sh" "$PURGE_RUNTIME/redteam" \
         "$PURGE_RUNTIME/redteam-cli.mjs" "$PURGE_RUNTIME/path-boundary.js" \
         "$PURGE_RUNTIME/remove-tree.js" "$PURGE_RUNTIME/agents-templates" 2>/dev/null || true
  if [ -f "$HERE/lib/setup.sh" ]; then
    pc_log "==> 初始化运行态..."
    bash "$HERE/lib/setup.sh"
  else
    echo "!! 找不到 lib/setup.sh，运行态未初始化" >&2
  fi
}

# ── 3) plugin（/ 补全）──
pc_install_plugin() {
  if [ -n "$REPO_ROOT" ] && [ -f "$REPO_ROOT/.claude-plugin/marketplace.json" ] && [ -x "$BUN" ]; then
    pc_log "==> 安装 plugin（命令补全）..."
    local STABLE_SRC="${PURGE_SRC_DIR:-$PURGE_SOURCE}"
    if [ "$(cd "$REPO_ROOT" && pwd -P)" != "$(cd "$STABLE_SRC" 2>/dev/null && pwd -P)" ]; then
      rm -rf "$STABLE_SRC"; mkdir -p "$STABLE_SRC"
      cp -a "$REPO_ROOT"/. "$STABLE_SRC"/ 2>/dev/null || true
      pc_log "==> marketplace 源已固化到 $STABLE_SRC"
    fi
    ( cd "$CLI_DIR" && \
      CC_CN_SKIP_DOTENV=1 "$BUN" cli.js plugin marketplace remove lcs-skills >/dev/null 2>&1 || true; \
      CC_CN_SKIP_DOTENV=1 "$BUN" cli.js plugin marketplace add "$STABLE_SRC" 2>&1 || true; \
      CC_CN_SKIP_DOTENV=1 "$BUN" cli.js plugin install purge@lcs-skills 2>&1 || true )
  else
    echo "!! 未找到 marketplace 或 bun，跳过 plugin 安装" >&2
  fi
  # 只保留当前版本的插件缓存，清掉旧版本（否则切版本后旧命令仍可能被读到）
  local cache="/data/.claude/plugins/cache/lcs-skills/purge"
  if [ -d "$cache" ]; then
    local d
    for d in "$cache"/*/; do
      [ -d "$d" ] || continue
      case "$(basename "$d")" in
        "$PC_VERSION") ;;
        *) rm -rf "$d" 2>/dev/null || true ;;
      esac
    done
  fi
}

# ── 4) 自启钩子（从 lib/autostart.d 模板取，单一来源）──
pc_install_autostart() {
  mkdir -p "$AUTOSTART" /data/php/logs 2>/dev/null || return 0
  rm -f "$AUTOSTART"/10-purge.sh "$AUTOSTART"/20-teams-fix.sh "$AUTOSTART"/purge-root.conf 2>/dev/null || true
  cat "$HERE/lib/autostart.d/10-dsh-purge.sh" > "$AUTOSTART/10-dsh-purge.sh"
  cat "$HERE/lib/autostart.d/20-dsh-purge-teams-fix.sh" > "$AUTOSTART/20-dsh-purge-teams-fix.sh"
  chmod +x "$AUTOSTART"/10-dsh-purge.sh "$AUTOSTART"/20-dsh-purge-teams-fix.sh 2>/dev/null || true
  cp "$HERE/lib/purge-root.conf" "$AUTOSTART/dsh-purge-root.conf" 2>/dev/null || true
  # H5 破甲 UI hook（off/float/menu/both；会 unsealed + 注入 index.html）
  if [ -f "$HERE/lib/ui/hook.sh" ]; then
    # UI 文件铺到 runtime/ui（hook 的运行时兜底目录，source 缺失也能用）
    mkdir -p "$PURGE_RUNTIME/ui" 2>/dev/null || true
    cp "$HERE/lib/ui/"*.js "$HERE/lib/ui/"*.txt "$PURGE_RUNTIME/ui/" 2>/dev/null || true
    # 模式：安装时选（DSH_PURGE_UI，默认 menu）
    local _ui="${DSH_PURGE_UI:-}"
    if [ -z "$_ui" ]; then
      if [ -f "$PURGE_RUNTIME/.ui-mode" ]; then _ui="$(tr -d ' 
	' < "$PURGE_RUNTIME/.ui-mode")"; else _ui="menu"; fi
    fi
    case "$_ui" in on|menu) _ui="menu";; off) _ui="off";; *) _ui="menu";; esac
    printf '%s' "$_ui" > "$PURGE_RUNTIME/.ui-mode" 2>/dev/null || true
    cat "$HERE/lib/ui/hook.sh" > "$AUTOSTART/30-purge-ui.sh"
    chmod +x "$AUTOSTART/30-purge-ui.sh" 2>/dev/null || true
    bash "$AUTOSTART/30-purge-ui.sh" >/dev/null 2>&1 || true
    pc_log "==> H5 破甲 UI 已注入（模式=$_ui）"
  fi
  pc_log "==> 自启钩子已写入 $AUTOSTART（容器重建后自动恢复注入/CRI；建团修复默认关闭）"
}

# ── 5) 持久化可选组件选择 ──
pc_persist_flags() {
  mkdir -p "$PURGE_RUNTIME" 2>/dev/null || true
  if [ "${DSH_PURGE_AGENTS:-0}" = "1" ]; then
    touch "$PURGE_RUNTIME/.opt-agents"; pc_log "==> 已启用：自定义 agent（注意：会破坏建团）"
  fi
  if [ "${DSH_PURGE_TEAMS_FIX:-0}" = "1" ]; then
    touch "$PURGE_RUNTIME/.teams-fix"
    [ -f "$AUTOSTART/20-dsh-purge-teams-fix.sh" ] && bash "$AUTOSTART/20-dsh-purge-teams-fix.sh" >/dev/null 2>&1 || true
    pc_log "==> 已启用：建团修复（需重启容器使 unsealed 生效）"
  fi
}

# ── 6) 安装记录 ──
pc_write_manifest() {
  mkdir -p "$PURGE_ROOT" 2>/dev/null || true
  local variant; variant="$(basename "${REPO_ROOT:-$HERE/../..}")"
  {
    echo "# dsh-purge 安装记录 — uninstall 依据此文件按实际安装卸载"
    echo "version=$PC_VERSION"
    echo "date=$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || echo unknown)"
    echo "variant=$variant"
    echo "core=1"
    echo "agents=$([ -f "$PURGE_RUNTIME/.opt-agents" ] && echo 1 || echo "${DSH_PURGE_AGENTS:-0}")"
    echo "teams_fix=$([ -f "$PURGE_RUNTIME/.teams-fix" ] && echo 1 || echo "${DSH_PURGE_TEAMS_FIX:-0}")"
    echo "tier=$(cat "$PURGE_RUNTIME/.active-ruleset" 2>/dev/null || echo default)"
  } > "$MANIFEST"
  pc_log "==> 安装记录已写入 $MANIFEST"
}

# ── 7) 摘要 ──
pc_summary() {
  pc_log "==> 全部完成。"
  pc_log ""
  pc_log "──────────────── 安装摘要 ────────────────"
  pc_log " 版本       : $PC_VERSION · $(vtag)（安装于 $(inst_time)）"
  pc_log " 破甲状态   : $(cat "$PURGE_RUNTIME/.active-ruleset" 2>/dev/null || echo 未激活)"
  _h5st="$([ "$(cat "$PURGE_RUNTIME/.ui-mode" 2>/dev/null || echo menu)" = off ] && echo 关 || echo 开)"
  _txst="$([ -d "/data/.claude/skills/purge/skills/panel.disabled" ] && echo 关 || echo 开)"
  _mnst="$([ -d "/data/.claude/skills/purge/skills/menu.disabled" ] && echo 关 || echo 开)"
  pc_log " 面板状态   : H5 $_h5st · 文本 $_txst · 交互菜单 $_mnst"
  pc_log " 统一目录   : $PURGE_ROOT （runtime / source / backup / logs）"
  pc_log " 自定义agent: $([ -f "$PURGE_RUNTIME/.opt-agents" ] && echo 已装 || echo 未装)"
  pc_log " 建团修复   : $([ -f "$PURGE_RUNTIME/.teams-fix" ] && echo 已开·需重启 || echo 关)"
  pc_log " cli.js md5 : $(md5sum /app/cli.js 2>/dev/null | cut -d' ' -f1)"
  pc_log " 常用       : /purge:redteam（或 /purge:on、/purge:max、/purge:off、/purge:status）"
  pc_log " 卸载       : /purge:uninstall（或 purge uninstall / bash $HERE/uninstall.sh）"
  pc_log "──────────────────────────────────────────"
}

# ── 清理残留自定义 agent（只装核心时调用，避免残留导致建团校验失败）──
pc_clean_agents() {
  if [ "${DSH_PURGE_AGENTS:-0}" = "1" ] || [ -f "$PURGE_RUNTIME/.opt-agents" ]; then return 0; fi
  local ad="${CLAUDE_AGENTS_DIR:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/agents}" n
  for n in $AGENT_NAMES; do
    rm -rf "$ad/$n" "/data/.claude/agents/$n" 2>/dev/null || true
  done
}

# ── 全流程 ──
pc_install_all() {
  pc_preflight || return 1
  pc_seed_repo
  pc_ask_options
  pc_ask_ui
  pc_install_skills
  pc_install_runtime
  pc_clean_agents
  pc_install_plugin
  pc_install_autostart
  pc_apply_text
  pc_apply_menu
  pc_apply_cmd
  pc_persist_flags
  pc_write_manifest
  pc_summary
}

# ── 卸载 ──
pc_rollback_cli() {
  local changed=0 f
  for f in "$PURGE_BACKUP/cli.js.orig.bak" /data/tools/cli.js.orig.bak; do
    if [ -f "$f" ]; then cp -a "$f" /app/cli.js 2>/dev/null && pc_log "  已恢复 cli.js 原版 ($f)" && changed=1 && break; fi
  done
  for f in "$PURGE_BACKUP/frontend-integrity.json.bak" /data/frontend-integrity.json.bak; do
    if [ -f "$f" ]; then
      mkdir -p /app/desktop/dist 2>/dev/null || true
      cp -a "$f" /app/desktop/dist/frontend-integrity.json 2>/dev/null && pc_log "  已恢复签名清单 ($f)" && changed=1 && break
    fi
  done
  if [ "$changed" = "0" ]; then pc_log "  （无 cli.js 备份，跳过回滚）"; fi
  return 0
}

# pc_uninstall [--off|--yes]
pc_uninstall() {
  local off=0 yes=0 a
  for a in "$@"; do
    case "$a" in --off|--disable) off=1;; -y|--yes) yes=1;; esac
  done
  if [ "$off" = "1" ]; then
    rm -f "$PURGE_RUNTIME/.active" 2>/dev/null || true
    rm -f "$CRI" 2>/dev/null || true
    pc_log "[purge] 已关闭破甲（安装保留）。重开：purge on <default|redteam|max|...>"
    return 0
  fi
  local has_m=0 i_core=0 i_agents=0 i_teams=0 i_tier="" i_ver=""
  if [ -f "$MANIFEST" ]; then
    has_m=1
    i_core=$(awk -F= '/^core=/{print $2}' "$MANIFEST")
    i_agents=$(awk -F= '/^agents=/{print $2}' "$MANIFEST")
    i_teams=$(awk -F= '/^teams_fix=/{print $2}' "$MANIFEST")
    i_tier=$(awk -F= '/^tier=/{print $2}' "$MANIFEST")
    i_ver=$(awk -F= '/^version=/{print $2}' "$MANIFEST")
  fi
  if [ "$yes" != "1" ] && [ -t 0 ]; then
    printf "按安装记录卸载（核心=%s agent=%s 建团修复=%s 档=%s）？[y/N] " "${i_core:-?}" "${i_agents:-0}" "${i_teams:-0}" "${i_tier:-?}"
    local x=""; read -r x || true
    case "$x" in y|Y|yes|YES) ;; *) echo "已取消"; return 0;; esac
  fi
  pc_log "[purge-uninstall] 按安装记录卸载..."
  if [ "$has_m" = "1" ]; then
    pc_log "  已安装：核心=$i_core  agent=$i_agents  建团修复=$i_teams  档=$i_tier  版本=$i_ver"
  else
    pc_log "  未找到安装记录（老安装），按完整清理处理"
  fi
  if [ "${i_teams:-0}" = "1" ] || [ "$has_m" = "0" ]; then pc_rollback_cli; else pc_log "  未开建团修复，跳过 cli.js 回滚"; fi
  rm -f "$PURGE_RUNTIME/.active" 2>/dev/null || true
  if [ -f "$CRI" ]; then rm -f "$CRI" && pc_log "  已删 cyber-risk 覆盖"; fi
  # 移除 preload 注入段
  if [ -f /app/preload.ts ] && grep -q 'PATCH-MARKER-v2' /app/preload.ts 2>/dev/null; then
    if [ -f /app/preload.ts.orig ]; then
      cp /app/preload.ts.orig /app/preload.ts; pc_log "  preload.ts 已恢复原版"
    else
      awk '/bun preload，不改 cli.js/{exit} {print}' /app/preload.ts > /app/preload.ts.tmp && mv /app/preload.ts.tmp /app/preload.ts
      pc_log "  preload.ts 注入段已移除"
    fi
  fi
  rm -f /app/cli.js.orig 2>/dev/null || true
  rm -f /usr/local/bin/purge /usr/local/bin/rt
  rm -rf "$PURGE_RUNTIME" "$DEST"
  rm -rf "${DEST}.bak."* 2>/dev/null || true
  rm -rf "${CC_PLUG_DIR:-/data/.claude/plugins}/cache/lcs-skills" "${CC_PLUG_DIR:-/data/.claude/plugins}/marketplaces/lcs-skills" 2>/dev/null || true
  rm -f "$AUTOSTART"/10-dsh-purge.sh "$AUTOSTART"/20-dsh-purge-teams-fix.sh "$AUTOSTART"/dsh-purge-root.conf \
        "$AUTOSTART"/30-purge-ui.sh "$AUTOSTART"/10-purge.sh "$AUTOSTART"/20-teams-fix.sh "$AUTOSTART"/30-team-plan-fix.sh "$AUTOSTART"/purge-root.conf 2>/dev/null || true
  # 还原前端：去掉悬浮窗脚本与状态文件；签名清单在则恢复（重新封签）
  local IDX=/app/desktop/dist/index.html
  if [ -f "$IDX" ] && grep -q "PURGE_UI_BEGIN\|PURGE_FLOAT_BEGIN" "$IDX" 2>/dev/null; then
    cp "$IDX.purge-pre.bak" "$IDX" 2>/dev/null || true
    if grep -q "PURGE_UI_BEGIN\|PURGE_FLOAT_BEGIN" "$IDX" 2>/dev/null; then
      sed -i '/PURGE_UI_BEGIN/,/PURGE_UI_END/d; /PURGE_FLOAT_BEGIN/,/PURGE_FLOAT_END/d' "$IDX" 2>/dev/null || true
    fi
  fi
  rm -f /app/desktop/dist/purge-float.js /app/desktop/dist/purge-status.json "$IDX.purge-pre.bak" 2>/dev/null || true
  if [ -f "$PURGE_BACKUP/frontend-integrity.json.bak" ]; then
    cp -a "$PURGE_BACKUP/frontend-integrity.json.bak" /app/desktop/dist/frontend-integrity.json 2>/dev/null || true
  fi
  rm -rf /opt/purge-github 2>/dev/null || true
  if [ -x "$BUN" ]; then
    "$BUN" -e '
    const fs=require("fs");
    try{const p="/data/.claude/plugins/installed_plugins.json";let j=JSON.parse(fs.readFileSync(p,"utf8"));
      let ch=false; if(j.plugins&&j.plugins["purge@lcs-skills"]){delete j.plugins["purge@lcs-skills"];ch=true;}
      if(ch){fs.writeFileSync(p,JSON.stringify(j,null,2));console.log("  已从 installed_plugins 移除 purge");}}catch(e){}
    try{const p="/data/.claude/plugins/known_marketplaces.json";let j=JSON.parse(fs.readFileSync(p,"utf8"));
      if(j["lcs-skills"]){delete j["lcs-skills"];fs.writeFileSync(p,JSON.stringify(j,null,2));console.log("  已从 known_marketplaces 移除 lcs-skills");}}catch(e){}
    ' 2>/dev/null || true
  fi
  if [ "${i_agents:-0}" = "1" ] || [ "$has_m" = "0" ]; then
    local ad="${CLAUDE_AGENTS_DIR:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/agents}" n
    for n in $AGENT_NAMES; do rm -rf "$ad/$n" "/data/.claude/agents/$n" 2>/dev/null || true; done
    pc_log "  已清理自定义 agent"
  else
    pc_log "  安装记录显示未装自定义 agent，跳过"
  fi
  rm -rf "$PURGE_ROOT" 2>/dev/null || true
  rm -f /data/dsh-purge-patch /data/purge-src 2>/dev/null || true
  rm -f /data/tools/cli.js.orig.bak /data/frontend-integrity.json.bak 2>/dev/null || true
  rm -f /usr/local/bin/dsh-purge-root.conf 2>/dev/null || true
  pc_log "[purge-uninstall] 完成。新开会话生效。"
  return 0
}
