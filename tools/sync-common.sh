#!/usr/bin/env bash
# 公共代码同步：common/ 是唯一源码，三版都从它生成
#   bash tools/sync-common.sh          # common → 三个版本
#   bash tools/sync-common.sh --check  # 只检查三版是否与 common 一致
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
SRC="common"
TARGETS=("dsh-purge-kingcharleslzy-claude" "dsh-purge-share-claude" "dsh-purge-evans-claude")
COMMON=(
  "install.sh" "uninstall.sh"
  "lib/install-core.sh" "lib/purge" "lib/purge-root.conf"
  "lib/agent-link.js" "lib/preload_add.ts" "lib/repatch-cli.js"
  "lib/autostart.d/10-dsh-purge.sh"
  "lib/ui/hook.sh" "lib/ui/menu.js" "lib/ui/tools.txt"
  "commands/purge.md"
)
CHECK=0; [ "${1:-}" = "--check" ] && CHECK=1
drift=0; synced=0
for f in "${COMMON[@]}"; do
  s="$SRC/$f"
  [ -f "$s" ] || { echo "!! common 缺文件: $s" >&2; continue; }
  for t in "${TARGETS[@]}"; do
    d="$t/plugins/purge/$f"
    if ! cmp -s "$s" "$d" 2>/dev/null; then
      drift=$((drift+1))
      if [ "$CHECK" = "1" ]; then echo "  ⚠ 与 common 不一致: $d"
      else mkdir -p "$(dirname "$d")"; cp "$s" "$d"; echo "  同步: $d"; synced=$((synced+1)); fi
    fi
  done
done
if [ "$CHECK" = "1" ]; then
  [ "$drift" = "0" ] && echo "✓ 三版与 common/ 完全一致" || echo "✗ $drift 处不一致（跑 bash tools/sync-common.sh 修复）"
  exit $([ "$drift" = "0" ] && echo 0 || echo 1)
else
  echo "✓ 完成，同步 $synced 个文件"
fi
