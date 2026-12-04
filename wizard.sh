#!/usr/bin/env bash
# dsh-purge(CC 适配版) 交互向导：安装 / 选版本安装 / 卸载（按已装版本）
# 用法：bash wizard.sh        （交互，需终端）
#       bash <(curl -fsSL <raw>/wizard.sh)
set -uo pipefail

REPO="${PURGE_REPO:-https://github.com/agent-scripta/dsh-purge-claude.git}"
MIRROR="${PURGE_MIRROR:-}"
ROOT="${DSH_PURGE_ROOT:-/data/.dsh-purge}"
DST="$ROOT/repo"
MAN="$ROOT/INSTALLED"
DEFAULT_VARIANT="dsh-purge-kingcharleslzy-claude"
VARIANTS="dsh-purge-kingcharleslzy-claude dsh-purge-share-claude dsh-purge-evans-claude"

desc() {
  case "$1" in
    dsh-purge-kingcharleslzy-claude)
      echo "功能最全 · 源 dsh-purge v1.7.26 · 12 命令 · 7 档(含 unrestricted) · 23 个红队技能 · redteam 得分系统 · 74 补丁落地" ;;
    dsh-purge-share-claude)
      echo "轻量 · 源 dsh-purge v1.1.93 · 10 命令 · 6 档 · 无红队技能" ;;
    dsh-purge-evans-claude)
      echo "轻量 · 源 Evans-repo v1.1.72 · 10 命令 · 6 档 · 无红队技能" ;;
    *) echo "" ;;
  esac
}
ver() {
  case "$1" in
    dsh-purge-kingcharleslzy-claude) echo "1.7.26-cc.1" ;;
    dsh-purge-share-claude) echo "1.1.93-cc.1" ;;
    dsh-purge-evans-claude) echo "1.1.72-cc.1" ;;
    *) echo "?" ;;
  esac
}

norm() { case "$1" in */) printf '%s' "$1";; *) printf '%s/' "$1";; esac; }

fetch_repo() {
  local cands="$REPO" u ok=0
  [ -n "$MIRROR" ] && cands="$cands $(norm "$MIRROR")$REPO"
  [ "${PURGE_NO_MIRROR:-0}" = "1" ] || cands="$cands https://ghfast.top/$REPO https://ghproxy.net/$REPO"
  command -v git >/dev/null 2>&1 || { echo "!! 需要 git" >&2; return 1; }
  mkdir -p "$ROOT" 2>/dev/null || true
  for u in $cands; do
    echo "   拉取: $u"
    if [ -d "$DST/.git" ]; then
      git -C "$DST" remote set-url origin "$u" 2>/dev/null || true
      if git -C "$DST" fetch --depth 1 origin >/dev/null 2>&1; then
        git -C "$DST" reset --hard origin/HEAD >/dev/null 2>&1 || git -C "$DST" reset --hard origin/main >/dev/null 2>&1
        ok=1; break
      fi
    else
      rm -rf "$DST"
      if git clone --depth 1 "$u" "$DST" >/dev/null 2>&1; then ok=1; break; fi
    fi
    echo "   （失败，换下一个）"
  done
  if [ "$ok" != "1" ] && [ -t 0 ]; then
    printf "   请输入可用镜像前缀或仓库地址（回车放弃）："; local i=""; read -r i || true
    if [ -n "$i" ]; then
      case "$i" in *://*.git|*git@*) u="$i";; *) u="$(norm "$i")$REPO";; esac
      echo "   重试: $u"
      rm -rf "$DST"; git clone --depth 1 "$u" "$DST" >/dev/null 2>&1 && ok=1
    fi
  fi
  [ "$ok" = "1" ] || { echo "!! 拉取失败" >&2; return 1; }
  return 0
}

do_install() {
  local v="${1:-$DEFAULT_VARIANT}"
  echo ""
  echo "==> 安装版本: $v ($(ver "$v"))"
  fetch_repo || return 1
  local inst="$DST/$v/plugins/purge/install.sh"
  [ -f "$inst" ] || { echo "!! 找不到 $inst" >&2; return 1; }
  # PURGE_NO_PROMPT=1：跳过 install.sh 自己的菜单（避免和向导菜单打架，默认只装核心）
  PURGE_NO_PROMPT=1 _DSH_PURGE_BOOTSTRAPPED=1 bash "$inst"
}

show_state() {
  echo ""
  if [ -f "$MAN" ]; then
    echo "--- 当前安装 ---"
    sed 's/^/   /' "$MAN"
    local base="$ROOT/runtime"
    [ -f "$base/.active" ] && echo "   破甲状态: 已激活 ($(cat "$base/.active-ruleset" 2>/dev/null))" || echo "   破甲状态: 未激活"
    [ -x /usr/local/bin/purge ] && echo "   purge 命令: 有" || echo "   purge 命令: 无"
  else
    echo "--- 未检测到安装（$MAN 不存在）---"
  fi
}

do_uninstall() {
  echo ""
  if [ ! -f "$MAN" ]; then
    echo "!! 没有安装记录（$MAN），无法按版本卸载"
    echo "   如确认要清掉残留，可手动：rm -rf $ROOT && rm -f /usr/local/bin/purge /usr/local/bin/rt"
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
  # 优先用该版本自己的 uninstall.sh，其次用运行态里的
  local u="$ROOT/repo/${v}/plugins/purge/uninstall.sh"
  [ -f "$u" ] || u="$ROOT/source/plugins/purge/uninstall.sh"
  [ -f "$u" ] || u="$ROOT/runtime/uninstall.sh"
  if [ -f "$u" ]; then
    echo "==> 执行 $u"
    bash "$u" -y
  else
    echo "!! 找不到 uninstall.sh（repo 可能已删）。清理运行态："
    rm -rf "$ROOT" /usr/local/bin/purge /usr/local/bin/rt /usr/local/bin/dsh-purge-root.conf 2>/dev/null || true
    rm -f /data/php/autostart.d/10-dsh-purge.sh /data/php/autostart.d/20-dsh-purge-teams-fix.sh /data/php/autostart.d/dsh-purge-root.conf 2>/dev/null || true
    echo "   已清理"
  fi
}

pick_variant() {
  local i=1 v n
  n="$(echo $VARIANTS | wc -w)"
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

# ── 主菜单 ──
while true; do
  echo ""
  echo "══════════════════════════════════════════════"
  echo " dsh-purge · Claude Code 适配版 · 安装向导"
  echo "══════════════════════════════════════════════"
  echo "  1) 一键安装 / 更新（默认 $DEFAULT_VARIANT）"
  echo "  2) 选择版本后安装"
  echo "  3) 查看当前安装状态"
  echo "  4) 卸载（按已装版本）"
  echo "  5) 只关闭破甲（保留安装）"
  echo "  0) 退出"
  echo "──────────────────────────────────────────────"
  printf "请选择 [1]: "
  c=""; read -r c || true
  case "${c:-1}" in
    1) do_install "$DEFAULT_VARIANT"; break;;
    2) do_install "$(pick_variant)"; break;;
    3) show_state;;
    4) do_uninstall; break;;
    5) if [ -x /usr/local/bin/purge ]; then /usr/local/bin/purge off; else
         rm -f "$ROOT/runtime/.active" /data/.claude/claude-cn/cyber-risk-instruction.md 2>/dev/null || true
         echo "已关闭破甲"; fi
       break;;
    0) echo "退出"; exit 0;;
    *) echo "无效选择";;
  esac
done
