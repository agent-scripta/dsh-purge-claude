#!/usr/bin/env bash
# [dsh-purge] H5 破甲 UI 自启 hook：unsealed + 按模式内联注入（off/float/menu/both）
# 由 install.sh 写到 /data/php/autostart.d/30-purge-ui.sh
# 注意：容器 bun 带 preload 会追加 --append-system-prompt，脚本要落盘再执行，不能 bun -
set -uo pipefail
ROOT="${DSH_PURGE_ROOT:-/data/.dsh-purge}"
DIST=/app/desktop/dist
IDX="$DIST/index.html"
UIDIR="$ROOT/runtime/ui"
if [ ! -f "$UIDIR/menu.js" ]; then
  UIDIR="$ROOT/source/plugins/purge/lib/ui"
fi
BUN=/root/.bun/bin/bun
INJ="$ROOT/runtime/inject-html.js"
MODE_FILE="$ROOT/runtime/.ui-mode"
[ -f "$IDX" ] || exit 0
[ -x "$BUN" ] || exit 0

# 1) unsealed
if [ -f "$DIST/frontend-integrity.json" ]; then
  mkdir -p "$ROOT/backup" 2>/dev/null || true
  [ -f "$ROOT/backup/frontend-integrity.json.bak" ] || cp -a "$DIST/frontend-integrity.json" "$ROOT/backup/frontend-integrity.json.bak" 2>/dev/null || true
  rm -f "$DIST/frontend-integrity.json" 2>/dev/null || true
fi

# 2) 模式
MODE="$(tr -d ' \r\n\t' < "$MODE_FILE" 2>/dev/null)"
[ -n "$MODE" ] || MODE="menu"
case "$MODE" in off|menu) ;; *) MODE="menu";; esac

# 3) 状态
INST="$ROOT/INSTALLED"
kv() { awk -F= -v k="$1" '$1==k{print $2}' "$INST" 2>/dev/null | head -1; }
VER="$(kv version)"; VARIANT="$(kv variant)"; DATEV="$(kv date)"; TIER="$(kv tier)"
VARIANT_SHORT="$(printf '%s' "$VARIANT" | sed 's/^dsh-purge-//; s/-claude$//')"
ACTIVE=0; [ -f "$ROOT/runtime/.active" ] && ACTIVE=1
[ -f "$ROOT/runtime/.active-ruleset" ] && TIER="$(cat "$ROOT/runtime/.active-ruleset" 2>/dev/null || echo "$TIER")"
TIERS="$(ls "$ROOT/runtime/rulesets" 2>/dev/null | sed 's/\.md$//' | tr '\n' ' ' | sed 's/ $//')"
# 工具命令清单：优先从 purge 脚本的注册表取（单一来源），取不到再退回 tools.txt
TOOLS_JSON=""
if [ -x /usr/local/bin/purge ]; then
  TOOLS_JSON="$(/usr/local/bin/purge __list 2>/dev/null)"
fi
if [ -z "$TOOLS_JSON" ] || [ "$TOOLS_JSON" = "[]" ]; then
  TOOLS_FILE="$UIDIR/tools.txt"
  if [ -f "$TOOLS_FILE" ]; then
    _tj="$(awk -F'|' 'NF>=1{c=$1;l=$2;gsub(/^[ \t]+|[ \t]+$/,"",c);gsub(/^[ \t]+|[ \t]+$/,"",l);if(c=="")next;if(l=="")l=c;printf "%s{\"c\":\"%s\",\"l\":\"%s\"}",(n++?",":""),c,l}' "$TOOLS_FILE")"
    [ -n "$_tj" ] && TOOLS_JSON="[$_tj]"
  fi
fi
[ -n "$TOOLS_JSON" ] || TOOLS_JSON="[]"
TIER_JSON="{}"
if [ -f "$UIDIR/tiers.txt" ]; then
  _td="$(awk -F'|' 'NF>=2{printf "%s\"%s\":\"%s\"",(n++?",":""),$1,$2}' "$UIDIR/tiers.txt" 2>/dev/null)"
  [ -n "$_td" ] && TIER_JSON="{$_td}"
fi
# 面板开关状态（h5/text/menu）
_pstate() {
  case "$1" in
    h5) local m; m="$(cat "$ROOT/runtime/.ui-mode" 2>/dev/null || echo menu)"; [ "$m" = off ] && echo off || echo on ;;
    text|menu)
      local _sk="$1"; [ "$1" = text ] && _sk=panel
      if [ -d "$ROOT/source/plugins/purge/skills/$_sk" ] || [ -d "/data/.claude/skills/purge/skills/$_sk" ]; then echo on
      elif [ -d "$ROOT/source/plugins/purge/skills/$_sk.disabled" ] || [ -d "/data/.claude/skills/purge/skills/$_sk.disabled" ]; then echo off
      else echo missing; fi ;;
  esac
}
PANELS_JSON="{\"h5\":\"$(_pstate h5)\",\"text\":\"$(_pstate text)\",\"menu\":\"$(_pstate menu)\"}"
STATUS_JSON="{\"version\":\"$VER\",\"variant\":\"$VARIANT_SHORT\",\"date\":\"$DATEV\",\"tier\":\"$TIER\",\"active\":$ACTIVE,\"tiers\":\"$TIERS\",\"tools\":$TOOLS_JSON,\"tierDesc\":$TIER_JSON,\"panels\":$PANELS_JSON}"
printf '%s\n' "$STATUS_JSON" > "$DIST/purge-status.json"

# 4) 组合脚本
COMBINED="$ROOT/runtime/.purge-ui-combined.js"
mkdir -p "$ROOT/runtime" 2>/dev/null || true
{
  printf 'window.__PURGE_STATUS__=%s;\n' "$STATUS_JSON"
  case "$MODE" in
    menu) [ -f "$UIDIR/menu.js" ] && cat "$UIDIR/menu.js" && printf '\n' ;;
  esac
} > "$COMBINED"

# 5) 注入脚本落盘
cat > "$INJ" <<'JSEOF'
const fs = require('fs');
const [idx, combinedPath, mode] = process.argv.slice(2);
let s = fs.readFileSync(idx, 'utf8');
// 先移除旧块
s = s.replace(/<script>\/\* PURGE_UI_BEGIN \*\/[\s\S]*?\/\* PURGE_UI_END \*\/<\/script>\n?/g, '');
// 兼容更早的 PURGE_FLOAT_BEGIN 块
s = s.replace(/<script>\/\* PURGE_FLOAT_BEGIN \*\/[\s\S]*?\/\* PURGE_FLOAT_END \*\/<\/script>\n?/g, '');
if (mode !== 'off') {
  const js = fs.readFileSync(combinedPath, 'utf8');
  const block = '<script>/* PURGE_UI_BEGIN */\n' + js + '\n/* PURGE_UI_END */</script>\n';
  if (s.includes('</body>')) s = s.replace('</body>', block + '</body>');
  else s += block;
}
fs.writeFileSync(idx, s);
JSEOF

# 6) 备份原始 index（仅首次）
[ -f "$IDX.purge-pre.bak" ] || cp "$IDX" "$IDX.purge-pre.bak" 2>/dev/null || true
# 7) 执行注入
if "$BUN" "$INJ" "$IDX" "$COMBINED" "$MODE" >/dev/null 2>&1; then
  echo "[purge-ui] UI 模式=$MODE 已注入"
else
  echo "[purge-ui] 注入失败：$BUN $INJ" >&2
  exit 1
fi
exit 0
