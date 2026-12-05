#!/usr/bin/env bash
# [dsh-purge] 悬浮UI自启 hook：unsealed + 生成 purge-status.json + 注入悬浮窗（幂等）
# 由 install.sh 写到 /data/php/autostart.d/30-purge-ui.sh
set -uo pipefail
HERE_DIR="$(cd "$(dirname "$0")" && pwd)"      # autostart.d
ROOT="${DSH_PURGE_ROOT:-/data/.dsh-purge}"
DIST=/app/desktop/dist
IDX="$DIST/index.html"
MARK='PURGE_FLOAT'
SRC_JS="$ROOT/source/plugins/purge/lib/ui/purge-float.js"
[ -f "$IDX" ] || exit 0

# 1) unsealed：移除签名清单（gate 才不会拦改过的 index.html）
if [ -f "$DIST/frontend-integrity.json" ]; then
  mkdir -p "$ROOT/backup" 2>/dev/null || true
  [ -f "$ROOT/backup/frontend-integrity.json.bak" ] || cp -a "$DIST/frontend-integrity.json" "$ROOT/backup/frontend-integrity.json.bak" 2>/dev/null || true
  rm -f "$DIST/frontend-integrity.json" 2>/dev/null || true
fi

# 2) 生成 purge-status.json（悬浮窗数据源）
INST="$ROOT/INSTALLED"
kv() { awk -F= -v k="$1" '$1==k{print $2}' "$INST" 2>/dev/null | head -1; }
VER="$(kv version)"; VARIANT="$(kv variant)"; DATEV="$(kv date)"; TIER="$(kv tier)"
VARIANT_SHORT="$(printf '%s' "$VARIANT" | sed 's/^dsh-purge-//; s/-claude$//')"
ACTIVE=0; [ -f "$ROOT/runtime/.active" ] && ACTIVE=1
[ -f "$ROOT/runtime/.active-ruleset" ] && TIER="$(cat "$ROOT/runtime/.active-ruleset" 2>/dev/null || echo "$TIER")"
TIERS="$(ls "$ROOT/runtime/rulesets" 2>/dev/null | sed 's/\.md$//' | tr '\n' ' ' | sed 's/ $//')"
cat > "$DIST/purge-status.json" <<JSON
{"version":"$VER","variant":"$VARIANT_SHORT","date":"$DATEV","tier":"$TIER","active":$ACTIVE,"tiers":"$TIERS"}
JSON

# 3) 注入悬浮窗脚本（幂等：有标记就跳过重注入，但每次都刷新 status.json）
if ! grep -q "/purge-float.js" "$IDX" 2>/dev/null; then
  [ -f "$SRC_JS" ] || exit 0
  cp "$IDX" "$IDX.purge-pre.bak" 2>/dev/null || true
  awk -v js="$SRC_JS" '
    /<\/body>/ && !done {
      print "<script src=\"/purge-float.js\"></script>"
      done=1
    }
    { print }
  ' "$IDX" > "$IDX.purge-new" && mv "$IDX.purge-new" "$IDX"
  cp "$SRC_JS" "$DIST/purge-float.js" 2>/dev/null || true
  echo "[purge-ui] 悬浮窗已注入 index.html"
fi
exit 0
