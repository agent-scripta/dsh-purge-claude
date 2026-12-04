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

# ── 就地定位：install.sh 被放在仓库根/版本根时，自动转到 plugins/purge/install.sh ──
if [ ! -f "$HERE/lib/setup.sh" ]; then
  _pf_v="${PURGE_VARIANT:-dsh-purge-kingcharleslzy-claude}"
  for _c in "$HERE/plugins/purge" "$HERE/$_pf_v/plugins/purge" "$HERE"/*/plugins/purge; do
    if [ -f "$_c/install.sh" ] && [ -f "$_c/lib/setup.sh" ]; then
      echo "==> 定位到插件目录: $_c"
      exec bash "$_c/install.sh" "$@"
    fi
  done
fi

# ── 自举：本脚本不在完整仓库里（或显式 --from-git）→ 先从远端拉取再装 ──
# 用法：
#   bash install.sh                                  # 需要时自动拉取
#   bash install.sh https://xx.xx/仓库.git            # 位置参数直接给仓库地址
#   bash install.sh --from-git --variant=dsh-purge-share-claude
#   bash install.sh --mirror=https://ghfast.top/     # 指定加速前缀
#   PURGE_REPO=... PURGE_MIRROR=... bash install.sh
PURGE_REPO="${PURGE_REPO:-https://github.com/agent-scripta/dsh-purge-claude.git}"
PURGE_MIRROR="${PURGE_MIRROR:-}"
PURGE_VARIANT="${PURGE_VARIANT:-dsh-purge-kingcharleslzy-claude}"
_pf_from_git=0
for _a in "$@"; do
  case "$_a" in
    --from-git|--update) _pf_from_git=1;;
    --repo=*) PURGE_REPO="${_a#--repo=}";;
    --mirror=*) PURGE_MIRROR="${_a#--mirror=}";;
    --variant=*) PURGE_VARIANT="${_a#--variant=}";;
    -*) : ;;
    *) [ -n "$_a" ] && PURGE_REPO="$_a" ;;   # 位置参数 = 仓库地址
  esac
done
_pf_full_repo() { [ -f "$HERE/lib/setup.sh" ] && [ -f "$HERE/../../.claude-plugin/marketplace.json" ]; }
_pf_usage_tail() {
  echo "   可用的写法：" >&2
  echo "     bash install.sh https://你的镜像/仓库.git      # 直接给仓库地址" >&2
  echo "     bash install.sh --mirror=https://ghfast.top/   # 用加速前缀" >&2
  echo "     PURGE_REPO=<地址> PURGE_MIRROR=<前缀> bash install.sh" >&2
}
_pf_norm() { case "$1" in */) printf '%s' "$1";; *) printf '%s/' "$1";; esac; }
if [ "${_DSH_PURGE_BOOTSTRAPPED:-0}" = "1" ]; then :
elif [ "$_pf_from_git" = "1" ] || ! _pf_full_repo; then
  _pf_root="${DSH_PURGE_ROOT:-}"
  if [ -z "$_pf_root" ] && [ -f /usr/local/bin/dsh-purge-root.conf ]; then
    _pf_root="$(tr -d ' \r\n\t' < /usr/local/bin/dsh-purge-root.conf)" || true
  fi
  if [ -z "$_pf_root" ] && [ -f /data/php/autostart.d/dsh-purge-root.conf ]; then
    _pf_root="$(tr -d ' \r\n\t' < /data/php/autostart.d/dsh-purge-root.conf)" || true
  fi
  [ -n "$_pf_root" ] || _pf_root=/data/.dsh-purge
  _pf_dst="$_pf_root/repo"
  mkdir -p "$_pf_root" 2>/dev/null || true
  if ! command -v git >/dev/null 2>&1; then
    echo "!! 未找到 git，无法从远端拉取" >&2; _pf_usage_tail; exit 1
  fi
  _pf_try() {
    if [ -d "$_pf_dst/.git" ]; then
      # 关键：把 origin 切到本次候选地址，避免用旧地址"假成功"
      git -C "$_pf_dst" remote set-url origin "$1" 2>/dev/null || true
      git -C "$_pf_dst" fetch --depth 1 origin 2>&1 | tail -2 || return 1
      git -C "$_pf_dst" reset --hard origin/HEAD 2>&1 | tail -1 || git -C "$_pf_dst" reset --hard origin/main 2>&1 | tail -1
    else
      rm -rf "$_pf_dst"
      git clone --depth 1 "$1" "$_pf_dst" 2>&1 | tail -3 || return 1
    fi
    return 0
  }
  _pf_attempt() {
    # $1=候选URL列表；成功返回0并设 _pf_used
    local u
    for u in $1; do
      echo "==> 尝试: $u"
      echo "    -> $_pf_dst"
      if _pf_try "$u"; then _pf_ok=1; _pf_used="$u"; return 0; fi
      echo "    （失败，换下一个）"
    done
    return 1
  }
  _pf_ok=0; _pf_used=""
  _pf_cands="$PURGE_REPO"
  [ -n "$PURGE_MIRROR" ] && _pf_cands="$_pf_cands $(_pf_norm "$PURGE_MIRROR")$PURGE_REPO"
  if [ "${PURGE_NO_MIRROR:-0}" != "1" ]; then
    for _m in https://ghfast.top/ https://ghproxy.net/ https://mirror.ghproxy.com/; do
      _pf_cands="$_pf_cands ${_m}$PURGE_REPO"
    done
  fi
  _pf_attempt "$_pf_cands" || true
  # 都失败：交互询问镜像地址（有终端时）
  if [ "$_pf_ok" != "1" ] && [ -t 0 ]; then
    echo "" >&2
    echo "!! 拉取失败：$PURGE_REPO" >&2
    _pf_usage_tail
    printf "   请输入可用镜像/仓库地址（直接回车放弃）：" >&2
    _pf_in=""; read -r _pf_in || true
    if [ -n "$_pf_in" ]; then
      case "$_pf_in" in
        *://*.git|*://*.git/*|*git@*) _pf_cands="$_pf_in";;
        *) _pf_cands="$(_pf_norm "$_pf_in")$PURGE_REPO";;
      esac
      echo "==> 用你给的地址重试" >&2
      _pf_attempt "$_pf_cands" || true
    fi
  fi
  if [ "$_pf_ok" != "1" ]; then
    echo "" >&2
    echo "!! 拉取失败：$PURGE_REPO" >&2
    [ -n "$_pf_root" ] && echo "   镜像也没成功（可用 PURGE_NO_MIRROR=1 关闭自动镜像）" >&2
    _pf_usage_tail
    exit 1
  fi
  echo "==> 已使用: $_pf_used"
  _pf_src="$_pf_dst/$PURGE_VARIANT/plugins/purge/install.sh"
  [ -f "$_pf_src" ] || { echo "!! 仓库里找不到版本: $PURGE_VARIANT" >&2; exit 1; }
  echo "==> 执行 $_pf_src"
  export _DSH_PURGE_BOOTSTRAPPED=1
  exec bash "$_pf_src"
