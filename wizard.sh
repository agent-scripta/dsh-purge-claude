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
# 版本元数据全部来自各版本目录的 variant.json（加版本只需放目录，不用改本脚本）
vlist() {  # 顺序：默认版 → share → evans → 其余按名字；去重
  {
    for d in "$DST/$DEFAULT_VARIANT" "$DST/dsh-purge-share-claude" "$DST/dsh-purge-evans-claude"; do
      [ -f "$d/variant.json" ] && basename "$d"
    done
    for d in "$DST"/dsh-purge-*; do [ -f "$d/variant.json" ] && basename "$d"; done
  } | awk '!seen[$0]++'
}
vget() {  # $1=版本 id, $2=字段名
  local f="$DST/$1/variant.json"
  [ -f "$f" ] || { echo ""; return; }
  sed -n "s/.*\"$2\"[[:space:]]*:[[:space:]]*\"\{0,1\}\([^\",}]*\)\"\{0,1\}.*/\1/p" "$f" 2>/dev/null | head -1
}
ver()   { tr -d ' \r\n\t' < "$DST/$1/VERSION" 2>/dev/null; }
desc()  { vget "$1" desc; }
label() { vget "$1" desc; }
# 载入某版本的核心库并导出它需要的变量（source 后即可用 pc_* 函数）
load_core() {
  local v="$1" src
  [ -n "$v" ] || { echo "!! 未指定版本" >&2; return 1; }
  src="$DST/$v/plugins/purge"
  if [ ! -f "$src/lib/install-core.sh" ]; then
    echo "!! 缺少 $src/lib/install-core.sh（先 bash get.sh 拉取）" >&2
    return 1
  fi
  HERE="$src"
  REPO_ROOT="$(cd "$src/../.." && pwd)"
  BUN="${BUN_BIN:-/root/.bun/bin/bun}"
  CLI_DIR=/app
  DEST="${CC_SKILLS_DIR:-/data/.claude/skills}/purge"
  PC_VERSION="$(ver "$v")"
  PC_LABEL="$(desc "$v")"
  # shellcheck disable=SC1090
  source "$src/lib/purge-root.sh"
  # shellcheck disable=SC1090
  source "$src/lib/install-core.sh"
  return 0
}
DEFAULT_VARIANT="${PURGE_VARIANT:-dsh-purge-kingcharleslzy-claude}"

ask_components() {
  export DSH_PURGE_UI="${DSH_PURGE_UI:-on}"
  export DSH_PURGE_TEXT="${DSH_PURGE_TEXT:-off}"
  export DSH_PURGE_MENU="${DSH_PURGE_MENU:-off}"
  {
    echo ""
    echo "  ── 可选面板 / 组件 ──────────────────────────"
    echo "   1) 只装 H5 面板（+ 菜单破甲面板）   ← 默认"
    echo "   2) H5 + 文本面板（/purge:panel）"
    echo "   3) H5 + 交互菜单（/purge:menu）"
    echo "   4) 三个都装"
    echo "   5) 都不装面板"
    echo "   6) 自定义 agent（⚠ 破坏建团）"
    echo "   7) 建团修复（⚠ 改 cli.js）"
    echo "   8) agent + 建团修复"
    echo "   0) 返回上一级"
    echo "  ─────────────────────────────────────────────"
    printf "  请输入编号 [回车=1]："
  } >&2
  local c=""; read -r c || true
  case "${c:-1}" in
    0) return 10;;
    2) export DSH_PURGE_TEXT=on; export DSH_PURGE_MENU=off;;
    3) export DSH_PURGE_TEXT=off; export DSH_PURGE_MENU=on;;
    4) export DSH_PURGE_TEXT=on; export DSH_PURGE_MENU=on;;
    5) export DSH_PURGE_UI=off; export DSH_PURGE_TEXT=off; export DSH_PURGE_MENU=off;;
    6) export DSH_PURGE_AGENTS=1;;
    7) export DSH_PURGE_TEAMS_FIX=1;;
    8) export DSH_PURGE_AGENTS=1; export DSH_PURGE_TEAMS_FIX=1;;
    *) export DSH_PURGE_UI=on; export DSH_PURGE_TEXT=off; export DSH_PURGE_MENU=off;;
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
  local rc=0; ask_components || rc=$?
  if [ "$rc" = "10" ]; then
    echo "  已返回上一级"
    return 10
  fi
  PURGE_NO_PROMPT=1 pc_install_all
}

