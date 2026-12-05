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
source "$HERE/lib/install-core.sh"

# 版本元数据：variant.json 是唯一来源；读不到退回 plugin.json；都没有则报错
_vf="$HERE/../../variant.json"
_vget() { sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\{0,1\}\([^\",}]*\)\"\{0,1\}.*/\1/p" "$_vf" 2>/dev/null | head -1; }
# 版本号唯一来源：版本根目录的 VERSION 文件（一行）；读不到退回 plugin.json
PC_VERSION="$(tr -d ' \r\n\t' < "$HERE/../../VERSION" 2>/dev/null)"
if [ -z "$PC_VERSION" ]; then
  PC_VERSION="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$HERE/.claude-plugin/plugin.json" 2>/dev/null | head -1)"
fi
[ -n "$PC_VERSION" ] || { echo "!! 读不到版本号（variant.json / plugin.json）" >&2; exit 1; }
PC_LABEL="$(_vget desc)"

pc_install_all
