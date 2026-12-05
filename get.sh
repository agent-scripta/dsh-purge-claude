#!/usr/bin/env bash
# dsh-purge(CC 适配版) 一键安装/更新引导脚本
# 用法：
#   bash get.sh                                   # 默认装 kingcharleslzy 版
#   bash get.sh --variant=dsh-purge-share-claude
#   bash get.sh https://你的镜像/仓库.git --from-git
#   bash get.sh --mirror=https://ghfast.top/
#   bash get.sh               # 默认：拉完进交互向导（选版本/卸载）
#   bash get.sh --no          # 非交互：直接装默认版本
#   bash get.sh --no --with-agents       # 额外装自定义 agent（会破坏建团）
#   bash get.sh --no --with-teams-fix    # 额外开建团修复（改 cli.js）
#   curl -fsSL <raw 地址>/get.sh | bash
set -uo pipefail

REPO="${PURGE_REPO:-https://github.com/agent-scripta/dsh-purge-claude.git}"
MIRROR="${PURGE_MIRROR:-}"
VARIANT="${PURGE_VARIANT:-dsh-purge-kingcharleslzy-claude}"
ROOT="${DSH_PURGE_ROOT:-/data/.dsh-purge}"
FROM_GIT=0
INTERACTIVE=1
WITH_AGENTS=0
WITH_TEAMS_FIX=0

for a in "$@"; do
  case "$a" in
    --from-git|--update) FROM_GIT=1;;
    --repo=*)    REPO="${a#--repo=}";;
    --mirror=*)  MIRROR="${a#--mirror=}";;
    --variant=*) VARIANT="${a#--variant=}";;
    --root=*)    ROOT="${a#--root=}";;
    -i|--interactive|--wizard) INTERACTIVE=1;;
    --no|--no-interactive|--non-interactive|-y|--yes) INTERACTIVE=0;;
    --with-agents) WITH_AGENTS=1;;
    --with-teams-fix) WITH_TEAMS_FIX=1;;
    -h|--help)   sed -n '2,9p' "$0"; exit 0;;
    -*) : ;;
    *) [ -n "$a" ] && REPO="$a" ;;
  esac
done

DST="$ROOT/repo"
# ── 显示：颜色与符号（非终端或 NO_COLOR 时自动关闭）──
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_RST=$'\033[0m'; C_B=$'\033[1m'; C_DIM=$'\033[2m'
  C_CY=$'\033[36m'; C_GR=$'\033[32m'; C_YL=$'\033[33m'; C_RD=$'\033[31m'; C_MG=$'\033[35m'
else
  C_RST=""; C_B=""; C_DIM=""; C_CY=""; C_GR=""; C_YL=""; C_RD=""; C_MG=""
fi
ok()   { printf '    %s✓%s %s\n' "$C_GR" "$C_RST" "$*"; }
warn() { printf '    %s!%s %s\n' "$C_YL" "$C_RST" "$*"; }
bad()  { printf '    %s✗%s %s\n' "$C_RD" "$C_RST" "$*" >&2; }
step() { printf '\n  %s▸ %s%s\n' "$C_CY" "$*" "$C_RST"; }
hr()   { printf '%s──────────────────────────────────────────────%s\n' "$C_DIM" "$C_RST"; }

norm() { case "$1" in */) printf '%s' "$1";; *) printf '%s/' "$1";; esac; }

printf '\n%s╭────────────────────────────────────────────╮%s\n' "$C_MG" "$C_RST"
printf '%s│%s  %s%s🐟 dsh-purge%s · Claude Code 适配版\n' "$C_MG" "$C_RST" "$C_B" "$C_RST" ""
printf '%s│%s  %s一键安装 / 更新%s\n' "$C_MG" "$C_RST" "$C_DIM" "$C_RST"
printf '%s╰────────────────────────────────────────────╯%s\n\n' "$C_MG" "$C_RST"
printf '  %s仓库%s  %s\n' "$C_DIM" "$C_RST" "$REPO"
printf '  %s版本%s  %s\n' "$C_DIM" "$C_RST" "$VARIANT"
printf '  %s目录%s  %s\n' "$C_DIM" "$C_RST" "$DST"

if ! command -v git >/dev/null 2>&1; then
  echo "!! 需要 git，请先安装：apt-get update && apt-get install -y git" >&2
  exit 1
fi
mkdir -p "$ROOT" 2>/dev/null || true

step "拉取代码"
CANDS="$REPO"
[ -n "$MIRROR" ] && CANDS="$CANDS $(norm "$MIRROR")$REPO"
[ "${PURGE_NO_MIRROR:-0}" = "1" ] || CANDS="$CANDS https://ghfast.top/$REPO https://ghproxy.net/$REPO"