do_install_options() {
  export DSH_PURGE_UI="${DSH_PURGE_UI:-on}"
  echo ""
  echo "--- 追加 / 调整组件 ---"
  echo "  1) 装 H5 面板"
  echo "  2) 关 H5 面板"
  echo "  3) 装 文本面板（/purge:panel）"
  echo "  4) 关 文本面板"
  echo "  5) 装 交互菜单（/purge:menu）"
  echo "  6) 关 交互菜单"
  echo "  7) 自定义 agent（⚠ 破坏建团）"
  echo "  8) 建团修复（⚠ 改 cli.js）"
  printf "请选择 [1-8，回车=1]: "
  local c=""; read -r c || true
  case "${c:-1}" in
    0) return 10;;
    2) export DSH_PURGE_UI=off;;
    3) export DSH_PURGE_TEXT=on;;
    4) export DSH_PURGE_TEXT=off;;
    5) export DSH_PURGE_MENU=on;;
    6) export DSH_PURGE_MENU=off;;
    7) export DSH_PURGE_AGENTS=1;;
    8) export DSH_PURGE_TEAMS_FIX=1;;
    *) export DSH_PURGE_UI=on;;
  esac
  local v; v="$(awk -F= '/^variant=/{print $2}' "$MAN" 2>/dev/null)"
  [ -n "$v" ] || v="$DEFAULT_VARIANT"
  echo ""
  echo "==> 在 $v 上应用组件设置"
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
  local list n i v
  list="$(vlist)"; n="$(printf '%s\n' "$list" | grep -c . || true)"
  {
    echo ""
    echo "  ── 选择版本 ─────────────────────────────────"
    if [ "$n" -le 3 ]; then
      i=1
      for v in $list; do
        printf "   %d) %-32s %s\n" "$i" "$v" "$(ver "$v")"
        printf "        %s\n" "$(desc "$v")"
        [ "$v" = "$DEFAULT_VARIANT" ] && echo "        ← 默认"
        i=$((i+1))
      done
    else
      echo "   版本较多（$n 个），可直接输入版本名："
      for v in $list; do printf "     - %-32s %s\n" "$v" "$(ver "$v")"; done
    fi
    echo "   0) 返回上一级"
    echo "  ─────────────────────────────────────────────"
    printf "  请输入编号或版本名 [回车=1]："
  } >&2
  local c=""; read -r c || true
  case "${c:-1}" in
    0) printf ''; return;;
    1|2|3) printf '%s\n' "$list" | sed -n "${c}p";;
    *) if printf '%s\n' "$list" | grep -qx "$c"; then echo "$c"
       else echo "$DEFAULT_VARIANT"; fi;;
  esac
}
while true; do
  echo ""
  echo "  ╔═════════════════════════════════════════════╗"
  echo "  ║   🐟 dsh-purge · Claude Code 适配版         ║"
  echo "  ║   安装向导                                  ║"
  echo "  ╚═════════════════════════════════════════════╝"
  echo ""
  echo "   1) 安装 / 更新（默认版本）"
  echo "        装 ${DEFAULT_VARIANT}，过程中会问可选组件"
  echo "   2) 选择版本安装"
  echo "        三个版本挑一个，再问可选组件"
  echo "   3) 只追加可选组件"
  echo "        已装环境，补自定义 agent / 建团修复"
  echo "   4) 查看当前安装状态"
  echo "        看版本、档位、组件、自启文件"
  echo "   5) 卸载"
  echo "        按安装记录卸载当前版本"
  echo "   6) 关闭破甲（保留安装）"
  echo "        只关注入，可用 purge on 再开"
  echo "   0) 退出安装"
  echo ""
  echo "  ─────────────────────────────────────────────"
  printf "  请输入编号 [回车=1]："
  c=""; read -r c || true
  case "${c:-1}" in
    1) rc=0; do_install "$DEFAULT_VARIANT" || rc=$?; if [ "$rc" = "10" ]; then continue; fi; break;;
    2) v="$(pick_variant)"; if [ -z "$v" ]; then echo "  已返回上一级"; continue; fi
       rc=0; do_install "$v" || rc=$?; if [ "$rc" = "10" ]; then continue; fi; break;;
    3) rc=0; do_install_options || rc=$?; if [ "$rc" = "10" ]; then continue; fi; break;;
    4) show_state;;
    5) do_uninstall; break;;
    6) if [ -x /usr/local/bin/purge ]; then /usr/local/bin/purge:off; else
         rm -f "$ROOT/runtime/.active" /data/.claude/claude-cn/cyber-risk-instruction.md 2>/dev/null || true
         echo "已关闭破甲"; fi
       break;;
    0) echo "  已退出"; exit 0;;
    *) echo "  无效编号，请重试";;
  esac
done
