#!/usr/bin/env bash
# dsh-purge(CC 适配版) 交互向导
#   · 装机/卸装的核心逻辑与 install.sh 共用 lib/install-core.sh（不互相调用，各自 source）
# 用法：bash wizard.sh
#       bash <(curl -fsSL <raw>/wizard.sh)
set -uo pipefail

REPO="${PURGE_REPO:-https://github.com/agent-scripta/dsh-purge-claude.git}"
MIRROR="${PURGE_MIRROR:-}"
ROOT="${DSH_PURGE_ROOT:-/data/.dsh-purge}"
DST="$ROOT/repo"
MAN="$ROOT/INSTALLED"
DEFAULT_VARIANT="dsh-purge-kingcharleslzy-claude"
VARIANTS="dsh-purge-kingcharleslzy-claude dsh-purge-share-claude dsh-purge-evans-claude"

ver() { case "$1" in
  dsh-purge-kingcharleslzy-claude) echo "1.7.26-cc.1";;
  dsh-purge-share-claude) echo "1.1.93-cc.1";;
  dsh-purge-evans-claude) echo "1.1.72-cc.1";; *) echo "?";; esac; }
label() { case "$1" in
  dsh-purge-kingcharleslzy-claude) echo "23 技能 / 红队系统";;
  dsh-purge-share-claude|dsh-purge-evans-claude) echo "6 档规则集";; *) echo "";; esac; }
desc() { case "$1" in
  dsh-purge-kingcharleslzy-claude) echo "功能最全 · 源 dsh-purge v1.7.26 · 12 命令 · 7 档(含 unrestricted) · 23 个红队技能 · redteam 得分系统 · 74 补丁落地";;
  dsh-purge-share-claude) echo "轻量 · 源 dsh-purge v1.1.93 · 10 命令 · 6 档 · 无红队技能";;
  dsh-purge-evans-claude) echo "轻量 · 源 Evans-repo v1.1.72 · 10 命令 · 6 档 · 无红队技能";; *) echo "";; esac; }
norm() { case "$1" in */) printf '%s' "$1";; *) printf '%s/' "$1";; esac; }

# 载入某版本的核心库并导出它需要的变量（source 后即可用 pc_* 函数）
load_core() {
  local v="$1" src
  src="$DST/$v/plugins/purge"
  [ -f "$src/lib/install-core.sh" ] || { echo "!! 缺少 $src/lib/install-core.sh" >&2; return 1; }
  HERE="$src"
  REPO_ROOT="$(cd "$src/../.." && pwd)"
  BUN="${BUN_BIN:-/root/.bun/bin/bun}"
  CLI_DIR=/app
  DEST="${CC_SKILLS_DIR:-/data/.claude/skills}/purge"
  PC_VERSION="$(ver "$v")"
  PC_LABEL="$(label "$v")"
  # shellcheck disable=SC1090
  source "$src/lib/purge-root.sh"
  # shellcheck disable=SC1090
  source "$src/lib/install-core.sh"
  return 0
}

ask_components() {
  {
    echo ""
    echo "--- 可选组件（默认只装核心破甲，直接回车跳过）---"
    echo "  1) 只装核心破甲（默认）"
    echo "  2) 自定义 agent（子代理套小码酱 / 红队执行角色人格）"
    echo "       ⚠ 会被 CC 建团校验拒绝，团队将无法创建"
    echo "  3) 建团修复（修 TeamCreate 的 no-verifiable-source）"
    echo "       ⚠ 会改 cli.js 并关闭镜像签名校验(unsealed)，需重启"
    echo "  4) 两个都装（= 2 和 3）"
    printf "请选择 [1-4，回车=1]: "
  } >&2
  local c=""; read -r c || true
  case "${c:-1}" in
    2) export DSH_PURGE_AGENTS=1;;
    3) export DSH_PURGE_TEAMS_FIX=1;;
    4) export DSH_PURGE_AGENTS=1; export DSH_PURGE_TEAMS_FIX=1;;
    *) : ;;
  esac
  return 0
}

do_install() {
  local v="${1:-$DEFAULT_VARIANT}"
  echo ""
  echo "==> 安装版本: $v ($(ver "$v"))"
  if [ ! -f "$DST/$v/plugins/purge/lib/install-core.sh" ]; then
    echo "!! 本地没有代码（$DST/$v）"
    echo "   先拉取：bash get.sh            # 或  curl -fsSL <raw>/get.sh | bash"
    return 1
  fi
  load_core "$v" || return 1
  ask_components
  PURGE_NO_PROMPT=1 pc_install_all
}

do_install_options() {
  echo ""
  echo "--- 安装可选组件 ---"
  echo "  1) 自定义 agent（子代理套小码酱 / 红队执行角色人格）"
  echo "       ⚠ 会被 CC 建团校验拒绝，团队将无法创建"
  echo "  2) 建团修复（修 TeamCreate 的 no-verifiable-source）"
  echo "       ⚠ 会改 cli.js 并关闭镜像签名校验(unsealed)，需重启"
  echo "  3) 两个都装"
  printf "请选择 [1-3，回车=1]: "
  local c=""; read -r c || true
  case "${c:-1}" in
    2) export DSH_PURGE_TEAMS_FIX=1;;
    3) export DSH_PURGE_AGENTS=1; export DSH_PURGE_TEAMS_FIX=1;;
    *) export DSH_PURGE_AGENTS=1;;
  esac
  local v; v="$(awk -F= '/^variant=/{print $2}' "$MAN" 2>/dev/null)"
  [ -n "$v" ] || v="$DEFAULT_VARIANT"
  echo ""
  echo "==> 在 $v 上安装可选组件"
  if [ ! -f "$DST/$v/plugins/purge/lib/install-core.sh" ]; then
    echo "!! 本地没有代码（$DST/$v）"; echo "   先拉取：bash get.sh"; return 1
  fi
  load_core "$v" || return 1
  PURGE_NO_PROMPT=1 pc_install_all
}

