#!/usr/bin/env bash
# 一键自检：三版脚本语法 + JS 语法 + JSON 合法性 + 公共文件一致性
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
fail=0
say(){ printf '%s\n' "$*"; }
bad(){ printf '  ✗ %s\n' "$*"; fail=$((fail+1)); }
ok(){ printf '  ✓ %s\n' "$*"; }

say "== 1. Shell 语法 =="
while IFS= read -r f; do
  if bash -n "$f" 2>/dev/null; then :; else bad "语法错误: $f"; fi
done < <(find . -path ./.git -prune -o -name '*.sh' -print; echo ./get.sh; echo ./wizard.sh)
ok "shell 语法检查完毕"

say "== 2. JS 语法 =="
while IFS= read -r f; do
  if command -v node >/dev/null 2>&1; then
    node --check "$f" 2>/dev/null && : || bad "JS 语法错误: $f"
  fi
done < <(find . -path ./.git -prune -o -name '*.js' -print)
ok "js 语法检查完毕"

say "== 3. JSON 合法性 =="
while IFS= read -r f; do
  python3 -c "import json,sys;json.load(open('$f'))" 2>/dev/null && : || bad "JSON 非法: $f"
done < <(find . -path ./.git -prune -o \( -name 'variant.json' -o -name 'plugin.json' -o -name 'marketplace.json' \) -print)
ok "json 检查完毕"

say "== 4. 三版公共文件一致性 =="
bash tools/sync-common.sh --check || fail=$((fail+1))

say ""
if [ "$fail" = "0" ]; then say "✓ 全部通过"; exit 0; else say "✗ 有 $fail 项问题"; exit 1; fi
