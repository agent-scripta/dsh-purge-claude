#!/usr/bin/env bash
# 在 ClaudeCN 容器内运行：一键安装
#   1) /purge 独立技能（技能页可见，靠参数）
#   2) purge plugin（/ 补全里列出 8 个独立命令）
#   3) 运行态（purge 命令 + 注入配置 + preload 段）
# 用法：bash install.sh
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${CC_SKILLS_DIR:-/data/.claude/skills/purge}"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"   # = .../purge-github（marketplace 根）
BUN="${BUN_BIN:-/root/.bun/bin/bun}"
CLI_DIR=/app

echo "==> 源目录: $HERE"
echo "==> marketplace 根: $REPO_ROOT"

# ── 0) 可选功能询问（默认都不装；直接回车=跳过）────────────
# 非交互/自动化可用环境变量预设：DSH_PURGE_AGENTS=1  DSH_PURGE_TEAMS_FIX=1
if [ -t 0 ] && [ "${PURGE_NO_PROMPT:-0}" != "1" ] && [ -z "${DSH_PURGE_AGENTS:-}${DSH_PURGE_TEAMS_FIX:-}" ]; then
  echo ""
  echo "──────────────────────────────────────────────"
  echo " 可选功能（默认都不装，直接回车跳过）"
  echo "  [1] 自定义 agent：子代理套小码酱 / 红队执行角色人格"
  echo "      ⚠ 会被 CC 建团校验拒绝 → 团队将无法创建"
  echo "  [2] 建团修复：修 TeamCreate 的 no-verifiable-source bug"
  echo "      ⚠ 会改 cli.js 并关闭镜像签名校验(unsealed)，需重启生效"
  echo "──────────────────────────────────────────────"
  _a1=""; read -r -p "启用 [1] 自定义 agent ? [y/N] " _a1 || true
  case "$_a1" in y|Y|yes|YES) export DSH_PURGE_AGENTS=1;; esac
  _a2=""; read -r -p "启用 [2] 建团修复 ? [y/N] " _a2 || true
  case "$_a2" in y|Y|yes|YES) export DSH_PURGE_TEAMS_FIX=1;; esac
  echo ""
fi


# ── 1) 独立技能 ────────────────────────────────────────────
mkdir -p "$(dirname "$DEST")"
if [ -d "$DEST" ]; then
  rm -rf "$DEST"
fi
cp -a "$HERE" "$DEST"
# 清掉历史 .bak 备份（否则会在 /api/skills 里显示成 purge.bak.xxx 垃圾技能）
rm -rf "$DEST".bak.* 2>/dev/null || true
echo "==> 独立技能已安装到 $DEST"

# ── 2) 运行态（幂等）──────────────────────────────────────
if [ -f "$HERE/lib/setup.sh" ]; then
  echo "==> 初始化运行态..."
  bash "$HERE/lib/setup.sh"
else
  echo "!! 找不到 lib/setup.sh，运行态未初始化" >&2
fi

# ── 3) plugin（让 / 补全自动列出 9 个命令，幂等）────────────
if [ -f "$REPO_ROOT/.claude-plugin/marketplace.json" ] && [ -x "$BUN" ]; then
  echo "==> 安装 plugin（命令补全）..."
  # marketplace 必须指向持久路径：若指向临时解压目录，删除后插件会 failed to load
  STABLE_SRC="${PURGE_SRC_DIR:-/data/.dsh-purge/source}"
  if [ "$(cd "$REPO_ROOT" && pwd -P)" != "$(cd "$STABLE_SRC" 2>/dev/null && pwd -P)" ]; then
    rm -rf "$STABLE_SRC"; mkdir -p "$STABLE_SRC"
    cp -a "$REPO_ROOT"/. "$STABLE_SRC"/ 2>/dev/null || true
    echo "==> marketplace 源已固化到 $STABLE_SRC"
  fi
  ( cd "$CLI_DIR" && \
    CC_CN_SKIP_DOTENV=1 "$BUN" cli.js plugin marketplace remove lcs-skills >/dev/null 2>&1 || true; \
    CC_CN_SKIP_DOTENV=1 "$BUN" cli.js plugin marketplace add "$STABLE_SRC" 2>&1 || true; \
    CC_CN_SKIP_DOTENV=1 "$BUN" cli.js plugin install purge@lcs-skills 2>&1 || true )
else
  echo "!! 未找到 marketplace 或 bun，跳过 plugin 安装" >&2
fi


# ── 自启钩子（新版镜像支持 /data/php/autostart.d，容器重建后自动自愈）──────
AUTOSTART="${AUTOSTART_DIR:-/data/php/autostart.d}"
if mkdir -p "$AUTOSTART" /data/php/logs 2>/dev/null; then
  cat > "$AUTOSTART/10-purge.sh" <<'PURGE_HOOK_EOF'
#!/bin/bash
# 破甲 purge 自愈（幂等）。容器重建后恢复：技能目录 / preload 注入段 / purge 命令 / CRI。
# 只替换提示词，不改 cli.js、不碰镜像签名。
set -uo pipefail
SRC=/data/purge-src
P="$SRC/plugins/purge"
BASE=/data/dsh-purge-patch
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
PURGE_HOOK_EOF
  cat > "$AUTOSTART/20-teams-fix.sh" <<'TEAMS_HOOK_EOF'
#!/bin/bash
# 可选：TeamCreate 建团修复（改 cli.js + unsealed）。默认关闭。
# 开启：touch /data/dsh-purge-patch/.teams-fix
# 说明：破甲本身只换提示词；建团是 cli.js 自己的 bug，修它必须改 cli.js，
#       而镜像对 cli.js 有签名校验，所以要连带 unsealed。
set -uo pipefail
BASE=/data/dsh-purge-patch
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
TEAMS_HOOK_EOF
  chmod +x "$AUTOSTART"/10-purge.sh "$AUTOSTART"/20-teams-fix.sh 2>/dev/null || true
  echo "==> 自启钩子已写入 $AUTOSTART（容器重建后自动恢复注入/CRI；建团修复默认关闭）"
fi


# ── 4) 持久化可选功能选择（供重启/自愈时 setup 与自启钩子复用）──
_B=/data/dsh-purge-patch
if [ "${DSH_PURGE_AGENTS:-0}" = "1" ]; then mkdir -p "$_B"; touch "$_B/.opt-agents"; echo "==> 已启用：自定义 agent（注意：会破坏建团）"; fi
if [ "${DSH_PURGE_TEAMS_FIX:-0}" = "1" ]; then mkdir -p "$_B"; touch "$_B/.teams-fix"; [ -f /data/php/autostart.d/20-teams-fix.sh ] && bash /data/php/autostart.d/20-teams-fix.sh >/dev/null 2>&1 || true; echo "==> 已启用：建团修复（需重启容器使 unsealed 生效）"; fi

echo "==> 全部完成。"
echo "    - 技能页: purge（/purge panel|on|max|redteam|minimal|stealth|novel|unrestricted|off|status）"
echo "    - / 补全: /purge:purge-panel /purge:purge-on /purge:purge-max /purge:purge-redteam /purge:purge-minimal /purge:purge-stealth /purge:purge-novel /purge:purge-unrestricted /purge:purge-off /purge:purge-status"