do_uninstall() {
  echo ""
  if [ ! -f "$MAN" ]; then
    echo "!! 没有安装记录（$MAN），无法按版本卸载"
    return 1
  fi
  local v tier agents teams
  v="$(awk -F= '/^variant=/{print $2}' "$MAN")"
  tier="$(awk -F= '/^tier=/{print $2}' "$MAN")"
  agents="$(awk -F= '/^agents=/{print $2}' "$MAN")"
  teams="$(awk -F= '/^teams_fix=/{print $2}' "$MAN")"
  echo "已安装版本 : ${v:-未知} ($(ver "${v:-}"))"
  echo "档位       : ${tier:-?}"
  echo "自定义agent: ${agents:-0}   建团修复: ${teams:-0}"
  echo ""
  printf "确认卸载这个版本？[y/N] "
  local a=""; read -r a || true
  case "$a" in y|Y|yes|YES) ;; *) echo "已取消"; return 0;; esac
  # 该版本的核心库；本地没有就先拉
  if [ ! -f "$DST/${v:-x}/plugins/purge/lib/install-core.sh" ]; then
    echo "!! 本地没有该版本代码（$DST/${v:-?}），无法 source 卸载核心"
    echo "   降级：直接清理运行态（cli.js 补丁不回滚）"
    rm -rf "$ROOT/runtime" "$ROOT/source" 2>/dev/null || true
    rm -rf "${CC_SKILLS_DIR:-/data/.claude/skills}/purge" 2>/dev/null || true
    rm -f /usr/local/bin/purge /usr/local/bin/rt /usr/local/bin/dsh-purge-root.conf 2>/dev/null || true
    rm -f /data/php/autostart.d/10-dsh-purge.sh /data/php/autostart.d/20-dsh-purge-teams-fix.sh /data/php/autostart.d/dsh-purge-root.conf 2>/dev/null || true
    rm -f /data/.claude/claude-cn/cyber-risk-instruction.md 2>/dev/null || true
    echo "   已清理运行态。要彻底清（含 preload 注入段/插件注册）请先 bash get.sh 再卸载"
    return 0
  fi
  load_core "${v:-$DEFAULT_VARIANT}" || return 1
  pc_uninstall -y
}

show_state() {
  echo ""
  if [ -f "$MAN" ]; then
    echo "--- 当前安装 ---"
    sed 's/^/   /' "$MAN"
    local rt="$ROOT/runtime"
    if [ -f "$rt/.active" ]; then echo "   破甲状态: 已激活 ($(cat "$rt/.active-ruleset" 2>/dev/null))"; else echo "   破甲状态: 未激活"; fi
    if [ -x /usr/local/bin/purge ]; then echo "   purge 命令: 有"; else echo "   purge 命令: 无"; fi
    echo "   自启文件: $(ls -1 /data/php/autostart.d 2>/dev/null | grep dsh-purge | tr '\n' ' ')"
  else
    echo "--- 未检测到安装（$MAN 不存在）---"
  fi
}

pick_variant() {
  local i=1 v n; n="$(echo $VARIANTS | wc -w)"
  {
    echo ""
    echo "--- 可选版本 ---"
    for v in $VARIANTS; do
      printf "  %d) %-34s %-12s\n" "$i" "$v" "($(ver "$v"))"
      printf "       %s\n" "$(desc "$v")"
      [ "$v" = "$DEFAULT_VARIANT" ] && echo "       ← 默认"
      i=$((i+1))
    done
    printf "请选择 [1-%d，回车=1]: " "$n"
  } >&2
  local c=""; read -r c || true
  case "${c:-1}" in
    2) echo dsh-purge-share-claude;;
    3) echo dsh-purge-evans-claude;;
    *) echo "$DEFAULT_VARIANT";;
  esac
}

while true; do
  echo ""
  echo "══════════════════════════════════════════════"
  echo " dsh-purge · Claude Code 适配版 · 安装向导"
  echo "══════════════════════════════════════════════"
  echo "  1) 一键安装 / 更新（默认 $DEFAULT_VARIANT）→ 会问可选组件"
  echo "  2) 选择版本后安装 → 选完版本再问可选组件"
  echo "  3) 只追加可选组件（已装环境，不动核心）"
  echo "  4) 查看当前安装状态"
  echo "  5) 卸载（按已装版本）"
  echo "  6) 只关闭破甲（保留安装）"
  echo "  0) 退出"
  echo "──────────────────────────────────────────────"
  printf "请选择 [1]: "
  c=""; read -r c || true
  case "${c:-1}" in
    1) do_install "$DEFAULT_VARIANT"; break;;
    2) do_install "$(pick_variant)"; break;;
    3) do_install_options; break;;
    4) show_state;;
    5) do_uninstall; break;;
    6) if [ -x /usr/local/bin/purge ]; then /usr/local/bin/purge off; else
         rm -f "$ROOT/runtime/.active" /data/.claude/claude-cn/cyber-risk-instruction.md 2>/dev/null || true
         echo "已关闭破甲"; fi
       break;;
    0) echo "退出"; exit 0;;
    *) echo "无效选择";;
  esac
done
