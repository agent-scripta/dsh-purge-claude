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


say "== 4. 版本一致性 =="
for d in dsh-purge-*/; do
  [ -f "$d/VERSION" ] || continue
  v="$(tr -d ' \r\n\t' < "$d/VERSION")"
  pv="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$d/plugins/purge/.claude-plugin/plugin.json" 2>/dev/null | head -1)"
  if [ -z "$v" ]; then bad "$d VERSION 为空"
  elif [ "$v" != "$pv" ]; then bad "$d VERSION($v) != plugin.json($pv)"
  else ok "$(basename "$d") 版本一致: $v"; fi
  # variant.json 必填字段
  if [ -f "$d/variant.json" ]; then
    id="$(sed -n 's/.*"id": *"\([^"]*\)".*/\1/p' "$d/variant.json" | head -1)"
    [ "$id" = "$(basename "$d")" ] || bad "$d variant.json id($id) 与目录名不一致"
    [ -n "$(sed -n 's/.*"desc": *"\([^"]*\)".*/\1/p' "$d/variant.json" | head -1)" ] || bad "$d variant.json 缺 desc"
  else
    bad "$d 缺 variant.json"
  fi
done

say "== 5. 逻辑行为测试 =="
if bash tools/test-logic.sh >/tmp/purge-test-logic.log 2>&1; then
  ok "逻辑测试通过（$(grep -c '✓' /tmp/purge-test-logic.log) 项）"
else
  bad "逻辑测试失败，详见 /tmp/purge-test-logic.log"
  sed -n '1,20p' /tmp/purge-test-logic.log | sed 's/^/    /'
fi

say ""
if [ "$fail" = "0" ]; then say "✓ 全部通过"; exit 0; else say "✗ 有 $fail 项问题"; exit 1; fi