fi
source "$HERE/lib/purge-root.sh"
BASE="$PURGE_RUNTIME"

# ── 预检 ────────────────────────────────────────────────
echo "==> 预检..."
_pf=0
[ -f /app/cli.js ] || { echo "!! 未找到 /app/cli.js（请在 ClaudeCN 容器内运行）" >&2; _pf=1; }
[ -x "$BUN" ]      || { echo "!! 未找到 bun: $BUN" >&2; _pf=1; }
mkdir -p "${CC_SKILLS_DIR:-/data/.claude/skills}" 2>/dev/null || true
if [ "$_pf" = "1" ]; then echo "!! 预检失败，终止" >&2; exit 1; fi
echo "    OK: cli.js 与 bun 就绪"

echo "==> 源目录: $HERE"
echo "==> marketplace 根: $REPO_ROOT"

# ── 0) 选择安装方式（数字菜单；默认回车=1 只装核心）──────────
# 非交互/自动化可用环境变量预设：DSH_PURGE_AGENTS=1  DSH_PURGE_TEAMS_FIX=1
if [ -t 0 ] && [ "${PURGE_NO_PROMPT:-0}" != "1" ] && [ -z "${DSH_PURGE_AGENTS:-}${DSH_PURGE_TEAMS_FIX:-}" ]; then
  echo ""
  echo "══════════════════════════════════════════════"
  echo " 请选择安装方式（直接输入数字；回车 = 1 只装核心破甲）："
  echo "   1) 只装核心破甲（默认）—— 档位 / 注入 / 23 技能 / 红队系统"
  echo "   2) 核心 + 自定义 agent —— 子代理套小码酱 / 红队执行角色人格"
  echo "        ⚠ 会被 CC 建团校验拒绝，团队将无法创建"
  echo "   3) 核心 + 建团修复 —— 修 TeamCreate 的 no-verifiable-source"
  echo "        ⚠ 会改 cli.js 并关闭镜像签名校验(unsealed)，需重启"
  echo "   4) 核心 + 两个都装（= 2 和 3 一起）"
  echo "══════════════════════════════════════════════"
  _sel=""; read -r -p " 输入 1-4 [回车=1]: " _sel || true
  case "${_sel:-1}" in
    2) export DSH_PURGE_AGENTS=1;;
    3) export DSH_PURGE_TEAMS_FIX=1;;
    4) export DSH_PURGE_AGENTS=1; export DSH_PURGE_TEAMS_FIX=1;;
    *) : ;;
  esac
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

