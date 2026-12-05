#!/usr/bin/env bash
# 公共文件一键同步：以 kingcharleslzy 为基准，同步到 share / evans
#   bash tools/sync-common.sh          # 同步（把基准覆盖到其它版）
#   bash tools/sync-common.sh --check  # 只检查漂移，不改
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
CANON="dsh-purge-kingcharleslzy-claude"
TARGETS=("dsh-purge-share-claude" "dsh-purge-evans-claude")
# 三版应完全一致的公共文件（改这些只需改基准版，再跑本脚本）
COMMON=(
  "plugins/purge/install.sh"
  "plugins/purge/uninstall.sh"
  "plugins/purge/lib/install-core.sh"
  "plugins/purge/lib/purge"
  "plugins/purge/lib/purge-root.conf"
  "plugins/purge/lib/agent-link.js"
  "plugins/purge/lib/preload_add.ts"
  "plugins/purge/lib/repatch-cli.js"
  "plugins/purge/lib/autostart.d/10-dsh-purge.sh"
  "plugins/purge/lib/ui/hook.sh"
  "plugins/purge/lib/ui/menu.js"
  "plugins/purge/lib/ui/tools.txt"
  "plugins/purge/commands/purge.md"
)
CHECK=0; [ "${1:-}" = "--check" ] && CHECK=1
drift=0; synced=0
for f in "${COMMON[@]}"; do
  src="$CANON/$f"
  [ -f "$src" ] || { echo "!! 基准缺文件: $src" >&2; continue; }
  for t in "${TARGETS[@]}"; do
    dst="$t/$f"
    if ! cmp -s "$src" "$dst" 2>/dev/null; then
      drift=$((drift+1))
      if [ "$CHECK" = "1" ]; then
        echo "  ⚠ 漂移: $dst"
      else
        mkdir -p "$(dirname "$dst")"; cp "$src" "$dst"; echo "  同步: $dst"; synced=$((synced+1))
      fi
    fi
  done
done
if [ "$CHECK" = "1" ]; then
  [ "$drift" = "0" ] && echo "✓ 三版公共文件全部一致" || echo "✗ $drift 处漂移（跑 bash tools/sync-common.sh 修复）"
  exit $([ "$drift" = "0" ] && echo 0 || echo 1)
else
  echo "✓ 完成，同步 $synced 个文件"
fi
