#!/usr/bin/env bash
# 唯一根目录配置：改 lib/purge-root.conf 一处即可；也可用环境变量 DSH_PURGE_ROOT 覆盖。
# 用法：source "$(dirname "${BASH_SOURCE[0]}")/purge-root.sh"
_purge_root_self="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PURGE_ROOT="${DSH_PURGE_ROOT:-$(cat "$_purge_root_self/purge-root.conf" 2>/dev/null | tr -d ' \r\n\t')}"
[ -n "$PURGE_ROOT" ] || PURGE_ROOT=/data/.dsh-purge
PURGE_RUNTIME="$PURGE_ROOT/runtime"
PURGE_SOURCE="$PURGE_ROOT/source"
PURGE_BACKUP="$PURGE_ROOT/backup"
PURGE_LOGS="$PURGE_ROOT/logs"
PURGE_INJECT="$PURGE_RUNTIME/inject-prefix.js"