# ── 3) plugin（让 / 补全自动列出 8 个命令，幂等）────────────
if [ -f "$REPO_ROOT/.claude-plugin/marketplace.json" ] && [ -x "$BUN" ]; then
  echo "==> 安装 plugin（命令补全）..."
  # marketplace 必须指向持久路径：若指向临时解压目录，删除后插件会 failed to load
  STABLE_SRC="${PURGE_SRC_DIR:-$PURGE_SOURCE}"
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
  # 清旧名（改名迁移，避免旧文件残留重复执行）
  rm -f "$AUTOSTART"/10-purge.sh "$AUTOSTART"/20-teams-fix.sh "$AUTOSTART"/purge-root.conf 2>/dev/null || true
  cat > "$AUTOSTART/10-dsh-purge.sh" <<'PURGE_HOOK_EOF'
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
PURGE_HOOK_EOF
  cat > "$AUTOSTART/20-dsh-purge-teams-fix.sh" <<'TEAMS_HOOK_EOF'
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
TEAMS_HOOK_EOF
  chmod +x "$AUTOSTART"/10-dsh-purge.sh "$AUTOSTART"/20-dsh-purge-teams-fix.sh 2>/dev/null || true
  cp "$HERE/lib/purge-root.conf" "$AUTOSTART/dsh-purge-root.conf" 2>/dev/null || true
  echo "==> 自启钩子已写入 $AUTOSTART（容器重建后自动恢复注入/CRI；建团修复默认关闭）"
fi


# ── 4) 持久化可选功能选择（供重启/自愈时 setup 与自启钩子复用）──
_B="$BASE"
if [ "${DSH_PURGE_AGENTS:-0}" = "1" ]; then mkdir -p "$_B"; touch "$_B/.opt-agents"; echo "==> 已启用：自定义 agent（注意：会破坏建团）"; fi
if [ "${DSH_PURGE_TEAMS_FIX:-0}" = "1" ]; then mkdir -p "$_B"; touch "$_B/.teams-fix"; [ -f /data/php/autostart.d/20-dsh-purge-teams-fix.sh ] && bash /data/php/autostart.d/20-dsh-purge-teams-fix.sh >/dev/null 2>&1 || true; echo "==> 已启用：建团修复（需重启容器使 unsealed 生效）"; fi


# ── 写安装记录（uninstall 依据它决定卸什么）──
mkdir -p "$PURGE_ROOT" 2>/dev/null || true
{
  echo "# dsh-purge 安装记录 — uninstall 依据此文件按实际安装卸载"
  echo "version=1.1.93-cc.1"
  echo "date=$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || echo unknown)"
  echo "variant=$(basename "${REPO_ROOT:-$HERE/../..}")"
  echo "core=1"
  echo "agents=$([ -f "$BASE/.opt-agents" ] && echo 1 || echo "${DSH_PURGE_AGENTS:-0}")"
  echo "teams_fix=$([ -f "$BASE/.teams-fix" ] && echo 1 || echo "${DSH_PURGE_TEAMS_FIX:-0}")"
  echo "tier=$(cat "$BASE/.active-ruleset" 2>/dev/null || echo default)"
} > "$PURGE_ROOT/INSTALLED"
echo "==> 安装记录已写入 $PURGE_ROOT/INSTALLED"

echo "==> 全部完成。"
echo ""
echo "──────────────── 安装摘要 ────────────────"
echo " 破甲状态   : $(cat "$BASE/.active-ruleset" 2>/dev/null || echo 未激活)"
echo " 统一目录   : $PURGE_ROOT （runtime / source / backup / logs）"
echo " 自定义agent: $([ -f "$BASE/.opt-agents" ] && echo 已装 || echo 未装)"
echo " 建团修复   : $([ -f "$BASE/.teams-fix" ] && echo 已开·需重启 || echo 关)"
echo " cli.js md5 : $(md5sum /app/cli.js 2>/dev/null | cut -d' ' -f1)"
echo " 命令       : purge（技能页）+ /purge:purge-on|off|status|panel|redteam|max|..."
echo " 常用       : /purge redteam  （或 on / max / unrestricted / off / status）"
echo " 卸载       : bash $HERE/uninstall.sh   （按安装记录自动卸载；--off 只关破甲）"
echo "──────────────────────────────────────────"