try() {
  if [ -d "$DST/.git" ]; then
    git -C "$DST" remote set-url origin "$1" 2>/dev/null || true
    git -C "$DST" fetch --depth 1 origin 2>&1 | tail -2 || return 1
    git -C "$DST" reset --hard origin/HEAD 2>&1 | tail -1 || git -C "$DST" reset --hard origin/main 2>&1 | tail -1
    git -C "$DST" clean -fd 2>&1 | tail -2 || true
  else
    rm -rf "$DST"
    git clone --depth 1 "$1" "$DST" 2>&1 | tail -3 || return 1
  fi
  return 0
}

OK=0; USED=""
for u in $CANDS; do
  printf '    尝试 %s\n' "$u"
  if try "$u"; then OK=1; USED="$u"; break; fi
  warn "失败，换下一个"
done

if [ "$OK" != "1" ] && [ -t 0 ]; then
  echo ""
  echo "!! 拉取失败：$REPO"
  printf "   请输入可用镜像前缀或仓库地址（回车放弃）："
  IN=""; read -r IN || true
  if [ -n "$IN" ]; then
    case "$IN" in
      *://*.git|*git@*) C="$IN";;
      *) C="$(norm "$IN")$REPO";;
    esac
    echo "==> 用你给的地址重试"
    try "$C" && { OK=1; USED="$C"; }
  fi
fi

if [ "$OK" != "1" ]; then
  printf '\n' >&2; bad "拉取失败，已试过全部候选"
  printf '   可用的写法：\n' >&2
  printf '     %sbash get.sh https://你的镜像/仓库.git%s\n' "$C_DIM" "$C_RST" >&2
  printf '     %sbash get.sh --mirror=https://ghfast.top/%s\n' "$C_DIM" "$C_RST" >&2
  printf '     %sPURGE_REPO=<地址> PURGE_MIRROR=<前缀> bash get.sh%s\n' "$C_DIM" "$C_RST" >&2
  exit 1
fi

ok "已同步: $USED"
SRC="$DST/$VARIANT/plugins/purge"
if [ ! -f "$SRC/lib/install-core.sh" ]; then
  echo "!! 仓库里没有版本 $VARIANT，可选：$(ls -1 "$DST" 2>/dev/null | tr '\n' ' ')" >&2
  exit 1
fi

# 交互模式：代码已拉好，交给仓库里的 wizard.sh（它本身不联网）
if [ "${INTERACTIVE:-1}" = "1" ]; then
  W="$DST/wizard.sh"
  [ -f "$W" ] || { echo "!! 仓库里没有 wizard.sh" >&2; exit 1; }
  # 真正尝试打开 /dev/tty（AI/无终端环境下 -r 仍为真，但 open 会失败）
  if [ -r /dev/tty ] && ( : < /dev/tty ) 2>/dev/null; then
    step "进入交互向导"
    printf '    %s非交互安装请加 --no：curl ... | bash -s -- --no%s\n' "$C_DIM" "$C_RST"
    exec bash "$W" < /dev/tty
  fi
  printf '\n'; warn "当前环境没有可交互终端（/dev/tty 不可用），转为非交互安装"
  printf '   要交互请：%scurl -fsSL <raw>/get.sh -o get.sh && bash get.sh%s\n' "$C_DIM" "$C_RST"
  printf '   显式非交互：%scurl ... | bash -s -- --no%s\n' "$C_DIM" "$C_RST"
  INTERACTIVE=0
fi

# 非交互：与 install.sh / wizard.sh 共用同一份安装核心（互不 exec）
HERE="$SRC"
REPO_ROOT="$(cd "$SRC/../.." && pwd)"
BUN="${BUN_BIN:-/root/.bun/bin/bun}"
CLI_DIR=/app
DEST="${CC_SKILLS_DIR:-/data/.claude/skills}/purge"
PC_VERSION="$(tr -d ' \r\n\t' < "$DST/$VARIANT/VERSION" 2>/dev/null)"
[ -n "$PC_VERSION" ] || PC_VERSION="unknown"
PC_LABEL="$(sed -n 's/.*"desc": *"\([^"]*\)".*/\1/p' "$DST/$VARIANT/variant.json" 2>/dev/null | head -1)"
# shellcheck disable=SC1090
source "$SRC/lib/purge-root.sh"
# shellcheck disable=SC1090
source "$SRC/lib/install-core.sh"
if [ "${WITH_AGENTS:-0}" = "1" ]; then export DSH_PURGE_AGENTS=1; echo "==> 附加：自定义 agent"; fi
if [ "${WITH_TEAMS_FIX:-0}" = "1" ]; then export DSH_PURGE_TEAMS_FIX=1; echo "==> 附加：建团修复"; fi
step "安装 · $VARIANT"
PURGE_NO_PROMPT="${PURGE_NO_PROMPT:-0}" pc_install_all
