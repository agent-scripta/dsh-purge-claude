#!/usr/bin/env bash
# 卸载 / 关闭破甲（按安装记录）。逻辑在 lib/install-core.sh（与 install.sh 共用一份）。
#   bash uninstall.sh          # 按安装记录卸载
#   bash uninstall.sh --off    # 只关闭破甲（保留安装）
#   bash uninstall.sh -y       # 跳过确认
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HERE/lib/purge-root.sh" 2>/dev/null || { PURGE_ROOT=/data/.dsh-purge; PURGE_RUNTIME="$PURGE_ROOT/runtime"; PURGE_BACKUP="$PURGE_ROOT/backup"; }
source "$HERE/lib/install-core.sh"
PC_VERSION="1.1.72-cc.1"
DEST="${CC_SKILLS_DIR:-/data/.claude/skills}/purge"
pc_uninstall "$@"
