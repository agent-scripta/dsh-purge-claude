#!/usr/bin/env bash
# [dsh-purge] 悬浮UI自启 hook：unsealed + 完全内联状态与脚本到 index.html（零外部请求，幂等）
# 由 install.sh 写到 /data/php/autostart.d/30-purge-ui.sh
set -uo pipefail
ROOT="${DSH_PURGE_ROOT:-/data/.dsh-purge}"
DIST=/app/desktop/dist
IDX="$DIST/index.html"
SRC_JS="$ROOT/source/plugins/purge/lib/ui/purge-float.js"
[ -f "$IDX" ] || exit 0

# 1) unsealed
if [ -f "$DIST/frontend-integrity.json" ]; then
  mkdir -p "$ROOT/backup" 2>/dev/null || true
  [ -f "$ROOT/backup/frontend-integrity.json.bak" ] || cp -a "$DIST/frontend-integrity.json" "$ROOT/backup/frontend-integrity.json.bak" 2>/dev/null || true
  rm -f "$DIST/frontend-integrity.json" 2>/dev/null || true
fi

# 2) 状态
INST="$ROOT/INSTALLED"
kv() { awk -F= -v k="$1" '$1==k{print $2}' "$INST" 2>/dev/null | head -1; }
VER="$(kv version)"; VARIANT="$(kv variant)"; DATEV="$(kv date)"; TIER="$(kv tier)"
VARIANT_SHORT="$(printf '%s' "$VARIANT" | sed 's/^dsh-purge-//; s/-claude$//')"
ACTIVE=0; [ -f "$ROOT/runtime/.active" ] && ACTIVE=1
[ -f "$ROOT/runtime/.active-ruleset" ] && TIER="$(cat "$ROOT/runtime/.active-ruleset" 2>/dev/null || echo "$TIER")"
TIERS="$(ls "$ROOT/runtime/rulesets" 2>/dev/null | sed 's/\.md$//' | tr '\n' ' ' | sed 's/ $//')"
STATUS_JSON="{\"version\":\"$VER\",\"variant\":\"$VARIANT_SHORT\",\"date\":\"$DATEV\",\"tier\":\"$TIER\",\"active\":$ACTIVE,\"tiers\":\"$TIERS\"}"
printf '%s\n' "$STATUS_JSON" > "$DIST/purge-status.json"
[ -f "$SRC_JS" ] || exit 0

# 3) 完全内联注入（状态 + JS 全在 index.html 里，没有任何外部请求）
if ! grep -q "PURGE_FLOAT" "$IDX" 2>/dev/null; then
  cp "$IDX" "$IDX.purge-pre.bak" 2>/dev/null || true
fi
python3 - "$IDX" "$SRC_JS" "$STATUS_JSON" <<'PYEOF' 2>/dev/null || exit 1
import sys,re
idx,js_path,status=sys.argv[1],sys.argv[2],sys.argv[3]
s=open(idx,encoding='utf-8').read()
js=open(js_path,encoding='utf-8').read()
# 删掉旧的整块（状态 script + 悬浮窗 IIFE）
s=re.sub(r'<script>/\* PURGE_FLOAT_BEGIN \*/.*?/\* PURGE_FLOAT_END \*/</script>\n?', '', s, flags=re.S)
block='<script>/* PURGE_FLOAT_BEGIN */\nwindow.__PURGE_STATUS__='+status+';\n'+js+'\n/* PURGE_FLOAT_END */</script>\n'
if '</body>' in s:
    s=s.replace('</body>', block+'</body>',1)
else:
    s=s+block
open(idx,'w',encoding='utf-8').write(s)
PYEOF
echo "[purge-ui] 悬浮窗已内联注入（状态+脚本，零外部请求）"
exit 0
