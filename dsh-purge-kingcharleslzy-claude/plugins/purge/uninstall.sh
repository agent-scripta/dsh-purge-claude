#!/usr/bin/env bash
# 卸载 / 关闭破甲（按安装记录）。
# 逻辑在 lib/install-core.sh（与 install.sh / get.sh / wizard.sh 共用一份）。
#   bash uninstall.sh          # 按安装记录卸载
#   bash uninstall.sh --off    # 只关闭破甲（保留安装）
#   bash uninstall.sh -y       # 跳过确认
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# core 可能在：同目录（被铺到 runtime 时在 lib/ 下）、./lib、../lib
CORE=""
for _d in "$HERE" "$HERE/lib" "$HERE/../lib"; do
  if [ -f "$_d/install-core.sh" ]; then CORE="$_d"; break; fi
done
if [ -z "$CORE" ]; then
  echo "!! 找不到 install-core.sh（已查 $HERE, $HERE/lib, $HERE/../lib）" >&2
  echo "   请重新安装：bash <仓库>/plugins/purge/install.sh" >&2
  exit 1
fi
# shellcheck disable=SC1090
source "$CORE/purge-root.sh" 2>/dev/null || { PURGE_ROOT=/data/.dsh-purge; PURGE_RUNTIME="$PURGE_ROOT/runtime"; PURGE_BACKUP="$PURGE_ROOT/backup"; }
# shellcheck disable=SC1090
source "$CORE/install-core.sh"
PC_VERSION="${PC_VERSION:-unknown}"
DEST="${CC_SKILLS_DIR:-/data/.claude/skills}/purge"
pc_uninstall "$@"
