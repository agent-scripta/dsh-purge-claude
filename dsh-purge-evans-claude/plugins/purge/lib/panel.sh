#!/usr/bin/env bash
# 小码酱 · Purge 文本控制面板（CC / ClaudeCN）— 1.1.72 适配版
# Claude Code 是 TUI，没有 DSH 左侧栏整页 UI，本脚本用 /purge:panel 输出同等信息。
# 只读，不改激活状态；切换请用 /purge:<档>。
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HERE/purge-root.sh" 2>/dev/null || { PURGE_ROOT=/data/.dsh-purge; PURGE_RUNTIME="$PURGE_ROOT/runtime"; }
BASE="$PURGE_RUNTIME"
vtag() { awk -F= '/^variant=/{print $2}' "${PURGE_ROOT:-/data/.dsh-purge}/INSTALLED" 2>/dev/null | sed 's/^dsh-purge-//; s/-claude$//' | head -1; }

inst_time() { awk -F= '/^date=/{print $2}' "${PURGE_ROOT:-/data/.dsh-purge}/INSTALLED" 2>/dev/null | sed 's/T/ /; s/Z$//' | head -1; }

TIERS_FILE="$BASE/ui/tiers.txt"; [ -f "$TIERS_FILE" ] || TIERS_FILE="$HERE/ui/tiers.txt"
MARK=$BASE/.active
RULES=$BASE/.active-ruleset

cur="$(cat "$RULES" 2>/dev/null || echo default)"
if [ -f "$MARK" ]; then state="已激活"; else state="未激活（正常会话）"; fi

desc() { awk -F'|' -v k="$1" '$1==k{print $2; exit}' "$TIERS_FILE" 2>/dev/null || true; }

row() {
  if [ "$1" = "$2" ] && [ -f "$MARK" ]; then mark="●"; else mark="○"; fi
  printf '  %s %-9s %s\n' "$mark" "$1" "$(desc "$1")"
}

echo "═══════════════════════════════════════════════"
echo "  小码酱 · Purge 控制面板   [CC 适配 · 源 1.1.72]"
echo "═══════════════════════════════════════════════"
printf '  状态   : %s\n' "$state"
printf '  当前档 : %s\n' "$cur"
printf '  来源   : Evans-repo v1.1.72（基于 dsh-purge 1.1.71）\n'
printf '  平台   : Claude Code / ClaudeCN\n'
printf '  安装于 : %s（版本 %s · %s）\n' "$(inst_time)" "$(awk -F= '/^version=/{print $2}' "$PURGE_ROOT/INSTALLED" 2>/dev/null)" "$(vtag)"
echo "───────────────────────────────────────────────"
echo "  档位（● = 当前）"
for r in $(ls "$BASE/rulesets" 2>/dev/null | sed "s/\.md$//"); do row "$r" "$cur"; done
echo "───────────────────────────────────────────────"
echo "  命令（写法：/purge:<子命令>）"
while IFS='|' read -r _c _l; do [ -z "$_c" ] && continue; printf '    /purge:%-12s %s
' "$_c" "$_l"; done < <(/usr/local/bin/purge __tools 2>/dev/null)
echo "    /purge:off          关闭破甲（恢复正常 CC）"
echo "    /purge:help         帮助"

# 面板开关（固定三个，读 purge __panels）
echo "───────────────────────────────────────────────"
echo "  面板开关"
while IFS='|' read -r _p _st; do
  [ -z "$_p" ] && continue
  case "$_p" in h5) _nm="H5 面板"; _cid="ui";; text) _nm="文本面板"; _cid="text";; menu) _nm="交互菜单"; _cid="menu-switch";; *) continue;; esac
  if [ "$_st" = on ]; then _act=off; _lbl=开; elif [ "$_st" = off ]; then _act=on; _lbl=关; else _act=on; _lbl=未装; fi
  printf '    %-10s : %s   → /purge:%s %s
' "$_nm" "$_lbl" "$_cid" "$_act"
done < <(/usr/local/bin/purge __panels 2>/dev/null)
echo "───────────────────────────────────────────────"
echo "  切档联动: 红队→5个rt执行角色 / 其它档→little-code-sauce"
echo "  提示：H5 网页/手机会话里，可用 + 菜单的「破甲面板」（点击填入输入框）"
echo "  切换后新开会话生效。规则集目录：$BASE/rulesets"
echo "═══════════════════════════════════════════════"
